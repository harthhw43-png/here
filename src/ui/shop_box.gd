extends CanvasLayer
## واجهة المتجر — شراء وبيع. الأسعار من items.json، مخزون يومي محدود.
## التوسع: إضافة بضاعة = سطر في shop_stock.json، بلا كود.

var panel: PanelContainer
var buy_list: VBoxContainer
var sell_list: VBoxContainer
var money_label: Label
var mode_tab: String = "buy"
var daily_stock: Dictionary = {}   # item_id -> remaining today
var last_stock_day: int = -1

func _ready() -> void:
	layer = 25
	_build()
	EventBus.day_started.connect(func(_d, _s): _reset_stock())

func open_shop() -> void:
	open()

func _reset_stock() -> void:
	daily_stock = {}
	last_stock_day = GameState.day

func _build() -> void:
	panel = UIManager.make_panel()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(560, 460)
	panel.visible = false
	add_child(panel)
	var vb := VBoxContainer.new()
	panel.add_child(vb)
	var header := HBoxContainer.new()
	vb.add_child(header)
	money_label = UIManager.make_label("المال: 0", 17, "good")
	money_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(money_label)
	var buy_btn := UIManager.make_button("شراء", 16)
	buy_btn.toggle_mode = true
	buy_btn.pressed.connect(func(): _switch_tab("buy"))
	header.add_child(buy_btn)
	var sell_btn := UIManager.make_button("بيع", 16)
	sell_btn.toggle_mode = true
	sell_btn.pressed.connect(func(): _switch_tab("sell"))
	header.add_child(sell_btn)
	var close_btn := UIManager.make_button("إغلاق", 14)
	close_btn.pressed.connect(close)
	header.add_child(close_btn)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	buy_list = VBoxContainer.new()
	sell_list = VBoxContainer.new()
	content.add_child(buy_list)
	content.add_child(sell_list)

func open() -> void:
	panel.visible = true
	_switch_tab("buy")

func close() -> void:
	panel.visible = false

func _stock_data() -> Dictionary:
	return DataDB.get_record("shop_stock", "village_shop")

func _switch_tab(tab: String) -> void:
	mode_tab = tab
	money_label.text = "المال: %d" % GameState.money
	_render_buy()
	_render_sell()

func _render_buy() -> void:
	_clear(buy_list)
	if mode_tab != "buy":
		return
	var stock: Dictionary = _stock_data()
	if daily_stock.is_empty() or last_stock_day != GameState.day:
		_reset_stock()
	for item_id in stock.get("stock", {}):
		var entry: Dictionary = stock["stock"][item_id]
		var item: Dictionary = DataDB.get_record("items", item_id)
		if item.is_empty():
			continue
		if entry.has("req_flag") and not bool(GameState.flag(entry["req_flag"])):
			continue
		var remaining: int
		if daily_stock.has(item_id):
			remaining = daily_stock[item_id]
		else:
			remaining = int(entry.get("daily", -1))
			daily_stock[item_id] = remaining
		if remaining == 0:
			buy_list.add_child(UIManager.make_label("نفد اليوم: " + item.get("name_ar", item_id), 14, "info"))
			continue
		var price := int(item.get("price", 10))
		var row := HBoxContainer.new()
		var lbl := UIManager.make_label("%s — %d" % [item.get("name_ar", item_id), price], 15)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)
		var b := UIManager.make_button("اشترِ", 13)
		b.disabled = GameState.money < price
		var iid: String = item_id
		b.pressed.connect(func(): _buy(iid, price))
		row.add_child(b)
		if remaining > 0:
			row.add_child(UIManager.make_label("×%d" % remaining, 12, "info"))
		buy_list.add_child(row)

func _buy(item_id: String, price: int) -> void:
	if GameState.money < price:
		return
	AudioManager.play_sfx("coin")
	GameState.money -= price
	InventorySystem.add_item(item_id, 1)
	if daily_stock.has(item_id) and daily_stock[item_id] > 0:
		daily_stock[item_id] -= 1
	_switch_tab(mode_tab)

func _render_sell() -> void:
	_clear(sell_list)
	if mode_tab != "sell":
		return
	for item_id in InventorySystem.items:
		var item: Dictionary = DataDB.get_record("items", item_id)
		var price := int(float(item.get("price", 5)) * 0.6)
		if price <= 0:
			continue
		var row := HBoxContainer.new()
		var lbl := UIManager.make_label("%s ×%d — %d للوحدة" % [item.get("name_ar", item_id), InventorySystem.count(item_id), price], 15)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)
		var b := UIManager.make_button("بِع واحدة", 13)
		var iid2: String = item_id
		b.pressed.connect(func(): _sell(iid2, price))
		row.add_child(b)
		sell_list.add_child(row)

func _sell(item_id: String, price: int) -> void:
	if InventorySystem.remove_item(item_id, 1):
		AudioManager.play_sfx("coin")
		GameState.money += price
		_switch_tab(mode_tab)

func _clear(box: VBoxContainer) -> void:
	for c in box.get_children():
		c.queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if panel.visible and (event.is_action_pressed("journal") or event.is_action_pressed("interact")):
		close()
		get_viewport().set_input_as_handled()
