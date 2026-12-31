extends Node3D
const VehicleScript = preload("res://scripts/vehicle_controller.gd")
const SaveScript = preload("res://scripts/save_manager.gd")
const Economy = preload("res://scripts/economy.gd")
const OSMCity = preload("res://scripts/osm_city.gd")
const PerformanceTelemetry = preload("res://scripts/performance_telemetry.gd")
const PeykanModel = preload("res://scripts/peykan_model.gd")
var car: VehicleBody3D
var follow_camera: Camera3D
var camera_modes := ["CHASE", "CLOSE", "FAR", "HOOD", "COCKPIT", "BUMPER", "CINEMATIC"]
var camera_index := 0
var camera_initialized := false
var hud: CanvasLayer
var speed_label: Label
var money_label: Label
var status_label: Label
var gear_label: Label
var nitro_label: Label
var save_data: Dictionary
var world_environment: WorldEnvironment
var environment_resource: Environment
var driving_modes := ["آرکید","واقعی","اسپرت","دریفت","آزاد"]
var driving_mode_index := 0
var weather_modes := ["آفتابی","ابری","بارانی معمولی","بارانی شدید","مه‌آلود","شب"]
var weather_index := 0
var car_body_mesh: MeshInstance3D
var rain_particles: GPUParticles3D
var rain_splash_particles: GPUParticles3D
var rain_audio_player: AudioStreamPlayer
var engine_audio_player: AudioStreamPlayer
var engine_playback: AudioStreamGeneratorPlayback
var engine_audio_phase := 0.0
var wind_audio_player: AudioStreamPlayer
var wind_playback: AudioStreamGeneratorPlayback
var wind_rng := RandomNumberGenerator.new()
var wind_filter := 0.0
var asphalt_material: StandardMaterial3D
var city_streamer: Node3D
var camera_distance_scale := 1.0
var camera_height_offset := 0.0
var last_car_position := Vector3.ZERO
var distance_mission_active := false
var distance_mission_progress := 0.0
var distance_mission_elapsed := 0.0
var last_saved_distance_m := 0.0
var mission_label: Label
var was_colliding := false
var main_menu_root: Control
var menu_status_label: Label
var day_phase := 1
var graphics_quality := 1
var garage_preview_root: Node3D
var garage_preview_body: MeshInstance3D
var vehicle_headlights: Array[SpotLight3D] = []
var sun_light: DirectionalLight3D
var performance_telemetry: RefCounted
var last_safe_transform := Transform3D.IDENTITY
var safe_ground_clock := 0.0
var rpm_label: Label
var pause_overlay: Control
func _ready() -> void:
 save_data = SaveScript.load_data()
 graphics_quality = clampi(int(save_data.get("graphics_quality",1)),0,2)
 day_phase = clampi(int(save_data.get("day_phase",1)),0,3)
 var saved_weather := clampi(int(save_data.get("weather_index",0)),0,weather_modes.size()-1)
 weather_index = (saved_weather - 1 + weather_modes.size()) % weather_modes.size()
 camera_distance_scale = clampf(float(save_data.get("camera_distance_scale",1.0)),0.65,1.5)
 camera_height_offset = clampf(float(save_data.get("camera_height_offset",0.0)),-0.8,1.4)
 _build_environment()
 _build_city_block()
 _build_car()
 last_safe_transform = car.global_transform
 _apply_time_of_day()
 _build_engine_audio()
 _build_wind_audio()
 _apply_vehicle_upgrades()
 last_car_position = car.global_position
 distance_mission_active = bool(save_data.get("mission_active",false))
 distance_mission_progress = float(save_data.get("mission_progress_m",0.0))
 distance_mission_elapsed = float(save_data.get("mission_elapsed_s",0.0))
 last_saved_distance_m = float(save_data.get("total_distance_m",0.0))
 _load_osm_city()
 _build_camera()
 _build_hud()
 _next_weather()
 _build_main_menu()
 _update_money()
 _apply_graphics_quality()
 performance_telemetry = PerformanceTelemetry.new()
 performance_telemetry.begin_log()
 performance_telemetry.mark_startup_complete()
func _process(delta: float) -> void:
 if is_instance_valid(performance_telemetry):
  performance_telemetry.sample(delta)
 if is_instance_valid(garage_preview_root):
  garage_preview_root.rotate_y(delta * 0.32)
 _update_engine_audio()
 _update_wind_audio()
 if distance_mission_active:
  distance_mission_elapsed += delta
  if distance_mission_elapsed > 180.0:
   distance_mission_active = false
   save_data["mission_active"] = false
   save_data["mission_elapsed_s"] = 0.0
   save_data["mission_progress_m"] = 0.0
   distance_mission_progress = 0.0
   status_label.text = "زمان مأموریت تمام شد."
   SaveScript.save_data(save_data)
  elif is_instance_valid(mission_label):
   mission_label.text = "مأموریت: %.0f متر | %.0f ثانیه" % [distance_mission_progress,180.0-distance_mission_elapsed]
 if is_instance_valid(car):
  speed_label.text = "سرعت: %d km/h" % int(car.linear_velocity.length() * 3.6)
  if is_instance_valid(rpm_label):
   var throttle := Input.get_action_strength("accelerate")
   rpm_label.text = "دور موتور: %d RPM" % int(clampf(750.0 + throttle * 3200.0 + car.linear_velocity.length() * 65.0,750.0,6200.0))
  var moved := Vector2(car.global_position.x-last_car_position.x,car.global_position.z-last_car_position.z).length()
  last_car_position = car.global_position
  var plausible_step := maxf(25.0, car.linear_velocity.length() * delta * 2.5 + 5.0)
  if moved > 0.02 and moved <= plausible_step:
   _record_driving_distance(moved)
   var colliding := _has_obstacle_collision()
   if colliding and not was_colliding:
    save_data["collision_free_run_id"] = int(save_data.get("collision_free_run_id",0)) + 1
    save_data["collision_free_distance_m"] = 0.0
    save_data["collision_free_milestones"] = 0
    SaveScript.save_data(save_data)
   elif not colliding:
    _record_clean_distance(moved)
   was_colliding = colliding
  if is_instance_valid(gear_label):
   gear_label.text = "دنده: " + str(car.call("gear_label"))
  if is_instance_valid(nitro_label):
   nitro_label.text = "نیترو: %d%%" % int(float(car.get("nitro_amount")) * 100.0)
  var weather_anchor := follow_camera.global_position if is_instance_valid(follow_camera) else car.global_position
  if is_instance_valid(rain_particles):
   rain_particles.global_position = weather_anchor + Vector3(0,20,0)
  if is_instance_valid(rain_splash_particles):
   rain_splash_particles.global_position = Vector3(weather_anchor.x,0.12,weather_anchor.z)
func _mat(color: Color, roughness := 0.85, metallic := 0.0) -> StandardMaterial3D:
 var m := StandardMaterial3D.new()
 m.albedo_color = color
 m.roughness = roughness
 m.metallic = metallic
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
  if size.x >= 1000.0 and size.z >= 1000.0:
   body.name = "WorldGround"
   body.set_meta("drivable_surface", true)
  else:
   body.name = instance.name + "_Collision"
  parent.add_child(body)
 return instance
