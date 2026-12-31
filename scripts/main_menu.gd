extends Control

const SaveScript = preload("res://scripts/save_manager.gd")
const Economy = preload("res://scripts/economy.gd")
const PeykanModel = preload("res://scripts/peykan_model.gd")

var save_data: Dictionary
var preview_root: Node3D

func _ready() -> void:
 save_data = SaveScript.load_data()
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 _build_preview()
 _build_interface()

func _process(delta: float) -> void:
 if is_instance_valid(preview_root):
  preview_root.rotate_y(delta * 0.18)

func _build_preview() -> void:
 var container := SubViewportContainer.new()
 container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 container.stretch = true
 container.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(container)
 var viewport := SubViewport.new()
 viewport.size = Vector2i(1100,720)
 viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
 viewport.own_world_3d = true
 container.add_child(viewport)
 var world := Node3D.new()
 viewport.add_child(world)
 var environment_node := WorldEnvironment.new()
 var environment := Environment.new()
 environment.background_mode = Environment.BG_COLOR
 environment.background_color = Color(0.08,0.11,0.14)
 environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 environment.ambient_light_color = Color(0.58,0.62,0.68)
 environment.ambient_light_energy = 0.9
 environment_node.environment = environment
 world.add_child(environment_node)
 var floor := MeshInstance3D.new()
 var floor_mesh := PlaneMesh.new()
 floor_mesh.size = Vector2(80,80)
 floor.mesh = floor_mesh
 floor.position.y = -0.05
 var floor_mat := StandardMaterial3D.new()
 floor_mat.albedo_color = Color(0.12,0.14,0.15)
 floor_mat.roughness = 0.88
 floor.material_override = floor_mat
 world.add_child(floor)
 preview_root = Node3D.new()
 preview_root.position = Vector3(2.0,0.0,0.0)
 preview_root.rotation.y = -0.35
 world.add_child(preview_root)
 PeykanModel.build(preview_root,Economy.selected_color(save_data))
 for x in [-0.88,0.88]:
  for z in [-1.35,1.35]:
   var tire := MeshInstance3D.new()
   var mesh := CylinderMesh.new()
   mesh.top_radius = 0.36
   mesh.bottom_radius = 0.36
   mesh.height = 0.22
   tire.mesh = mesh
   tire.rotation_degrees.z = 90
   tire.position = Vector3(x,0.36,z)
   var material := StandardMaterial3D.new()
   material.albedo_color = Color(0.025,0.025,0.028)
   tire.material_override = material
   preview_root.add_child(tire)
 var camera := Camera3D.new()
 camera.position = Vector3(6.8,3.2,8.2)
 camera.look_at(Vector3(1.2,0.9,0.0),Vector3.UP)
 viewport.add_child(camera)
 camera.current = true
 var key_light := DirectionalLight3D.new()
 key_light.rotation_degrees = Vector3(-42,-32,0)
 key_light.light_energy = 1.55
 key_light.shadow_enabled = true
 world.add_child(key_light)
 var fill := OmniLight3D.new()
 fill.position = Vector3(-4,4,3)
 fill.light_energy = 650.0
 fill.omni_range = 16.0
 world.add_child(fill)

func _build_interface() -> void:
 var shade := ColorRect.new()
 shade.color = Color(0.015,0.025,0.04,0.48)
 shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(shade)
 var panel := PanelContainer.new()
 var screen := get_viewport_rect().size
 var width := minf(390.0,screen.x-24.0)
 var height := minf(650.0,screen.y-24.0)
 panel.set_anchors_preset(Control.PRESET_CENTER)
 panel.offset_left = -width*0.5
 panel.offset_right = width*0.5
 panel.offset_top = -height*0.5
 panel.offset_bottom = height*0.5
 var style := StyleBoxFlat.new()
 style.bg_color = Color(0.035,0.055,0.075,0.96)
 style.border_color = Color(0.72,0.56,0.30)
 style.set_border_width_all(2)
 style.set_corner_radius_all(14)
 style.content_margin_left = 18
 style.content_margin_right = 18
 style.content_margin_top = 18
 style.content_margin_bottom = 18
 panel.add_theme_stylebox_override("panel",style)
 add_child(panel)
 var scroll := ScrollContainer.new()
 scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
 panel.add_child(scroll)
 var layout := VBoxContainer.new()
 layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 layout.add_theme_constant_override("separation",8)
 scroll.add_child(layout)
 var logo := Label.new()
 logo.text = "TEHRAN 57"
 logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 logo.add_theme_font_size_override("font_size",32)
 logo.add_theme_color_override("font_color",Color(0.91,0.75,0.43))
 layout.add_child(logo)
 var subtitle := Label.new()
 subtitle.text = "تهران | ۱۳۵۷"
 subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 subtitle.add_theme_font_size_override("font_size",17)
 layout.add_child(subtitle)
 var divider := HSeparator.new()
 layout.add_child(divider)
 var balance := Label.new()
 balance.text = "اعتبار: %d" % int(save_data.get("credits",0))
 balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 layout.add_child(balance)
 _add_button(layout,"شروع رانندگی",func(): _enter_game(false))
 _add_button(layout,"ادامه بازی",func(): _enter_game(false))
 _add_button(layout,"گاراژ سه‌بعدی",func(): get_tree().change_scene_to_file("res://scenes/garage.tscn"))
 _add_button(layout,"انتخاب خودرو",func(): get_tree().change_scene_to_file("res://scenes/garage.tscn"))
 _add_button(layout,"تیونینگ",func(): get_tree().change_scene_to_file("res://scenes/garage.tscn"))
 _add_button(layout,"مأموریت رانندگی ۲ کیلومتر",func(): _enter_game(true))
 _add_button(layout,"تنظیمات",_open_settings)
 _add_button(layout,"خروج",func(): get_tree().quit())

func _add_button(parent: Control, caption: String, callback: Callable) -> void:
 var button := Button.new()
 button.text = caption
 button.custom_minimum_size = Vector2(0,50)
 button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 button.pressed.connect(callback)
 parent.add_child(button)

func _enter_game(start_mission: bool) -> void:
 if start_mission:
  save_data["mission_active"] = true
  save_data["mission_progress_m"] = 0.0
  save_data["mission_elapsed_s"] = 0.0
  SaveScript.save_data(save_data)
 get_tree().change_scene_to_file("res://scenes/main.tscn")

func _open_settings() -> void:
 var win := Window.new()
 win.title = "تنظیمات"
 win.size = Vector2i(340,180)
 win.transient = true
 var layout := VBoxContainer.new()
 layout.add_theme_constant_override("separation",12)
 win.add_child(layout)
 var label := Label.new()
 label.text = "کیفیت گرافیک"
 layout.add_child(label)
 var select := OptionButton.new()
 select.add_item("پایین")
 select.add_item("متوسط")
 select.add_item("بالا")
 select.select(clampi(int(save_data.get("graphics_quality",1)),0,2))
 select.item_selected.connect(func(index: int):
  save_data["graphics_quality"] = index
  SaveScript.save_data(save_data)
 )
 layout.add_child(select)
 var close := Button.new()
 close.text = "بستن"
 close.pressed.connect(win.queue_free)
 layout.add_child(close)
 add_child(win)
 win.popup_centered()
