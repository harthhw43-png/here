extends Node2D
## عقدة موارد — بيانات نقية: نوع، عنصر، حصة يومية.
## الأنواع: beehive | forage_bush | wood_pile | salt_flat
## تنمو من جديد كل يوم — الإيقاع البطيء يشجع جولات جمع منتظمة.

var resource_type: String = "forage_bush"
var item_id: String = "berry"
var daily_amount: int = 1
var display_name: String = ""
var available_today: int = 0

func setup(type: String, item: String, daily: int, name_ar: String) -> void:
	resource_type = type
	item_id = item
	daily_amount = daily
	display_name = name_ar

func _ready() -> void:
	var color := Color("3a6a3a")
	var size := Vector2(40, 40)
	match resource_type:
		"beehive":
			color = Color("c9903a"); size = Vector2(34, 28)
		"wood_pile":
			color = Color("6a4a2a"); size = Vector2(48, 30)
		"salt_flat":
			color = Color("c8c8c0"); size = Vector2(56, 20)
		_:
			color = Color("3a6a3a")
	var body := ColorRect.new()
	body.color = color
	body.size = size
	body.position = -size / 2.0
	add_child(body)
	var lbl := Label.new()
	lbl.position = Vector2(-40, -size.y - 14)
	lbl.add_theme_font_override("font", UIManager.font)
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(1, 1, 1, 0.65))
	add_child(lbl)
	set_meta("lbl", lbl)
	available_today = daily_amount
	_refresh()

func _refresh() -> void:
	var lbl: Label = get_meta("lbl", Label.new())
	lbl.text = "%s ×%d" % [display_name, available_today] if available_today > 0 else display_name + " (غداً)"
	lbl.add_theme_color_override("font_color", Color(0.9, 0.85, 0.6) if available_today > 0 else Color(0.5, 0.5, 0.5))

func interact_with(_player: Node) -> void:
	if available_today <= 0:
		UIManager.push_notification(display_name, "لا شيء اليوم. الموارد تعود مع شمس جديدة.", "info")
		return
	available_today -= 1
	InventorySystem.add_item(item_id, 1)
	# حجر المشط: احتمال قطفة مزدوجة
	if randf() < ProgressionSystem.effect_value("knife_double"):
		InventorySystem.add_item(item_id, 1)
	UIManager.push_notification("جمعت", DataDB.get_record("items", item_id).get("name_ar", item_id), "good")
	_refresh()

func apply_tool(tool_id: String, player: Node) -> void:
	if tool_id == "tool_knife":
		interact_with(player)

## عودة الموارد يومياً
func on_new_day() -> void:
	available_today = daily_amount
	_refresh()
