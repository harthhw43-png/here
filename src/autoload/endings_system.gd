extends Node
## نظام النهايات — ثلاثة مصائر في الفصل الرابع.
## يُعرض الاختيار حين يبدأ الفصل 5 (بعد اكتمال التسعة وصنع المنجل القمري).
## الاختيار يُسجَّل في GameState.ending_id — وتعرض الواجهة نص النهاية.

func _ready() -> void:
	EventBus.chapter_advanced.connect(_on_chapter_advanced)

func _on_chapter_advanced(ch: int) -> void:
	if ch == 5 and GameState.ending_id == "":
		var endings: Array = DataDB.table("endings").values()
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
