extends CanvasLayer
## HUD — نظيف للغاية: طاقة، صحة، ساعة/موسم، أداة حالية، أزرار لمس.
## يتبدل كلياً بين وضعي النهار والعمق.

var energy_bar: ProgressBar
var hp_bar: ProgressBar
var clock_label: Label
var tool_label: Label
var depth_panel: Control
var mode_label: Label

func _ready() -> void:
	layer = 10
	_build()
	EventBus.ui_mode_requested.connect(func(_m): _apply_mode())
	EventBus.day_started.connect(func(_d, _s): _refresh_clock())
	TimeSystem.clock_changed.connect(func(_h): _refresh_clock())
	InventorySystem.inventory_changed.connect(func(_i, _a): _refresh_tool())
	DepthsManager.run_state_changed.connect(_refresh_depth)

func _build() -> void:
	var root := Control.new()
	root.name = "HUDRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# أعلى يمين: الساعة والموسم (RTL)
	var top_panel := UIManager.make_panel()
	top_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_panel.position = Vector2(-240, 10)
	top_panel.custom_minimum_size = Vector2(228, 0)
	root.add_child(top_panel)
	var top_vb := VBoxContainer.new()
	top_panel.add_child(top_vb)
	clock_label = UIManager.make_label("اليوم 1 — 6:00 صباحاً", 17)
	top_vb.add_child(clock_label)
	var season_label := UIManager.make_label("موسم الحرث — السنة 1", 13, "info")
	season_label.name = "SeasonLabel"
	top_vb.add_child(season_label)

	# أسفل يمين: الطاقة والصحة
	var bars_panel := UIManager.make_panel()
	bars_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	bars_panel.position = Vector2(-240, -110)
	bars_panel.custom_minimum_size = Vector2(228, 90)
	root.add_child(bars_panel)
	var bars_vb := VBoxContainer.new()
	bars_panel.add_child(bars_vb)
	energy_bar = _make_bar(Color("d8b24a"))
	hp_bar = _make_bar(Color("c05a3a"))
	bars_vb.add_child(UIManager.make_label("الطاقة", 13))
	bars_vb.add_child(energy_bar)
	bars_vb.add_child(UIManager.make_label("الصحة", 13))
	bars_vb.add_child(hp_bar)

	# أسفل يسار: الأداة الحالية
	var tool_panel := UIManager.make_panel()
	tool_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	tool_panel.position = Vector2(10, -60)
	tool_panel.custom_minimum_size = Vector2(180, 0)
	root.add_child(tool_panel)
	var tool_vb := VBoxContainer.new()
	tool_panel.add_child(tool_vb)
	tool_label = UIManager.make_label("أداة: لا شيء", 15)
	tool_vb.add_child(tool_label)
	var hint := UIManager.make_label("Q للتبديل — مسافة للاستخدام", 11, "info")
	tool_vb.add_child(hint)

	# أزرار لمس (أندرويد)
	_add_touch_button(root, "دفتر", Vector2(10, 10), func(): UIManager.toggle_journal())

	# لوحة العمق — تظهر فقط أثناء التشغيلة
	depth_panel = Control.new()
	depth_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	depth_panel.visible = false
	root.add_child(depth_panel)
	var depth_vb := VBoxContainer.new()
	depth_vb.set_anchors_preset(Control.PRESET_TOP_LEFT)
	depth_vb.position = Vector2(10, 60)
	depth_panel.add_child(depth_vb)
	mode_label = UIManager.make_label("", 16, "danger")
	depth_vb.add_child(mode_label)
	var depth_hint := UIManager.make_label("العمق — طابق 1", 13, "mystery")
	depth_vb.add_child(depth_hint)

	_apply_mode()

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

func _add_touch_button(parent: Control, text: String, pos: Vector2, action: Callable) -> void:
	var b := UIManager.make_button(text, 15)
	b.position = pos
	b.pressed.connect(action)
	parent.add_child(b)

func _process(_delta: float) -> void:
	energy_bar.value = GameState.energy_ratio() * 100.0
	hp_bar.value = (GameState.hp / maxf(GameState.hp_max, 1.0)) * 100.0
	_refresh_clock()

func _refresh_clock() -> void:
	clock_label.text = "اليوم %d — %s" % [GameState.day, TimeSystem.clock_text()]
	var season_label := clock_label.get_parent().get_node_or_null("SeasonLabel")
	if season_label is Label:
		season_label.text = "موسم %s — السنة %d" % [GameState.season, GameState.year]

func _refresh_tool() -> void:
	var t := InventorySystem.selected_tool_id()
	var tool_name: String = DataDB.get_record("items", t).get("name_ar", "لا شيء") if t != "" else "لا شيء"
	tool_label.text = "أداة: " + tool_name

func _refresh_depth() -> void:
	if depth_panel == null:
		return
	depth_panel.visible = DepthsManager.in_run
	if DepthsManager.in_run:
		mode_label.text = "العمق — طابق %d" % DepthsManager.floor_index

func _apply_mode() -> void:
	# الهوية البصرية للانقسام: في العمق يتغير لون خلفية HUD
	var c := UIManager.theme_color("panel")
	# الأشرطة تتلون حسب الوضع — يكفي تغيير قيم البارز هنا
	pass
