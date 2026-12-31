extends RefCounted

const SAVE_PATH := "user://tehran57_save.json"
const TEMP_PATH := "user://tehran57_save.tmp"
const BACKUP_PATH := "user://tehran57_save.bak"
const SAVE_SCHEMA_VERSION := 2

static func _read_dictionary(path: String) -> Dictionary:
 if not FileAccess.file_exists(path):
  return {}
 var file := FileAccess.open(path, FileAccess.READ)
 if file == null:
  return {}
 var parser := JSON.new()
 var parse_error := parser.parse(file.get_as_text())
 if parse_error != OK:
  return {}
 var parsed: Variant = parser.data
 return parsed if parsed is Dictionary else {}

static func load_data() -> Dictionary:
 var data := _read_dictionary(SAVE_PATH)
 if data.is_empty():
  data = _read_dictionary(BACKUP_PATH)
 if data.is_empty():
  return _default_data()
 _migrate(data)
 return data

static func _default_data() -> Dictionary:
 return {
  "schema_version": SAVE_SCHEMA_VERSION,
  "credits": 0,
  "owned_vehicles": ["peykan_1357"],
  "selected_vehicle": "peykan_1357",
  "transactions": [],
  "processed_transaction_ids": [],
  "income_total": 0,
  "expense_total": 0,
  "total_distance_m": 0.0,
  "distance_milestones": 0,
  "mission_completed_count": 0,
  "mission_active": false,
  "mission_progress_m": 0.0,
  "mission_elapsed_s": 0.0,
  "collision_free_run_id": 0,
  "collision_free_distance_m": 0.0,
  "collision_free_milestones": 0,
  "graphics_quality": 1,
  "camera_distance_scale": 1.0,
  "camera_height_offset": 0.0,
  "weather_index": 0,
  "day_phase": 1,
  "upgrades": {},
  "vehicle_colors": {}
 }

static func _migrate(data: Dictionary) -> void:
 var defaults := _default_data()
 for key in defaults.keys():
  if not data.has(key):
   data[key] = defaults[key]
 data["schema_version"] = SAVE_SCHEMA_VERSION
 data["credits"] = maxi(0, int(data.get("credits", 0)))
 data["income_total"] = maxi(0, int(data.get("income_total", 0)))
 data["expense_total"] = maxi(0, int(data.get("expense_total", 0)))
 data["total_distance_m"] = maxf(0.0, float(data.get("total_distance_m", 0.0)))
 data["graphics_quality"] = clampi(int(data.get("graphics_quality", 1)), 0, 2)
 data["camera_distance_scale"] = clampf(float(data.get("camera_distance_scale", 1.0)), 0.65, 1.5)
 data["camera_height_offset"] = clampf(float(data.get("camera_height_offset", 0.0)), -0.8, 1.4)
 data["weather_index"] = clampi(int(data.get("weather_index", 0)), 0, 5)
 data["day_phase"] = clampi(int(data.get("day_phase", 1)), 0, 3)
 if not data["owned_vehicles"] is Array:
  data["owned_vehicles"] = ["peykan_1357"]
 if "peykan_1357" not in data["owned_vehicles"]:
  data["owned_vehicles"].append("peykan_1357")
 if not data["transactions"] is Array:
  data["transactions"] = []
 if not data["processed_transaction_ids"] is Array:
  data["processed_transaction_ids"] = []
 if not data["upgrades"] is Dictionary:
  data["upgrades"] = {}
 if not data["vehicle_colors"] is Dictionary:
  data["vehicle_colors"] = {}
 var selected := str(data.get("selected_vehicle", "peykan_1357"))
 if selected not in data["owned_vehicles"]:
  data["selected_vehicle"] = "peykan_1357"

static func save_data(data: Dictionary) -> bool:
 data["schema_version"] = SAVE_SCHEMA_VERSION
 var file := FileAccess.open(TEMP_PATH, FileAccess.WRITE)
 if file == null:
  push_error("Unable to open temporary save file: %s" % FileAccess.get_open_error())
  return false
 file.store_string(JSON.stringify(data))
 file.flush()
 var write_error := file.get_error()
 file.close()
 if write_error != OK:
  push_error("Unable to flush temporary save file: %s" % write_error)
  return false

 var save_absolute := ProjectSettings.globalize_path(SAVE_PATH)
 var temp_absolute := ProjectSettings.globalize_path(TEMP_PATH)
 var backup_absolute := ProjectSettings.globalize_path(BACKUP_PATH)
 if FileAccess.file_exists(SAVE_PATH):
  # Never overwrite a valid backup with a corrupt or truncated primary save.
  if not _read_dictionary(SAVE_PATH).is_empty():
   var backup_error := DirAccess.copy_absolute(save_absolute, backup_absolute)
   if backup_error != OK:
    push_warning("Could not refresh save backup: %s" % backup_error)
  var remove_error := DirAccess.remove_absolute(save_absolute)
  if remove_error != OK:
   push_error("Could not replace old save file: %s" % remove_error)
   return false
 var rename_error := DirAccess.rename_absolute(temp_absolute, save_absolute)
 if rename_error != OK:
  push_error("Could not atomically replace save file: %s" % rename_error)
  if FileAccess.file_exists(BACKUP_PATH):
   DirAccess.copy_absolute(backup_absolute, save_absolute)
  return false
 return true
