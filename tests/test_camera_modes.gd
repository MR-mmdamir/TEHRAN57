extends SceneTree

func _initialize() -> void:
 call_deferred("_run_camera_modes")

func _run_camera_modes() -> void:
 var game = load("res://scenes/main.tscn").instantiate()
 root.add_child(game)
 await process_frame
 paused = false
 await physics_frame
 var camera: Camera3D = game.get("follow_camera")
 assert(is_instance_valid(camera))
 for mode in range(7):
  game.set("camera_index", mode)
  game.call("_update_camera", 0.08)
  await physics_frame
  assert(camera.global_position.is_finite())
  assert(camera.global_transform.basis.x.is_finite())
 print("ALL_SEVEN_CAMERA_MODES_SMOKE_OK")
 game.queue_free()
 await process_frame
 quit(0)
