extends Node
## المخزون — كل شيء في اللعبة عناصر: محاصيل، بيض، غنائم العمق، قطع اللغز.
## العناصر نفسها معرّفة في data/gamedata/items.json

signal inventory_changed(item_id: String, new_amount: int)

var items: Dictionary = {}          # item_id -> amount
var hotbar_tools: Array[String] = []
var selected_tool_index: int = 0

func add_item(item_id: String, amount: int = 1) -> int:
	if amount <= 0:
		return items.get(item_id, 0)
	items[item_id] = int(items.get(item_id, 0)) + amount
	EventBus.item_gained.emit(item_id, amount)
	inventory_changed.emit(item_id, items[item_id])
	return items[item_id]

func remove_item(item_id: String, amount: int = 1) -> bool:
	var have := int(items.get(item_id, 0))
	if have < amount:
		return false
	items[item_id] = have - amount
	if items[item_id] <= 0:
		items.erase(item_id)
	EventBus.item_removed.emit(item_id, amount)
	inventory_changed.emit(item_id, have - amount)
	return true

func count(item_id: String) -> int:
	return int(items.get(item_id, 0))

func has_item(item_id: String, amount: int = 1) -> bool:
	return count(item_id) >= amount

func has_all(req: Dictionary) -> bool:
	for id in req:
		if not has_item(id, int(req[id])):
			return false
	return true

func consume_all(req: Dictionary) -> bool:
	if not has_all(req):
		return false
	for id in req:
		remove_item(id, int(req[id]))
	return true

## أهم عناصر اللغز: البيض المرمّز — كل بيضة يضعها دجاج معيّن قد تحمل رمز قمر
func collect_egg(animal_id: String, egg_data: Dictionary) -> void:
	add_item("egg_common", 1)
	if egg_data.has("moon_symbol"):
		var sym: String = egg_data["moon_symbol"]
		add_item("egg_" + sym, 1)
		EventBus.egg_laid.emit(animal_id, egg_data)
	GameState.stats["eggs_collected"] += 1

func selected_tool_id() -> String:
	if selected_tool_index < 0 or selected_tool_index >= hotbar_tools.size():
		return ""
	return hotbar_tools[selected_tool_index]

func cycle_tool() -> void:
	if hotbar_tools.is_empty():
		return
	selected_tool_index = (selected_tool_index + 1) % hotbar_tools.size()
	EventBus.notification.emit("أداة", hotbar_tools[selected_tool_index], "info")

func add_tool_to_hotbar(tool_id: String) -> void:
	if not hotbar_tools.has(tool_id):
		hotbar_tools.append(tool_id)
		selected_tool_index = hotbar_tools.size() - 1

func to_save() -> Dictionary:
	return {"items": items, "hotbar_tools": hotbar_tools, "selected_tool_index": selected_tool_index}

func from_save(data: Dictionary) -> void:
	items = data.get("items", {})
	hotbar_tools = []
	for t in data.get("hotbar_tools", []):
		hotbar_tools.append(String(t))
	selected_tool_index = int(data.get("selected_tool_index", 0))