func _build_environment() -> void:
 var env := WorldEnvironment.new()
 var resource := Environment.new()
 world_environment = env
 environment_resource = resource
 resource.background_mode = Environment.BG_SKY
 resource.sky = Sky.new()
 resource.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 resource.ambient_light_color = Color(0.65, 0.7, 0.78)
 resource.ambient_light_energy = 0.8
 resource.tonemap_mode = Environment.TONE_MAPPER_FILMIC
 env.environment = resource
 add_child(env)
 sun_light = DirectionalLight3D.new()
 sun_light.rotation_degrees = Vector3(-48, -32, 0)
 sun_light.light_energy = 1.15
 sun_light.shadow_enabled = true
 add_child(sun_light)
 rain_particles = GPUParticles3D.new()
 rain_particles.name = "RainParticles"
 rain_particles.amount = 650
 rain_particles.lifetime = 1.25
 rain_particles.emitting = false
 rain_particles.visibility_aabb = AABB(Vector3(-54,-8,-54),Vector3(108,52,108))
 var rain_process := ParticleProcessMaterial.new()
 rain_process.direction = Vector3(0,-1,0)
 rain_process.spread = 4.0
 rain_process.initial_velocity_min = 18.0
 rain_process.initial_velocity_max = 25.0
 rain_process.gravity = Vector3(0,-9.8,0)
 rain_particles.process_material = rain_process
 var rain_mesh := QuadMesh.new()
 rain_mesh.size = Vector2(0.025,0.42)
 var rain_mat := StandardMaterial3D.new()
 rain_mat.albedo_color = Color(0.65,0.76,0.9,0.55)
 rain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 rain_mesh.material = rain_mat
 rain_particles.draw_pass_1 = rain_mesh
 rain_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
 rain_process.emission_box_extents = Vector3(48.0, 18.0, 48.0)
 rain_particles.local_coords = false
 add_child(rain_particles)
 _build_rain_audio()
 rain_splash_particles = GPUParticles3D.new()
 rain_splash_particles.name = "WorldRainImpacts"
 rain_splash_particles.amount = 280
 rain_splash_particles.lifetime = 0.5
 rain_splash_particles.emitting = false
 rain_splash_particles.visibility_aabb = AABB(Vector3(-54,-1,-54),Vector3(108,4,108))
 var splash_process := ParticleProcessMaterial.new()
 splash_process.direction = Vector3.UP
 splash_process.spread = 180.0
 splash_process.initial_velocity_min = 0.5
 splash_process.initial_velocity_max = 2.2
 splash_process.gravity = Vector3(0,-5.0,0)
 splash_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
 splash_process.emission_box_extents = Vector3(48.0,0.04,48.0)
 splash_process.scale_min = 0.025
 splash_process.scale_max = 0.075
 rain_splash_particles.process_material = splash_process
 var splash_mesh := QuadMesh.new()
 splash_mesh.size = Vector2(0.10,0.10)
 var splash_material := StandardMaterial3D.new()
 splash_material.albedo_color = Color(0.72,0.82,0.9,0.45)
 splash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 splash_mesh.material = splash_material
 rain_splash_particles.draw_pass_1 = splash_mesh
 rain_splash_particles.local_coords = false
 add_child(rain_splash_particles) 
func _build_engine_audio() -> void:
 var generator := AudioStreamGenerator.new()
 generator.mix_rate = 22050
 generator.buffer_length = 0.18
 engine_audio_player = AudioStreamPlayer.new()
 engine_audio_player.name = "PeykanEngineAudio"
 engine_audio_player.stream = generator
 engine_audio_player.volume_db = -12.0
 add_child(engine_audio_player)
 engine_audio_player.play()
 engine_playback = engine_audio_player.get_stream_playback() as AudioStreamGeneratorPlayback

func _update_engine_audio() -> void:
 if engine_playback == null or not is_instance_valid(car):
  return
 var speed := car.linear_velocity.length()
 var throttle := Input.get_action_strength("accelerate")
 var rpm := clampf(700.0 + throttle * 2600.0 + speed * 72.0,700.0,5200.0)
 var frequency := 42.0 + rpm * 0.026
 var frames := engine_playback.get_frames_available()
 for i in range(frames):
  engine_audio_phase += TAU * frequency / 22050.0
  if engine_audio_phase > TAU:
   engine_audio_phase -= TAU
  var sample := (sin(engine_audio_phase) * 0.10 + sin(engine_audio_phase * 2.0) * 0.035 + sin(engine_audio_phase * 3.0) * 0.012) * (0.55 + throttle * 0.45)
  engine_playback.push_frame(Vector2(sample,sample))

func _build_wind_audio() -> void:
 wind_rng.randomize()
 var generator := AudioStreamGenerator.new()
 generator.mix_rate = 22050
 generator.buffer_length = 0.18
 wind_audio_player = AudioStreamPlayer.new()
 wind_audio_player.name = "DrivingWindAudio"
 wind_audio_player.stream = generator
 wind_audio_player.volume_db = -48.0
 add_child(wind_audio_player)
 wind_audio_player.play()
 wind_playback = wind_audio_player.get_stream_playback() as AudioStreamGeneratorPlayback

func _update_wind_audio() -> void:
 if wind_playback == null or not is_instance_valid(car):
  return
 var speed_ratio := clampf(car.linear_velocity.length() / 42.0,0.0,1.0)
 wind_audio_player.volume_db = lerpf(-48.0,-19.0,speed_ratio)
 var frames := wind_playback.get_frames_available()
 for i in range(frames):
  var noise := wind_rng.randf_range(-1.0,1.0)
  wind_filter = lerpf(wind_filter,noise,0.34)
  var sample := (noise * 0.012 + wind_filter * 0.018) * speed_ratio
  wind_playback.push_frame(Vector2(sample,sample))

func _build_rain_audio() -> void:
 var sample_rate := 22050
 var stream := AudioStreamWAV.new()
 stream.format = AudioStreamWAV.FORMAT_16_BITS
 stream.mix_rate = sample_rate
 stream.stereo = false
 stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
 var samples := PackedByteArray()
 samples.resize(sample_rate * 2)
 var rng := RandomNumberGenerator.new()
 rng.randomize()
 var filtered := 0.0
 for i in range(sample_rate):
  filtered = lerpf(filtered,rng.randf_range(-1.0,1.0),0.12)
  var sample := int(clampf(filtered * 0.34,-1.0,1.0) * 32767.0)
  samples[i * 2] = sample & 0xff
  samples[i * 2 + 1] = (sample >> 8) & 0xff
 stream.data = samples
 stream.loop_begin = 0
 stream.loop_end = sample_rate
 rain_audio_player = AudioStreamPlayer.new()
 rain_audio_player.name = "RainAmbience"
 rain_audio_player.stream = stream
 rain_audio_player.volume_db = -16.0
 add_child(rain_audio_player)

