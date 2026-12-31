extends Node3D

const UrbanDetails = preload("res://scripts/urban_details.gd")
const HistoricBazaar = preload("res://scripts/historic_bazaar_layout.gd")

signal map_loaded(road_segments: int, buildings: int)

@export var center_lat := 35.6768
@export var center_lon := 51.4186
@export var radius_degrees := 0.0065
@export var max_buildings := 2400
@export var chunk_size := 192.0
@export var chunk_radius := 2
@export var refresh_interval := 0.35

const CACHE_PATH := "user://tehran57_bazaar_osm_cache_v2.json"
const OVERPASS_URL := "https://overpass-api.de/api/interpreter?data="

var request_node: HTTPRequest
var road_material: StandardMaterial3D
var building_materials: Array[Material] = []
var target: Node3D
var chunk_records: Dictionary = {}
var loaded_chunks: Dictionary = {}
var refresh_clock := 0.0
var last_center_chunk := Vector2i(999999, 999999)
var total_road_segments := 0
var total_buildings := 0
var using_offline_fallback := false

func _ready() -> void:
 # Fine aggregate texture for asphalt colour and a separate low-frequency
 # roughness map that defines irregular puddle basins.
 var road_albedo_noise := NoiseTexture2D.new()
 var albedo_source := FastNoiseLite.new()
 albedo_source.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
 albedo_source.frequency = 0.075
 albedo_source.fractal_type = FastNoiseLite.FRACTAL_FBM
 albedo_source.fractal_octaves = 4
 albedo_source.fractal_gain = 0.58
 road_albedo_noise.noise = albedo_source
 road_albedo_noise.width = 512
 road_albedo_noise.height = 512
 road_albedo_noise.seamless = true

 var puddle_roughness_map := NoiseTexture2D.new()
 var puddle_source := FastNoiseLite.new()
 puddle_source.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
 puddle_source.frequency = 0.018
 puddle_source.fractal_type = FastNoiseLite.FRACTAL_FBM
 puddle_source.fractal_octaves = 3
 puddle_source.fractal_lacunarity = 2.0
 puddle_source.fractal_gain = 0.62
 puddle_roughness_map.noise = puddle_source
 puddle_roughness_map.width = 512
 puddle_roughness_map.height = 512
 puddle_roughness_map.seamless = true

 var road_shader := Shader.new()
 road_shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D asphalt_albedo_map : source_color, repeat_enable;
uniform sampler2D puddle_roughness_map : repeat_enable;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;
uniform vec4 asphalt_tint : source_color = vec4(0.52, 0.54, 0.56, 1.0);
void fragment() {
 vec2 uv = UV * vec2(5.5);
 float grain = texture(asphalt_albedo_map, uv).r;
 float puddle_field = texture(puddle_roughness_map, UV * vec2(1.7)).r;
 // Low values in the roughness map become smooth puddles; the rest stays
 // visibly rough and granular, with a soft irregular boundary.
 float dry_mask = smoothstep(0.39, 0.57, puddle_field);
 float puddle_roughness = mix(0.075, 0.92, dry_mask);
 float final_roughness = mix(0.96, puddle_roughness, wetness);
 float grain_variation = mix(0.88, 1.12, grain);
 ALBEDO = asphalt_tint.rgb * grain_variation * mix(1.0, 0.78, wetness * (1.0 - dry_mask));
 ROUGHNESS = final_roughness;
 METALLIC = wetness * (1.0 - dry_mask) * 0.12;
 SPECULAR = mix(0.35, 0.85, wetness * (1.0 - dry_mask));
}
"""
 road_material = ShaderMaterial.new()
 road_material.shader = road_shader
 road_material.set_shader_parameter("asphalt_albedo_map",road_albedo_noise)
 road_material.set_shader_parameter("puddle_roughness_map",puddle_roughness_map)
 road_material.set_shader_parameter("wetness",0.0)
 road_material.set_shader_parameter("asphalt_tint",Color(0.52,0.54,0.56,1.0))
 var facade_shader := Shader.new()
 facade_shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 facade_color : source_color = vec4(0.62, 0.56, 0.46, 1.0);
uniform vec4 window_color : source_color = vec4(0.12, 0.19, 0.23, 1.0);
void fragment() {
 vec2 tiled_uv = UV * vec2(3.2, 7.0);
 vec2 cell = fract(tiled_uv);
 float window_mask = step(0.13, cell.x) * (1.0 - step(0.87, cell.x)) * step(0.16, cell.y) * (1.0 - step(0.84, cell.y));
 ALBEDO = mix(facade_color.rgb, window_color.rgb, window_mask);
 ROUGHNESS = mix(0.9, 0.28, window_mask);
 METALLIC = 0.04 * window_mask;
}
"""
 for facade_color in [Color(0.62,0.56,0.46),Color(0.72,0.67,0.56),Color(0.49,0.48,0.43),Color(0.78,0.73,0.64)]:
  var m := ShaderMaterial.new()
  m.shader = facade_shader
  m.set_shader_parameter("facade_color",facade_color)
  m.set_shader_parameter("window_color",Color(0.12,0.19,0.23,1.0))
  building_materials.append(m)
 request_node = HTTPRequest.new()
 request_node.timeout = 90.0
 request_node.max_redirects = 4
 add_child(request_node)
 request_node.request_completed.connect(_on_request_completed)

