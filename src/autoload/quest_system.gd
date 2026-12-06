extends Node
## نظام المهام — مهام مبنية على بيانات، كل مهمة أهداف ذات عدّادات وشروط.
## المهام ليست قائمة جانبية: هي هيكل الإيقاع البطيء. كل مهمة تفتح قدرة أو رمزاً.

signal quests_changed()

var active_quests: Dictionary = {}   # quest_id -> { objectives: {obj_id: progress}, state: String }
var completed_quests: Array[String] = []

func _ready() -> void:
	_event_links()

## الحبكة التنفيذية: كل هدف مهمة مربوط بحدث لعب عبر بيانات المهمة.
## صيغة الربط: "اسم_الإشارة" أو "اسم_الإشارة:معامل"
func _event_links() -> void:
	EventBus.soil_tilled.connect(func(_c): _route_event("soil_tilled"))
	EventBus.crop_planted.connect(func(_c, _i): _route_event("crop_planted"))
	EventBus.crop_harvested.connect(func(_c, _i, _y): _route_event("crop_harvested"))
	EventBus.animal_fed.connect(func(_a): _route_event("animal_fed"))
	EventBus.egg_laid.connect(func(_a, _e): _route_event("egg_laid"))
	EventBus.item_gained.connect(func(item_id, _a): _route_event("item_gained:" + item_id))
	EventBus.lore_page_found.connect(func(page_id): _route_event("lore_page_found:" + page_id))
	EventBus.node_unlocked.connect(func(_t, node_id): _route_event("node_unlocked:" + node_id))
	EventBus.cipher_complete.connect(func(): _route_event("cipher_complete"))
	EventBus.depth_run_started.connect(func(_f, _s): _route_event("depth_run_started"))
	EventBus.depth_floor_reached.connect(func(f: int): _route_event("depth_floor:" + str(f)))
	EventBus.moon_fragment_decoded.connect(func(symbol_id, _l): _route_event("moon_decoded:" + symbol_id))
	EventBus.region_changed.connect(func(region_id): _route_event("region:" + region_id))
	EventBus.enemy_defeated.connect(func(enemy_id): _route_event("enemy_defeated:" + enemy_id))

func _route_event(event_key: String) -> void:
	for quest_id in active_quests:
		var q: Dictionary = DataDB.get_record("quests", quest_id)
		for obj_id in q.get("objectives", {}):
			var obj: Dictionary = q["objectives"][obj_id]
			var obj_event: String = obj.get("event", "")
			if obj_event == "":
				continue
			if obj_event == event_key:
				progress_quest(quest_id, obj_id, 1)
			elif obj_event.ends_with(":*") and event_key.begins_with(obj_event.trim_suffix("*")):
				progress_quest(quest_id, obj_id, 1)
			elif obj_event.begins_with("depth_floor:") and event_key.begins_with("depth_floor:"):
				if int(event_key.split(":")[1]) >= int(obj_event.split(":")[1]):
					progress_quest(quest_id, obj_id, 1)

func start_quest(quest_id: String) -> void:
	if active_quests.has(quest_id) or quest_id in completed_quests:
		return
	var q: Dictionary = DataDB.get_record("quests", quest_id)
	if q.is_empty():
		push_warning("QuestSystem: مهمة غير معروفة " + quest_id)
		return
	active_quests[quest_id] = {"objectives": {}, "state": "active"}
	for obj_id in q.get("objectives", {}):
		active_quests[quest_id]["objectives"][obj_id] = 0
	EventBus.quest_started.emit(quest_id)
	quests_changed.emit()

func is_active(quest_id: String) -> bool:
	return active_quests.has(quest_id)

func is_completed(quest_id: String) -> bool:
	return quest_id in completed_quests

## تحديث هدف مهمة — يُنادى من الأنظمة (الحصاد، البيض، العمق، الرموز...)
func progress_quest(quest_id: String, objective_id: String, amount: int = 1) -> void:
	if not active_quests.has(quest_id):
		return
	var q: Dictionary = DataDB.get_record("quests", quest_id)
	var obj: Dictionary = q.get("objectives", {}).get(objective_id, {})
	var needed := int(obj.get("count", 1))
	var aq: Dictionary = active_quests[quest_id]
	aq["objectives"][objective_id] = min(int(aq["objectives"].get(objective_id, 0)) + amount, needed)
	EventBus.quest_objective_progress.emit(quest_id, objective_id, int(aq["objectives"][objective_id]))
	_check_completion(quest_id)
	quests_changed.emit()

func _check_completion(quest_id: String) -> void:
	var q: Dictionary = DataDB.get_record("quests", quest_id)
	var aq: Dictionary = active_quests.get(quest_id, {})
	for obj_id in q.get("objectives", {}):
		if int(aq.get("objectives", {}).get(obj_id, 0)) < int(q["objectives"][obj_id].get("count", 1)):
			return
	complete_quest(quest_id)

func complete_quest(quest_id: String) -> void:
	if not active_quests.has(quest_id):
		return
	var q: Dictionary = DataDB.get_record("quests", quest_id)
	var rewards: Dictionary = q.get("rewards", {})
	for item in rewards.get("items", {}):
		InventorySystem.add_item(item, int(rewards["items"][item]))
	for tree_id in rewards.get("xp", {}):
		ProgressionSystem.add_xp(tree_id, float(rewards["xp"][tree_id]))
	if rewards.has("money"):
		GameState.money += int(rewards["money"])
	for f in rewards.get("flags", {}):
		GameState.set_flag(f, rewards["flags"][f])
	if rewards.has("unlock_node"):
		var node_id: String = rewards["unlock_node"]
		var tree_id := _tree_of_node(node_id)
		ProgressionSystem.force_unlock(tree_id, node_id)
	if rewards.has("advance_chapter"):
		DialogueSystem.advance_chapter(int(rewards["advance_chapter"]))
	if rewards.has("weapon"):
		var weapon_id: String = rewards["weapon"]
		DepthsManager.equip_weapon(weapon_id)
		EventBus.notification.emit("سلاح جديد", DataDB.get_record("weapons", weapon_id).get("name_ar", weapon_id), "good")
	active_quests.erase(quest_id)
	completed_quests.append(quest_id)
	EventBus.quest_completed.emit(quest_id, rewards)
	EventBus.notification.emit("اكتملت مهمة", q.get("name_ar", quest_id), "good")
	quests_changed.emit()

func _tree_of_node(node_id: String) -> String:
	if node_id.begins_with("farm_"): return "farm"
	if node_id.begins_with("herd_"): return "herd"
	if node_id.begins_with("hunt_"): return "hunt"
	if node_id.begins_with("depths_"): return "depths"
	if node_id.begins_with("craft_"): return "craft"
	return "farm"

func objectives_text(quest_id: String) -> String:
	var q: Dictionary = DataDB.get_record("quests", quest_id)
	var out := ""
	for obj_id in q.get("objectives", {}):
		var obj: Dictionary = q["objectives"][obj_id]
		var have := int(active_quests.get(quest_id, {}).get("objectives", {}).get(obj_id, 0))
		var need := int(obj.get("count", 1))
		out += "%s (%d/%d)\n" % [obj.get("text_ar", obj_id), have, need]
	return out.strip_edges()

func to_save() -> Dictionary:
	var completed: Array = []
	for q in completed_quests:
		completed.append(q)
	return {"active_quests": active_quests, "completed_quests": completed}

func from_save(data: Dictionary) -> void:
	active_quests = data.get("active_quests", {})
	completed_quests = []
	for q in data.get("completed_quests", []):
		completed_quests.append(String(q))
	quests_changed.emit()
