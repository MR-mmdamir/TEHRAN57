extends SceneTree

const OSMCity = preload("res://scripts/osm_city.gd")

func _initialize() -> void:
 call_deferred("_run_test")

func _run_test() -> void:
 await process_frame
 var target := Node3D.new()
 root.add_child(target)
 var city := Node3D.new()
 city.set_script(OSMCity)
 root.add_child(city)
 await process_frame
 city.set_target(target)
 var lat: float = float(city.get("center_lat"))
 var lon: float = float(city.get("center_lon"))
 var elements := [
  {"tags":{"highway":"residential"},"geometry":[{"lat":lat,"lon":lon},{"lat":lat,"lon":lon+0.00002}]},
  {"tags":{"building":"yes","building:levels":"2"},"geometry":[{"lat":lat+0.0018,"lon":lon+0.0018},{"lat":lat+0.0018,"lon":lon+0.00184},{"lat":lat+0.00184,"lon":lon+0.00184},{"lat":lat+0.0018,"lon":lon+0.0018}]}
 ]
 city._build_records({"elements":elements})
 if city.total_road_segments != 1:
  push_error("Expected 1 road segment, got %d" % city.total_road_segments)
  quit(1)
  return
 if city.total_buildings != 1:
  push_error("Expected 1 building, got %d" % city.total_buildings)
  quit(1)
  return
 if city.loaded_chunks.size() != 2:
  push_error("Expected 2 nearby chunks (road and building), got %d" % city.loaded_chunks.size())
  quit(1)
  return
 var building_collisions := 0
 for chunk_node in city.loaded_chunks.values():
  for child in chunk_node.get_children():
   if child is StaticBody3D:
    building_collisions += 1
 if building_collisions < 1:
  push_error("Streamed buildings must include collision bodies")
  quit(1)
  return
 target.position = Vector3(700,0,0)
 city._process(0.5)
 if not city.loaded_chunks.is_empty():
  push_error("Chunks outside streaming radius were not unloaded")
  quit(1)
  return
 target.position = Vector3.ZERO
 city._process(0.5)
 if city.loaded_chunks.size() != 2:
  push_error("Nearby chunks did not reload")
  quit(1)
  return
 print("OSM_CHUNK_STREAMING_SMOKE_OK")
 quit(0)
