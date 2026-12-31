extends VehicleBody3D

@export var acceleration := 1450.0
@export var max_speed := 38.0
@export var braking_force := 32.0
@export var steering_limit := 0.48
var drive_mode := "آرکید"

func _physics_process(_delta: float) -> void:
 var throttle := Input.get_action_strength("accelerate")
 var brake_input := Input.get_action_strength("brake")
 var steer_input := Input.get_action_strength("steer_right")-Input.get_action_strength("steer_left")
 var speed := linear_velocity.length()
 var mode_power := 1.0
 var mode_steering := 1.0
 match drive_mode:
  "واقعی":
   mode_power=0.78
   mode_steering=0.72
  "اسپرت":
   mode_power=1.25
   mode_steering=1.12
  "دریفت":
   mode_power=1.15
   mode_steering=1.35
  "آزاد":
   mode_power=0.9
   mode_steering=0.9
 engine_force = throttle*acceleration*mode_power if speed < max_speed*mode_power else 0.0
 brake = brake_input*braking_force
 steering = -steer_input*steering_limit*mode_steering
 var handbrake := Input.is_action_pressed("handbrake")
 for wheel_name in ["RearLeft","RearRight"]:
  var wheel := get_node_or_null(wheel_name) as VehicleWheel3D
  if wheel:
   wheel.brake = 42.0 if handbrake else brake_input*braking_force
