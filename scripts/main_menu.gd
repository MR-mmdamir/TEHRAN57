extends Control

const SaveScript = preload("res://scripts/save_manager.gd")
const Economy = preload("res://scripts/economy.gd")
const PeykanModel = preload("res://scripts/peykan_model.gd")

const GOLD := Color(0.84,0.68,0.41)
const MUTED := Color(0.68,0.72,0.73)
var save_data: Dictionary
var preview_root: Node3D
var menu_time := 0.0

func _ready() -> void:
 save_data = SaveScript.load_data()
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 _build_showroom()
 _build_interface()

func _process(delta: float) -> void:
 menu_time += delta
 if is_instance_valid(preview_root):
  preview_root.rotate_y(delta*0.12)
  preview_root.position.y = sin(menu_time*0.7)*0.025

func _build_showroom() -> void:
 var container := SubViewportContainer.new()
 container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 container.stretch = true
 container.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(container)
 var viewport := SubViewport.new()
 viewport.size = Vector2i(1280,720)
 viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
 viewport.own_world_3d = true
 container.add_child(viewport)
 var world := Node3D.new()
 viewport.add_child(world)
 var env_node := WorldEnvironment.new()
 var env := Environment.new()
 env.background_mode = Environment.BG_COLOR
 env.background_color = Color(0.045,0.065,0.078)
 env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color = Color(0.48,0.55,0.61)
 env.ambient_light_energy = 0.75
 env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
 env_node.environment = env
 world.add_child(env_node)
 var floor := MeshInstance3D.new()
 var floor_mesh := PlaneMesh.new()
 floor_mesh.size = Vector2(90,90)
 floor.mesh = floor_mesh
 floor.position.y = -0.08
 var floor_mat := StandardMaterial3D.new()
 floor_mat.albedo_color = Color(0.10,0.12,0.13)
 floor_mat.roughness = 0.36
 floor_mat.metallic = 0.12
 floor.material_override = floor_mat
 world.add_child(floor)
 for i in range(13):
  var guide := MeshInstance3D.new()
  var guide_mesh := BoxMesh.new()
  guide_mesh.size = Vector3(0.025,0.006,42.0)
  guide.mesh = guide_mesh
  guide.position = Vector3(-15.0+i*2.5,-0.065,-4.0)
  var guide_mat := StandardMaterial3D.new()
  guide_mat.albedo_color = Color(0.43,0.34,0.21,0.45)
  guide_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
  guide.material_override = guide_mat
  world.add_child(guide)
 preview_root = Node3D.new()
 preview_root.position = Vector3(2.1,0,0)
 preview_root.rotation.y = -0.42
 world.add_child(preview_root)
 PeykanModel.build(preview_root,Economy.selected_color(save_data))
 _add_wheels(preview_root)
 var camera := Camera3D.new()
 camera.position = Vector3(7.2,3.2,8.8)
 camera.fov = 48.0
 camera.look_at(Vector3(1.7,0.9,0),Vector3.UP)
 viewport.add_child(camera)
 camera.current = true
 var key := DirectionalLight3D.new()
 key.rotation_degrees = Vector3(-38,-34,0)
 key.light_energy = 1.65
 key.shadow_enabled = true
 world.add_child(key)
 var rim := OmniLight3D.new()
 rim.position = Vector3(1.5,3.5,-5.5)
 rim.light_color = Color(0.35,0.53,0.72)
 rim.light_energy = 480.0
 rim.omni_range = 18.0
 world.add_child(rim)
 var warm := OmniLight3D.new()
 warm.position = Vector3(-4,3,4)
 warm.light_color = GOLD
 warm.light_energy = 260.0
 warm.omni_range = 13.0
 world.add_child(warm)

func _add_wheels(parent: Node3D) -> void:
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
   material.albedo_color = Color(0.018,0.02,0.022)
   material.roughness = 0.96
   tire.material_override = material
   parent.add_child(tire)

