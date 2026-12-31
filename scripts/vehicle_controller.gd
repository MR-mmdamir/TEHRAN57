extends CharacterBody3D
@export var acceleration := 13.0
@export var reverse_acceleration := 7.0
@export var max_speed := 34.0
@export var braking := 22.0
@export var steering_rate := 1.65
@export var drag := 4.0
var handbrake_active := false
func _physics_process(delta: float) -> void:
 var throttle := Input.get_action_strength("accelerate")
 var brake_input := Input.get_action_strength("brake")
 var steer := Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
 handbrake_active = Input.is_action_pressed("handbrake")
 var forward := -global_transform.basis.z
 var forward_speed := velocity.dot(forward)
 if throttle > 0.0:
  velocity += forward * acceleration * throttle * delta
 if brake_input > 0.0:
  if forward_speed > 1.0:
   velocity = velocity.move_toward(Vector3.ZERO, braking * brake_input * delta)
  else:
   velocity -= forward * reverse_acceleration * brake_input * delta
 var speed_factor := clamp(abs(forward_speed) / 8.0, 0.15, 1.0)
 var grip := 0.55 if handbrake_active else 1.0
 rotate_y(-steer * steering_rate * speed_factor * grip * delta)
 velocity = velocity.move_toward(Vector3.ZERO, drag * delta)
 if velocity.length() > max_speed:
  velocity = velocity.normalized() * max_speed
 velocity.y -= 24.0 * delta
 move_and_slide()
