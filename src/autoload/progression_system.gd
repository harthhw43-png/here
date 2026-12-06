extends Node
## نظام التقدم — خمس شجرات: الأرض، القطيع، الصيد، العمق، الحرفة.
## كل عقدة تتطلب: مستوى الشجرة + نقاط + شروط (أعلام/عناصر/عقد سابقة).
## القاعدة: لا تُفتح عقدة جديدة إلا بعد استخدام ما قبلها بعمق.

signal node_unlocked(tree_id: String, node_id: String)
signal tree_gate_opened(tree_id: String)
signal xp_gained(tree_id: String, amount: int)
signal level_up(tree_id: String, new_level: int)
signal feature_opened(feature_id: String)
signal points_changed(tree_id: String)

var tree_levels: Dictionary = {}    # tree_id -> int
var tree_xp: Dictionary = {}        # tree_id -> float
var unlocked_nodes: Dictionary = {} # tree_id -> Array[String]

## منحنى خبرة متدرّج: كل مستوى أغلى من سابقه — وتيرة بطيئة مقصودة.
## المستوى 0→1: 100، 1→2: 137، 2→3: 198، 3→4: 283، 4→5: 392...
func xp_needed(level: int) -> float:
	return 100.0 + 25.0 * level + 12.0 * level * level

func tree_level(tree_id: String) -> int:
	return int(tree_levels.get(tree_id, 0))

func tree_xp_value(tree_id: String) -> float:
	return float(tree_xp.get(tree_id, 0.0))

func xp_ratio(tree_id: String) -> float:
	return clampf(tree_xp_value(tree_id) / xp_needed(tree_level(tree_id)), 0.0, 1.0)

## أرقام كلية للعرض في HUD — مجموع الأشجار الخمس
func total_level() -> int:
	var s := 0
	for t in tree_levels:
		s += int(tree_levels[t])
	return s

func total_xp() -> int:
	var s := 0
	for t in tree_xp:
		for i in int(tree_levels.get(t, 0)):
			s += int(xp_needed(i))
		s += int(tree_xp_value(t))
	return s

func overall_ratio() -> float:
	if tree_xp.is_empty():
		return 0.0
	var r := 0.0
	for t in tree_xp:
		r += xp_ratio(t)
	return r / tree_xp.size()

func add_xp(tree_id: String, amount: float) -> void:
	tree_xp[tree_id] = tree_xp_value(tree_id) + amount
	var leveled := false
	while tree_xp_value(tree_id) >= xp_needed(tree_level(tree_id)):
		tree_xp[tree_id] -= xp_needed(tree_level(tree_id))
		tree_levels[tree_id] = tree_level(tree_id) + 1
		# كل مستوى يمنح نقطة فتح واحدة
		tree_levels[tree_id + "_points"] = points(tree_id) + 1
		leveled = true
		EventBus.level_up.emit(tree_id, tree_level(tree_id))
		_check_tree_gate(tree_id)
	if leveled:
		EventBus.notification.emit("ارتقاء", "شجرة " + DataDB.get_record("trees", tree_id).get("name_ar", tree_id) + " وصلت المستوى " + str(tree_level(tree_id)), "good")
		points_changed.emit(tree_id)
	EventBus.xp_gained.emit(tree_id, int(amount))

## بوابات الشجرة: عند مستويات محددة تتفتح فروع جديدة — إعلان للاعب
func _check_tree_gate(tree_id: String) -> void:
	var gates: Dictionary = DataDB.get_record("trees", tree_id).get("gates", {})
	var lvl := str(tree_level(tree_id))
	if gates.has(lvl):
		EventBus.tree_gate_opened.emit(tree_id)
		EventBus.notification.emit("تتفتح", gates[lvl], "story")

func is_unlocked(tree_id: String, node_id: String) -> bool:
	return node_id in unlocked_nodes.get(tree_id, [])

## هل لأي عقدة مفتوحة هذا التأثير؟ (تأثيرات العُقد تُقرأ من البيانات)
func has_effect(key: String) -> bool:
	for tree_id in unlocked_nodes:
		for node_id in unlocked_nodes[tree_id]:
			var eff: Dictionary = DataDB.get_record("nodes", node_id).get("effects", {})
			if eff.has(key):
				return true
	return false

## مجموع قيمة تأثير عبر كل العُقد المفتوحة (التأثيرات تتراكم)
func effect_value(key: String) -> float:
	var total := 0.0
	for tree_id in unlocked_nodes:
		for node_id in unlocked_nodes[tree_id]:
			var eff: Dictionary = DataDB.get_record("nodes", node_id).get("effects", {})
			total += float(eff.get(key, 0.0))
	return total

