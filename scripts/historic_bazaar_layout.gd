extends RefCounted
class_name TehranHistoricBazaarLayout

# Offline playable reconstruction seed for the Bazaar/Arg district.
# Geometry is an authored approximation pending georeferenced 1357 survey data.
static func make_elements(center_lat: float, center_lon: float) -> Array:
 var elements: Array = []
 var road_id := 1
 var building_id := 100000
 # Irregular north/south and east/west corridors, with short alley links.
 var vertical_roads := [-620.0,-455.0,-310.0,-178.0,-62.0,58.0,190.0,332.0,488.0,625.0]
 var horizontal_roads := [-610.0,-470.0,-335.0,-205.0,-82.0,42.0,168.0,298.0,438.0,590.0]
 for x in vertical_roads:
  var width := 12.0 if absf(x) < 200.0 else 8.0
  elements.append(_road(road_id,center_lat,center_lon,Vector2(x,-660),Vector2(x,660),width,"secondary"))
  road_id += 1
 for z in horizontal_roads:
  var width := 11.0 if absf(z) < 180.0 else 7.5
  elements.append(_road(road_id,center_lat,center_lon,Vector2(-660,z),Vector2(660,z),width,"secondary"))
  road_id += 1
 # Dense, narrow alleys subdivide historic blocks. Gaps preserve courtyards and passages.
 for x in [-540.0,-390.0,-245.0,-120.0,125.0,265.0,405.0,555.0]:
  for z0 in range(-540,541,180):
   var z1 := float(z0)+120.0
   elements.append(_road(road_id,center_lat,center_lon,Vector2(x,float(z0)),Vector2(x+_offset(x,z0),z1),4.2,"residential"))
   road_id += 1
 for z in [-535.0,-395.0,-260.0,-135.0,115.0,250.0,390.0,535.0]:
  for x0 in range(-560,561,190):
   var x1 := float(x0)+135.0
   elements.append(_road(road_id,center_lat,center_lon,Vector2(float(x0),z),Vector2(x1,z+_offset(z,x0)),4.0,"residential"))
   road_id += 1
 # Building plots fill the blocks, with varied historic 1–4 storey massing.
 for bx in range(9):
  for bz in range(9):
   var block_x := -575.0 + float(bx)*145.0
   var block_z := -565.0 + float(bz)*142.0
   for plot in range(5):
    var px := block_x + 12.0 + float((plot%3))*37.0
    var pz := block_z + 12.0 + float((plot/3))*48.0
    var sx := 24.0 + float((bx*7+bz*3+plot)%4)*5.0
    var sz := 26.0 + float((bx*5+bz*11+plot)%3)*6.0
    var levels := 1 + ((bx+bz+plot)%4)
    elements.append(_building(building_id,center_lat,center_lon,Vector2(px,pz),Vector2(sx,sz),levels))
    building_id += 1
 return elements

static func _offset(a: float,b: float) -> float:
 return float(int(absf(a*0.17+b*0.31))%31)-15.0

static func _geo(center_lat: float,center_lon: float,p: Vector2) -> Dictionary:
 var lat := center_lat - p.y/111320.0
 var lon := center_lon + p.x/(111320.0*cos(deg_to_rad(center_lat)))
 return {"lat":lat,"lon":lon}

static func _road(id: int,lat: float,lon: float,a: Vector2,b: Vector2,width: float,kind: String) -> Dictionary:
 var distance := a.distance_to(b)
 var steps := maxi(1,ceili(distance/120.0))
 var geometry: Array = []
 for i in range(steps+1):
  var point := a.lerp(b,float(i)/float(steps))
  geometry.append(_geo(lat,lon,point))
 return {"type":"way","id":id,"tags":{"highway":kind,"width":str(width)},"geometry":geometry}

static func _building(id: int,lat: float,lon: float,pos: Vector2,size: Vector2,levels: int) -> Dictionary:
 var a := _geo(lat,lon,pos)
 var b := _geo(lat,lon,pos+Vector2(size.x,0))
 var c := _geo(lat,lon,pos+size)
 var d := _geo(lat,lon,pos+Vector2(0,size.y))
 return {"type":"way","id":id,"tags":{"building":"yes","building:levels":str(levels),"height":str(float(levels)*3.2)},"geometry":[a,b,c,d,a]}
