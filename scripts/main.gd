extends Node3D
const VehicleScript = preload("res://scripts/vehicle_controller.gd")
const SaveScript = preload("res://scripts/save_manager.gd")
var car: CharacterBody3D
var follow_camera: Camera3D
var camera_modes := ["CHASE", "CLOSE", "FAR", "HOOD", "COCKPIT", "BUMPER", "CINEMATIC"]
var camera_index := 0
var hud: CanvasLayer
var speed_label: Label
var money_label: Label
var status_label: Label
var save_data: Dictionary
func _ready() -> void:
 save_data = SaveScript.load_data()
 _build_environment()
 _build_city_block()
 _build_car()
 _build_camera()
 _build_hud()
 _update_money()
func _process(_delta: float) -> void:
 if is_instance_valid(car):
  speed_label.text = "سرعت: %d km/h" % int(car.velocity.length() * 3.6)
func _mat(color: Color, roughness := 0.85) -> StandardMaterial3D:
 var m := StandardMaterial3D.new()
 m.albedo_color = color
 m.roughness = roughness
 return m
func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, collision := true) -> MeshInstance3D:
 var mesh := BoxMesh.new()
 mesh.size = size
 var instance := MeshInstance3D.new()
 instance.mesh = mesh
 instance.position = pos
 instance.material_override = material
 parent.add_child(instance)
 if collision:
  var body := StaticBody3D.new()
  var shape := CollisionShape3D.new()
  var box := BoxShape3D.new()
  box.size = size
  shape.shape = box
  body.add_child(shape)
  body.position = pos
  parent.add_child(body)
 return instance
func _build_environment() -> void:
 var env := WorldEnvironment.new()
 var resource := Environment.new()
 resource.background_mode = Environment.BG_SKY
 resource.sky = Sky.new()
 resource.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 resource.ambient_light_color = Color(0.65, 0.7, 0.78)
 resource.ambient_light_energy = 0.8
 resource.tonemap_mode = Environment.TONE_MAPPER_FILMIC
 env.environment = resource
 add_child(env)
 var sun := DirectionalLight3D.new()
 sun.rotation_degrees = Vector3(-48, -32, 0)
 sun.light_energy = 1.15
 sun.shadow_enabled = true
 add_child(sun)
func _build_city_block() -> void:
 var asphalt := _mat(Color(0.12, 0.14, 0.15), 0.98)
 var concrete := _mat(Color(0.48, 0.47, 0.43))
 var ground := _mat(Color(0.36, 0.34, 0.29))
 _box(self, Vector3(220, 0.5, 220), Vector3(0, -0.5, 0), ground)
 # Procedural test grid only; it is not real Tehran GIS data.
 for i in range(-4, 5):
  _box(self, Vector3(220, 0.08, 12), Vector3(0, -0.18, i * 42), asphalt, false)
  _box(self, Vector3(12, 0.08, 220), Vector3(i * 42, -0.17, 0), asphalt, false)
 for x in range(-3, 4):
  for z in range(-3, 4):
   if abs(x) < 2 and abs(z) < 2:
    continue
   var h := 7.0 + float(((x * 17 + z * 11) % 5 + 5) % 5) * 2.2
   var building := _box(self, Vector3(19, h, 19), Vector3(x * 42.0 + 20.0, h * 0.5, z * 42.0 + 20.0), concrete)
   building.material_override = _mat(Color(0.48, 0.43, 0.36), 0.92)
