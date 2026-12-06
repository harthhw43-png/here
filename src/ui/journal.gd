extends CanvasLayer
## الدفتر — مركز اللعبة: مهام، خريطة، اللغز (خريطة الرموز)، القطيع، المخزون.
## 5 تابات، RTL، مفتوح بـ J. هنا يتابع اللاعب اللغز الممتد والترقيات.

const AssetDB = preload("res://src/gfx/asset_db.gd")

const TABS := [
	{"id": "quests", "name": "المهام"},
	{"id": "map", "name": "الخريطة"},
	{"id": "cipher", "name": "الرموز"},
	{"id": "herd", "name": "القطيع"},
	{"id": "trees", "name": "الشجرات"},
	{"id": "items", "name": "الحقيبة"},
]

var root_panel: PanelContainer
var content_box: VBoxContainer
var tab_buttons: Dictionary = {}
var active_tab: String = "quests"

func _ready() -> void:
	layer = 30
	_build()
	EventBus.ui_mode_requested.connect(func(mode): _set_visible(mode == "journal"))
	EventBus.cipher_progress_changed.connect(func(_c, _t): if active_tab == "cipher": _render())
	QuestSystem.quests_changed.connect(func(): if active_tab == "quests": _render())
	ProgressionSystem.points_changed.connect(func(_t): if active_tab == "trees": _render())

func _build() -> void:
	root_panel = UIManager.make_panel()
	root_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_panel.offset_left = 120
	root_panel.offset_right = -120
	root_panel.offset_top = 60
	root_panel.offset_bottom = -60
	root_panel.visible = false
	add_child(root_panel)
	var vb := VBoxContainer.new()
	root_panel.add_child(vb)
	# شريط التابات
	var tabs_row := HBoxContainer.new()
	vb.add_child(tabs_row)
	for tab in TABS:
		var b := UIManager.make_button(tab["name"], 16)
		b.toggle_mode = true
		b.pressed.connect(func(): switch_tab(tab["id"]))
		tab_buttons[tab["id"]] = b
		tabs_row.add_child(b)
	# عنوان
	var title := UIManager.make_label("دفتر المزارع", 22, "accent")
	vb.add_child(title)
	content_box = VBoxContainer.new()
	content_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(content_box)
	var close_hint := UIManager.make_label("J للإغلاق", 12, "info")
	vb.add_child(close_hint)

func switch_tab(tab_id: String) -> void:
	active_tab = tab_id
	_render()

func _set_visible(v: bool) -> void:
	root_panel.visible = v
	if v:
		_render()

func _render() -> void:
	for c in content_box.get_children():
		c.queue_free()
	for tab_id in tab_buttons:
		if tab_buttons[tab_id] is Button:
			tab_buttons[tab_id].button_pressed = (tab_id == active_tab)
	match active_tab:
		"quests": _render_quests()
		"map": _render_map()
		"cipher": _render_cipher()
		"herd": _render_herd()
		"trees": _render_trees()
		"items": _render_items()

func _add_row(text: String, color_key: String = "text", size: int = 15) -> void:
	content_box.add_child(UIManager.make_label(text, size, color_key))

## ---------------------------------------------------------------- المهام
func _render_quests() -> void:
	_add_row("المهام النشطة", "accent", 18)
	if QuestSystem.active_quests.is_empty():
		_add_row("لا مهام نشطة.", "info")
	for quest_id in QuestSystem.active_quests:
		var q: Dictionary = DataDB.get_record("quests", quest_id)
		_add_row("◆ " + q.get("name_ar", quest_id), "good", 16)
		for line in QuestSystem.objectives_text(quest_id).split("\n"):
			_add_row("   " + line)
	_add_row("")
	_add_row("مهام مكتملة: %d" % QuestSystem.completed_quests.size(), "info")

## ---------------------------------------------------------------- الخريطة
func _render_map() -> void:
	_add_row("خريطة الأرض", "accent", 18)
	for region_id in DataDB.ids("regions"):
		var r: Dictionary = DataDB.get_record("regions", region_id)
		var unlocked := RegionSystem.is_unlocked(region_id)
		var here: bool = RegionSystem.current_region == region_id
		var tag := " ⟵ أنت هنا" if here else ""
		_add_row(("✦ " if unlocked else "✖ ") + r.get("name_ar", region_id) + tag, "accent" if here else ("good" if unlocked else "info"), 15)
		_add_row("   " + (r.get("desc_ar", "") if unlocked else r.get("locked_hint_ar", "مغلق.")), "info", 12)

## ---------------------------------------------------------------- اللغز
func _render_cipher() -> void:
	_add_row("رموز الأقمار التسعة", "mystery", 20)
	_add_row("فُكّك %d من 9" % CipherSystem.decoded_count(), "info", 14)
	_add_row("")
	for sid in CipherSystem.symbols:
		var s: Dictionary = CipherSystem.symbols[sid]
		var rec: Dictionary = DataDB.get_record("moon_symbols", sid)
		var color_key := "good" if s["decoded"] else ("warn" if s["discovered"] else "info")
		_add_moon_row(sid, rec, s, color_key)
		if s["discovered"] and not s["decoded"]:
			# عرض العدسات المفتوحة للاعب ليجرّبها
			var lens_buttons := HBoxContainer.new()
			content_box.add_child(lens_buttons)
			for lens_id in CipherSystem.LENSES:
				var lens: Dictionary = CipherSystem.LENSES[lens_id]
				var req_node: String = lens.get("req_node", "")
				var tree_id := _tree_of_node(req_node)
				var available: bool = ProgressionSystem.is_unlocked(tree_id, req_node)
				var b := UIManager.make_button(lens["name_ar"], 12)
				b.disabled = not available
				var sym: String = sid
				b.pressed.connect(func():
					if CipherSystem.try_decode(sym, lens_id):
						_render()
				)
				lens_buttons.add_child(b)

