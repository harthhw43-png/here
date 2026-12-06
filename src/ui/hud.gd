extends CanvasLayer
## HUD — نظيف للغاية في النهار؛ واجهات وضع العمق الصاخبة ليلال.
## يتضمن: أشرطة الحالة، الساعة، الأداة، عصا لمس + أزرار أندرويد،
## واجهة الصيد (الشد)، أجراس الليل، وتنقل غرف العمق.

const TouchJoystick := preload("res://src/ui/touch_joystick.gd")
const AssetDB = preload("res://src/gfx/asset_db.gd")

var energy_bar: ProgressBar
var hp_bar: ProgressBar
var xp_bar: ProgressBar
var clock_label: Label
var level_label: Label
var quest_label: Label
var tool_label: Label
var tool_icon: TextureRect

# واجهات سياقية
var fishing_panel: PanelContainer
var tension_bar: ProgressBar
var fish_hp_bar: ProgressBar
var bells_panel: PanelContainer
var bells_progress: Label
var depth_nav: VBoxContainer
var touch_root: Control

func _ready() -> void:
	layer = 10
	_build()
	EventBus.ui_mode_requested.connect(func(_m): _apply_mode())
	InventorySystem.inventory_changed.connect(func(_i, _a): _refresh_tool())
	DepthsManager.run_state_changed.connect(_refresh_depth)

func _build() -> void:
	var root := Control.new()
	root.name = "HUDRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.layout_direction = Control.LAYOUT_DIRECTION_LTR
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# أعلى يمين: الساعة والموسم
	var top_panel := UIManager.make_panel()
	top_panel.name = "ClockPanel"
	top_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_panel.offset_left = -248
	top_panel.offset_right = -10
	top_panel.offset_top = 10
	top_panel.custom_minimum_size = Vector2(238, 0)
	root.add_child(top_panel)
	var top_vb := VBoxContainer.new()
	top_panel.add_child(top_vb)
	clock_label = UIManager.make_label("اليوم 1 — 6:00 صباحاً", 17)
	top_vb.add_child(clock_label)
	var season_label := UIManager.make_label("موسم الحرث — السنة 1", 13, "info")
	top_vb.add_child(season_label)
	var money_label := UIManager.make_label("المال: 50", 13, "good")
	top_vb.add_child(money_label)
	# الخبرة والمستوى — التقدم بطيء الوتيرة فيبدو دائمًا أمام اللاعب
	level_label = UIManager.make_label("المستوى الكلي 1", 13, "accent")
	top_vb.add_child(level_label)
	xp_bar = _make_bar(Color("8a6aba"))
	xp_bar.custom_minimum_size = Vector2(200, 10)
	top_vb.add_child(xp_bar)
	# الهدف النشط — بوصلة دائمة
	quest_label = UIManager.make_label("", 12, "warn")
	quest_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top_vb.add_child(quest_label)
	QuestSystem.quests_changed.connect(_refresh_quest_line)
	ProgressionSystem.xp_gained.connect(func(_t, _a): _refresh_level_line())
	ProgressionSystem.level_up.connect(func(_t, _l): _refresh_level_line())

	# أسفل يمين: الطاقة والصحة
	var bars_panel := UIManager.make_panel()
	bars_panel.name = "BarsPanel"
	bars_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	bars_panel.offset_left = -248
	bars_panel.offset_right = -10
	bars_panel.offset_top = -116
	bars_panel.offset_bottom = -10
	bars_panel.custom_minimum_size = Vector2(238, 96)
	root.add_child(bars_panel)
	var bars_vb := VBoxContainer.new()
	bars_panel.add_child(bars_vb)
	bars_vb.add_child(UIManager.make_label("الطاقة", 13))
	energy_bar = _make_bar(Color("d8b24a"))
	bars_vb.add_child(energy_bar)
	bars_vb.add_child(UIManager.make_label("الصحة", 13))
	hp_bar = _make_bar(Color("c05a3a"))
	bars_vb.add_child(hp_bar)

	# أعلى يسار: الأداة الحالية
	var tool_panel := UIManager.make_panel()
	tool_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	tool_panel.position = Vector2(10, 10)
	tool_panel.custom_minimum_size = Vector2(190, 0)
	root.add_child(tool_panel)
	var tool_vb := VBoxContainer.new()
	tool_panel.add_child(tool_vb)
	tool_icon = TextureRect.new()
	tool_icon.custom_minimum_size = Vector2(48, 48)
	tool_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tool_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tool_vb.add_child(tool_icon)
	tool_label = UIManager.make_label("أداة: لا شيء", 15)
	tool_vb.add_child(tool_label)

	# ---------------------------------------------------------------- اللمس
	touch_root = Control.new()
	touch_root.name = "TouchRoot"
	touch_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	touch_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(touch_root)
	var joystick := TouchJoystick.new()
	joystick.name = "TouchJoystick"
	touch_root.add_child(joystick)
	_touch_button(touch_root, "دفتر", Control.PRESET_TOP_LEFT, Vector2(10, 130), func(): UIManager.toggle_journal())
	_touch_button(touch_root, "تفاعل", Control.PRESET_BOTTOM_RIGHT, Vector2(20, 24), func(): _player_call("try_interact"))
	_touch_button(touch_root, "أداة", Control.PRESET_BOTTOM_RIGHT, Vector2(20, 96), func(): _player_call("use_current_tool"))
	_touch_button(touch_root, "تبديل", Control.PRESET_BOTTOM_RIGHT, Vector2(132, 24), func(): InventorySystem.cycle_tool())
	_touch_button(touch_root, "كُل", Control.PRESET_BOTTOM_RIGHT, Vector2(132, 96), func(): _eat_food())

	# ---------------------------------------------------------------- الصيد
	fishing_panel = UIManager.make_panel()
	fishing_panel.set_anchors_preset(Control.PRESET_CENTER)
	fishing_panel.custom_minimum_size = Vector2(320, 130)
	fishing_panel.visible = false
	root.add_child(fishing_panel)
	var fish_vb := VBoxContainer.new()
	fishing_panel.add_child(fish_vb)
	fish_vb.add_child(UIManager.make_label("شدّ الخيط! ابقَ في المنطقة الآمنة", 15, "accent"))
	fish_vb.add_child(UIManager.make_label("شد الخيط", 12))
	tension_bar = _make_bar(Color("6a9aba"))
	fish_vb.add_child(tension_bar)
	fish_vb.add_child(UIManager.make_label("السمك", 12))
	fish_hp_bar = _make_bar(Color("c05a3a"))
	fish_vb.add_child(fish_hp_bar)
	var pull_btn := UIManager.make_button("اسحب!", 16)
	pull_btn.pressed.connect(func(): HuntSystem.pull(0.28))
	fish_vb.add_child(pull_btn)

	# ---------------------------------------------------------------- الأجراس
	bells_panel = UIManager.make_panel()
	bells_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bells_panel.offset_left = -170
	bells_panel.offset_right = 170
	bells_panel.offset_top = -240
	bells_panel.offset_bottom = -130
	bells_panel.custom_minimum_size = Vector2(340, 110)
	bells_panel.visible = false
	root.add_child(bells_panel)
	var bells_vb := VBoxContainer.new()
	bells_panel.add_child(bells_vb)
	bells_progress = UIManager.make_label("النمط: —", 14, "mystery")
	bells_vb.add_child(bells_progress)
	var bells_row := HBoxContainer.new()
	bells_vb.add_child(bells_row)
	for i in range(3):
		var bi := i + 1
		var bb := UIManager.make_button("جرس %d" % bi, 15)
		bb.pressed.connect(func():
			HuntSystem.night_ring(bi)
			_refresh_bells()
		)
		bells_row.add_child(bb)

	# ---------------------------------------------------------------- العمق
	depth_nav = VBoxContainer.new()
	depth_nav.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	depth_nav.offset_left = -100
	depth_nav.offset_right = 100
	depth_nav.offset_top = -90
	depth_nav.offset_bottom = -10
	root.add_child(depth_nav)

	# منزلق الزمن (اختبار الإيقاع سريعاً) — يُخفى في الإطلاق
	var time_panel := UIManager.make_panel()
	time_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	time_panel.offset_left = -28
	time_panel.offset_right = 28
	time_panel.offset_top = 10
	time_panel.offset_bottom = 58
	root.add_child(time_panel)
	var speed_btn := UIManager.make_button("⏩", 15)
	speed_btn.pressed.connect(func():
		TimeSystem.time_scale = 3.0 if TimeSystem.time_scale == 1.0 else 1.0
	)
	time_panel.add_child(speed_btn)

	_apply_mode()

