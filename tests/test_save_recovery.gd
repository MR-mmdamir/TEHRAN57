extends SceneTree

const SaveManager = preload("res://scripts/save_manager.gd")

func _initialize() -> void:
 var first := SaveManager._default_data()
 first["credits"] = 100
 assert(SaveManager.save_data(first), "Initial save must succeed")
 var second := first.duplicate(true)
 second["credits"] = 250
 assert(SaveManager.save_data(second), "Second save must succeed and create a backup")

 var corrupt := FileAccess.open(SaveManager.SAVE_PATH, FileAccess.WRITE)
 assert(corrupt != null, "Primary save must be writable for recovery test")
 corrupt.store_string("{ invalid json")
 corrupt.close()

 var recovered := SaveManager.load_data()
 assert(int(recovered.get("credits", -1)) == 100, "Corrupt primary save must recover from the previous valid backup")
 assert(SaveManager.save_data(recovered), "Recovered save must be writable")
 var recovered_again := SaveManager.load_data()
 assert(int(recovered_again.get("credits", -1)) == 100, "Recovered save must remain readable")

 var legacy := {"credits": -50, "graphics_quality": 9, "owned_vehicles": "broken"}
 SaveManager._migrate(legacy)
 assert(int(legacy["credits"]) == 0, "Negative credits must be clamped")
 assert(int(legacy["graphics_quality"]) == 2, "Graphics quality must be clamped")
 assert(legacy["owned_vehicles"] is Array, "Legacy ownership data must be migrated")
 assert(legacy["schema_version"] == SaveManager.SAVE_SCHEMA_VERSION, "Save schema version must migrate")

 print("SAVE_BACKUP_RECOVERY_AND_MIGRATION_OK")
 quit(0)