func _build_city_block() -> void:
 asphalt_material = _mat(Color(0.12, 0.14, 0.15), 0.98)
 var asphalt_noise := NoiseTexture2D.new()
 var asphalt_noise_source := FastNoiseLite.new()
 asphalt_noise_source.frequency = 0.035
 asphalt_noise_source.fractal_octaves = 3
 asphalt_noise.noise = asphalt_noise_source
 asphalt_noise.width = 256
 asphalt_noise.height = 256
 asphalt_noise.seamless = true
 asphalt_material.roughness_texture = asphalt_noise
 var asphalt := asphalt_material
 var concrete := _mat(Color(0.48, 0.47, 0.43))
 var ground := _mat(Color(0.36, 0.34, 0.29))
 _box(self, Vector3(3200, 0.5, 3200), Vector3(0, -0.25, 0), ground)
 # Procedural test grid only; it is not real Tehran GIS data.
 for i in range(-4, 5):
  _box(self, Vector3(220, 0.08, 12), Vector3(0, 0.04, i * 42), asphalt, true)
  _box(self, Vector3(12, 0.08, 220), Vector3(i * 42, 0.04, 0), asphalt, true)
 for x in range(-3, 4):
  for z in range(-3, 4):
   if abs(x) < 2 and abs(z) < 2:
    continue
   var h := 7.0 + float(((x * 17 + z * 11) % 5 + 5) % 5) * 2.2
   var building := _box(self, Vector3(19, h, 19), Vector3(x * 42.0 + 20.0, h * 0.5, z * 42.0 + 20.0), concrete)
   building.material_override = _mat(Color(0.48, 0.43, 0.36), 0.92)
func _build_car() -> void:
 car = VehicleBody3D.new()
 car.name = "Peykan_Prototype"
 car.set_script(VehicleScript)
 car.contact_monitor = true
 car.max_contacts_reported = 12
 car.collision_layer = 2
 car.collision_mask = 1
 car.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
 car.center_of_mass = Vector3(0.0,-0.22,0.08)
 add_child(car)
 car.position = Vector3(0, 0.68, 0)
 car.mass = 1120.0
 car.linear_damp = 0.12
 car.angular_damp = 1.8
 var car_collision := CollisionShape3D.new()
 var car_shape := BoxShape3D.new()
 car_shape.size = Vector3(2.0, 1.6, 4.1)
 car_collision.shape = car_shape
 car_collision.position = Vector3(0, 0.62, 0)
 car.add_child(car_collision)
 var tire_mat := _mat(Color(0.025, 0.025, 0.028))
 car_body_mesh = PeykanModel.build(car, Economy.selected_color(save_data))
 for x in [-0.88, 0.88]:
  for z in [-1.35, 1.35]:
   var wheel := VehicleWheel3D.new()
   wheel.name = ("Front" if z < 0.0 else "Rear") + ("Left" if x < 0.0 else "Right")
   wheel.position = Vector3(x, 0.10, z)
   wheel.wheel_radius = 0.36
   wheel.wheel_rest_length = 0.24
   wheel.wheel_collision_mask = 1
   wheel.suspension_stiffness = 28.0
   wheel.damping_compression = 4.2
   wheel.damping_relaxation = 5.0
   wheel.wheel_friction_slip = 1.8
   wheel.use_as_steering = z < 0.0
   wheel.use_as_traction = z > 0.0
   car.add_child(wheel)
   var wheel_visual := MeshInstance3D.new()
   var cylinder := CylinderMesh.new()
   cylinder.top_radius = 0.36
   cylinder.bottom_radius = 0.36
   cylinder.height = 0.22
   wheel_visual.name = "WheelTire"
   wheel_visual.mesh = cylinder
   wheel_visual.rotation_degrees.z = 90
   wheel_visual.material_override = tire_mat
   wheel.add_child(wheel_visual)
   var hub := MeshInstance3D.new()
   var hub_mesh := CylinderMesh.new()
   hub_mesh.top_radius = 0.145
   hub_mesh.bottom_radius = 0.145
   hub_mesh.height = 0.235
   hub.name = "WheelHub"
   hub.mesh = hub_mesh
   hub.rotation_degrees.z = 90
   hub.material_override = _mat(Color(0.62,0.64,0.65),0.28,0.75)
   wheel.add_child(hub)
   _add_wheel_spokes(wheel)
 for x in [-0.65, 0.65]:
  _box(car, Vector3(0.34, 0.18, 0.06), Vector3(x, 0.78, -2.08), _mat(Color(1.0, 0.91, 0.68), 0.2), false)
 _box(car, Vector3(1.7, 0.12, 0.08), Vector3(0, 0.7, 2.08), _mat(Color(0.55, 0.05, 0.035)), false)
 for x in [-0.62,0.62]:
  var headlight := SpotLight3D.new()
  headlight.position = Vector3(x,0.9,-2.02)
  headlight.spot_range = 30.0
  headlight.spot_angle = 30.0
  headlight.light_energy = 2.4
  headlight.shadow_enabled = false
  headlight.visible = false
  car.add_child(headlight)
  vehicle_headlights.append(headlight)
 _update_vehicle_lights()

func _add_wheel_spokes(parent: Node3D) -> void:
 for spoke_index in range(6):
  var angle := TAU * float(spoke_index) / 6.0
  var spoke := MeshInstance3D.new()
  var spoke_mesh := BoxMesh.new()
  spoke_mesh.size = Vector3(0.035,0.19,0.045)
  spoke.mesh = spoke_mesh
  spoke.position = Vector3(0.0,sin(angle)*0.105,cos(angle)*0.105)
  spoke.rotation.x = angle
  spoke.material_override = _mat(Color(0.66,0.68,0.69),0.3,0.78)
  parent.add_child(spoke)

func _update_vehicle_lights() -> void:
 var lights_on := day_phase == 0 or weather_index == 5
 for light in vehicle_headlights:
  if is_instance_valid(light):
   light.visible = lights_on
func _build_camera() -> void:
 follow_camera = Camera3D.new()
 add_child(follow_camera)
 follow_camera.current = true
 follow_camera.near = 0.08
 _update_camera(1.0)
func _update_camera(delta: float = 0.016) -> void:
 if not is_instance_valid(follow_camera) or not is_instance_valid(car):
  return
 var basis: Basis = car.global_transform.basis
 # External views stay clear of the car; cockpit is intentionally inside the cabin.
 var offsets := [
  Vector3(0,4.6,9.0),
  Vector3(0,3.2,5.8),
  Vector3(0,7.2,13.5),
  Vector3(0,1.38,-1.72),
  Vector3(-0.42,1.48,-0.48),
  Vector3(0,0.82,-2.42),
  Vector3(5.4,5.0,7.8)
 ]
 var desired_position: Vector3 = car.global_position + basis * offsets[camera_index] * camera_distance_scale + Vector3.UP * camera_height_offset
 var speed_kmh := car.linear_velocity.length() * 3.6
 var shake_strength := clampf(speed_kmh / 170.0,0.0,1.0) * 0.012
 var shake_time := float(Time.get_ticks_msec()) * 0.018
 if camera_index != 3 and camera_index != 4 and camera_index != 5:
  desired_position += basis * Vector3(sin(shake_time),cos(shake_time*1.31)*0.55,0.0) * shake_strength

 var forward: Vector3 = -basis.z
 var look_target: Vector3
 if camera_index == 4 or camera_index == 3 or camera_index == 5:
  look_target = car.global_position + Vector3.UP * 1.42 + forward * (12.0 if camera_index == 4 else 8.0)
 else:
  look_target = car.global_position + Vector3.UP * 1.12 + forward * 2.4 + car.linear_velocity * 0.08

 # Raycast every external camera against buildings and obstacles. Interior views
 # are kept inside the cabin and are not pulled through the windshield.
 if camera_index != 3 and camera_index != 4 and camera_index != 5:
  var pivot := car.global_position + Vector3.UP * 1.18
  var query := PhysicsRayQueryParameters3D.create(pivot, desired_position)
  query.exclude = [car.get_rid()]
  var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
  if not hit.is_empty():
   desired_position = hit.position + hit.normal * 0.48
   var away_from_car := desired_position - car.global_position
   if away_from_car.length() < 2.4:
    desired_position = car.global_position + away_from_car.normalized() * 2.4
   desired_position.y = maxf(desired_position.y, car.global_position.y + 0.72)

 var direction := look_target - desired_position
 if direction.length_squared() < 0.001:
  direction = -basis.z
 var desired_basis := Basis.looking_at(direction.normalized(), Vector3.UP)
 var desired_transform := Transform3D(desired_basis, desired_position)
 if not camera_initialized:
  follow_camera.global_transform = desired_transform
  camera_initialized = true
 else:
  var smoothing := 5.5 if camera_index == 6 else 8.5
  var blend := 1.0 - exp(-maxf(delta,0.001) * smoothing)
  follow_camera.global_transform = follow_camera.global_transform.interpolate_with(desired_transform, blend)
 follow_camera.fov = lerpf(70.0, 82.0, clampf(speed_kmh / 155.0, 0.0, 1.0))