func _build_car() -> void:
 car = CharacterBody3D.new()
 car.name = "Peykan_Prototype"
 car.set_script(VehicleScript)
 add_child(car)
 car.position = Vector3(0, 1.1, 0)
 var car_collision := CollisionShape3D.new()
 var car_shape := BoxShape3D.new()
 car_shape.size = Vector3(2.0, 1.6, 4.1)
 car_collision.shape = car_shape
 car_collision.position = Vector3(0, 0.85, 0)
 car.add_child(car_collision)
 var body_mat := _mat(Color(0.72, 0.69, 0.56), 0.28)
 var glass_mat := _mat(Color(0.12, 0.2, 0.24), 0.12)
 var tire_mat := _mat(Color(0.025, 0.025, 0.028))
 _box(car, Vector3(2.0, 0.62, 4.1), Vector3(0, 0.65, 0), body_mat, false)
 _box(car, Vector3(1.72, 0.72, 1.9), Vector3(0, 1.28, -0.12), body_mat, false)
 _box(car, Vector3(1.62, 0.55, 1.55), Vector3(0, 1.32, -0.13), glass_mat, false)
 for x in [-0.98, 0.98]:
  for z in [-1.35, 1.35]:
   var wheel := MeshInstance3D.new()
   var cylinder := CylinderMesh.new()
   cylinder.top_radius = 0.38
   cylinder.bottom_radius = 0.38
   cylinder.height = 0.22
   wheel.mesh = cylinder
   wheel.rotation_degrees.z = 90
   wheel.position = Vector3(x, 0.42, z)
   wheel.material_override = tire_mat
   car.add_child(wheel)
 for x in [-0.65, 0.65]:
  _box(car, Vector3(0.34, 0.18, 0.06), Vector3(x, 0.78, -2.08), _mat(Color(1.0, 0.91, 0.68), 0.2), false)
 _box(car, Vector3(1.7, 0.12, 0.08), Vector3(0, 0.7, 2.08), _mat(Color(0.55, 0.05, 0.035)), false)
func _build_camera() -> void:
 follow_camera = Camera3D.new()
 add_child(follow_camera)
 follow_camera.current = true
 _update_camera()
func _update_camera() -> void:
 if not is_instance_valid(follow_camera) or not is_instance_valid(car):
  return
 var offsets := [Vector3(0,4.4,8.5),Vector3(0,3.0,5.2),Vector3(0,7.0,13.0),Vector3(0,1.9,-1.0),Vector3(0,1.35,0.2),Vector3(0,0.8,-2.6),Vector3(5,5,7)]
 follow_camera.global_position = car.global_position + car.global_transform.basis * offsets[camera_index]
 follow_camera.look_at(car.global_position + Vector3.UP, Vector3.UP)
func _physics_process(_delta: float) -> void:
 _update_camera()
func _build_hud() -> void:
 hud = CanvasLayer.new()
 add_child(hud)
 var panel := PanelContainer.new()
 panel.position = Vector2(18,18)
 panel.custom_minimum_size = Vector2(260,100)
 hud.add_child(panel)
 var column := VBoxContainer.new()
 panel.add_child(column)
 speed_label = Label.new()
 speed_label.text = "سرعت: 0 km/h"
 column.add_child(speed_label)
 money_label = Label.new()
 column.add_child(money_label)
 status_label = Label.new()
 status_label.text = "حالت رانندگی: آرکید | دوربین: CHASE"
 column.add_child(status_label)
 var controls := HBoxContainer.new()
 controls.position = Vector2(18,570)
 hud.add_child(controls)
 _add_hold_button(controls,"◀","steer_left")
 _add_hold_button(controls,"ترمز","brake")
 _add_hold_button(controls,"گاز","accelerate")
 _add_hold_button(controls,"▶","steer_right")
 _add_hold_button(controls,"دستی","handbrake")
 var camera_button := Button.new()
 camera_button.text = "دوربین"
 camera_button.position = Vector2(1080,590)
 camera_button.pressed.connect(_next_camera)
 hud.add_child(camera_button)
 var reward := Button.new()
 reward.text = "پاداش آزمایشی +100"
 reward.position = Vector2(920,18)
 reward.pressed.connect(_earn_reward)
 hud.add_child(reward)
func _add_hold_button(parent: Node, caption: String, action: String) -> void:
 var button := Button.new()
 button.text = caption
 button.custom_minimum_size = Vector2(105,72)
 button.button_down.connect(func(): Input.action_press(action))
 button.button_up.connect(func(): Input.action_release(action))
 parent.add_child(button)
func _next_camera() -> void:
 camera_index = (camera_index + 1) % camera_modes.size()
 status_label.text = "حالت رانندگی: آرکید | دوربین: " + camera_modes[camera_index]
 _update_camera()
func _earn_reward() -> void:
 save_data["credits"] = int(save_data.get("credits",0)) + 100
 SaveScript.save_data(save_data)
 _update_money()
func _update_money() -> void:
 if is_instance_valid(money_label):
  money_label.text = "اعتبار آزمایشی: %d" % int(save_data.get("credits",0))
