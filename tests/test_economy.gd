extends SceneTree
const Economy = preload("res://scripts/economy.gd")
const SaveManager = preload("res://scripts/save_manager.gd")
func _initialize() -> void:
 var data := {"credits":20000,"owned_vehicles":["peykan_1357"],"selected_vehicle":"peykan_1357"}
 assert(Economy.buy(data,"benz_w123_1978"),"Expected dealership purchase to succeed with sufficient credits")
 assert("benz_w123_1978" in data["owned_vehicles"],"Purchased vehicle must be owned")
 assert(data["credits"] == 11500,"Vehicle price must be deducted")
 assert(Economy.upgrade(data,"engine",500),"Expected engine upgrade to succeed")
 assert(data["credits"] == 11000,"Upgrade cost must be deducted")
 var original := Economy.selected_color(data)
 Economy.set_color(data,Color(0.1,0.2,0.3))
 assert(Economy.selected_color(data) != original,"Paint selection must persist in save data")
 SaveManager.save_data(data)
 var loaded := SaveManager.load_data()
 assert(loaded.get("selected_vehicle","") == "benz_w123_1978","Save round trip must preserve selected vehicle")
 print("TEHRAN57 economy/save tests passed")
 quit(0)