func _build_interface() -> void:
 var shade := ColorRect.new()
 shade.color = Color(0.008,0.014,0.021,0.38)
 shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(shade)
 var fade := ColorRect.new()
 fade.color = Color(0.012,0.022,0.03,0.80)
 var portrait := get_viewport_rect().size.x < get_viewport_rect().size.y
 fade.anchor_right = 1.0 if portrait else 0.43
 fade.anchor_bottom = 1.0
 fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(fade)
 var panel := PanelContainer.new()
 panel.anchor_left = 0.035
 panel.anchor_top = 0.035 if portrait else 0.055
 panel.anchor_right = 0.95 if portrait else 0.39
 panel.anchor_bottom = 0.97 if portrait else 0.945
 var panel_style := StyleBoxFlat.new()
 panel_style.bg_color = Color(0.035,0.052,0.065,0.95)
 panel_style.border_color = Color(0.50,0.39,0.24,0.9)
 panel_style.set_border_width_all(1)
 panel_style.set_corner_radius_all(18)
 panel_style.content_margin_left = 20
 panel_style.content_margin_right = 20
 panel_style.content_margin_top = 16
 panel_style.content_margin_bottom = 16
 panel.add_theme_stylebox_override("panel",panel_style)
 add_child(panel)
 var scroll := ScrollContainer.new()
 scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
 panel.add_child(scroll)
 var layout := VBoxContainer.new()
 layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 layout.add_theme_constant_override("separation",9)
 scroll.add_child(layout)
 var eyebrow := Label.new()
 eyebrow.text = "تجربه رانندگی در تهران قدیم"
 eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 eyebrow.add_theme_color_override("font_color",MUTED)
 eyebrow.add_theme_font_size_override("font_size",13)
 layout.add_child(eyebrow)
 var logo := Label.new()
 logo.text = "TEHRAN 57"
 logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 logo.add_theme_font_size_override("font_size",36)
 logo.add_theme_color_override("font_color",GOLD)
 layout.add_child(logo)
 var subtitle := Label.new()
 subtitle.text = "تهران · ۱۳۵۷"
 subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 subtitle.add_theme_font_size_override("font_size",18)
 layout.add_child(subtitle)
 layout.add_child(HSeparator.new())
 var stats := HBoxContainer.new()
 stats.add_theme_constant_override("separation",8)
 layout.add_child(stats)
 _add_stat(stats,"اعتبار","%d" % int(save_data.get("credits",0)))
 _add_stat(stats,"خودروی فعال","پیکان")
 var start := _make_button("شروع رانندگی",true)
 start.pressed.connect(func(): _enter_game(false))
 layout.add_child(start)
 var resume := _make_button("ادامه بازی",false)
 resume.pressed.connect(func(): _enter_game(false))
 layout.add_child(resume)
 var garage := _make_button("گاراژ و انتخاب خودرو",false)
 garage.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/garage.tscn"))
 layout.add_child(garage)
 var mission := _make_button("شروع مأموریت ۲ کیلومتری",false)
 mission.pressed.connect(func(): _enter_game(true))
 layout.add_child(mission)
 var settings := _make_button("تنظیمات گرافیک",false)
 settings.pressed.connect(_open_settings)
 layout.add_child(settings)
 var exit := _make_button("خروج",false)
 exit.pressed.connect(func(): get_tree().quit())
 layout.add_child(exit)
 var footer := Label.new()
 footer.text = "نسخه آزمایشی · هویت مستقل TEHRAN 57"
 footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 footer.add_theme_color_override("font_color",MUTED)
 footer.add_theme_font_size_override("font_size",10)
 layout.add_child(footer)

func _add_stat(parent: Control, caption: String, value: String) -> void:
 var card := PanelContainer.new()
 card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 var style := StyleBoxFlat.new()
 style.bg_color = Color(0.10,0.13,0.15,0.96)
 style.set_corner_radius_all(9)
 style.content_margin_left = 8
 style.content_margin_right = 8
 style.content_margin_top = 6
 style.content_margin_bottom = 6
 card.add_theme_stylebox_override("panel",style)
 parent.add_child(card)
 var column := VBoxContainer.new()
 column.add_theme_constant_override("separation",2)
 card.add_child(column)
 var title := Label.new()
 title.text = caption
 title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 title.add_theme_font_size_override("font_size",11)
 title.add_theme_color_override("font_color",MUTED)
 column.add_child(title)
 var number := Label.new()
 number.text = value
 number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 number.add_theme_font_size_override("font_size",16)
 number.add_theme_color_override("font_color",GOLD)
 column.add_child(number)

func _make_button(caption: String, primary: bool) -> Button:
 var button := Button.new()
 button.text = caption
 button.custom_minimum_size = Vector2(0,52)
 button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 button.add_theme_font_size_override("font_size",17)
 var normal := StyleBoxFlat.new()
 normal.bg_color = Color(0.62,0.46,0.25) if primary else Color(0.10,0.15,0.18,0.98)
 normal.border_color = GOLD if primary else Color(0.28,0.34,0.36)
 normal.set_border_width_all(1)
 normal.set_corner_radius_all(9)
 normal.content_margin_left = 12
 normal.content_margin_right = 12
 button.add_theme_stylebox_override("normal",normal)
 var hover := normal.duplicate() as StyleBoxFlat
 hover.bg_color = Color(0.76,0.57,0.32) if primary else Color(0.16,0.22,0.25)
 button.add_theme_stylebox_override("hover",hover)
 button.add_theme_stylebox_override("pressed",hover)
 return button

func _enter_game(start_mission: bool) -> void:
 if start_mission:
  save_data["mission_active"] = true
  save_data["mission_progress_m"] = 0.0
  save_data["mission_elapsed_s"] = 0.0
  SaveScript.save_data(save_data)
 get_tree().change_scene_to_file("res://scenes/main.tscn")

func _open_settings() -> void:
 var win := Window.new()
 win.title = "تنظیمات گرافیک"
 win.size = Vector2i(360,190)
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
