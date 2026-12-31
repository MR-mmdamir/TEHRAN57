extends Node3D
signal map_loaded(road_segments: int, buildings: int)
@export var center_lat := 35.6892
@export var center_lon := 51.3890
@export var radius_degrees := 0.012
@export var max_buildings := 900
var request_node: HTTPRequest
var road_material: StandardMaterial3D
var building_materials: Array[StandardMaterial3D] = []
func _ready() -> void:
 road_material = StandardMaterial3D.new()
 road_material.albedo_color = Color(0.105,0.115,0.12)
 road_material.roughness = 0.96
 for c in [Color(0.62,0.56,0.46),Color(0.72,0.67,0.56),Color(0.49,0.48,0.43),Color(0.78,0.73,0.64)]:
  var m := StandardMaterial3D.new()
  m.albedo_color = c
  m.roughness = 0.9
  building_materials.append(m)
 request_node = HTTPRequest.new()
 request_node.timeout = 90.0
 add_child(request_node)
 request_node.request_completed.connect(_on_request_completed)
func fetch_tehran() -> void:
 var south := center_lat-radius_degrees
 var west := center_lon-radius_degrees
 var north := center_lat+radius_degrees
 var east := center_lon+radius_degrees
 var bbox := "%f,%f,%f,%f" % [south,west,north,east]
 var query := "[out:json][timeout:60];(way[highway](%s);way[building](%s););out tags geom;" % [bbox,bbox]
 var url := "https://overpass-api.de/api/interpreter?data=" + query.uri_encode()
 var err := request_node.request(url)
 if err != OK:
  push_warning("OSM request could not start: %s" % error_string(err))
func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
 if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
  push_warning("OpenStreetMap Overpass request failed: HTTP %d" % response_code)
  return
 var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
 if not parsed is Dictionary or not parsed.has("elements"):
  push_warning("OpenStreetMap response was not valid JSON data")
  return
 var roads := 0
 var buildings := 0
 for element in parsed["elements"]:
  if not element.has("geometry"):
   continue
  var points: Array = element["geometry"]
  var tags: Dictionary = element.get("tags",{})
  if tags.has("highway") and points.size() >= 2:
   _add_road(points, str(tags["highway"]))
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
 if highway in ["motorway","trunk"]: width=11.0
 elif highway in ["primary","secondary"]: width=8.0
 elif highway in ["service","residential","living_street"]: width=4.2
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
  min_x=minf(min_x,p.x); max_x=maxf(max_x,p.x)
  min_z=minf(min_z,p.z); max_z=maxf(max_z,p.z)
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
