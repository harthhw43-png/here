extends Node
## نظام المهام — مهام مبنية على بيانات، كل مهمة أهداف ذات عدّادات وشروط.
## المهام ليست قائمة جانبية: هي هيكل الإيقاع البطيء. كل مهمة تفتح قدرة أو رمزاً.

signal quests_changed()

var active_quests: Dictionary = {}   # quest_id -> { objectives: {obj_id: progress}, state: String }
var completed_quests: Array[String] = []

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
		if not ProgressionSystem.is_unlocked(tree_id, node_id):
			ProgressionSystem.unlock(tree_id, node_id)
	if rewards.has("advance_chapter"):
		DialogueSystem.advance_chapter(int(rewards["advance_chapter"]))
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
