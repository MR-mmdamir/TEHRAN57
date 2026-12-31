extends Control

const SaveScript = preload("res://scripts/save_manager.gd")
const Economy = preload("res://scripts/economy.gd")
const PeykanModel = preload("res://scripts/peykan_model.gd")

var save_data: Dictionary
var preview_root: Node3D
var preview_camera: Camera3D
var preview_body: MeshInstance3D
var preview_container: SubViewportContainer
var preview_distance := 7.4
var info_label: Label
var balance_label: Label
var dragging := false
var auto_rotate := true

func _ready() -> void:
 save_data = SaveScript.load_data()
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 _build_layout()

func _process(delta: float) -> void:
 if is_instance_valid(preview_root) and not dragging and auto_rotate:
  preview_root.rotate_y(delta*0.08)

func _build_layout() -> void:
 var bg := ColorRect.new()
 bg.color = Color(0.035,0.05,0.065)
 bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 add_child(bg)
 var root := VBoxContainer.new()
 root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 root.add_theme_constant_override("separation",8)
 root.add_theme_constant_override("margin_left",12)
 root.add_theme_constant_override("margin_right",12)
 root.add_theme_constant_override("margin_top",10)
 root.add_theme_constant_override("margin_bottom",10)
 add_child(root)
 var top := HBoxContainer.new()
 root.add_child(top)
 var back := Button.new()
 back.text = "بازگشت"
 back.custom_minimum_size = Vector2(90,44)
 back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/menu.tscn"))
 top.add_child(back)
 var heading := Label.new()
 heading.text = "گاراژ TEHRAN 57"
 heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 heading.add_theme_font_size_override("font_size",22)
 top.add_child(heading)
 var scroll := ScrollContainer.new()
 scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
 scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 root.add_child(scroll)
 var content := VBoxContainer.new()
 content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 content.add_theme_constant_override("separation",10)
 scroll.add_child(content)
 preview_container = SubViewportContainer.new()
 preview_container.custom_minimum_size = Vector2(0,270)
 preview_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 preview_container.stretch = true
 preview_container.mouse_filter = Control.MOUSE_FILTER_STOP
 content.add_child(preview_container)
 var viewport := SubViewport.new()
 viewport.size = Vector2i(900,540)
 viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
 viewport.own_world_3d = true
 preview_container.add_child(viewport)
 var world := Node3D.new()
 viewport.add_child(world)
 var environment_node := WorldEnvironment.new()
 var environment := Environment.new()
 environment.background_mode = Environment.BG_COLOR
 environment.background_color = Color(0.10,0.12,0.14)
 environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 environment.ambient_light_color = Color(0.66,0.68,0.70)
 environment.ambient_light_energy = 0.95
 environment_node.environment = environment
 world.add_child(environment_node)
 var floor := MeshInstance3D.new()
 var floor_mesh := PlaneMesh.new()
 floor_mesh.size = Vector2(40,40)
 floor.mesh = floor_mesh
 floor.position.y = -0.06
 var floor_mat := StandardMaterial3D.new()
 floor_mat.albedo_color = Color(0.16,0.17,0.18)
 floor_mat.roughness = 0.8
 floor.material_override = floor_mat
 world.add_child(floor)
 preview_root = Node3D.new()
 world.add_child(preview_root)
 preview_body = PeykanModel.build(preview_root,Economy.selected_color(save_data))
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
   var tire_mat := StandardMaterial3D.new()
   tire_mat.albedo_color = Color(0.02,0.02,0.025)
   tire.material_override = tire_mat
   preview_root.add_child(tire)
 preview_camera = Camera3D.new()
 world.add_child(preview_camera)
 _update_preview_camera()
 var sun := DirectionalLight3D.new()
 sun.rotation_degrees = Vector3(-42,-28,0)
 sun.light_energy = 1.55
 sun.shadow_enabled = true
 world.add_child(sun)
 preview_container.gui_input.connect(_on_preview_input)
 var name := Label.new()
 name.text = "پیکان ۱۳۵۷ — تنها مدل اختصاصی فعلی"
 name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 name.add_theme_font_size_override("font_size",18)
 content.add_child(name)
 var hint := Label.new()
 hint.text = "برای چرخاندن خودرو انگشت را روی تصویر بکش؛ برای بزرگ‌نمایی از چرخ ماوس استفاده کن."
 hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 content.add_child(hint)
 var view_row := HBoxContainer.new()
 view_row.add_theme_constant_override("separation",6)
 content.add_child(view_row)
 _add_view_button(view_row,"جلو",0.0)
 _add_view_button(view_row,"کنار",PI*0.5)
 _add_view_button(view_row,"عقب",PI)
 _add_view_button(view_row,"۳/۴", -0.65)
 var zoom_row := HBoxContainer.new()
 zoom_row.add_theme_constant_override("separation",8)
 content.add_child(zoom_row)
 var zoom_out := Button.new()
 zoom_out.text = "− زوم"
 zoom_out.custom_minimum_size = Vector2(0,42)
 zoom_out.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 zoom_out.pressed.connect(func():
  preview_distance = minf(12.0,preview_distance+0.6)
  _update_preview_camera()
 )
 zoom_row.add_child(zoom_out)
 var zoom_in := Button.new()
 zoom_in.text = "+ زوم"
 zoom_in.custom_minimum_size = Vector2(0,42)
 zoom_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 zoom_in.pressed.connect(func():
  preview_distance = maxf(4.2,preview_distance-0.6)
  _update_preview_camera()
 )
 zoom_row.add_child(zoom_in)
 info_label = Label.new()
 info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 content.add_child(info_label)
 balance_label = Label.new()
 balance_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 content.add_child(balance_label)
 _refresh_labels()
 var active := Button.new()
 active.text = "انتخاب پیکان به‌عنوان خودروی فعال"
 active.custom_minimum_size = Vector2(0,48)
 active.pressed.connect(_select_peykan)
 content.add_child(active)
 var paint := Button.new()
 paint.text = "تغییر رنگ بدنه"
 paint.custom_minimum_size = Vector2(0,46)
 paint.pressed.connect(_change_color)
 content.add_child(paint)
 var grid := GridContainer.new()
 grid.columns = 2
 grid.add_theme_constant_override("h_separation",8)
 grid.add_theme_constant_override("v_separation",8)
 content.add_child(grid)
 _add_upgrade(grid,"موتور","engine",500)
 _add_upgrade(grid,"توربو","turbo",700)
 _add_upgrade(grid,"گیربکس","gearbox",900)
 _add_upgrade(grid,"تعلیق","suspension",600)
 _add_upgrade(grid,"ترمز","brakes",450)
 _add_upgrade(grid,"فرمان","steering",400)
 _add_upgrade(grid,"نیترو","nitro",800)
 _add_upgrade(grid,"لاستیک","tires",650)
 _add_upgrade(grid,"رینگ","rims",550)
 var unavailable := Label.new()
 unavailable.text = "خودروهای دیگر در فهرست آینده هستند؛ تا زمان آماده‌شدن مدل سه‌بعدی مستقل، خرید و فعال‌سازی آن‌ها غیرفعال است."
 unavailable.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 unavailable.add_theme_color_override("font_color",Color(0.9,0.72,0.46))
 content.add_child(unavailable)

