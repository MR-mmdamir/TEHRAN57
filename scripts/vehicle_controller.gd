extends VehicleBody3D

@export var acceleration := 1450.0
@export var max_speed := 38.0
@export var braking_force := 38.0
@export var steering_limit := 0.48
@export var nitro_force := 1050.0
@export var nitro_capacity := 1.0

var nitro_amount := 1.0
var nitro_active := false
var wet_grip_multiplier := 1.0
var tire_grip_bonus := 0.0
var drive_mode := "آرکید"
# -1 reverse, 0 neutral, 1..4 forward gears.
var current_gear := 1

const GEAR_LIMITS := [0.0, 11.0, 19.0, 28.0, 38.0]
const GEAR_RATIOS := [0.0, 1.0, 0.72, 0.52, 0.38]
const REVERSE_LIMIT := 10.5

func set_gear(value: int) -> void:
 current_gear = clampi(value, -1, 4)

func shift_up() -> void:
 set_gear(mini(4, current_gear + 1) if current_gear >= 0 else 0)

func shift_down() -> void:
 set_gear(maxi(-1, current_gear - 1))

func gear_label() -> String:
 if current_gear == -1:
  return "R"
 if current_gear == 0:
  return "N"
 return str(current_gear)

func set_nitro_active(active: bool) -> void:
 nitro_active = active

func set_wet_weather(intensity: float) -> void:
 wet_grip_multiplier = lerpf(1.0, 0.72, clampf(intensity, 0.0, 1.0))
 _refresh_wheel_grip()

func set_tire_grip_upgrade(level: int) -> void:
 var safe_level := clampi(level, 0, 5)
 tire_grip_bonus = float(safe_level) * 0.18
 for child in get_children():
  if child is VehicleWheel3D:
   child.wheel_radius = 0.36 + float(safe_level) * 0.008
   for wheel_part in child.get_children():
    if wheel_part is MeshInstance3D and wheel_part.name == "WheelTire" and wheel_part.mesh is CylinderMesh:
     var tire_mesh := wheel_part.mesh as CylinderMesh
     tire_mesh.top_radius = child.wheel_radius
     tire_mesh.bottom_radius = child.wheel_radius
 _refresh_wheel_grip()

func _refresh_wheel_grip() -> void:
 for child in get_children():
  if child is VehicleWheel3D:
   child.wheel_friction_slip = (2.0 + tire_grip_bonus) * wet_grip_multiplier

func _physics_process(delta: float) -> void:
 var throttle := Input.get_action_strength("accelerate")
 var brake_input := Input.get_action_strength("brake")
 var steer_input := Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
 var forward_speed := -global_transform.basis.z.dot(linear_velocity)
 var speed := absf(forward_speed)

 var mode_power := 1.0
 var mode_steering := 1.0
 match drive_mode:
  "واقعی":
   mode_power = 0.82
   mode_steering = 0.78
  "اسپرت":
   mode_power = 1.16
   mode_steering = 1.08
  "دریفت":
   mode_power = 1.08
   mode_steering = 1.28
  "آزاد":
   mode_power = 0.92
   mode_steering = 0.92

 var handbrake := Input.is_action_pressed("handbrake")
 brake = 52.0 if handbrake else brake_input * braking_force
 var steering_fade := lerpf(1.0, 0.62, clampf(speed / maxf(max_speed, 1.0), 0.0, 1.0))
 steering = -steer_input * steering_limit * mode_steering * steering_fade

 var drive_force := 0.0
 var using_nitro := nitro_active and nitro_amount > 0.01 and current_gear > 0 and throttle > 0.05 and forward_speed >= -0.2
 var speed_limit := max_speed * mode_power * (1.18 if using_nitro else 1.0)

 if current_gear == -1:
  # Never apply reverse torque while the car is still moving forward.
  if forward_speed > 0.8:
   brake = maxf(brake, braking_force * 0.85)
  elif throttle > 0.0 and speed < REVERSE_LIMIT:
   drive_force = -throttle * acceleration * 0.46 * mode_power
 elif current_gear > 0:
  var gear_index := current_gear
  # A forward gear first brakes a car that is rolling backwards.
  if forward_speed < -0.8:
   brake = maxf(brake, braking_force * 0.85)
  else:
   var gear_limit: float = GEAR_LIMITS[gear_index] * mode_power
   if gear_index == 4:
    gear_limit = maxf(gear_limit, speed_limit)
   if throttle > 0.0 and forward_speed < gear_limit:
    drive_force = throttle * acceleration * GEAR_RATIOS[gear_index] * mode_power

 if using_nitro and forward_speed < speed_limit:
  drive_force += nitro_force
  nitro_amount = maxf(0.0, nitro_amount - delta * 0.28)
 else:
  nitro_amount = minf(nitro_capacity, nitro_amount + delta * 0.075)

 engine_force = drive_force
