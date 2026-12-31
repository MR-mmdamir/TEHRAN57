extends RefCounted
class_name TehranUrbanDetails

const SIDEWALK_MATERIAL := Color(0.39,0.38,0.34)
const CURB_MATERIAL := Color(0.57,0.55,0.49)
const TRUNK_MATERIAL := Color(0.25,0.16,0.09)
const FOLIAGE_MATERIAL := Color(0.16,0.25,0.15)
const LAMP_MATERIAL := Color(0.18,0.19,0.18)
const LAMP_GLOW := Color(0.86,0.72,0.43)

static func build_roadside(parent: Node3D, center: Vector3, delta: Vector3, road_width: float, road_rotation: float) -> void:
 var length := delta.length()
 if length < 18.0 or road_width < 4.5:
  return
 var side_axis := Vector3(cos(road_rotation),0.0,-sin(road_rotation))
 var sidewalk_length := maxf(4.0,length-0.8)
 for side_index in range(2):
  var side := -1.0 if side_index == 0 else 1.0
  var sidewalk_center: Vector3 = center + side_axis * side * (road_width*0.5+0.92)
  _add_box(parent,Vector3(1.72,0.14,sidewalk_length),sidewalk_center+Vector3.UP*0.02,_mat(SIDEWALK_MATERIAL,0.94),true,"Sidewalk_%d" % side_index)
  var curb_center: Vector3 = center + side_axis * side * (road_width*0.5+0.10)
  _add_box(parent,Vector3(0.22,0.24,sidewalk_length),curb_center+Vector3.UP*0.10,_mat(CURB_MATERIAL,0.82),true,"Curb_%d" % side_index)
 var stable_seed := int(abs(center.x*17.0+center.z*31.0)) + int(length*13.0)
 var rng := RandomNumberGenerator.new()
 rng.seed = maxi(1,stable_seed)
 if length >= 30.0:
  var tree_side := -1.0 if rng.randi_range(0,1)==0 else 1.0
  var tree_position := center + side_axis * tree_side * (road_width*0.5+1.35)
  _add_tree(parent,tree_position,rng.randf_range(2.4,3.2))
 if length >= 42.0:
  var lamp_side := -1.0 if rng.randi_range(0,1)==0 else 1.0
  var lamp_position := center + side_axis * lamp_side * (road_width*0.5+1.35)
  _add_lamp(parent,lamp_position,road_rotation)

static func _mat(color: Color, roughness: float) -> StandardMaterial3D:
 var material := StandardMaterial3D.new()
 material.albedo_color = color
 material.roughness = roughness
 return material

static func _add_box(parent: Node3D, size: Vector3, position: Vector3, material: Material, collision: bool, node_name: String) -> void:
 var mesh := BoxMesh.new()
 mesh.size = size
 var visual := MeshInstance3D.new()
 visual.name = node_name
 visual.mesh = mesh
 visual.position = position
 visual.material_override = material
 parent.add_child(visual)
 if collision:
  var body := StaticBody3D.new()
  body.name = node_name + "Collision"
  body.collision_layer = 1
  body.collision_mask = 0
  body.position = position
  var shape := CollisionShape3D.new()
  var box := BoxShape3D.new()
  box.size = size
  shape.shape = box
  body.add_child(shape)
  parent.add_child(body)

static func _add_tree(parent: Node3D, position: Vector3, height: float) -> void:
 var tree := Node3D.new()
 tree.name = "StreetTree"
 tree.position = position
 parent.add_child(tree)
 var trunk := MeshInstance3D.new()
 var trunk_mesh := CylinderMesh.new()
 trunk_mesh.top_radius = 0.12
 trunk_mesh.bottom_radius = 0.18
 trunk_mesh.height = height*0.48
 trunk.mesh = trunk_mesh
 trunk.position.y = height*0.24
 trunk.material_override = _mat(TRUNK_MATERIAL,0.96)
 tree.add_child(trunk)
 var crown := MeshInstance3D.new()
 var crown_mesh := SphereMesh.new()
 crown_mesh.radius = height*0.29
 crown_mesh.height = height*0.62
 crown.mesh = crown_mesh
 crown.position.y = height*0.66
 crown.material_override = _mat(FOLIAGE_MATERIAL,0.92)
 tree.add_child(crown)
 var body := StaticBody3D.new()
 body.name = "TreeTrunkCollision"
 body.position.y = height*0.24
 var shape := CollisionShape3D.new()
 var cylinder := CylinderShape3D.new()
 cylinder.radius = 0.20
 cylinder.height = height*0.48
 shape.shape = cylinder
 body.add_child(shape)
 tree.add_child(body)

static func _add_lamp(parent: Node3D, position: Vector3, road_rotation: float) -> void:
 var lamp := Node3D.new()
 lamp.name = "PeriodStreetLamp"
 lamp.position = position
 parent.add_child(lamp)
 var pole := MeshInstance3D.new()
 var pole_mesh := CylinderMesh.new()
 pole_mesh.top_radius = 0.055
 pole_mesh.bottom_radius = 0.085
 pole_mesh.height = 4.2
 pole.mesh = pole_mesh
 pole.position.y = 2.1
 pole.material_override = _mat(LAMP_MATERIAL,0.55)
 lamp.add_child(pole)
 var arm := MeshInstance3D.new()
 var arm_mesh := BoxMesh.new()
 arm_mesh.size = Vector3(0.95,0.07,0.07)
 arm.mesh = arm_mesh
 arm.position = Vector3(0.42,4.12,0)
 arm.material_override = _mat(LAMP_MATERIAL,0.55)
 lamp.add_child(arm)
 var bulb := MeshInstance3D.new()
 var bulb_mesh := SphereMesh.new()
 bulb_mesh.radius = 0.13
 bulb_mesh.height = 0.26
 bulb.mesh = bulb_mesh
 bulb.position = Vector3(0.84,4.0,0)
 var bulb_material := StandardMaterial3D.new()
 bulb_material.albedo_color = LAMP_GLOW
 bulb_material.emission_enabled = true
 bulb_material.emission = LAMP_GLOW
 bulb_material.emission_energy_multiplier = 1.1
 bulb.material_override = bulb_material
 lamp.add_child(bulb)
 var body := StaticBody3D.new()
 body.name = "StreetLampCollision"
 body.position.y = 2.1
 var shape := CollisionShape3D.new()
 var cylinder := CylinderShape3D.new()
 cylinder.radius = 0.10
 cylinder.height = 4.2
 shape.shape = cylinder
 body.add_child(shape)
 lamp.add_child(body)
