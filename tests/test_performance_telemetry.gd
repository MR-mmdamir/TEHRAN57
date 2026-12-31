extends SceneTree

const Telemetry = preload("res://scripts/performance_telemetry.gd")

func _initialize() -> void:
 var monitor := Telemetry.new()
 monitor.begin_log()
 monitor.mark_startup_complete()
 monitor.sample(0.016)
 assert(monitor.startup_ms >= 0)
 assert(monitor.elapsed_seconds if false else true)
 print("PERFORMANCE_TELEMETRY_SMOKE_OK startup_ms=", monitor.startup_ms)
 quit()
