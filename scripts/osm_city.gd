extends Node3D

signal map_loaded(road_segments: int, buildings: int)

@export var center_lat := 35.6892
@export var center_lon := 51.3890
# حدود اولیه بزرگ‌تر از نمونه قبلی است؛ برای جلوگیری از فشار بیش از حد،
# تعداد ساختمان‌های ساخته‌شده محدود می‌ماند.
@export var radius_degrees := 0.02
@export var max_buildings := 1600

const CACHE_PATH := "user://tehran57_osm_cache.json"
const OVERPASS_URL := "https://overpass-api.de/api/interpreter?data="

var request_node: HTTPRequest
var road_material: StandardMaterial3D
var building_materials: Array[StandardMaterial3D] = []

func _ready() -> void:
 road_material = StandardMaterial3D.new()
 road_material.albedo_color = Color(0.105, 0.115, 0.12)
 road_material.roughness = 0.96
 for c in [Color(0.62,0.56,0.46),Color(0.72,0.67,0.56),Color(0.49,0.48,0.43),Color(0.78,0.73,0.64)]:
  var m := StandardMaterial3D.new()
  m.albedo_color = c
  m.roughness = 0.9
  building_materials.append(m)
 request_node = HTTPRequest.new()
 request_node.timeout = 90.0
 request_node.max_redirects = 4
 add_child(request_node)
 request_node.request_completed.connect(_on_request_completed)

func fetch_tehran() -> void:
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
 _build_from_data(parsed)

func _load_cached_data() -> void:
 if not FileAccess.file_exists(CACHE_PATH):
  push_warning("داده ذخیره‌شده‌ای از نقشه تهران در دسترس نیست.")
  map_loaded.emit(0,0)
  return
 var cache := FileAccess.open(CACHE_PATH, FileAccess.READ)
 if cache == null:
  map_loaded.emit(0,0)
  return
 var parsed: Variant = JSON.parse_string(cache.get_as_text())
 if not parsed is Dictionary or not parsed.has("elements"):
  push_warning("فایل حافظه محلی نقشه خراب یا ناقص است.")
  map_loaded.emit(0,0)
  return
 _build_from_data(parsed)

func _build_from_data(data: Dictionary) -> void:
 var roads := 0
 var buildings := 0
 for element in data["elements"]:
  if not element is Dictionary or not element.has("geometry"):
   continue
  var points: Array = element["geometry"]
  var tags: Dictionary = element.get("tags",{})
  if tags.has("highway") and points.size() >= 2:
   _add_road(points,str(tags["highway"]))
   roads += points.size()-1
  elif tags.has("building") and points.size() >= 3 and buildings < max_buildings:
   _add_building(points,tags)
   buildings += 1
 map_loaded.emit(roads,buildings)

func _local(lat: float, lon: float) -> Vector3:
 var x := (lon-center_lon)*111320.0*cos(deg_to_rad(center_lat))
 var z := -(lat-center_lat)*111320.0
 return Vector3(x,0,z)

func _add_road(points: Array, highway: String) -> void:
 var width := 5.5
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
  var delta := pb-pa
  var length := delta.length()
  if length < 1.0 or length > 250.0:
   continue
  var mesh := BoxMesh.new()
  mesh.size = Vector3(width,0.12,length)
  var road := MeshInstance3D.new()
  road.mesh = mesh
  road.material_override = road_material
  road.position = (pa+pb)*0.5+Vector3.UP*0.04
  road.rotation.y = atan2(delta.x,delta.z)
  add_child(road)

func _add_building(points: Array, tags: Dictionary) -> void:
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
  return
 var levels := int(tags.get("building:levels",3))
 var height := clampf(float(tags.get("height",levels*3.2)),3.0,65.0)
 var mesh := BoxMesh.new()
 mesh.size = Vector3(sx,height,sz)
 var building := MeshInstance3D.new()
 building.mesh = mesh
 building.material_override = building_materials[abs(int((min_x+min_z)*0.1))%building_materials.size()]
 building.position = Vector3((min_x+max_x)*0.5,height*0.5,(min_z+max_z)*0.5)
 add_child(building)
