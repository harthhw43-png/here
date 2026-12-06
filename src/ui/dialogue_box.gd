extends CanvasLayer
## صندوق الحوار — عربي RTL، مع خيارات قابلة للاختيار.
## الحوار أداة تحقيق: كل اختيار قد يضبط علماً قصوياً أو يفتح مهمة.

var panel: PanelContainer
var speaker_label: Label
var text_label: Label
var choices_box: VBoxContainer
var continue_hint: Label

func _ready() -> void:
	layer = 20
	_build()
	EventBus.dialogue_started.connect(_on_dialogue_started)
	EventBus.dialogue_finished.connect(func(_n, _k, _c): _hide_box())
	DialogueSystem.dialogue_ui_closed.connect(_hide_box)

func _build() -> void:
	panel = UIManager.make_panel()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 200
	panel.offset_right = -200
	panel.offset_top = -220
	panel.visible = false
	add_child(panel)
	var vb := VBoxContainer.new()
	panel.add_child(vb)
	speaker_label = UIManager.make_label("", 19, "accent")
	vb.add_child(speaker_label)
	text_label = UIManager.make_label("", 16)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.custom_minimum_size = Vector2(0, 70)
	vb.add_child(text_label)
	choices_box = VBoxContainer.new()
	vb.add_child(choices_box)
	continue_hint = UIManager.make_label("[مسافة / نقرة] — متابعة", 12, "info")
	vb.add_child(continue_hint)

func _on_dialogue_started(_npc: String, _key: String) -> void:
	panel.visible = true
	DialogueSystem.line_displayed.connect(_on_line_displayed, CONNECT_ONE_SHOT)
	# أول عرض
	if DialogueSystem.active_lines.size() > 0:
		_show_line(0)

func _on_line_displayed(speaker: String, text: String, choices: Array) -> void:
	speaker_label.text = speaker
	text_label.text = text
	_clear_choices()
	if choices.is_empty():
		continue_hint.visible = true
	else:
		continue_hint.visible = false
		for i in range(choices.size()):
			var choice: Dictionary = choices[i]
			var b := UIManager.make_button(choice.get("text", "..."), 15)
			b.pressed.connect(func(): DialogueSystem.choose(i))
			choices_box.add_child(b)

func _show_line(idx: int) -> void:
	if idx >= DialogueSystem.active_lines.size():
		DialogueSystem.advance()
		return
	var line: Dictionary = DialogueSystem.active_lines[idx]
	var speaker: String = DataDB.get_record("npcs", DialogueSystem.active_npc).get("name_ar", "")
	_on_line_displayed(speaker, line.get("text", ""), line.get("choices", []))

func _clear_choices() -> void:
	for c in choices_box.get_children():
		c.queue_free()

func _hide_box() -> void:
	panel.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if not panel.visible:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("use_tool"):
		if DialogueSystem.active_npc != "":
			var line: Dictionary = DialogueSystem.active_lines[mini(DialogueSystem.line_index, DialogueSystem.active_lines.size() - 1)]
			if line.get("choices", []).is_empty():
				DialogueSystem.advance()
			get_viewport().set_input_as_handled()