## صف رمز قمر: أيقونة سبرايت + اسم وتلميح (بديل نصي عند غياب الأطلس)
func _add_moon_row(sid: String, rec: Dictionary, s: Dictionary, color_key: String) -> void:
	var icon := "●" if s["decoded"] else ("◐" if s["discovered"] else "○")
	var tex := AssetDB.tex(sid) if sid.begins_with("moon_") else null
	if tex == null:
		_add_row("%s %s — %s" % [icon, rec.get("name_ar", sid), CipherSystem.symbol_hint(sid)], color_key, 14)
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	content_box.add_child(row)
	var ic := TextureRect.new()
	ic.texture = tex
	ic.custom_minimum_size = Vector2(24, 24)
	ic.stretch_mode = TextureRect.STRETCH_SCALE
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.modulate = Color(1, 1, 1, 1.0) if s["decoded"] else (Color(1, 0.9, 0.6, 0.9) if s["discovered"] else Color(0.5, 0.5, 0.5, 0.35))
	row.add_child(ic)
	var name_lbl := UIManager.make_label("%s — %s" % [rec.get("name_ar", sid), CipherSystem.symbol_hint(sid)], 14, color_key)
	row.add_child(name_lbl)

func _tree_of_node(node_id: String) -> String:
	if node_id.begins_with("farm_"): return "farm"
	if node_id.begins_with("herd_"): return "herd"
	if node_id.begins_with("hunt_"): return "hunt"
	if node_id.begins_with("depths_"): return "depths"
	if node_id.begins_with("craft_"): return "craft"
	return "farm"

## ---------------------------------------------------------------- القطيع
func _render_herd() -> void:
	_add_row("القطيع", "accent", 18)
	if AnimalSystem.animals.is_empty():
		_add_row("لا حيوانات بعد. ابدأ بدجاجة من القرية.", "info")
	for id in AnimalSystem.animals:
		var a: Dictionary = AnimalSystem.animals[id]
		var sp: Dictionary = DataDB.get_record("animals", a["species"])
		var line := "%s (%s) — مزاج: %s" % [a.get("name_ar", id), sp.get("name_ar", a["species"]), AnimalSystem.mood_text(id)]
		_add_row(line, "text", 15)
		var genes: Dictionary = a.get("genes", {})
		if not genes.is_empty():
			var gene_txt := ""
			for g in genes:
				gene_txt += "%s:%s " % [g, str(genes[g])]
			_add_row("   جينات: " + gene_txt, "info", 12)

## ---------------------------------------------------------------- الشجرات
func _render_trees() -> void:
	_add_row("أشجار التقدم", "accent", 18)
	for tree_id in DataDB.ids("trees"):
		var t: Dictionary = DataDB.get_record("trees", tree_id)
		_add_row("◆ %s — مستوى %d (نقاط: %d)" % [t.get("name_ar", tree_id), ProgressionSystem.tree_level(tree_id), ProgressionSystem.points(tree_id)], "good", 15)
		for node_id in DataDB.ids("nodes"):
			var n: Dictionary = DataDB.get_record("nodes", node_id)
			if n.get("tree", "") != tree_id:
				continue
			var unlocked := ProgressionSystem.is_unlocked(tree_id, node_id)
			var check := ProgressionSystem.can_unlock(tree_id, node_id)
			var icon := "✔" if unlocked else ("⚡" if check.get("ok", false) else "·")
			var color_key := "good" if unlocked else ("warn" if check.get("ok", false) else "info")
			_add_row("   %s %s" % [icon, n.get("name_ar", node_id)], color_key, 13)
			if not unlocked and check.get("ok", false):
				var b := UIManager.make_button("افتح", 12)
				var tree: String = tree_id
				var node: String = node_id
				b.pressed.connect(func():
					ProgressionSystem.unlock(tree, node)
					_render()
				)
				content_box.add_child(b)
			elif not unlocked:
				_add_row("      " + check.get("reason", ""), "info", 11)

## ---------------------------------------------------------------- الحقيبة
func _render_items() -> void:
	_add_row("الحقيبة", "accent", 18)
	if InventorySystem.items.is_empty():
		_add_row("فارغة.", "info")
	for item_id in InventorySystem.items:
		var item: Dictionary = DataDB.get_record("items", item_id)
		_add_row("• %s ×%d" % [item.get("name_ar", item_id), InventorySystem.count(item_id)], "text", 14)
	_add_row("")
	_add_row("المال: %d" % GameState.money, "good", 15)
	_add_row("الفصل القصوي: %d" % GameState.chapter, "mystery", 14)