func _add_view_button(parent: Control, caption: String, angle: float) -> void:
 var button := Button.new()
 button.text = caption
 button.custom_minimum_size = Vector2(0,42)
 button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 button.pressed.connect(func():
  auto_rotate = false
  if is_instance_valid(preview_root):
   preview_root.rotation.y = angle
 )
 parent.add_child(button)

func _update_preview_camera() -> void:
 if not is_instance_valid(preview_camera):
  return
 preview_camera.position = Vector3(0.72,2.6,preview_distance)
 preview_camera.look_at(Vector3(0,0.92,0),Vector3.UP)
 preview_camera.current = true

func _on_preview_input(event: InputEvent) -> void:
 if event is InputEventScreenTouch:
  dragging = event.pressed
 elif event is InputEventScreenDrag:
  if is_instance_valid(preview_root):
   preview_root.rotate_y(-event.relative.x*0.012)
 elif event is InputEventMouseButton:
  if event.button_index == MOUSE_BUTTON_LEFT:
   dragging = event.pressed
  elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
   preview_distance = maxf(4.2,preview_distance-0.55)
   _update_preview_camera()
  elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
   preview_distance = minf(12.0,preview_distance+0.55)
   _update_preview_camera()
 elif event is InputEventMouseMotion and dragging:
  if is_instance_valid(preview_root):
   preview_root.rotate_y(-event.relative.x*0.012)
 elif event is InputEventMagnifyGesture:
  preview_distance = clampf(preview_distance/event.factor,4.2,12.0)
  _update_preview_camera()

func _select_peykan() -> void:
 save_data["selected_vehicle"] = "peykan_1357"
 if "peykan_1357" not in save_data.get("owned_vehicles",[]):
  save_data["owned_vehicles"] = ["peykan_1357"]
 SaveScript.save_data(save_data)
 _refresh_labels()

func _change_color() -> void:
 var palette := [Color(0.72,0.69,0.56),Color(0.12,0.24,0.52),Color(0.65,0.18,0.12),Color(0.12,0.12,0.13),Color(0.78,0.78,0.73)]
 var current := Economy.selected_color(save_data)
 var index := palette.find(current)
 var next_color: Color = palette[(index+1)%palette.size()]
 Economy.set_color(save_data,next_color)
 SaveScript.save_data(save_data)
 if is_instance_valid(preview_body) and preview_body.material_override is StandardMaterial3D:
  (preview_body.material_override as StandardMaterial3D).albedo_color = next_color
 _refresh_labels()

func _add_upgrade(parent: GridContainer, caption: String, key: String, cost: int) -> void:
 var button := Button.new()
 button.text = "%s · %d" % [caption,cost]
 button.custom_minimum_size = Vector2(0,48)
 button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 button.pressed.connect(func():
  if Economy.upgrade(save_data,key,cost):
   SaveScript.save_data(save_data)
   info_label.text = "ارتقای %s خریداری شد و هنگام شروع رانندگی اعمال می‌شود." % caption
  else:
   info_label.text = "اعتبار کافی نیست یا ارتقا به سطح پنجم رسیده است."
  _refresh_labels()
 )
 parent.add_child(button)

func _refresh_labels() -> void:
 if is_instance_valid(balance_label):
  balance_label.text = "اعتبار: %d" % int(save_data.get("credits",0))
 if is_instance_valid(info_label):
  info_label.text = "خودروی فعال: پیکان ۱۳۵۷ | سطح ارتقاها در ذخیره بازی ثبت می‌شود."
