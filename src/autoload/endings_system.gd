extends Node
## نظام النهايات — أربعة مصائر في ختام القصة.
## لا يُعرض الاختيار تلقائيًا عند فصلٍ بعينه؛ بل عند التفاعل مع مذبح قلب الصمت
## بعد بلوغ الفصل السابع (علم new_silence) — لحظة القرار الأخير.
## نهاية «التصريح الثامن» تُفتح فقط لمن سمع الشاهد واتخذ قراره (witness_decision_made).

func _ready() -> void:
	EventBus.chapter_advanced.connect(_on_chapter_advanced)

func _on_chapter_advanced(ch: int) -> void:
	if ch == 7 and GameState.ending_id == "":
		EventBus.notification.emit("مذبح القلب", "القلب ينبض عند مركز منطقته. القرار الأخير يُتَّخذ هناك.", "mystery")

func offer_finale() -> void:
	if GameState.ending_id != "":
		return
	var endings: Array = []
	for e in DataDB.table("endings").values():
		var rf: String = str(e.get("req_flag", ""))
		if rf != "" and not bool(GameState.flag(rf)):
			continue
		endings.append(e)
	if endings.is_empty():
		return
	endings.sort_custom(func(a, b): return int(a.get("order", 0)) < int(b.get("order", 0)))
	EventBus.ending_choice_offered.emit(endings)

func choose_ending(ending_id: String) -> void:
	var e: Dictionary = DataDB.get_record("endings", ending_id)
	if e.is_empty():
		return
	GameState.ending_id = ending_id
	GameState.set_flag("game_finished", true)
	SaveSystem.save_game(SaveSystem.AUTO_SLOT)
	EventBus.ending_chosen.emit(ending_id)
	EventBus.notification.emit("النهاية: " + e.get("name_ar", ending_id), e.get("epilogue_ar", ""), "story")

func current_ending() -> Dictionary:
	return DataDB.get_record("endings", GameState.ending_id)
