extends RefCounted
# Procedural multi-part Peykan-inspired 1970s sedan visual model.
# Vehicle physics and suspension remain owned by VehicleBody3D / VehicleWheel3D.

static func _material(color: Color, roughness: float = 0.55, metallic: float = 0.0) -> StandardMaterial3D:
 var material := StandardMaterial3D.new()
 material.albedo_color = color
 material.roughness = roughness
 material.metallic = metallic
 return material

static func _paint_material(color: Color) -> StandardMaterial3D:
 # Base automotive finish plus a distinct glossy clear-coat dielectric layer.
 var material := _material(color,0.30,0.12)
 material.clearcoat_enabled = true
 material.clearcoat = 0.9
 material.clearcoat_roughness = 0.10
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
 # Dense, smoothly interpolated longitudinal stations create a rounded 1970s sedan shell.
 var stations: Array[Vector2] = [
  Vector2(-2.20,0.70), Vector2(-2.08,0.82), Vector2(-1.82,0.89),
  Vector2(-1.35,0.92), Vector2(-0.80,0.93), Vector2(-0.25,0.92),
  Vector2(0.35,0.92), Vector2(0.95,0.91), Vector2(1.48,0.89),
  Vector2(1.88,0.84), Vector2(2.12,0.76), Vector2(2.20,0.67)
 ]
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var longitudinal_steps := 8
 var ring_segments := 32
 var total_steps := (stations.size()-1)*longitudinal_steps
 for step in range(total_steps):
  var station_index := int(step/longitudinal_steps)
  var t := float(step%longitudinal_steps)/float(longitudinal_steps)
  var p0: Vector2 = stations[maxi(station_index-1,0)]
  var p1: Vector2 = stations[station_index]
  var p2: Vector2 = stations[station_index+1]
  var p3: Vector2 = stations[mini(station_index+2,stations.size()-1)]
  var z_a := _catmull(p0.x,p1.x,p2.x,p3.x,t)
  var w_a := _catmull(p0.y,p1.y,p2.y,p3.y,t)
  var z_b := _catmull(p0.x,p1.x,p2.x,p3.x,t+1.0/float(longitudinal_steps))
  var w_b := _catmull(p0.y,p1.y,p2.y,p3.y,t+1.0/float(longitudinal_steps))
  for ring_index in range(ring_segments):
   var a0 := TAU*float(ring_index)/float(ring_segments)
   var a1 := TAU*float(ring_index+1)/float(ring_segments)
   var va0 := _body_ring_point(w_a,z_a,a0)
   var va1 := _body_ring_point(w_a,z_a,a1)
   var vb0 := _body_ring_point(w_b,z_b,a0)
   var vb1 := _body_ring_point(w_b,z_b,a1)
   st.add_vertex(va0)
   st.add_vertex(va1)
   st.add_vertex(vb0)
   st.add_vertex(va1)
   st.add_vertex(vb1)
   st.add_vertex(vb0)
 st.generate_normals()
 var mesh := st.commit()
 var body := MeshInstance3D.new()
 body.name = "HighPolyBluePeykanBody"
 body.mesh = mesh
 body.material_override = _paint_material(paint)
 parent.add_child(body)
 return body

static func _catmull(a: float,b: float,c: float,d: float,t: float) -> float:
 var t2 := t*t
 var t3 := t2*t
 return 0.5*((2.0*b)+(-a+c)*t+(2.0*a-5.0*b+4.0*c-d)*t2+(-a+3.0*b-3.0*c+d)*t3)

static func _body_ring_point(width: float,z: float,angle: float) -> Vector3:
 # Superellipse cross-section: flatter floor and roof, softly rounded shoulders.
 var cs := cos(angle)
 var sn := sin(angle)
 var sx := signf(cs)*pow(absf(cs),0.62)
 var sy := signf(sn)*pow(absf(sn),0.62)
 return Vector3(width*sx,0.735+0.285*sy,z)

static func _build_roof(parent: Node3D, material: Material) -> void:
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var stations := 16
 var around := 24
 for i in range(stations):
  var z0 := -0.98+1.96*float(i)/float(stations)
  var z1 := -0.98+1.96*float(i+1)/float(stations)
  var end0 := minf(1.0,minf(0.25+float(i)/3.0,float(stations-i)/3.0))
  var end1 := minf(1.0,minf(0.25+float(i+1)/3.0,float(stations-i-1)/3.0))
  for j in range(around):
   var a0 := TAU*float(j)/float(around)
   var a1 := TAU*float(j+1)/float(around)
   var p00 := Vector3(0.77*end0*signf(cos(a0))*pow(absf(cos(a0)),0.7),1.62+0.075*signf(sin(a0))*pow(absf(sin(a0)),0.7),z0)
   var p01 := Vector3(0.77*end0*signf(cos(a1))*pow(absf(cos(a1)),0.7),1.62+0.075*signf(sin(a1))*pow(absf(sin(a1)),0.7),z0)
   var p10 := Vector3(0.77*end1*signf(cos(a0))*pow(absf(cos(a0)),0.7),1.62+0.075*signf(sin(a0))*pow(absf(sin(a0)),0.7),z1)
   var p11 := Vector3(0.77*end1*signf(cos(a1))*pow(absf(cos(a1)),0.7),1.62+0.075*signf(sin(a1))*pow(absf(sin(a1)),0.7),z1)
   st.add_vertex(p00); st.add_vertex(p01); st.add_vertex(p10)
   st.add_vertex(p01); st.add_vertex(p11); st.add_vertex(p10)
 st.generate_normals()
 var roof := MeshInstance3D.new()
 roof.name = "RoundedPeykanRoof"
 roof.mesh = st.commit()
 roof.material_override = material
 parent.add_child(roof)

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
 # Rounded wheel-arch lips add definition around each wheel opening.
 var arch_material := _paint_material(paint.lightened(0.10))
 for side in [-1.0,1.0]:
  for wheel_z in [-1.35,1.35]:
   var arch := TorusMesh.new()
   arch.inner_radius = 0.335
   arch.outer_radius = 0.395
   arch.rings = 32
   arch.ring_segments = 12
   var arch_instance := MeshInstance3D.new()
   arch_instance.name = "PeykanWheelArch"
   arch_instance.mesh = arch
   arch_instance.position = Vector3(side*0.89,0.66,wheel_z)
   arch_instance.rotation_degrees.y = 90
   arch_instance.material_override = arch_material
   parent.add_child(arch_instance)
 # Hood and trunk are integrated into the high-poly continuous shell.
 # Cabin roof and pillars; individual glass panes make the cabin readable.
 _build_roof(parent,body.material_override)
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