func _physics_process(delta: float) -> void:
 _recover_vehicle_if_needed(delta)
 _update_camera(delta)

func _recover_vehicle_if_needed(delta: float) -> void:
 if not is_instance_valid(car):
  return
 var p := car.global_position
 var outside_world := absf(p.x) > 1550.0 or absf(p.z) > 1550.0
 if p.y < -2.5 or p.y > 120.0 or outside_world:
  car.global_transform = last_safe_transform
  car.linear_velocity = Vector3.ZERO
  car.angular_velocity = Vector3.ZERO
  car.engine_force = 0.0
  car.brake = 35.0
  car.sleeping = false
  safe_ground_clock = 0.0
  if is_instance_valid(status_label):
   status_label.text = "خودرو به آخرین موقعیت امن بازگردانده شد."
  return
 safe_ground_clock += delta
 if safe_ground_clock < 0.12:
  return
 safe_ground_clock = 0.0
 var query := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2,p + Vector3.DOWN * 2.2,1,[car.get_rid()])
 var hit := get_world_3d().direct_space_state.intersect_ray(query)
 if not hit.is_empty() and hit.normal.y > 0.62 and p.y > hit.position.y + 0.35:
  var safe := car.global_transform
  safe.origin.y = hit.position.y + 0.68
  last_safe_transform = safe

func _has_obstacle_collision() -> bool:
 if not is_instance_valid(car):
  return false
 for body in car.get_colliding_bodies():
  if is_instance_valid(body) and not body.has_meta("drivable_surface"):
   return true
 return false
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
 var screen_size := get_viewport().get_visible_rect().size
 gear_label = Label.new()
 gear_label.text = "دنده: 1"
 gear_label.position = Vector2(18, 124)
 hud.add_child(gear_label)
 rpm_label = Label.new()
 rpm_label.text = "دور موتور: 750 RPM"
 rpm_label.position = Vector2(18, 150)
 hud.add_child(rpm_label)
 nitro_label = Label.new()
 nitro_label.text = "نیترو: 100%"
 nitro_label.position = Vector2(18, 150)
 hud.add_child(nitro_label)
 var transmission_controls := HBoxContainer.new()
 transmission_controls.position = Vector2(18, maxf(18.0,screen_size.y-174.0))
 hud.add_child(transmission_controls)
 var down_button := Button.new()
 down_button.text = "دنده −"
 down_button.custom_minimum_size = Vector2(92,52)
 down_button.pressed.connect(_shift_down)
 transmission_controls.add_child(down_button)
 var up_button := Button.new()
 up_button.text = "دنده +"
 up_button.custom_minimum_size = Vector2(92,52)
 up_button.pressed.connect(_shift_up)
 transmission_controls.add_child(up_button)
 var nitro_button := Button.new()
 nitro_button.text = "نیترو"
 nitro_button.custom_minimum_size = Vector2(92,52)
 nitro_button.button_down.connect(func(): car.call("set_nitro_active", true))
 nitro_button.button_up.connect(func(): car.call("set_nitro_active", false))
 transmission_controls.add_child(nitro_button)
 var controls := HBoxContainer.new()
 controls.position = Vector2(18, maxf(18.0,screen_size.y-96.0))
 hud.add_child(controls)
 _add_hold_button(controls,"◀","steer_left")
 _add_hold_button(controls,"ترمز","brake")
 _add_hold_button(controls,"گاز","accelerate")
 _add_hold_button(controls,"▶","steer_right")
 _add_hold_button(controls,"دستی","handbrake")
 var camera_button := Button.new()
 camera_button.text = "دوربین"
 camera_button.position = Vector2(maxf(18.0,screen_size.x-140.0), maxf(18.0,screen_size.y-240.0))
 camera_button.pressed.connect(_next_camera)
 hud.add_child(camera_button)
 var camera_tuning := HBoxContainer.new()
 camera_tuning.position = Vector2(maxf(18.0,screen_size.x-300.0), maxf(18.0,screen_size.y-150.0))
 hud.add_child(camera_tuning)
 for spec in [["فاصله −",-0.1],["فاصله +",0.1],["زاویه −",-0.1],["زاویه +",0.1]]:
  var adjust_button := Button.new()
  adjust_button.text = spec[0]
  adjust_button.custom_minimum_size = Vector2(68,42)
  if str(spec[0]).begins_with("فاصله"):
   adjust_button.pressed.connect(_adjust_camera_distance.bind(float(spec[1])))
  else:
   adjust_button.pressed.connect(_adjust_camera_height.bind(float(spec[1])))
  camera_tuning.add_child(adjust_button)
 mission_label = Label.new()
 mission_label.text = ("مأموریت: %.0f / ۲۰۰۰ متر" % distance_mission_progress) if distance_mission_active else "مأموریت: غیرفعال"
 mission_label.position = Vector2(18, 178)
 hud.add_child(mission_label)
 var reward := Button.new()
 reward.text = "مأموریت ۲ کیلومتر"
 reward.position = Vector2(maxf(18.0,screen_size.x-260.0),18)
 reward.pressed.connect(_start_distance_mission)
 hud.add_child(reward)
 var dealer := Button.new()
 dealer.text = "نمایشگاه"
 dealer.position = Vector2(maxf(18.0,screen_size.x-260.0),62)
 dealer.pressed.connect(_open_dealership)
 hud.add_child(dealer)
 var garage := Button.new()
 garage.text = "گاراژ و تیونینگ"
 garage.position = Vector2(maxf(18.0,screen_size.x-140.0),18)
 garage.pressed.connect(_open_garage)
 hud.add_child(garage)
 var weather := Button.new()
 weather.text = "آب‌وهوا"
 weather.position = Vector2(maxf(18.0,screen_size.x-140.0),62)
 weather.pressed.connect(_next_weather)
 hud.add_child(weather)
 var mode := Button.new()
 mode.text = "حالت رانندگی"
 mode.position = Vector2(maxf(18.0,screen_size.x-260.0),106)
 
 mode.pressed.connect(_next_driving_mode)
 hud.add_child(mode)
 var menu_button := Button.new()
 menu_button.text = "منو"
 menu_button.position = Vector2(maxf(18.0,screen_size.x-140.0),106)
 menu_button.pressed.connect(_show_main_menu)
 hud.add_child(menu_button)
 var pause_button := Button.new()
 pause_button.text = "توقف"
 pause_button.position = Vector2(maxf(18.0,screen_size.x-140.0),106)
 pause_button.pressed.connect(_toggle_pause_overlay)
 hud.add_child(pause_button)

