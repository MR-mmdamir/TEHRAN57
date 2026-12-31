extends SceneTree

const OSMCity = preload("res://scripts/osm_city.gd")

func _initialize() -> void:
 call_deferred("_run")

func _run() -> void:
 var target := Node3D.new()
 root.add_child(target)
 var city := Node3D.new()
 city.set_script(OSMCity)
 root.add_child(city)
 await process_frame
 city.set_target(target)
 city._build_historic_fallback()
 await process_frame
 if city.total_road_segments < 130:
  push_error("Historic Bazaar fallback has too few road segments: %d" % city.total_road_segments)
  quit(1)
  return
 if city.total_buildings < 400:
  push_error("Historic Bazaar fallback has too few buildings: %d" % city.total_buildings)
  quit(1)
  return
 if city.loaded_chunks.is_empty():
  push_error("Historic Bazaar fallback did not stream chunks around spawn")
  quit(1)
  return
 var road_collisions := 0
 var building_collisions := 0
 for chunk in city.loaded_chunks.values():
  for child in chunk.get_children():
   if child is StaticBody3D:
    if child.name == "RoadCollision":
     road_collisions += 1
    elif child.name == "BuildingCollision":
     building_collisions += 1
 if road_collisions < 1 or building_collisions < 1:
  push_error("Playable fallback needs road and building collision: roads=%d buildings=%d" % [road_collisions,building_collisions])
  quit(1)
  return
 print("HISTORIC_BAZAAR_OFFLINE_MAP_OK roads=%d buildings=%d streamed_chunks=%d road_collisions=%d building_collisions=%d" % [city.total_road_segments,city.total_buildings,city.loaded_chunks.size(),road_collisions,building_collisions])
 quit(0)
