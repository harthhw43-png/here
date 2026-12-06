extends Node2D
## البئر — قلب الحبكة البصرية.
## نهاراً: مصدر ماء للسقي. ليل: عبر "حبل العميق" يُفتح نزول العمق.
## سجل البئر (فصل 2): 7 مزارعين قبلك — 6 انتهوا.

var deep_rope: bool = false

func _ready() -> void:
	var ring := ColorRect.new()
	ring.color = Color("6a6a70")
	ring.size = Vector2(60, 24)
	ring.position = Vector2(-30, -20)
	add_child(ring)
	var water := ColorRect.new()
	water.name = "Water"
	water.color = Color("2a4a6a")
	water.size = Vector2(44, 12)
	water.position = Vector2(-22, -14)
	add_child(water)
	var post := ColorRect.new()
	post.color = Color("5a4028")
	post.size = Vector2(8, 44)
	post.position = Vector2(22, -56)
	add_child(post)
	ProgressionSystem.node_unlocked.connect(_on_node_unlocked)

func _on_node_unlocked(_tree: String, node_id: String) -> void:
	if node_id == "craft_deep_rope":
		deep_rope = true
		EventBus.notification.emit("حبل عميق", "البئر يسمعك الآن. انزل ليلآً.", "mystery")

func interact_with(_player: Node) -> void:
	if GameState.is_night() and deep_rope:
		_start_depths()
		return
	if GameState.is_night():
		UIManager.push_notification("البئر ليلآً", "الصوت من أسفل... عميق جداً. لا حبل يبلغه بعد.", "mystery")
		GameState.noticed_anomaly("well_night_sound")
		return
	if InventorySystem.has_item("bucket_empty", 1):
		InventorySystem.remove_item("bucket_empty", 1)
		InventorySystem.add_item("bucket_water", 1)
		UIManager.push_notification("ملأت دلو", "ماء البئر — بارد وثقيل.", "good")
	else:
		UIManager.push_notification("البئر", "تحتاج دلوًا فارغًا. اسوق به من القرية.", "info")
	# الرمز السابع: صدى البئر — عدسة "well"
	if GameState.flag("well_echo_ready"):
		CipherSystem.decode_fragment(_next_well_symbol(), "well")

func _next_well_symbol() -> String:
	for sid in DataDB.ids("moon_symbols"):
		var rec: Dictionary = DataDB.get_record("moon_symbols", sid)
		if rec.get("lens", "") == "well" and CipherSystem.is_discovered(sid) and not CipherSystem.is_decoded(sid):
			return sid
	return ""

func _start_depths() -> void:
	if DepthsManager.start_run():
		UIManager.push_notification("نزلت", "الحبل لا يهتز تحتك. الماء لا يظهر.", "mystery")

func apply_tool(tool_id: String, _player: Node) -> void:
	if tool_id == "tool_bells":
		HuntSystem.start_night_hunt()
