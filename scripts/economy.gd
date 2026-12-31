extends RefCounted
const CATALOG := {
 "peykan_1357":{"name":"پیکان ۱۳۵۷","price":0,"color":Color(0.72,0.69,0.56),"power":1.0},
 "renault_5_1978":{"name":"رنو ۵","price":1800,"color":Color(0.65,0.18,0.12),"power":1.08},
 "benz_w123_1978":{"name":"بنز W123","price":8500,"color":Color(0.72,0.74,0.72),"power":1.18},
 "bmw_e21_1978":{"name":"ب‌ام‌و سری ۳ E21","price":11000,"color":Color(0.12,0.24,0.52),"power":1.3},
 "cadillac_1978":{"name":"کادیلاک سویل","price":16000,"color":Color(0.22,0.35,0.25),"power":1.42}
}
static func buy(data: Dictionary, vehicle_id: String) -> bool:
 if not CATALOG.has(vehicle_id):
  return false
 var owned: Array = data.get("owned_vehicles",["peykan_1357"])
 if vehicle_id in owned:
  data["selected_vehicle"]=vehicle_id
  return true
 var price: int = CATALOG[vehicle_id]["price"]
 if int(data.get("credits",0)) < price:
  return false
 data["credits"]=int(data.get("credits",0))-price
 owned.append(vehicle_id)
 data["owned_vehicles"]=owned
 data["selected_vehicle"]=vehicle_id
 data["vehicle_colors"]=data.get("vehicle_colors",{})
 return true
static func upgrade(data: Dictionary, key: String, cost: int) -> bool:
 if int(data.get("credits",0)) < cost:
  return false
 data["credits"]=int(data.get("credits",0))-cost
 var upgrades: Dictionary=data.get("upgrades",{})
 upgrades[key]=int(upgrades.get(key,0))+1
 data["upgrades"]=upgrades
 return true
static func selected_color(data: Dictionary) -> Color:
 var colors: Dictionary=data.get("vehicle_colors",{})
 var id: String=str(data.get("selected_vehicle","peykan_1357"))
 if colors.has(id):
  return Color.html(str(colors[id]))
 return CATALOG.get(id,CATALOG["peykan_1357"])["color"]
static func set_color(data: Dictionary, color: Color) -> void:
 var colors: Dictionary=data.get("vehicle_colors",{})
 colors[str(data.get("selected_vehicle","peykan_1357"))]=color.to_html(false)
 data["vehicle_colors"]=colors
