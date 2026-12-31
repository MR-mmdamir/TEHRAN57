extends SceneTree

func _initialize() -> void:
 call_deferred("_run")

func _run() -> void:
 var game: Variant = load("res://scenes/main.tscn").instantiate()
 root.add_child(game)
 await process_frame
 await physics_frame
 assert(is_instance_valid(game.car), "Vehicle must be created at startup")
 assert(game.car.collision_layer == 2 and game.car.collision_mask == 1, "Vehicle must collide with world surfaces only")
 assert(game.car.global_position.y > 0.3, "Vehicle must spawn above the road")
 var wheels := 0
 for child in game.car.get_children():
  if child is VehicleWheel3D:
   wheels += 1
   assert(child.wheel_collision_mask == 1, "Wheel raycasts must detect road and ground layer")
 assert(wheels == 4, "All four wheels must be attached")
 var static_surfaces := 0
 for child in game.get_children():
  if child is StaticBody3D:
   for shape in child.get_children():
    if shape is CollisionShape3D and shape.shape is BoxShape3D:
     static_surfaces += 1
 assert(static_surfaces >= 1, "Fallback ground must have a collision shape")

 Input.action_press("accelerate")
 for i in range(90):
  await physics_frame
 Input.action_release("accelerate")
 Input.action_press("brake")
 for i in range(30):
  await physics_frame
 Input.action_release("brake")
 game.car.call("shift_down")
 game.car.call("shift_down")
 Input.action_press("accelerate")
 Input.action_press("steer_left")
 for i in range(60):
  await physics_frame
 Input.action_release("accelerate")
 Input.action_release("steer_left")
 game.car.call("shift_up")
 for i in range(30):
  await physics_frame
 assert(game.car.global_position.y > -0.5, "Vehicle must not fall through the test road or ground")
 assert(game.car.global_position.y < 8.0, "Vehicle must not be launched upward by collision instability")
 assert(game.car.global_position.length() < 150.0, "Vehicle must remain in the playable test area")
 print("VEHICLE_GROUND_COLLISION_AND_DRIVING_STABILITY_OK")
 game.queue_free()
 quit(0)
