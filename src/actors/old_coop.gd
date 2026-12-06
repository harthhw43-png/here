extends Node2D
const AssetDB = preload("res://src/gfx/asset_db.gd")
## الحظيرة القديمة — مصدر قطعة الراديو (الفصل 2) ومكان البحث.

var searched: bool = false

func _ready() -> void:
	var ruin := AssetDB.sprite("coop", 3.2)
	if ruin != null:
		ruin.modulate = Color(0.65, 0.6, 0.55)
		add_child(ruin)
	else:
		var rect := ColorRect.new()
		rect.color = Color("5a5044")
		rect.size = Vector2(72, 44)
		rect.position = Vector2(-36, -32)
		add_child(rect)
		var crack := ColorRect.new()
		crack.color = Color("2a2620")
		crack.size = Vector2(20, 8)
		crack.position = Vector2(-10, -20)
		add_child(crack)

func interact_with(_player: Node) -> void:
	if not searched and GameState.chapter >= 2:
		searched = true
		InventorySystem.add_item("old_radio_part", 1)
		UIManager.push_notification("بحثت في الأنقاض", "وجدتَ قطعة راديو قديمة. الغبار عليها لم يُزعج منذ سنوات.", "good")
		return
	if not searched:
		UIManager.push_notification("حظيرة قديمة", "منهارة. شيئاً ما يلمع داخلها لكنك لا تستطيع الوصول الآن.", "mystery")
		GameState.noticed_anomaly("old_coop_glint")
		return
	UIManager.push_notification("حظيرة قديمة", "بحثتَ هنا. لا شيء آخر.", "info")

func apply_tool(_tool_id: String, _player: Node) -> void:
	pass
