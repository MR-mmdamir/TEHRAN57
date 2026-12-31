extends SceneTree

func _initialize() -> void:
 call_deferred("_run_ui_smoke")

func _run_ui_smoke() -> void:
 var menu: Variant = load("res://scenes/menu.tscn").instantiate()
 root.add_child(menu)
 await process_frame
 assert(is_instance_valid(menu), "Dedicated menu scene must instantiate")
 assert(is_instance_valid(menu.get("preview_root")), "Menu must render a 3D Peykan preview")
 assert(menu.get_child_count() >= 2, "Menu must contain 3D background and UI")
 menu.queue_free()
 await process_frame

 var garage: Variant = load("res://scenes/garage.tscn").instantiate()
 root.add_child(garage)
 await process_frame
 assert(is_instance_valid(garage), "Dedicated garage scene must instantiate")
 assert(is_instance_valid(garage.get("preview_root")), "Garage must render its 3D vehicle")
 assert(is_instance_valid(garage.get("preview_body")), "Garage must build a distinct Peykan body mesh")
 assert(garage.get("preview_body").mesh != null, "Garage body mesh must not be empty")
 assert(is_instance_valid(garage.get("preview_camera")), "Garage must have an active preview camera")
 assert(is_instance_valid(garage.get("preview_container")), "Garage must accept touch and mouse input")
 print("INDEPENDENT_MENU_AND_360_GARAGE_SCENES_OK")
 garage.queue_free()
 await process_frame
 quit(0)