func _touch_button(parent: Control, text: String, preset: int, margin: Vector2, action: Callable) -> void:
	var b := UIManager.make_button(text, 16)
	b.name = text
	b.set_anchors_preset(preset)
	b.custom_minimum_size = Vector2(96, 56)
	if preset == Control.PRESET_TOP_LEFT:
		b.offset_left = margin.x
		b.offset_top = margin.y
		b.offset_right = margin.x + 96.0
		b.offset_bottom = margin.y + 56.0
	else:
		b.offset_right = -margin.x
		b.offset_left = -margin.x - 96.0
		b.offset_bottom = -margin.y
		b.offset_top = -margin.y - 56.0
	b.pressed.connect(action)
	parent.add_child(b)

func _player_call(method: String) -> void:
	var p := get_tree().get_first_node_in_group("player")
	if p != null and p.has_method(method):
		p.call(method)

func _eat_food() -> void:
	var p := get_tree().get_first_node_in_group("player")
	if p != null and p.has_method("eat_food"):
		p.call("eat_food")

func _make_bar(bar_color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = 100
	bar.value = 100
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(200, 14)
	var sb_bg := StyleBoxFlat.new()
	sb_bg.bg_color = Color("20201a")
	sb_bg.set_corner_radius_all(4)
	var sb_fill := StyleBoxFlat.new()
	sb_fill.bg_color = bar_color
	sb_fill.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("background", sb_bg)
	bar.add_theme_stylebox_override("fill", sb_fill)
	return bar

func _process(_delta: float) -> void:
	energy_bar.value = GameState.energy_ratio() * 100.0
	hp_bar.value = (GameState.hp / maxf(GameState.hp_max, 1.0)) * 100.0
	_refresh_clock()
	_refresh_fishing()
	_refresh_bells()
	if quest_label.text == "":
		_refresh_quest_line()

func _refresh_clock() -> void:
	clock_label.text = "اليوم %d — %s" % [GameState.day, TimeSystem.clock_text()]

func _refresh_tool() -> void:
	var t := InventorySystem.selected_tool_id()
	var tool_name: String = DataDB.get_record("items", t).get("name_ar", "لا شيء") if t != "" else "لا شيء"
	tool_label.text = "أداة: " + tool_name
	tool_icon.texture = AssetDB.tex(t) if t != "" else null

## الخبرة الكلية عبر الأشجار الخمس — شريط المستوى الكلي
func _refresh_level_line() -> void:
	level_label.text = "المستوى الكلي %d — خبرة %d" % [ProgressionSystem.total_level(), ProgressionSystem.total_xp()]
	xp_bar.value = ProgressionSystem.overall_ratio() * 100.0

## الهدف النشط الأول يبقى مرئيًا دائمًا فوق الشاشة
func _refresh_quest_line() -> void:
	var txt := ""
	for quest_id in QuestSystem.active_quests:
		var lines: PackedStringArray = QuestSystem.objectives_text(quest_id).split("\n")
		if lines.size() > 0 and lines[0].strip_edges() != "":
			var qname: String = DataDB.get_record("quests", quest_id).get("name_ar", quest_id)
			txt = qname + ": " + lines[0].strip_edges()
			break
	quest_label.text = txt

func _refresh_fishing() -> void:
	var active := HuntSystem.active_fight
	fishing_panel.visible = active
	if active:
		tension_bar.value = HuntSystem.tension * 100.0
		fish_hp_bar.value = HuntSystem.fight_hp * 20.0

func _refresh_bells() -> void:
	bells_panel.visible = HuntSystem.night_active
	if HuntSystem.night_active:
		var txt := ""
		for n in HuntSystem.night_input:
			txt += str(n) + " "
		bells_progress.text = "النمط: %s (%d/%d)" % [txt, HuntSystem.night_input.size(), HuntSystem.night_pattern.size()]

func _refresh_depth() -> void:
	_clear(depth_nav)
	if not DepthsManager.in_run:
		return
	var room: Dictionary = DepthsManager.rooms.get(DepthsManager.current_room, {})
	depth_nav.add_child(UIManager.make_label("العمق — طابق %d" % DepthsManager.floor_index, 15, "danger"))
	# أزرار الغرف المجاورة
	for edge in room.get("edges", []):
		var e: Dictionary = DepthsManager.rooms.get(edge, {})
		var is_exit: bool = int(e.get("type", -1)) == int(DepthsManager.RoomType.EXIT)
		var is_well: bool = int(e.get("type", -1)) == int(DepthsManager.RoomType.WELL)
		var label := "المخرج (اشرح)" if is_exit else ("بئر" if is_well else "غرفة")
		if bool(e.get("visited", false)):
			label += " ✓"
		var b := UIManager.make_button("اذهب: " + label, 13)
		var rid: String = edge
		b.pressed.connect(func():
			DepthsManager.move_to_room(rid)
			_refresh_depth()
		)
		depth_nav.add_child(b)
	# أفعال الغرفة الحالية
	if int(room.get("type", -1)) == int(DepthsManager.RoomType.COMBAT) and not bool(room.get("cleared", false)):
		for enemy_id in room.get("content", {}).get("enemies", []):
			var e_data: Dictionary = DataDB.get_record("depth_enemies", enemy_id)
			var eid: String = enemy_id
			var fb := UIManager.make_button("قاتل: " + e_data.get("name_ar", eid), 13)
			fb.pressed.connect(func():
				DepthsManager.fight_enemy(eid)
				_refresh_depth()
			)
			depth_nav.add_child(fb)
	var room_type := int(room.get("type", -1))
	if room_type == int(DepthsManager.RoomType.WELL):
		var wb := UIManager.make_button("حصّن الغنائم", 13)
		wb.pressed.connect(func():
			DepthsManager.secure_loot()
			_refresh_depth()
		)
		depth_nav.add_child(wb)
		var rb := UIManager.make_button("اصعد إلى السطح", 13)
		rb.pressed.connect(func():
			DepthsManager.retreat()
		)
		depth_nav.add_child(rb)
	elif room_type == int(DepthsManager.RoomType.EXIT) and bool(room.get("cleared", true)):
		var db := UIManager.make_button("انزل طابقاً", 13)
		db.pressed.connect(func():
			DepthsManager.descend()
			_refresh_depth()
		)
		depth_nav.add_child(db)

func _clear(box: Node) -> void:
	for c in box.get_children():
		c.queue_free()

func _apply_mode() -> void:
	pass
