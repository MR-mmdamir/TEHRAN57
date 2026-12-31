extends SceneTree

func _initialize() -> void:
 call_deferred("_run_ui_smoke")

func _run_ui_smoke() -> void:
 var game = load("res://scenes/main.tscn").instantiate()
 root.add_child(game)
 await process_frame
 assert(is_instance_valid(game.get("main_menu_root")))
 assert(game.get("main_menu_root").visible)
 paused = false
 game.call("_hide_main_menu")
 game.call("_open_garage")
 await process_frame
 assert(is_instance_valid(game.get("garage_preview_root")))
 assert(is_instance_valid(game.get("garage_preview_body")))
 assert(game.get("garage_preview_body").mesh != null)
 print("PERSIAN_MENU_AND_3D_GARAGE_SMOKE_OK")
 game.queue_free()
 await process_frame
 paused = false
 quit(0)
