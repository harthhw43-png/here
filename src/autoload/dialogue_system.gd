extends Node
## نظام الحوار — عربي بالكامل، مع محرك شروط.
## كل NPC له حالات حوار متعددة، تُختار حسب: الفصل، الأعلام، الزيارات، الوقت.
## الحوار أداة تحقيق — ليس زخرفة. كل سطر قد يحمل معلومة للغز.

signal line_displayed(speaker: String, text: String, choices: Array)
signal dialogue_ui_closed()

var active_npc: String = ""
var active_key: String = ""
var active_lines: Array = []
var line_index: int = 0
var pending_choice: int = -1
var visit_counts: Dictionary = {}   # npc_id -> int

## نقطة الدخول: محرك اختيار الحوار المناسب للـ NPC في اللحظة الحالية
func talk(npc_id: String) -> void:
	var npc: Dictionary = DataDB.get_record("npcs", npc_id)
	if npc.is_empty():
		return
	visit_counts[npc_id] = int(visit_counts.get(npc_id, 0)) + 1
	var key := _select_dialogue_key(npc_id, npc)
	if key == "":
		return
	var dlg: Dictionary = DataDB.get_record("dialogues", key)
	if dlg.is_empty():
		return
	active_npc = npc_id
	active_key = key
	active_lines = dlg.get("lines", [])
	line_index = 0
	pending_choice = -1
	EventBus.dialogue_started.emit(npc_id, key)
	_present_current()

func _select_dialogue_key(npc_id: String, npc: Dictionary) -> String:
	# مرشحات مرتبة: أعلى أولوية = أخص شرط
	var candidates: Array = []
	for entry in npc.get("dialogue_entries", []):
		if _entry_condition_met(entry):
			candidates.append(entry)
	# الأولوية: الأعلى رقمياً
	candidates.sort_custom(func(a, b): return int(a.get("priority", 0)) > int(b.get("priority", 0)))
	if candidates.is_empty():
		return ""
	return candidates[0].get("dialogue_id", "")

func _entry_condition_met(entry: Dictionary) -> bool:
	if entry.has("min_chapter") and GameState.chapter < int(entry["min_chapter"]):
		return false
	if entry.has("max_chapter") and GameState.chapter > int(entry["max_chapter"]):
		return false
	for f in entry.get("req_flags", {}):
		var need = entry["req_flags"][f]
		var have = GameState.flag(f)
		if need is bool:
			if bool(have) != bool(need): return false
		elif need is int:
			if GameState.flag_int(f) < int(need): return false
	if entry.has("min_visits") and int(visit_counts.get(active_npc, 0)) < int(entry["min_visits"]):
		return false
	if entry.has("phase") and entry["phase"] != TimeSystem.phase:
		return false
	return true

func _present_current() -> void:
	if line_index >= active_lines.size():
		_finish()
		return
	var line: Dictionary = active_lines[line_index]
	var speaker: String = DataDB.get_record("npcs", active_npc).get("name_ar", active_npc)
	var text: String = line.get("text", "")
	var choices: Array = line.get("choices", [])
	line_displayed.emit(speaker, text, choices)

func advance() -> void:
	if active_npc == "":
		return
	line_index += 1
	_present_current()

func choose(choice_index: int) -> void:
	if active_npc == "" or line_index >= active_lines.size():
		return
	var line: Dictionary = active_lines[line_index]
	var choices: Array = line.get("choices", [])
	if choice_index < 0 or choice_index >= choices.size():
		return
	var choice: Dictionary = choices[choice_index]
	pending_choice = choice_index
	# آثار الاختيار: أعلام، عناصر، مهام
	for f in choice.get("set_flags", {}):
		GameState.set_flag(f, choice["set_flags"][f])
	for item in choice.get("give_items", {}):
		InventorySystem.add_item(item, int(choice["give_items"][item]))
	if choice.has("set_chapter"):
		advance_chapter(int(choice["set_chapter"]))
	if choice.has("start_quest"):
		QuestSystem.start_quest(choice["start_quest"])
	if choice.has("hint_id") and choice.has("hint_text"):
		EventBus.hint_displayed.emit(choice["hint_id"], choice["hint_text"])
	advance()

func _finish() -> void:
	var npc := active_npc
	var key := active_key
	active_npc = ""
	active_lines = []
	EventBus.dialogue_finished.emit(npc, key, pending_choice)
	dialogue_ui_closed.emit()

## تقدّم الفصول — لا يحدث إلا عبر لحظات قصوية محددة (اختيارات/مهام)
func advance_chapter(ch: int) -> void:
	if ch <= GameState.chapter:
		return
	GameState.chapter = ch
	GameState.set_flag("chapter_" + str(ch), true)
	EventBus.chapter_advanced.emit(ch)
	_on_chapter_entered(ch)

func _on_chapter_entered(ch: int) -> void:
	match ch:
		1:
			EventBus.notification.emit("الفصل الأول: الظاهر", "كل شيء يبدو طبيعياً. تقريباً.", "story")
			QuestSystem.start_quest("q_first_egg")
		2:
			EventBus.notification.emit("الفصل الثاني: التشقق", "الجيران يردون بنفس العبارات. الحيوانات تلاحظ.", "story")
			GameState.set_flag("village_gate_open", true)
			GameState.set_flag("well_echo_ready", true)
			QuestSystem.start_quest("q_well_records")
		3:
			EventBus.notification.emit("الفصل الثالث: الحقيقة", "المنشأة أسفل العمق تنتظرك.", "story")
			GameState.set_flag("facility_gate_open", true)
			QuestSystem.start_quest("q_sixth_farmer")
		4:
			EventBus.notification.emit("الفصل الرابع: الاختيار", "أنت تعرف الآن. ماذا ستفعل؟", "story")
			QuestSystem.start_quest("q_final_choice")
			QuestSystem.start_quest("q_heart_key")
		5:
			EventBus.notification.emit("الفصل الخامس: القلب", "بوابة جديدة فُتحت وراء القمم. الأرض تنبض هناك.", "story")
			QuestSystem.start_quest("q_heart_walk")
		6:
			EventBus.notification.emit("الفصل السادس: الحصاد الثاني", "الشاهد يريد أن يخبرك بالباقي.", "story")
			QuestSystem.start_quest("q_last_truth")
		7:
			EventBus.notification.emit("الفصل السابع: الصمت الجديد", "أنت تعرف كل شيء الآن. ما تبقى ليس معرفة — إنه قرار.", "mystery")
			GameState.set_flag("new_silence", true)

func to_save() -> Dictionary:
	return {"visit_counts": visit_counts}

func from_save(data: Dictionary) -> void:
	visit_counts = data.get("visit_counts", {})
