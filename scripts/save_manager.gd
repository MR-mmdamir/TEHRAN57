extends RefCounted
const SAVE_PATH := "user://tehran57_save.json"
static func load_data() -> Dictionary:
 if not FileAccess.file_exists(SAVE_PATH):
  return {"credits":0,"owned_vehicles":["peykan_1357"],"selected_vehicle":"peykan_1357"}
 var file := FileAccess.open(SAVE_PATH,FileAccess.READ)
 if file == null:
  return {"credits":0,"owned_vehicles":["peykan_1357"],"selected_vehicle":"peykan_1357"}
 var parsed: Variant = JSON.parse_string(file.get_as_text())
 if parsed is Dictionary:
  return parsed
 return {"credits":0,"owned_vehicles":["peykan_1357"],"selected_vehicle":"peykan_1357"}
static func save_data(data: Dictionary) -> void:
 var file := FileAccess.open(SAVE_PATH,FileAccess.WRITE)
 if file != null:
  file.store_string(JSON.stringify(data))