func _set_vehicle_glass_wet(enabled: bool, intensity: float = 1.0) -> void:
 if not is_instance_valid(car) or not car.has_meta("peykan_glass_material"):
  return
 var glass: StandardMaterial3D = car.get_meta("peykan_glass_material")
 glass.roughness = lerpf(0.16,0.52,clampf(intensity,0.0,1.0)) if enabled else 0.16
 glass.metallic = 0.05 if not enabled else 0.12
 glass.albedo_color = Color(0.11,0.19,0.22,0.78) if not enabled else Color(0.08,0.15,0.20,0.86)

func _apply_graphics_quality() -> void:
 var quality_scale: float = [0.55,1.0,1.35][clampi(graphics_quality,0,2)]
 sun_light.shadow_enabled = graphics_quality >= 1
 rain_particles.amount = int((1100 if weather_index == 3 else 520) * quality_scale)
 rain_splash_particles.amount = int((420 if weather_index == 3 else 180) * quality_scale)

func _build_main_menu() -> void:
 main_menu_root = Control.new()
 main_menu_root.name = "MainMenuOverlay"
 main_menu_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 main_menu_root.process_mode = Node.PROCESS_MODE_ALWAYS
 hud.add_child(main_menu_root)
 var dim := ColorRect.new()
 dim.color = Color(0.018,0.028,0.045,0.94)
 dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 main_menu_root.add_child(dim)
 var menu_viewport := get_viewport().get_visible_rect().size
 var panel_width := minf(410.0, menu_viewport.x - 24.0)
 var panel_height := minf(630.0, menu_viewport.y - 24.0)
 var panel := PanelContainer.new()
 panel.set_anchors_preset(Control.PRESET_CENTER)
 panel.offset_left = -panel_width * 0.5
 panel.offset_top = -panel_height * 0.5
 panel.offset_right = panel_width * 0.5
 panel.offset_bottom = panel_height * 0.5
 panel.custom_minimum_size = Vector2(panel_width,panel_height)
 var style := StyleBoxFlat.new()
 style.bg_color = Color(0.055,0.075,0.095,0.98)
 style.border_color = Color(0.72,0.57,0.30,1.0)
 style.set_border_width_all(2)
 style.set_corner_radius_all(16)
 style.content_margin_left = 22
 style.content_margin_right = 22
 style.content_margin_top = 20
 style.content_margin_bottom = 20
 panel.add_theme_stylebox_override("panel",style)
 main_menu_root.add_child(panel)
 var scroll := ScrollContainer.new()
 scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
 panel.add_child(scroll)
 var layout := VBoxContainer.new()
 layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 layout.add_theme_constant_override("separation",7)
 scroll.add_child(layout)
 var title := Label.new()
 title.text = "TEHRAN 57"
 title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 title.add_theme_font_size_override("font_size",30)
 title.add_theme_color_override("font_color",Color(0.92,0.78,0.49))
 layout.add_child(title)
 var subtitle := Label.new()
 subtitle.text = "تهران، ۱۳۵۷  |  شبیه‌ساز رانندگی"
 subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 subtitle.add_theme_color_override("font_color",Color(0.78,0.82,0.84))
 layout.add_child(subtitle)
 menu_status_label = Label.new()
 menu_status_label.text = "پول: %d" % int(save_data.get("credits",0))
 menu_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 layout.add_child(menu_status_label)
 _add_menu_button(layout,"شروع بازی",_hide_main_menu)
 _add_menu_button(layout,"ادامه بازی",_hide_main_menu)
 _add_menu_button(layout,"انتخاب خودرو",_menu_open_dealership)
 _add_menu_button(layout,"گاراژ",_menu_open_garage)
 _add_menu_button(layout,"تیونینگ",_menu_open_garage)
 _add_menu_button(layout,"فروشگاه خودرو",_menu_open_dealership)
 _add_menu_button(layout,"تنظیمات",_open_settings)
 _add_menu_button(layout,"انتخاب آب‌وهوا",_menu_cycle_weather)
 _add_menu_button(layout,"تغییر ساعت روز",_cycle_time_of_day)
 _add_menu_button(layout,"راهنمای بازی",_show_help)
 _add_menu_button(layout,"اطلاعات بازیکن",_show_player_info)
 _add_menu_button(layout,"خروج",_exit_game)
 get_tree().paused = true

func _add_menu_button(parent: VBoxContainer, caption: String, callback: Callable) -> void:
 var button := Button.new()
 button.text = caption
 button.custom_minimum_size = Vector2(0,40)
 button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 button.add_theme_font_size_override("font_size",17)
 button.pressed.connect(callback)
 parent.add_child(button)

func _hide_main_menu() -> void:
 if is_instance_valid(main_menu_root):
  main_menu_root.visible = false
 get_tree().paused = false

func _show_main_menu() -> void:
 if is_instance_valid(main_menu_root):
  main_menu_root.visible = true
  menu_status_label.text = "پول: %d" % int(save_data.get("credits",0))
 get_tree().paused = true

func _menu_open_dealership() -> void:
 _hide_main_menu()
 _open_dealership()

func _menu_open_garage() -> void:
 _hide_main_menu()
 _open_garage()

func _menu_cycle_weather() -> void:
 _next_weather()
 if is_instance_valid(menu_status_label):
  menu_status_label.text = "آب‌وهوا: " + weather_modes[weather_index]

func _cycle_time_of_day() -> void:
 day_phase = (day_phase + 1) % 4
 _apply_time_of_day()
 save_data["day_phase"] = day_phase
 SaveScript.save_data(save_data)

func _apply_time_of_day() -> void:
 var rotations := [-24.0,-4.0,18.0,48.0]
 var energies := [0.22,1.0,0.72,0.42]
 sun_light.rotation_degrees.x = rotations[day_phase]
 sun_light.light_energy = energies[day_phase]
 environment_resource.ambient_light_energy = [0.24,0.85,0.58,0.34][day_phase]
 _update_vehicle_lights()

func _show_help() -> void:
 var win := Window.new()
 win.title = "راهنمای رانندگی تهران ۵۷"
 win.size = Vector2i(440,360)
 win.transient = true
 var layout := VBoxContainer.new()
 layout.add_theme_constant_override("separation",10)
 win.add_child(layout)
 var guide := Label.new()
 guide.text = "گاز: نگه‌دار\nترمز: کاهش سرعت\nفرمان: چپ و راست\nدنده −: خلاص و دنده عقب\nدنده +: دنده‌های جلو\nنیترو: فقط هنگام حرکت رو به جلو\nدوربین: تغییر بین هفت زاویه\nبرای دریافت پول، رانندگی کن و مأموریت ۲ کیلومتر را کامل کن."
 guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 layout.add_child(guide)
 var close := Button.new()
 close.text = "بستن"
 close.pressed.connect(win.queue_free)
 layout.add_child(close)
 hud.add_child(win)
 win.popup_centered()

func _show_player_info() -> void:
 var distance_km := float(save_data.get("total_distance_m",0.0)) / 1000.0
 menu_status_label.text = "پول: %d | مسافت: %.1f km | مأموریت‌ها: %d" % [int(save_data.get("credits",0)),distance_km,int(save_data.get("mission_completed_count",0))]

