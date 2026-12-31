extends SceneTree
const PeykanModel = preload("res://scripts/peykan_model.gd")

func _initialize() -> void:
 var preview_root := Node3D.new()
 var body: MeshInstance3D = PeykanModel.build(preview_root, Color(0.72,0.69,0.56))
 assert(is_instance_valid(body))
 assert(body.mesh is ArrayMesh)
 assert(preview_root.get_child_count() >= 45)
 assert(preview_root.has_meta("peykan_glass_material"))
 assert(preview_root.get_meta("peykan_glass_material") is StandardMaterial3D)
 var glass_count := 0
 for node in preview_root.get_children():
  if node is MeshInstance3D and node.material_override is StandardMaterial3D:
   var material := node.material_override as StandardMaterial3D
   if material.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
    glass_count += 1
 assert(glass_count >= 1)
 print("PEYKAN_MODEL_PARTS_SMOKE_OK")
 preview_root.free()
 quit(0)
