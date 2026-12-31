extends SceneTree

const OSMCity = preload("res://scripts/osm_city.gd")

func _initialize() -> void:
 call_deferred("_run_test")

func _run_test() -> void:
 var target := Node3D.new()
 root.add_child(target)
 var city := Node3D.new()
 city.set_script(OSMCity)
 root.add_child(city)
 await process_frame
 city.set_target(target)
 var elements := [
  {"tags":{"highway":"residential"},"geometry":[{"lat":35.6892,"lon":51.3890},{"lat":35.6892,"lon":51.38902}]},
  {"tags":{"building":"yes","building:levels":"2"},"geometry":[{"lat":35.6892,"lon":51.3890},{"lat":35.6892,"lon":51.38904},{"lat":35.68924,"lon":51.38904},{"lat":35.6892,"lon":51.3890}]}
 ]
 city._build_records({"elements":elements})
 assert(city.total_road_segments == 1)
 assert(city.total_buildings == 1)
 assert(city.loaded_chunks.size() == 1)
 target.position = Vector3(700,0,0)
 city._process(0.5)
 assert(city.loaded_chunks.is_empty())
 target.position = Vector3.ZERO
 city._process(0.5)
 assert(city.loaded_chunks.size() == 1)
 print("OSM_CHUNK_STREAMING_SMOKE_OK")
 quit()