func _exit_game() -> void:
 get_tree().paused = false
 get_tree().quit()

func _open_settings() -> void:
 _hide_main_menu()
 var win := Window.new()
 win.title = "تنظیمات بازی"
 win.size = Vector2i(420,300)
 win.transient = true
 var layout := VBoxContainer.new()
 layout.add_theme_constant_override("separation",10)
 win.add_child(layout)
 var quality_label := Label.new()
 quality_label.text = "کیفیت گرافیک"
 layout.add_child(quality_label)
 var quality := OptionButton.new()
 quality.add_item("گرافیک پایین")
 quality.add_item("گرافیک متوسط")
 quality.add_item("گرافیک بالا")
 quality.select(graphics_quality)
 quality.item_selected.connect(func(index: int):
  graphics_quality = index
  save_data["graphics_quality"] = graphics_quality
  SaveScript.save_data(save_data)
  _apply_graphics_quality()
 )
 layout.add_child(quality)
 var close := Button.new()
 close.text = "بستن"
 close.pressed.connect(win.queue_free)
 layout.add_child(close)
 hud.add_child(win)
 win.popup_centered()

func _add_hold_button(parent: Node, caption: String, action: String) -> void:
 var button := Button.new()
 button.text = caption
 var viewport_width := get_viewport().get_visible_rect().size.x
 var button_width := clampf(viewport_width * 0.17,56.0,105.0)
 button.custom_minimum_size = Vector2(button_width,clampf(button_width * 0.68,42.0,72.0))
 button.button_down.connect(func(): Input.action_press(action))
 button.button_up.connect(func(): Input.action_release(action))
 parent.add_child(button)
func _toggle_pause_overlay() -> void:
 if is_instance_valid(pause_overlay):
  pause_overlay.queue_free()
  pause_overlay = null
  get_tree().paused = false
  return
 get_tree().paused = true
 pause_overlay = Control.new()
 pause_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
 pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
 var shade := ColorRect.new()
 shade.color = Color(0.015,0.025,0.04,0.82)
 shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 pause_overlay.add_child(shade)
 var panel := PanelContainer.new()
 panel.custom_minimum_size = Vector2(300,220)
 panel.set_anchors_preset(Control.PRESET_CENTER)
 panel.position = Vector2(-150,-110)
 pause_overlay.add_child(panel)
 var column := VBoxContainer.new()
 column.add_theme_constant_override("separation",14)
 panel.add_child(column)
 var title := Label.new()
 title.text = "بازی متوقف شد"
 title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 column.add_child(title)
 var resume := Button.new()
 resume.text = "ادامه رانندگی"
 resume.pressed.connect(func():
  get_tree().paused = false
  pause_overlay.queue_free()
  pause_overlay = null
 )
 column.add_child(resume)
 var back_to_menu := Button.new()
 back_to_menu.text = "بازگشت به منو"
 back_to_menu.pressed.connect(func():
  get_tree().paused = false
  if is_instance_valid(pause_overlay):
   pause_overlay.queue_free()
   pause_overlay = null
  _show_main_menu()
 )
 column.add_child(back_to_menu)
 hud.add_child(pause_overlay)

func _next_camera() -> void:
 camera_index = (camera_index + 1) % camera_modes.size()
 status_label.text = "دوربین: " + camera_modes[camera_index]

func _shift_up() -> void:
 if is_instance_valid(car):
  car.call("shift_up")

func _shift_down() -> void:
 if is_instance_valid(car):
  car.call("shift_down")

func _adjust_camera_distance(amount: float) -> void:
 camera_distance_scale = clampf(camera_distance_scale + amount, 0.65, 1.5)
 save_data["camera_distance_scale"] = camera_distance_scale
 SaveScript.save_data(save_data)

func _adjust_camera_height(amount: float) -> void:
 camera_height_offset = clampf(camera_height_offset + amount, -0.8, 1.4)
 save_data["camera_height_offset"] = camera_height_offset
 SaveScript.save_data(save_data)
func _record_driving_distance(meters: float) -> void:
 var previous_total := float(save_data.get("total_distance_m",0.0))
 var total := previous_total + meters
 save_data["total_distance_m"] = total
 var reached_milestone := floori(total / 1000.0)
 var paid_milestone := int(save_data.get("distance_milestones",0))
 var reward_paid := false
 while paid_milestone < reached_milestone:
  paid_milestone += 1
  reward_paid = Economy.add_income(save_data,75,"پاداش هر یک کیلومتر رانندگی","distance_1km_" + str(paid_milestone)) or reward_paid
 save_data["distance_milestones"] = paid_milestone
 var mission_completed := false
 if distance_mission_active:
  distance_mission_progress += meters
  save_data["mission_progress_m"] = distance_mission_progress
  if distance_mission_progress >= 2000.0:
   var completed := int(save_data.get("mission_completed_count",0)) + 1
   save_data["mission_completed_count"] = completed
   reward_paid = Economy.add_income(save_data,350,"تکمیل مأموریت رانندگی ۲ کیلومتر","mission_drive_2km_" + str(completed)) or reward_paid
   distance_mission_active = false
   save_data["mission_active"] = false
   save_data["mission_progress_m"] = 0.0
   save_data["mission_elapsed_s"] = 0.0
   distance_mission_elapsed = 0.0
   distance_mission_progress = 0.0
   mission_completed = true
   status_label.text = "مأموریت کامل شد؛ ۳۵۰ پول دریافت کردی."
  elif is_instance_valid(mission_label):
   mission_label.text = "مأموریت: %.0f / ۲۰۰۰ متر" % distance_mission_progress
 var crossed_save_interval := floori(total / 250.0) > floori(last_saved_distance_m / 250.0)
 if crossed_save_interval or mission_completed or reward_paid:
  SaveScript.save_data(save_data)
  last_saved_distance_m = total
  _update_money() 
func _record_clean_distance(meters: float) -> void:
 var clean_total := float(save_data.get("collision_free_distance_m",0.0)) + meters
 save_data["collision_free_distance_m"] = clean_total
 var reached := floori(clean_total / 1000.0)
 var paid := int(save_data.get("collision_free_milestones",0))
 var run_id := int(save_data.get("collision_free_run_id",0))
 var reward_paid := false
 while paid < reached:
  paid += 1
  reward_paid = Economy.add_income(save_data,100,"پاداش هر کیلومتر رانندگی بدون برخورد","clean_drive_" + str(run_id) + "_" + str(paid)) or reward_paid
 save_data["collision_free_milestones"] = paid
 if reward_paid:
  SaveScript.save_data(save_data)
  _update_money()

func _start_distance_mission() -> void:
 distance_mission_active = true
 distance_mission_progress = 0.0
 save_data["mission_active"] = true
 save_data["mission_progress_m"] = 0.0
 distance_mission_elapsed = 0.0
 save_data["mission_elapsed_s"] = 0.0
 SaveScript.save_data(save_data)
 if is_instance_valid(mission_label):
  mission_label.text = "مأموریت: ۰ متر | ۱۸۰ ثانیه"
 status_label.text = "۲ کیلومتر را در کمتر از ۱۸۰ ثانیه طی کن و ۳۵۰ پول بگیر."
func _update_money() -> void:
 if is_instance_valid(money_label):
  money_label.text = "پول: %d" % int(save_data.get("credits",0))

