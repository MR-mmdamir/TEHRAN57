extends RefCounted
class_name HistoricGeoJSONLoader

# Loads a source-attributed GeoJSON FeatureCollection digitized from the
# December 1975 Tehran map. No synthetic geometry is generated here.
const REQUIRED_SOURCE_DATE := "1975-11/12"
const MIN_CONTROL_POINTS := 10
const MAX_RMS_ERROR_METERS := 20.0

static func load_file(path: String) -> Dictionary:
 if not FileAccess.file_exists(path):
  return {"ok": false, "error": "dataset_missing", "elements": []}
 var file := FileAccess.open(path, FileAccess.READ)
 if file == null:
  return {"ok": false, "error": "dataset_unreadable", "elements": []}
 var parsed: Variant = JSON.parse_string(file.get_as_text())
 if not parsed is Dictionary or str(parsed.get("type", "")) != "FeatureCollection":
  return {"ok": false, "error": "invalid_feature_collection", "elements": []}
 var metadata: Dictionary = parsed.get("metadata", {})
 var georef: Dictionary = metadata.get("georeferencing", {})
 var control_points: Array = georef.get("control_points", [])
 var rms_error := float(georef.get("rms_error_m", INF))
 if str(metadata.get("source_date", "")) != REQUIRED_SOURCE_DATE:
  return {"ok": false, "error": "wrong_source_date", "elements": []}
 if str(metadata.get("source_url", "")).is_empty():
  return {"ok": false, "error": "source_url_missing", "elements": []}
 if control_points.size() < MIN_CONTROL_POINTS:
  return {"ok": false, "error": "insufficient_control_points", "elements": []}
 if not is_finite(rms_error) or rms_error > MAX_RMS_ERROR_METERS:
  return {"ok": false, "error": "georeferencing_error_too_high", "elements": []}
 var elements: Array = []
 var feature_index := 0
 for feature in parsed.get("features", []):
  if not feature is Dictionary or not feature.get("geometry") is Dictionary:
   continue
  var geometry: Dictionary = feature["geometry"]
  var properties: Dictionary = feature.get("properties", {})
  var kind := str(properties.get("feature_type", ""))
  var coordinates: Array = geometry.get("coordinates", [])
  var points: Array = []
  if geometry.get("type") == "LineString":
   points = _line_points(coordinates)
  elif geometry.get("type") == "Polygon":
   if coordinates.size() > 0:
    points = _line_points(coordinates[0])
  else:
   continue
  if kind == "road" and points.size() >= 2:
   var highway := str(properties.get("highway", "residential"))
   var width := float(properties.get("width_m", 4.0))
   if width < 2.0 or width > 40.0:
    continue
   elements.append({"type":"way","id":feature_index+1,"tags":{"highway":highway,"width":str(width),"source":"Tehran 1354 map"},"geometry":points})
   feature_index += 1
  elif kind == "building" and points.size() >= 4:
   var levels := int(properties.get("levels", 1))
   var height := float(properties.get("height_m", levels * 3.2))
   if height < 2.5 or height > 60.0:
    continue
   elements.append({"type":"way","id":100000+feature_index,"tags":{"building":"yes","building:levels":str(levels),"height":str(height),"source":"Tehran 1354 map"},"geometry":points})
   feature_index += 1
 if elements.is_empty():
  return {"ok": false, "error": "no_valid_features", "elements": []}
 return {"ok": true, "error": "", "elements": elements, "metadata": metadata}

static func _line_points(coordinates: Array) -> Array:
 var points: Array = []
 for coordinate in coordinates:
  if not coordinate is Array or coordinate.size() < 2:
   continue
  var lon := float(coordinate[0])
  var lat := float(coordinate[1])
  if not is_finite(lat) or not is_finite(lon) or lat < 35.5 or lat > 35.85 or lon < 51.25 or lon > 51.55:
   continue
  points.append({"lon":lon,"lat":lat})
 return points
