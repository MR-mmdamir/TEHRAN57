extends RefCounted
const CATALOG := {
 "peykan_1357":{"name":"پیکان ۱۳۵۷","price":0,"color":Color(0.72,0.69,0.56),"power":1.0},
 "renault_5_1978":{"name":"رنو ۵","price":1800,"color":Color(0.65,0.18,0.12),"power":1.08},
 "benz_w123_1978":{"name":"بنز W123","price":8500,"color":Color(0.72,0.74,0.72),"power":1.18},
 "bmw_e21_1978":{"name":"ب‌ام‌و سری ۳ E21","price":11000,"color":Color(0.12,0.24,0.52),"power":1.3},
 "cadillac_1978":{"name":"کادیلاک سویل","price":16000,"color":Color(0.22,0.35,0.25),"power":1.42}
}
static func _has_transaction(data: Dictionary, transaction_id: String) -> bool:
 if transaction_id in data.get("processed_transaction_ids", []):
  return true
 for entry in data.get("transactions", []):
  if str(entry.get("id", "")) == transaction_id:
   return true
 return false

static func add_income(data: Dictionary, amount: int, source: String, transaction_id: String) -> bool:
 if amount <= 0 or transaction_id.is_empty() or _has_transaction(data, transaction_id):
  return false
 data["credits"] = int(data.get("credits", 0)) + amount
 data["income_total"] = int(data.get("income_total", 0)) + amount
 var processed: Array = data.get("processed_transaction_ids", [])
 processed.append(transaction_id)
 data["processed_transaction_ids"] = processed
 var transactions: Array = data.get("transactions", [])
 transactions.append({"id":transaction_id,"type":"income","amount":amount,"source":source,"timestamp":Time.get_unix_time_from_system()})
 if transactions.size() > 500:
  transactions.pop_front()
 data["transactions"] = transactions
 return true

static func _add_expense(data: Dictionary, amount: int, source: String, transaction_id: String) -> bool:
 if amount <= 0 or transaction_id.is_empty() or int(data.get("credits", 0)) < amount or _has_transaction(data, transaction_id):
  return false
 data["credits"] = int(data.get("credits", 0)) - amount
 data["expense_total"] = int(data.get("expense_total", 0)) + amount
 var processed: Array = data.get("processed_transaction_ids", [])
 processed.append(transaction_id)
 data["processed_transaction_ids"] = processed
 var transactions: Array = data.get("transactions", [])
 transactions.append({"id":transaction_id,"type":"expense","amount":amount,"source":source,"timestamp":Time.get_unix_time_from_system()})
 if transactions.size() > 500:
  transactions.pop_front()
 data["transactions"] = transactions
 return true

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
 if not _add_expense(data, price, "خرید خودرو: " + str(CATALOG[vehicle_id]["name"]), "vehicle_purchase:" + vehicle_id):
  return false
 owned.append(vehicle_id)
 data["owned_vehicles"]=owned
 data["selected_vehicle"]=vehicle_id
 data["vehicle_colors"]=data.get("vehicle_colors",{})
 return true
static func upgrade(data: Dictionary, key: String, cost: int) -> bool:
 var allowed := ["engine","turbo","gearbox","suspension","brakes","steering","nitro","tires","rims"]
 if key not in allowed or cost <= 0:
  return false
 var upgrades: Dictionary=data.get("upgrades",{})
 var next_level := int(upgrades.get(key,0)) + 1
 if next_level > 5:
  return false
 if not _add_expense(data, cost, "ارتقای " + key, "upgrade:" + key + ":" + str(next_level)):
  return false
 upgrades[key]=next_level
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