func set_target(node: Node3D) -> void:
 target = node
 _refresh_chunks(true)

func _process(delta: float) -> void:
 if not is_instance_valid(target) or chunk_records.is_empty():
  return
 refresh_clock += delta
 if refresh_clock < refresh_interval:
  return
 refresh_clock = 0.0
 var local_pos := to_local(target.global_position)
 var center := Vector2i(floori(local_pos.x / chunk_size), floori(local_pos.z / chunk_size))
 if center != last_center_chunk:
  _refresh_chunks(false)

func fetch_tehran() -> void:
 # Load cached or offline district immediately; network data can replace it later.
 _load_cached_data()
 var south := center_lat - radius_degrees
 var west := center_lon - radius_degrees
 var north := center_lat + radius_degrees
 var east := center_lon + radius_degrees
 var bbox := "%f,%f,%f,%f" % [south,west,north,east]
 var query := "[out:json][timeout:60];(way[highway](%s);way[building](%s););out tags geom;" % [bbox,bbox]
 var err := request_node.request(OVERPASS_URL + query.uri_encode())
 if err != OK:
  push_warning("شروع دریافت نقشه OSM ناموفق بود؛ تلاش برای بارگذاری حافظه محلی.")
  _load_cached_data()

func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
 if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
  push_warning("دریافت نقشه OSM ناموفق بود (HTTP %d)؛ استفاده از حافظه محلی." % response_code)
  _load_cached_data()
  return
 var raw := body.get_string_from_utf8()
 var parsed: Variant = JSON.parse_string(raw)
 if not parsed is Dictionary or not parsed.has("elements"):
  push_warning("پاسخ OSM معتبر نیست؛ استفاده از حافظه محلی.")
  _load_cached_data()
  return
 var cache := FileAccess.open(CACHE_PATH, FileAccess.WRITE)
 if cache != null:
  cache.store_string(raw)
 _build_records(parsed)

func _load_cached_data() -> void:
 if not FileAccess.file_exists(CACHE_PATH):
  push_warning("داده ذخیره‌شده‌ای از نقشه تهران در دسترس نیست؛ بارگذاری بازسازی آفلاین بازار و ارگ.")
  _build_historic_fallback()
  return
 var cache := FileAccess.open(CACHE_PATH, FileAccess.READ)
 if cache == null:
  _build_historic_fallback()
  return
 var parsed: Variant = JSON.parse_string(cache.get_as_text())
 if not parsed is Dictionary or not parsed.has("elements"):
  push_warning("فایل حافظه محلی نقشه خراب یا ناقص است؛ استفاده از بازسازی آفلاین بازار و ارگ.")
  _build_historic_fallback()
  return
 _build_records(parsed)

func _local(lat: float, lon: float) -> Vector3:
 var x := (lon-center_lon)*111320.0*cos(deg_to_rad(center_lat))
 var z := -(lat-center_lat)*111320.0
 return Vector3(x,0,z)

func _chunk_for(position: Vector3) -> Vector2i:
 return Vector2i(floori(position.x / chunk_size), floori(position.z / chunk_size))

func _ensure_record(key: Vector2i) -> Dictionary:
 if not chunk_records.has(key):
  chunk_records[key] = {"roads": [], "buildings": []}
 return chunk_records[key]