func can_unlock(tree_id: String, node_id: String) -> Dictionary:
	var node: Dictionary = DataDB.get_record("nodes", node_id)
	if node.is_empty():
		return {"ok": false, "reason": "عقدة غير معروفة"}
	if is_unlocked(tree_id, node_id):
		return {"ok": false, "reason": "مفتوحة مسبقاً"}
	var req_level := int(node.get("req_level", 0))
	if tree_level(tree_id) < req_level:
		return {"ok": false, "reason": "تحتاج مستوى " + str(req_level) + " في الشجرة"}
	var req_nodes: Array = node.get("req_nodes", [])
	for rn in req_nodes:
		if not is_unlocked(tree_id, rn):
			return {"ok": false, "reason": "تتطلب: " + DataDB.get_record("nodes", rn).get("name_ar", rn)}
	var req_flags: Dictionary = node.get("req_flags", {})
	for f in req_flags:
		if not bool(GameState.flag(f)):
			return {"ok": false, "reason": "شرط قصي غير محقق"}
	var req_items: Dictionary = node.get("req_items", {})
	if not InventorySystem.has_all(req_items):
		return {"ok": false, "reason": "عناصر ناقصة"}
	var cost := int(node.get("cost", 1))
	var points := int(tree_levels.get(tree_id + "_points", 1))
	if points < cost:
		return {"ok": false, "reason": "لا نقاط كافية (" + str(points) + "/" + str(cost) + ")"}
	return {"ok": true, "reason": "", "cost": cost}

func unlock(tree_id: String, node_id: String) -> bool:
	var check := can_unlock(tree_id, node_id)
	if not check.get("ok", false):
		EventBus.notification.emit("غير متاح", check.get("reason", ""), "warn")
		return false
	if not unlocked_nodes.has(tree_id):
		unlocked_nodes[tree_id] = []
	unlocked_nodes[tree_id].append(node_id)
	tree_levels[tree_id + "_points"] = int(tree_levels.get(tree_id + "_points", 1)) - int(check.get("cost", 1))
	_apply_node_effects(node_id)
	EventBus.node_unlocked.emit(tree_id, node_id)
	var node: Dictionary = DataDB.get_record("nodes", node_id)
	if node.has("opens_feature"):
		EventBus.feature_opened.emit(node["opens_feature"])
	if node.has("hint_text"):
		EventBus.hint_displayed.emit(node_id, node["hint_text"])
	points_changed.emit(tree_id)
	return true

func points(tree_id: String) -> int:
	return int(tree_levels.get(tree_id + "_points", 0))

## فتح قسري عبر مكافأة مهمة — المهمة هي المرجع، لا النقاط
func force_unlock(tree_id: String, node_id: String) -> void:
	if is_unlocked(tree_id, node_id):
		return
	if not unlocked_nodes.has(tree_id):
		unlocked_nodes[tree_id] = []
	unlocked_nodes[tree_id].append(node_id)
	_apply_node_effects(node_id)
	EventBus.node_unlocked.emit(tree_id, node_id)
	points_changed.emit(tree_id)

func spend_points_silent(tree_id: String, amount: int) -> void:
	tree_levels[tree_id + "_points"] = max(0, points(tree_id) - amount)

func _apply_node_effects(node_id: String) -> void:
	var node: Dictionary = DataDB.get_record("nodes", node_id)
	match node_id:
		"farm_soil_till":
			InventorySystem.add_tool_to_hotbar("tool_hoe")
		"farm_water_can":
			InventorySystem.add_tool_to_hotbar("tool_can")
		"farm_fertilizer":
			pass
		"herd_feed":
			pass
		"herd_inspect":
			pass
		"hunt_rod":
			InventorySystem.add_tool_to_hotbar("tool_rod")
		"hunt_night_bells":
			InventorySystem.add_tool_to_hotbar("tool_bells")
		"craft_knife":
			InventorySystem.add_tool_to_hotbar("tool_knife")
		_:
			pass
	# بعض العقد تمنح عناصر فورية
	for item in node.get("grants_items", {}):
		InventorySystem.add_item(item, int(node["grants_items"][item]))

func to_save() -> Dictionary:
	return {"tree_levels": tree_levels, "tree_xp": tree_xp, "unlocked_nodes": unlocked_nodes}

func from_save(data: Dictionary) -> void:
	tree_levels = data.get("tree_levels", {})
	tree_xp = data.get("tree_xp", {})
	unlocked_nodes = data.get("unlocked_nodes", {})