func _load_osm_city() -> void:
 var city := Node3D.new()
 city.name = "OpenStreetMapTehran"
 city.set_script(OSMCity)
 city_streamer = city
 add_child(city)
 city.map_loaded.connect(func(roads: int, buildings: int):
  status_label.text = "دادهٔ OSM تهران: %d قطعه خیابان، %d ساختمان" % [roads,buildings]
  if is_instance_valid(performance_telemetry):
   performance_telemetry.record_event("osm_map_loaded", "roads=%d buildings=%d" % [roads,buildings])
 )
 city.set_target(car)
 city.fetch_tehran()

func _next_weather() -> void:
 weather_index = (weather_index + 1) % weather_modes.size()
 var wet := weather_index == 2 or weather_index == 3
 var intensity := 1.0 if weather_index == 3 else 0.45
 if wet:
  rain_audio_player.volume_db = -16.0 if weather_index == 2 else -10.0
  if not rain_audio_player.playing:
   rain_audio_player.play()
 elif rain_audio_player.playing:
  rain_audio_player.stop()
 rain_particles.emitting = wet
 rain_splash_particles.emitting = wet
 _apply_graphics_quality()
 if is_instance_valid(asphalt_material):
  asphalt_material.roughness = lerpf(0.98,0.25,intensity) if wet else 0.98
  asphalt_material.metallic = 0.14 if wet else 0.0
 if is_instance_valid(city_streamer):
  city_streamer.call("set_wetness",wet,intensity)
 if is_instance_valid(car):
  car.call("set_wet_weather",intensity if wet else 0.0)
 _set_vehicle_glass_wet(wet,intensity)
 match weather_index:
  0:
   environment_resource.background_mode = Environment.BG_SKY
   environment_resource.fog_enabled = false
   sun_light.light_energy = 1.15
   environment_resource.ambient_light_energy = 0.8
   environment_resource.tonemap_exposure = 1.0
  1:
   environment_resource.background_mode = Environment.BG_SKY
   environment_resource.fog_enabled = false
   sun_light.light_energy = 0.75
   environment_resource.ambient_light_energy = 0.55
   environment_resource.tonemap_exposure = 0.9
  2:
   environment_resource.fog_enabled = false
   environment_resource.fog_density = 0.0
   sun_light.light_energy = 0.45
   environment_resource.ambient_light_energy = 0.38
   environment_resource.tonemap_exposure = 0.78
  3:
   environment_resource.fog_enabled = true
   environment_resource.fog_density = 0.018
   sun_light.light_energy = 0.30
   environment_resource.ambient_light_energy = 0.30
   environment_resource.tonemap_exposure = 0.72
  4:
   rain_particles.emitting = false
   rain_splash_particles.emitting = false
   environment_resource.fog_enabled = true
   environment_resource.fog_density = 0.025
   sun_light.light_energy = 0.28
   environment_resource.background_mode = Environment.BG_COLOR
   environment_resource.background_color = Color(0.55,0.58,0.6)
   environment_resource.ambient_light_energy = 0.35
  5:
   rain_particles.emitting = false
   rain_splash_particles.emitting = false
   environment_resource.fog_enabled = false
   sun_light.light_energy = 0.08
   environment_resource.background_mode = Environment.BG_COLOR
   environment_resource.background_color = Color(0.025,0.035,0.07)
   environment_resource.ambient_light_energy = 0.12
 _update_vehicle_lights()
 save_data["weather_index"] = weather_index
 SaveScript.save_data(save_data)
 status_label.text = "آب‌وهوا: " + weather_modes[weather_index]

func _next_driving_mode() -> void:
 driving_mode_index = (driving_mode_index + 1) % driving_modes.size()
 if is_instance_valid(car):
  car.set("drive_mode",driving_modes[driving_mode_index])
 status_label.text = "حالت رانندگی: " + driving_modes[driving_mode_index]

func _open_dealership() -> void:
 var win := Window.new()
 win.title = "نمایشگاه خودرو"
 win.size = Vector2i(430,360)
 win.transient = true
 win.exclusive = true
 var layout := VBoxContainer.new()
 layout.add_theme_constant_override("separation",10)
 win.add_child(layout)
 var heading := Label.new()
 heading.text = "خودروی موردنظر را انتخاب یا خریداری کن"
 layout.add_child(heading)
 var choices := OptionButton.new()
 var ids: Array = Economy.CATALOG.keys()
 for id in ids:
  var item: Dictionary = Economy.CATALOG[id]
  choices.add_item("%s — %d اعتبار" % [item["name"],item["price"]])
 choices.select(maxi(0,ids.find(str(save_data.get("selected_vehicle","peykan_1357")))))
 layout.add_child(choices)
 var info := Label.new()
 info.text = "پیکان ۱۳۵۷ تنها خودروی رایگان است. برای خرید خودروهای دیگر اعتبار بازی لازم است."
 info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 layout.add_child(info)
 var buy_button := Button.new()
 buy_button.text = "خرید / انتخاب خودرو"
 buy_button.pressed.connect(func():
  var id: String = ids[choices.selected]
  if Economy.buy(save_data,id):
   if id != "peykan_1357":
    save_data["selected_vehicle"] = "peykan_1357"
   SaveScript.save_data(save_data)
   _update_money()
   if is_instance_valid(car_body_mesh) and car_body_mesh.material_override is StandardMaterial3D:
    (car_body_mesh.material_override as StandardMaterial3D).albedo_color = Economy.selected_color(save_data)
   if id == "peykan_1357":
    info.text = "پیکان ۱۳۵۷ خودروی فعال است."
   else:
    info.text = "خودروی %s خریداری و ذخیره شد؛ مدل سه‌بعدی اختصاصی آن هنوز آماده نیست و پیکان فعلاً فعال می‌ماند." % Economy.CATALOG[id]["name"]
  else:
   info.text = "اعتبار کافی نیست."
 )
 layout.add_child(buy_button)
 var close := Button.new()
 close.text = "بستن"
 close.pressed.connect(win.queue_free)
 layout.add_child(close)
 hud.add_child(win)
 win.popup_centered()

func _apply_vehicle_upgrades() -> void:
 if not is_instance_valid(car):
  return
 var upgrades: Dictionary = save_data.get("upgrades",{})
 var engine_level := int(upgrades.get("engine",0))
 var turbo_level := int(upgrades.get("turbo",0))
 var gearbox_level := int(upgrades.get("gearbox",0))
 var suspension_level := int(upgrades.get("suspension",0))
 var brake_level := int(upgrades.get("brakes",0))
 var steering_level := int(upgrades.get("steering",0))
 var nitro_level := int(upgrades.get("nitro",0))
 var tires_level := int(upgrades.get("tires",0))
 var rims_level := clampi(int(upgrades.get("rims",0)),0,5)
 car.set("acceleration",1450.0 + engine_level * 180.0 + turbo_level * 240.0)
 car.set("nitro_force",900.0 + turbo_level * 150.0 + nitro_level * 260.0)
 car.set("nitro_capacity",1.0 + nitro_level * 0.15)
 car.set("nitro_amount",minf(float(car.get("nitro_amount")),1.0 + nitro_level * 0.15))
 car.set("max_speed",38.0 + gearbox_level * 2.2)
 car.set("braking_force",38.0 + brake_level * 4.0)
 car.set("steering_limit",0.48 + steering_level * 0.025)
 car.call("set_tire_grip_upgrade",tires_level)
 var rim_colors := [
  Color(0.62,0.64,0.65),Color(0.55,0.34,0.18),Color(0.82,0.84,0.86),
  Color(0.18,0.19,0.21),Color(0.72,0.58,0.34),Color(0.92,0.92,0.92)
 ]
 for child in car.get_children():
  if child is VehicleWheel3D:
   child.suspension_stiffness = 28.0 + suspension_level * 5.0
   child.damping_compression = 4.2 + suspension_level * 0.35
   child.damping_relaxation = 5.0 + suspension_level * 0.35
   for wheel_part in child.get_children():
    if wheel_part is MeshInstance3D and wheel_part.name == "WheelHub":
     wheel_part.material_override = _mat(rim_colors[rims_level],0.28,0.75)

