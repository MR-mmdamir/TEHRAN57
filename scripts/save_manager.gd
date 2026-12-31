extends RefCounted

const SAVE_PATH := "user://tehran57_save.json"

static func load_data() -> Dictionary:
 if not FileAccess.file_exists(SAVE_PATH):
  return _default_data()
 var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
 if file == null:
  return _default_data()
 var parsed: Variant = JSON.parse_string(file.get_as_text())
 if parsed is Dictionary:
  var data: Dictionary = parsed
  _migrate(data)
  return data
 return _default_data()

static func _default_data() -> Dictionary:
 return {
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
  "day_phase": 1
 }

static func _migrate(data: Dictionary) -> void:
 var defaults := _default_data()
 for key in defaults.keys():
  if not data.has(key):
   data[key] = defaults[key]
 if not data["owned_vehicles"] is Array:
  data["owned_vehicles"] = ["peykan_1357"]
 if "peykan_1357" not in data["owned_vehicles"]:
  data["owned_vehicles"].append("peykan_1357")
 if not data["transactions"] is Array:
  data["transactions"] = []
 if not data["processed_transaction_ids"] is Array:
  data["processed_transaction_ids"] = []

static func save_data(data: Dictionary) -> void:
 var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
 if file != null:
  file.store_string(JSON.stringify(data))
