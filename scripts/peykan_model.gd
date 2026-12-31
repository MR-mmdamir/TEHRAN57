extends RefCounted
# Procedural multi-part Peykan-inspired 1970s sedan visual model.
# Vehicle physics and suspension remain owned by VehicleBody3D / VehicleWheel3D.

static func _material(color: Color, roughness: float = 0.55, metallic: float = 0.0) -> StandardMaterial3D:
 var material := StandardMaterial3D.new()
 material.albedo_color = color
 material.roughness = roughness
 material.metallic = metallic
 return material

static func _box(parent: Node3D, size: Vector3, position: Vector3, material: Material, rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
 var mesh := BoxMesh.new()
 mesh.size = size
 var instance := MeshInstance3D.new()
 instance.mesh = mesh
 instance.position = position
 instance.rotation_degrees = rotation
 instance.material_override = material
 parent.add_child(instance)
 return instance

static func _cylinder(parent: Node3D, radius: float, height: float, position: Vector3, material: Material, rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
 var mesh := CylinderMesh.new()
 mesh.top_radius = radius
 mesh.bottom_radius = radius
 mesh.height = height
 var instance := MeshInstance3D.new()
 instance.mesh = mesh
 instance.position = position
 instance.rotation_degrees = rotation
 instance.material_override = material
 parent.add_child(instance)
 return instance

static func _build_body_shell(parent: Node3D, paint: Color) -> MeshInstance3D:
 var sections := [
  Vector3(0.82,0.43,0.92),
  Vector3(0.90,0.43,1.00),
  Vector3(0.92,0.43,1.04),
  Vector3(0.92,0.43,1.08),
  Vector3(0.91,0.43,1.04),
  Vector3(0.89,0.43,1.00),
  Vector3(0.82,0.43,0.92)
 ]
 var z_positions := [-2.18,-1.82,-0.92,0.05,0.95,1.82,2.18]
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for section_index in range(sections.size()-1):
  var a_section: Vector3 = sections[section_index]
  var b_section: Vector3 = sections[section_index+1]
  var za: float = z_positions[section_index]
  var zb: float = z_positions[section_index+1]
  var ring_a := _body_ring(a_section.x,a_section.y,a_section.z,za)
  var ring_b := _body_ring(b_section.x,b_section.y,b_section.z,zb)
  for point_index in range(8):
   var next_index := (point_index+1)%8
   st.add_vertex(ring_a[point_index])
   st.add_vertex(ring_a[next_index])
   st.add_vertex(ring_b[point_index])
   st.add_vertex(ring_a[next_index])
   st.add_vertex(ring_b[next_index])
   st.add_vertex(ring_b[point_index])
 st.generate_normals()
 var mesh := st.commit()
 var body := MeshInstance3D.new()
 body.name = "PeykanBodyShell"
 body.mesh = mesh
 body.material_override = _material(paint,0.32,0.08)
 parent.add_child(body)
 return body

static func _body_ring(width: float, bottom: float, top: float, z: float) -> Array[Vector3]:
 return [
  Vector3(-width*0.78,bottom,z),
  Vector3(width*0.78,bottom,z),
  Vector3(width,bottom+0.11,z),
  Vector3(width,top-0.12,z),
  Vector3(width*0.82,top,z),
  Vector3(-width*0.82,top,z),
  Vector3(-width,top-0.12,z),
  Vector3(-width,bottom+0.11,z)
 ]

static func build(parent: Node3D, paint: Color) -> MeshInstance3D:
 var chrome := _material(Color(0.72,0.75,0.76),0.22,0.82)
 var rubber := _material(Color(0.025,0.026,0.028),0.94)
 var glass := _material(Color(0.11,0.19,0.22,0.78),0.16,0.05)
 glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 parent.set_meta("peykan_glass_material",glass)
 var black := _material(Color(0.035,0.038,0.04),0.8)
 var lamp := _material(Color(0.95,0.88,0.68),0.2)
 var red := _material(Color(0.62,0.035,0.025),0.3)
 var body := _build_body_shell(parent,paint)
 # Hood and trunk panel creases follow the tapered body profile.
 _box(parent,Vector3(1.66,0.035,1.20),Vector3(0,0.985,-1.32),body.material_override)
 _box(parent,Vector3(1.62,0.035,0.82),Vector3(0,0.985,1.60),body.material_override)
 # Cabin roof and pillars; individual glass panes make the cabin readable.
 _box(parent,Vector3(1.58,0.12,1.92),Vector3(0,1.62,0.05),body.material_override)
 _box(parent,Vector3(1.54,0.48,0.10),Vector3(0,1.35,-0.91),glass,Vector3(-10,0,0))
 _box(parent,Vector3(1.50,0.43,0.10),Vector3(0,1.35,1.00),glass,Vector3(10,0,0))
 for x in [-0.77,0.77]:
  _box(parent,Vector3(0.09,0.55,0.10),Vector3(x,1.34,-0.82),body.material_override)
  _box(parent,Vector3(0.09,0.55,0.10),Vector3(x,1.34,0.87),body.material_override)
  _box(parent,Vector3(0.08,0.48,0.09),Vector3(x,1.37,0.02),body.material_override)
  _box(parent,Vector3(0.60,0.38,0.035),Vector3(x*0.52,1.36,-0.42),glass)
  _box(parent,Vector3(0.60,0.38,0.035),Vector3(x*0.52,1.36,0.48),glass)
  _box(parent,Vector3(0.48,0.035,0.035),Vector3(x*0.80,1.10,-0.05),chrome)
  _box(parent,Vector3(0.10,0.16,0.20),Vector3(x*1.05,1.20,-0.80),chrome)
 # Front grille, chrome bumpers, lamps and rear lights.
 _box(parent,Vector3(1.18,0.22,0.045),Vector3(0,0.78,-2.14),chrome)
 _box(parent,Vector3(0.72,0.19,0.035),Vector3(0,0.82,-2.17),black)
 for x in [-0.55,-0.36,-0.17,0.02,0.21,0.40,0.59]:
  _box(parent,Vector3(0.025,0.16,0.025),Vector3(x,0.82,-2.195),chrome)
 for x in [-0.68,0.68]:
  _cylinder(parent,0.17,0.07,Vector3(x,0.88,-2.15),lamp,Vector3(90,0,0))
  _box(parent,Vector3(0.25,0.18,0.06),Vector3(x,0.78,2.14),red)
 _box(parent,Vector3(1.88,0.13,0.13),Vector3(0,0.55,-2.18),chrome)
 _box(parent,Vector3(1.88,0.13,0.13),Vector3(0,0.55,2.18),chrome)
 # Door seams and chrome side strips.
 for x in [-0.925,0.925]:
  for z in [-0.48,0.48]:
   _box(parent,Vector3(0.025,0.48,0.72),Vector3(x,0.91,z),chrome)
  _box(parent,Vector3(0.025,0.035,2.05),Vector3(x,0.76,0.05),chrome)
 # Visible interior: seats, dashboard, steering wheel and center console.
 var interior := _material(Color(0.16,0.13,0.10),0.9)
 _box(parent,Vector3(1.45,0.18,0.70),Vector3(0,1.02,0.48),interior)
 _box(parent,Vector3(1.42,0.18,0.62),Vector3(0,1.02,-0.40),interior)
 _box(parent,Vector3(1.52,0.16,0.22),Vector3(0,1.24,-0.76),black)
 var steering := TorusMesh.new()
 steering.inner_radius = 0.16
 steering.outer_radius = 0.19
 var wheel := MeshInstance3D.new()
 wheel.mesh = steering
 wheel.position = Vector3(-0.48,1.30,-0.58)
 wheel.rotation_degrees = Vector3(90,0,0)
 wheel.material_override = chrome
 parent.add_child(wheel)
 _box(parent,Vector3(0.18,0.10,0.38),Vector3(0,1.15,-0.12),black)
 # Period-correct cabin details visible from cockpit and exterior angles.
 _box(parent,Vector3(1.32,0.42,0.12),Vector3(0,1.28,-0.25),interior)
 _box(parent,Vector3(1.34,0.16,0.52),Vector3(0,1.13,0.55),interior)
 for x in [-0.48,0.48]:
  _box(parent,Vector3(0.52,0.52,0.16),Vector3(x,1.28,-0.28),interior)
  _box(parent,Vector3(0.18,0.14,0.16),Vector3(x,1.62,-0.28),interior)
 # Steering column, simple instrument binnacle and gear lever.
 _cylinder(parent,0.045,0.38,Vector3(-0.48,1.22,-0.43),black,Vector3(90,0,0))
 _box(parent,Vector3(0.52,0.16,0.14),Vector3(-0.48,1.37,-0.70),black)
 for gauge_x in [-0.62,-0.47,-0.32]:
  _cylinder(parent,0.045,0.025,Vector3(gauge_x,1.37,-0.775),chrome,Vector3(90,0,0))
 _cylinder(parent,0.025,0.24,Vector3(0.18,1.25,-0.12),black)
 _cylinder(parent,0.055,0.06,Vector3(0.18,1.37,-0.12),interior)
 # Rear-view mirror and windshield wipers.
 _box(parent,Vector3(0.24,0.055,0.045),Vector3(0,1.50,-0.84),black)
 _box(parent,Vector3(0.38,0.025,0.045),Vector3(-0.28,1.02,-1.04),black,Vector3(-8,0,0))
 _box(parent,Vector3(0.38,0.025,0.045),Vector3(0.28,1.02,-1.04),black,Vector3(-8,0,0))
 # Exterior mirrors, door handles and side indicators.
 for x in [-1.0,1.0]:
  _box(parent,Vector3(0.10,0.045,0.20),Vector3(x*0.88,1.25,-0.92),chrome)
  _box(parent,Vector3(0.18,0.14,0.22),Vector3(x*0.94,1.31,-0.96),black)
  for z in [-0.46,0.48]:
   _box(parent,Vector3(0.035,0.06,0.18),Vector3(x*0.94,1.04,z),chrome)
  _box(parent,Vector3(0.10,0.08,0.06),Vector3(x*0.94,0.80,-1.83),lamp)
 # Rear lamp clusters, license plates and exhaust outlet.
 for x in [-0.68,0.68]:
  _box(parent,Vector3(0.22,0.22,0.07),Vector3(x,0.82,2.19),red)
  _box(parent,Vector3(0.22,0.07,0.07),Vector3(x,0.68,2.19),lamp)
 _box(parent,Vector3(0.48,0.12,0.025),Vector3(0,0.77,-2.205),black)
 _box(parent,Vector3(0.48,0.12,0.025),Vector3(0,0.72,2.205),black)
 _cylinder(parent,0.055,0.24,Vector3(0.48,0.40,2.08),chrome,Vector3(90,0,0))
 return body
