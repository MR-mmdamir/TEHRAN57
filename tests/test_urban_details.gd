extends SceneTree

const UrbanDetails = preload("res://scripts/urban_details.gd")

func _initialize() -> void:
 call_deferred("_run")

func _run() -> void:
 var chunk := Node3D.new()
 root.add_child(chunk)
 UrbanDetails.build_roadside(chunk,Vector3.ZERO,Vector3(0,0,60),8.0,0.0)
 var sidewalks := 0
 var curbs := 0
 var static_collisions := 0
 var has_tree := false
 var has_lamp := false
 for child in chunk.get_children():
  if child is MeshInstance3D and child.name == "Sidewalk":
   sidewalks += 1
  if child is MeshInstance3D and child.name == "Curb":
   curbs += 1
  if child is StaticBody3D:
   static_collisions += 1
  if child is Node3D and child.name == "StreetTree":
   has_tree = true
  if child is Node3D and child.name == "PeriodStreetLamp":
   has_lamp = true
 assert(sidewalks == 2,"Both roadside sidewalks must be generated")
 assert(curbs == 2,"Both road curbs must be generated")
 assert(static_collisions >= 4,"Sidewalks, curbs and street props need collision bodies")
 assert(has_tree,"A street tree must be generated for a long road segment")
 assert(has_lamp,"A street lamp must be generated for a long road segment")
 print("URBAN_ROADSIDE_DETAILS_AND_COLLISION_OK")
 quit(0)
