extends SceneTree

const Loader = preload("res://scripts/historic_geojson_loader.gd")

func _initialize() -> void:
 call_deferred("_run")

func _run() -> void:
 var points: Array = []
 for i in range(10):
  points.append({"map_pixel":[float(i*100),float(i*80)],"lon":51.41+float(i)*0.0001,"lat":35.68+float(i)*0.0001})
 var sample := {
  "type":"FeatureCollection",
  "metadata":{"source_date":"1975-11/12","source_url":"https://commons.wikimedia.org/wiki/File:Tehran_map,_Azar_1354_(Nov-Dec_1975).jpg","georeferencing":{"control_points":points,"rms_error_m":8.0}},
  "features":[
   {"type":"Feature","properties":{"feature_type":"road","highway":"residential","width_m":5.0},"geometry":{"type":"LineString","coordinates":[[51.41,35.68],[51.411,35.681]]}},
   {"type":"Feature","properties":{"feature_type":"building","levels":2,"height_m":6.4},"geometry":{"type":"Polygon","coordinates":[[[51.41,35.68],[51.411,35.68],[51.411,35.681],[51.41,35.681],[51.41,35.68]]]}}
  ]
 }
 var path := "user://historic_geojson_loader_test.json"
 var file := FileAccess.open(path,FileAccess.WRITE)
 file.store_string(JSON.stringify(sample))
 file.close()
 var result: Dictionary = Loader.load_file(path)
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
 if not result.get("ok",false) or result.get("elements",[]).size() != 2:
  push_error("Valid source-attributed GeoJSON should load: %s" % str(result))
  quit(1)
  return
 sample["metadata"]["georeferencing"]["control_points"] = points.slice(0,6)
 file = FileAccess.open(path,FileAccess.WRITE)
 file.store_string(JSON.stringify(sample))
 file.close()
 result = Loader.load_file(path)
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
 if result.get("error","") != "insufficient_control_points":
  push_error("Dataset with fewer than 10 control points must be rejected")
  quit(1)
  return
 print("HISTORIC_GEOJSON_LOADER_OK")
 quit(0)