func _build_records(data: Dictionary, allow_fallback: bool = true) -> void:
 if allow_fallback:
  using_offline_fallback = false
 chunk_records.clear()
 loaded_chunks.clear()
 for child in get_children():
  if child is Node3D and child.name.begins_with("Chunk_"):
   child.queue_free()
 total_road_segments = 0
 total_buildings = 0
 for element in data["elements"]:
  if not element is Dictionary or not element.has("geometry"):
   continue
  var points: Array = element["geometry"]
  var tags: Dictionary = element.get("tags",{})
  if tags.has("highway") and points.size() >= 2:
   var width := 5.5
   var highway := str(tags["highway"])
   if highway in ["motorway","trunk"]:
    width = 11.0
   elif highway in ["primary","secondary"]:
    width = 8.0
   elif highway in ["service","residential","living_street"]:
    width = 4.2
   for i in range(points.size()-1):
    var a: Dictionary = points[i]
    var b: Dictionary = points[i+1]
    var pa := _local(float(a["lat"]),float(a["lon"]))
    var pb := _local(float(b["lat"]),float(b["lon"]))
    var length := pa.distance_to(pb)
    if length < 1.0 or length > 250.0:
     continue
    var key := _chunk_for((pa+pb)*0.5)
    var record: Dictionary = _ensure_record(key)
    record["roads"].append({"a":pa,"b":pb,"width":width})
    total_road_segments += 1
  elif tags.has("building") and points.size() >= 3 and total_buildings < max_buildings:
   var min_x := INF
   var max_x := -INF
   var min_z := INF
   var max_z := -INF
   for point in points:
    var p := _local(float(point["lat"]),float(point["lon"]))
    min_x = minf(min_x,p.x)
    max_x = maxf(max_x,p.x)
    min_z = minf(min_z,p.z)
    max_z = maxf(max_z,p.z)
   var sx := maxf(4.0,max_x-min_x)
   var sz := maxf(4.0,max_z-min_z)
   if sx > 100.0 or sz > 100.0:
    continue
   var levels := int(tags.get("building:levels",3))
   var height := clampf(float(tags.get("height",levels*3.2)),3.0,65.0)
   var center := Vector3((min_x+max_x)*0.5,0,(min_z+max_z)*0.5)
   var key := _chunk_for(center)
   var record: Dictionary = _ensure_record(key)
   record["buildings"].append({"size":Vector3(sx,height,sz),"position":Vector3(center.x,height*0.5,center.z),"material":abs(int((min_x+min_z)*0.1))%building_materials.size()})
   total_buildings += 1
 if total_road_segments == 0 and allow_fallback:
  _build_historic_fallback()
  return
 last_center_chunk = Vector2i(999999,999999)
 _refresh_chunks(true)
 map_loaded.emit(total_road_segments,total_buildings)

func _build_historic_fallback() -> void:
 using_offline_fallback = true
 var elements: Array = HistoricBazaar.make_elements(center_lat,center_lon)
 _build_records({"elements":elements},false)

func _refresh_chunks(force: bool) -> void:
 if not is_instance_valid(target):
  return
 var local_pos := to_local(target.global_position)
 var center := _chunk_for(local_pos)
 if not force and center == last_center_chunk:
  return
 last_center_chunk = center
 var wanted: Dictionary = {}
 for x in range(center.x-chunk_radius,center.x+chunk_radius+1):
  for z in range(center.y-chunk_radius,center.y+chunk_radius+1):
   var key := Vector2i(x,z)
   wanted[key] = true
   if chunk_records.has(key) and not loaded_chunks.has(key):
    _spawn_chunk(key)
 for key in loaded_chunks.keys():
  if not wanted.has(key):
   var node: Node3D = loaded_chunks[key]
   if is_instance_valid(node):
    node.queue_free()
   loaded_chunks.erase(key)

func _spawn_chunk(key: Vector2i) -> void:
 var records: Dictionary = chunk_records[key]
 var chunk := Node3D.new()
 chunk.name = "Chunk_%d_%d" % [key.x,key.y]
 add_child(chunk)
 loaded_chunks[key] = chunk
 for road_data in records["roads"]:
  var a: Vector3 = road_data["a"]
  var b: Vector3 = road_data["b"]
  var delta := b-a
  var mesh := BoxMesh.new()
  mesh.size = Vector3(float(road_data["width"]),0.12,delta.length())
  var road_center := (a+b)*0.5+Vector3.UP*0.04
  var road_rotation := atan2(delta.x,delta.z)
  var road := MeshInstance3D.new()
  road.name = "RoadSurface"
  road.mesh = mesh
  road.material_override = road_material
  road.position = road_center
  road.rotation.y = road_rotation
  chunk.add_child(road)
  UrbanDetails.build_roadside(chunk,road_center,delta,float(road_data["width"]),road_rotation)
  # Every streamed road surface gets a matching static collision slab.
  var road_body := StaticBody3D.new()
  road_body.name = "RoadCollision"
  road_body.collision_layer = 1
  road_body.collision_mask = 0
  road_body.position = road_center
  road_body.rotation.y = road_rotation
  var road_collision := CollisionShape3D.new()
  var road_shape := BoxShape3D.new()
  road_shape.size = mesh.size
  road_collision.shape = road_shape
  road_body.add_child(road_collision)
  chunk.add_child(road_body)
 for building_data in records["buildings"]:
  var mesh := BoxMesh.new()
  mesh.size = building_data["size"]
  var building := MeshInstance3D.new()
  building.mesh = mesh
  building.material_override = building_materials[int(building_data["material"])]
  building.position = building_data["position"]
  chunk.add_child(building)
  var building_body := StaticBody3D.new()
  building_body.name = "BuildingCollision"
  var building_collision := CollisionShape3D.new()
  var building_shape := BoxShape3D.new()
  building_shape.size = building_data["size"]
  building_collision.shape = building_shape
  building_body.position = building_data["position"]
  building_body.add_child(building_collision)
  chunk.add_child(building_body)


func set_wetness(enabled: bool, intensity: float = 1.0) -> void:
 if road_material == null:
  return
 var wetness_amount := clampf(intensity,0.0,1.0) if enabled else 0.0
 road_material.set_shader_parameter("wetness",wetness_amount)
