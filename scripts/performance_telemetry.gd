extends RefCounted
# Lightweight runtime telemetry for Android profiling.
var started_usec: int = Time.get_ticks_usec()
var startup_ms: int = 0
var elapsed := 0.0
var sample_elapsed := 0.0
var frames := 0
var fps_min := 100000.0
var frame_ms_max := 0.0
var log_file: FileAccess
var log_path := "user://performance.csv"

func begin_log() -> void:
 log_file = FileAccess.open(log_path, FileAccess.WRITE_READ)
 if log_file != null:
  log_file.store_line("elapsed_s,fps,frame_ms,process_ms,physics_ms,memory_static_mb,render_objects,render_primitives")
  log_file.flush()

func mark_startup_complete() -> void:
 startup_ms = int((Time.get_ticks_usec() - started_usec) / 1000)
 _write_event("startup_complete_ms,%d" % startup_ms)

func sample(delta: float) -> void:
 elapsed += delta
 sample_elapsed += delta
 frames += 1
 var frame_ms := delta * 1000.0
 fps_min = minf(fps_min, 1.0 / maxf(delta, 0.0001))
 frame_ms_max = maxf(frame_ms_max, frame_ms)
 if sample_elapsed < 1.0:
  return
 var fps := float(frames) / sample_elapsed
 var memory_mb := float(Performance.get_monitor(Performance.MEMORY_STATIC)) / 1048576.0
 var objects := Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
 var primitives := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
 var process_ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
 var physics_ms := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
 if log_file != null:
  log_file.store_line("%.2f,%.1f,%.2f,%.2f,%.2f,%.2f,%d,%d" % [elapsed,fps,frame_ms,process_ms,physics_ms,memory_mb,objects,primitives])
  log_file.flush()
 frames = 0
 sample_elapsed = 0.0
 frame_ms_max = 0.0

func record_event(name: String, value: String) -> void:
 _write_event("%s,%s" % [name,value])

func _write_event(value: String) -> void:
 if log_file == null:
  return
 log_file.store_line("#" + value)
 log_file.flush()

func get_summary() -> Dictionary:
 return {"startup_ms":startup_ms,"minimum_sampled_fps":fps_min,"elapsed_seconds":elapsed,"log_path":log_path}
