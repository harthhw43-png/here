extends CanvasLayer
## درس اللمس للمرة الأولى — يظهر بعد شاشة العنوان إذا لم يكتمل من قبل،
## ويُغلق تلقائيًا مع أول تحرّك بالعصا أو بزر «فهمت!».

const TouchJoystick := preload("res://src/ui/touch_joystick.gd")

var root: Control

func _ready() -> void:
	layer = 30
	if GameState.flag("tutorial_done"):
		queue_free()
		return
	_build()

func _build() -> void:
	root = Control.new()
	root.name = "TutorialRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.layout_direction = Control.LAYOUT_DIRECTION_LTR
	add_child(root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.08, 0.04, 0.45)
	root.add_child(dim)

	var move_hint := UIManager.make_label("⬅ اسحب العصا أسفل اليسار للتحرك", 19, "text")
	move_hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	move_hint.offset_left = 24
	move_hint.offset_right = 300
	move_hint.offset_top = -230
	move_hint.offset_bottom = -190
	root.add_child(move_hint)

	var act_hint := UIManager.make_label("تفاعل / أداة / تبديل / كُل ⬅ أسفل اليمين", 19, "text")
	act_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	act_hint.offset_left = -320
	act_hint.offset_right = -24
	act_hint.offset_top = -230
	act_hint.offset_bottom = -190
	root.add_child(act_hint)

	var journal_hint := UIManager.make_label("دفتر: أهدافك ولغز الأقمار التسع ⬅ أعلى اليسار", 15, "info")
	journal_hint.set_anchors_preset(Control.PRESET_TOP_LEFT)
	journal_hint.offset_left = 24
	journal_hint.offset_right = 320
	journal_hint.offset_top = 195
	journal_hint.offset_bottom = 225
	root.add_child(journal_hint)

	var ok := UIManager.make_button("فهمت!", 20)
	ok.name = "TutorialDismiss"
	ok.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	ok.offset_left = -80
	ok.offset_right = 80
	ok.offset_top = -320
	ok.offset_bottom = -260
	ok.pressed.connect(dismiss)
	root.add_child(ok)

func _process(_delta: float) -> void:
	if TouchJoystick.vector.length() > 0.3:
		dismiss()

func dismiss() -> void:
	GameState.set_flag("tutorial_done")
	set_process(false)
	queue_free()
