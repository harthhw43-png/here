extends Node2D
const AssetDB = preload("res://src/gfx/asset_db.gd")
## السرير — نوم اختياري: يستعيد الطاقة وينتقل لليوم التالي بأمان.

func _ready() -> void:
	var mattress := AssetDB.sprite("bed", 3.0)
	if mattress != null:
		add_child(mattress)
	else:
		var rect := ColorRect.new()
		rect.color = Color("8a7a5a")
		rect.size = Vector2(56, 32)
		rect.position = Vector2(-28, -16)
		add_child(rect)
		var pillow := ColorRect.new()
		pillow.color = Color("e0d8c0")
		pillow.size = Vector2(16, 24)
		pillow.position = Vector2(-28, -20)
		add_child(pillow)

func interact_with(_player: Node) -> void:
	if TimeSystem.phase != "night" and TimeSystem.phase != "dusk":
		UIManager.push_notification("ليس وقت النوم", "الشمس ما زالت عالية. هناك عمل.", "info")
		return
	TimeSystem.sleep(6.0)
	UIManager.push_notification("نمت", "قيلولة عميقة... أحياناً تسمع البئر في الحلم.", "good")

func apply_tool(_tool_id: String, _player: Node) -> void:
	pass