func _purchase_upgrade(key: String, cost: int, info_label: Label) -> void:
 if Economy.upgrade(save_data,key,cost):
  SaveScript.save_data(save_data)
  _apply_vehicle_upgrades()
  _update_money()
  info_label.text = "ارتقای %s با موفقیت اعمال شد." % key
 else:
  info_label.text = "پول کافی نیست."
func _open_garage() -> void:
 var win := Window.new()
 win.title = "گاراژ و تیونینگ"
 var screen_size := get_viewport().get_visible_rect().size
 win.size = Vector2i(int(minf(440.0,screen_size.x-20.0)),int(minf(620.0,screen_size.y-20.0)))
 win.transient = true
 win.exclusive = true
 var garage_scroll := ScrollContainer.new()
 garage_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 garage_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
 win.add_child(garage_scroll)
 var layout := VBoxContainer.new()
 layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 layout.add_theme_constant_override("separation",10)
 garage_scroll.add_child(layout)
 var heading := Label.new()
 heading.text = "گاراژ — پیکان ۱۳۵۷"
 heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 layout.add_child(heading)
 var preview_container := SubViewportContainer.new()
 preview_container.custom_minimum_size = Vector2(390,245)
 preview_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 var preview_viewport := SubViewport.new()
 preview_viewport.size = Vector2i(780,490)
 preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
 preview_viewport.own_world_3d = true
 preview_container.add_child(preview_viewport)
 layout.add_child(preview_container)
 garage_preview_root = Node3D.new()
 preview_viewport.add_child(garage_preview_root)
 garage_preview_body = PeykanModel.build(garage_preview_root,Economy.selected_color(save_data))
 for x in [-0.88,0.88]:
  for z in [-1.35,1.35]:
   var preview_wheel := MeshInstance3D.new()
   var wheel_mesh := CylinderMesh.new()
   wheel_mesh.top_radius = 0.36
   wheel_mesh.bottom_radius = 0.36
   wheel_mesh.height = 0.22
   preview_wheel.mesh = wheel_mesh
   preview_wheel.rotation_degrees.z = 90
   preview_wheel.position = Vector3(x,0.36,z)
   preview_wheel.material_override = _mat(Color(0.025,0.025,0.028),0.9)
   garage_preview_root.add_child(preview_wheel)
   _add_wheel_spokes(preview_wheel)
 var preview_camera := Camera3D.new()
 preview_viewport.add_child(preview_camera)
 preview_camera.position = Vector3(4.8,2.8,5.8)
 preview_camera.look_at(Vector3(0,0.95,0),Vector3.UP)
 preview_camera.current = true
 var preview_light := DirectionalLight3D.new()
 preview_light.rotation_degrees = Vector3(-42,-28,0)
 preview_light.light_energy = 1.4
 preview_viewport.add_child(preview_light)
 var info_label := Label.new()
 info_label.text = "پیکان ۱۳۵۷ — خودروی رایگان و فعال"
 info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 layout.add_child(info_label)
 var paint := Button.new()
 paint.text = "تغییر رنگ بدنه"
 paint.pressed.connect(func():
  var palette := [Color(0.72,0.69,0.56),Color(0.12,0.24,0.52),Color(0.65,0.18,0.12),Color(0.12,0.12,0.13),Color(0.78,0.78,0.73)]
  var current := Economy.selected_color(save_data)
  var index := palette.find(current)
  var next_color: Color = palette[(index + 1) % palette.size()]
  Economy.set_color(save_data,next_color)
  SaveScript.save_data(save_data)
  if is_instance_valid(car_body_mesh) and car_body_mesh.material_override is StandardMaterial3D:
   (car_body_mesh.material_override as StandardMaterial3D).albedo_color = next_color
  if is_instance_valid(garage_preview_body) and garage_preview_body.material_override is StandardMaterial3D:
   (garage_preview_body.material_override as StandardMaterial3D).albedo_color = next_color
 )
 layout.add_child(paint)
 var engine := Button.new()
 engine.text = "ارتقای موتور — ۵۰۰ پول"
 engine.pressed.connect(func(): _purchase_upgrade("engine",500,info_label))
 layout.add_child(engine)
 var turbo := Button.new()
 turbo.text = "توربو — ۷۰۰ پول"
 turbo.pressed.connect(func(): _purchase_upgrade("turbo",700,info_label))
 layout.add_child(turbo)
 var gearbox := Button.new()
 gearbox.text = "گیربکس — ۹۰۰ پول"
 gearbox.pressed.connect(func(): _purchase_upgrade("gearbox",900,info_label))
 layout.add_child(gearbox)
 var suspension := Button.new()
 suspension.text = "سیستم تعلیق — ۶۰۰ پول"
 suspension.pressed.connect(func(): _purchase_upgrade("suspension",600,info_label))
 layout.add_child(suspension)
 var brakes := Button.new()
 brakes.text = "ترمز — ۴۵۰ پول"
 brakes.pressed.connect(func(): _purchase_upgrade("brakes",450,info_label))
 layout.add_child(brakes)
 var steering := Button.new()
 steering.text = "فرمان‌پذیری — ۴۰۰ پول"
 steering.pressed.connect(func(): _purchase_upgrade("steering",400,info_label))
 layout.add_child(steering)
 var nitro_upgrade := Button.new()
 nitro_upgrade.text = "ارتقای مخزن و قدرت نیترو — ۸۰۰ پول"
 nitro_upgrade.pressed.connect(func(): _purchase_upgrade("nitro",800,info_label))
 layout.add_child(nitro_upgrade)
 var tires_upgrade := Button.new()
 tires_upgrade.text = "لاستیک و چسبندگی — ۶۵۰ پول"
 tires_upgrade.pressed.connect(func(): _purchase_upgrade("tires",650,info_label))
 layout.add_child(tires_upgrade)
 var rims_upgrade := Button.new()
 rims_upgrade.text = "رینگ اسپرت — ۵۵۰ پول"
 rims_upgrade.pressed.connect(func(): _purchase_upgrade("rims",550,info_label))
 layout.add_child(rims_upgrade)
 var close := Button.new()
 close.text = "بستن"
 close.pressed.connect(func():
  if is_instance_valid(garage_preview_root):
   garage_preview_root = null
   garage_preview_body = null
  win.queue_free()
 )
 layout.add_child(close)
 win.close_requested.connect(func():
  garage_preview_root = null
  garage_preview_body = null
  win.queue_free()
 )
 hud.add_child(win)
 win.popup_centered()

func _notification(what: int) -> void:
 if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_PREDELETE:
  if save_data is Dictionary and not save_data.is_empty():
   SaveScript.save_data(save_data)
