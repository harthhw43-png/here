extends CanvasLayer
## واجهة النهاية — ثلاث بطاقات مصائر، ثم نص الخاتمة.
## تظهر فقط حين يعرض EndingsSystem الاختيار.

var panel: PanelContainer
var cards_box: HBoxContainer
var final_box: VBoxContainer

func _ready() -> void:
	layer = 40
	_build()
	EventBus.ending_choice_offered.connect(_on_offer)
	EventBus.ending_chosen.connect(_on_chosen)
	EventBus.ending_chosen.connect(func(_e): AudioManager.play_sfx("ending"))

func _build() -> void:
	panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.04, 0.06, 0.97)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 30
	sb.content_margin_right = 30
	sb.content_margin_top = 24
	sb.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.visible = false
	add_child(panel)
	var vb := VBoxContainer.new()
	panel.add_child(vb)
	var title := UIManager.make_label("التسعة اكتملت. الآن اختر.", 26, "mystery")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	cards_box = HBoxContainer.new()
	cards_box.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_box.add_theme_constant_override("separation", 20)
	vb.add_child(cards_box)
	final_box = VBoxContainer.new()
	vb.add_child(final_box)

func _on_offer(endings: Array) -> void:
	for c in cards_box.get_children():
		c.queue_free()
	for e in endings:
		var card := UIManager.make_panel("panel")
		card.custom_minimum_size = Vector2(280, 0)
		var card_vb := VBoxContainer.new()
		card.add_child(card_vb)
		card_vb.add_child(UIManager.make_label(e.get("name_ar", ""), 20, "accent"))
		card_vb.add_child(UIManager.make_label(e.get("desc_ar", ""), 14))
		var note := UIManager.make_label(e.get("req_note_ar", ""), 12, "info")
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card_vb.add_child(note)
		var b := UIManager.make_button("اختر", 16)
		var eid: String = e.get("_id", "")
		b.pressed.connect(func(): EndingsSystem.choose_ending(eid))
		card_vb.add_child(card)
		card_vb.add_child(b)
		cards_box.add_child(card)
	panel.visible = true

func _on_chosen(ending_id: String) -> void:
	for c in cards_box.get_children():
		c.queue_free()
	var e: Dictionary = DataDB.get_record("endings", ending_id)
	var title := UIManager.make_label("النهاية: " + e.get("name_ar", ending_id), 26, "accent")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	final_box.add_child(title)
	var body := UIManager.make_label(e.get("epilogue_ar", ""), 17)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(760, 0)
	final_box.add_child(body)
	var thanks := UIManager.make_label("صمت الحقول — شكراً لأنك بقيت إنساناً حتى النهاية.", 14, "mystery")
	thanks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	final_box.add_child(thanks)
