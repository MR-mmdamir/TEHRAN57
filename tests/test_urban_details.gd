extends SceneTree

const UrbanDetails = preload("res://scripts/urban_details.gd")

func _initialize() -> void:
 call_deferred("_run")

func _run() -> void:
 var chunk := Node3D.new()
 root.add_child(chunk)
 await process_frame
 UrbanDetails.build_roadside(chunk,Vector3.ZERO,Vector3(0,0,60),8.0,0.0)
 await process_frame
 var sidewalks := chunk.find_children("Sidewalk_*","MeshInstance3D",true,false).size()
 var curbs := chunk.find_children("Curb_*","MeshInstance3D",true,false).size()
 var collisions := chunk.find_children("*","StaticBody3D",true,false).size()
 var has_tree := not chunk.find_children("StreetTree","Node3D",true,false).is_empty()
 var has_lamp := not chunk.find_children("PeriodStreetLamp","Node3D",true,false).is_empty()
 if sidewalks != 2 or curbs != 2 or collisions < 4 or not has_tree or not has_lamp:
  push_error("Urban roadside regression: sidewalks=%d curbs=%d collisions=%d tree=%s lamp=%s" % [sidewalks,curbs,collisions,str(has_tree),str(has_lamp)])
  quit(1)
  return
 print("URBAN_ROADSIDE_DETAILS_AND_COLLISION_OK")
 quit(0)
