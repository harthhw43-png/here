extends CanvasLayer
## شاشة العنوان — أول ما يقابلها اللاعب: هوية اللعبة وخيار المتابعة أو البداية.
## درس M12: مراسي صريحة + LTR على الجذر (النص يبقى RTL عبر make_label/make_button).

signal title_closed

var root: Control

func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	get_tree().paused = true

func _build() -> void:
	root = Control.new()
	root.name = "TitleRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.layout_direction = Control.LAYOUT_DIRECTION_LTR
	add_child(root)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("10160e")
	root.add_child(bg)

	var moon_row := UIManager.make_label("✦　✦　✦　✦　✦　✦　✦　✦　✦", 18, "accent")
	moon_row.set_anchors_preset(Control.PRESET_CENTER_TOP)
	moon_row.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	moon_row.offset_left = -160
	moon_row.offset_right = 160
	moon_row.offset_top = 90
	moon_row.offset_bottom = 122
	root.add_child(moon_row)

	var title := UIManager.make_label("صمت الحقول", 52, "text")
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.offset_left = -260
	title.offset_right = 260
	title.offset_top = 150
	title.offset_bottom = 230
	root.add_child(title)

	var sub := UIManager.make_label("حيث صمتت الحقول... لا يبقى كثير منا", 20, "mystery")
	sub.set_anchors_preset(Control.PRESET_CENTER_TOP)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.offset_left = -260
	sub.offset_right = 260
	sub.offset_top = 240
	sub.offset_bottom = 280
	root.add_child(sub)

	var hint := UIManager.make_label("لغز الأقمار التسع يبدأ من أول حقل تزرعه", 15, "warn")
	hint.set_anchors_preset(Control.PRESET_CENTER_TOP)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.offset_left = -260
	hint.offset_right = 260
	hint.offset_top = 292
	hint.offset_bottom = 322
	root.add_child(hint)

	var continue_btn := UIManager.make_button("متابعة", 22)
	continue_btn.name = "ContinueButton"
	continue_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	continue_btn.offset_left = -110
	continue_btn.offset_right = 110
	continue_btn.offset_top = -240
	continue_btn.offset_bottom = -176
	continue_btn.disabled = not SaveSystem.has_any_save()
	continue_btn.pressed.connect(_on_continue)
	root.add_child(continue_btn)

	var new_btn := UIManager.make_button("لعبة جديدة", 22)
	new_btn.name = "NewGameButton"
	new_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	new_btn.offset_left = -110
	new_btn.offset_right = 110
	new_btn.offset_top = -160
	new_btn.offset_bottom = -96
	new_btn.pressed.connect(_on_new_game)
	root.add_child(new_btn)

	var foot := UIManager.make_label("امسك هاتفك عموديًا — العصا يسارًا والفعل يمينًا", 13, "info")
	foot.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.offset_left = -260
	foot.offset_right = 260
	foot.offset_top = -60
	foot.offset_bottom = -34
	root.add_child(foot)

func _on_continue() -> void:
	var slot := 1 if SaveSystem.slot_exists(1) else SaveSystem.AUTO_SLOT
	SaveSystem.load_game(slot)
	_close()

func _on_new_game() -> void:
	SaveSystem.delete_slot(1)
	SaveSystem.delete_slot(SaveSystem.AUTO_SLOT)
	GameState.story_flags.erase("tutorial_done")
	_close()

func _close() -> void:
	get_tree().paused = false
	title_closed.emit()
	queue_free()
