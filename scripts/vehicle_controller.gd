extends VehicleBody3D

@export var acceleration := 1450.0
@export var max_speed := 38.0
@export var braking_force := 32.0
@export var steering_limit := 0.48
@export var nitro_force := 900.0
@export var nitro_capacity := 1.0
var nitro_amount := 1.0
var nitro_active := false
var wet_grip_multiplier := 1.0
var drive_mode := "آرکید"
# -1 reverse, 0 neutral, 1..4 forward gears.
var current_gear := 1
const GEAR_LIMITS := [0.0, 11.0, 19.0, 28.0, 38.0]
const GEAR_RATIOS := [0.0, 1.0, 0.72, 0.52, 0.38]

func set_gear(value: int) -> void:
 current_gear = clampi(value, -1, 4)

func shift_up() -> void:
 set_gear(mini(4, current_gear + 1) if current_gear >= 0 else 0)

func shift_down() -> void:
 set_gear(maxi(-1, current_gear - 1) if current_gear <= 1 else current_gear - 1)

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
 for child in get_children():
  if child is VehicleWheel3D:
   child.wheel_friction_slip = 1.8 * wet_grip_multiplier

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
   mode_power = 0.78
   mode_steering = 0.72
  "اسپرت":
   mode_power = 1.25
   mode_steering = 1.12
  "دریفت":
   mode_power = 1.15
   mode_steering = 1.35
  "آزاد":
   mode_power = 0.9
   mode_steering = 0.9

 var handbrake := Input.is_action_pressed("handbrake")
 brake = 42.0 if handbrake else brake_input * braking_force
 steering = -steer_input * steering_limit * mode_steering

 var drive_force := 0.0
 if current_gear == -1:
  if speed < 5.5 and throttle > 0.0:
   drive_force = -throttle * acceleration * 0.42 * mode_power
 elif current_gear > 0:
  var gear_index := current_gear
  if forward_speed < -0.8:
   brake = maxf(brake, 24.0)
  elif speed < GEAR_LIMITS[gear_index] * mode_power:
   drive_force = throttle * acceleration * GEAR_RATIOS[gear_index] * mode_power

 var using_nitro := nitro_active and nitro_amount > 0.01 and current_gear > 0 and throttle > 0.05 and forward_speed >= -0.2
 if using_nitro:
  drive_force += nitro_force
  nitro_amount = maxf(0.0, nitro_amount - delta * 0.28)
 else:
  nitro_amount = minf(nitro_capacity, nitro_amount + delta * 0.075)
 engine_force = drive_force
