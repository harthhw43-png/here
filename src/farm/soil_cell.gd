extends Node2D
const AssetDB = preload("res://src/gfx/asset_db.gd")
## خلية تربة — العنصر البصري والتفاعلي لكل مربع مزرعة.
## يعرض: حالة التربة، الرطوبة، المحصول ومرحلة نموه.
## تفاعل الحرث/السقي/الزرع/الحصاد يمر من هنا إلى FarmSystem.

var cell: Vector2i = Vector2i.ZERO
var visuals: Dictionary = {}

func setup(c: Vector2i) -> void:
	cell = c
	position = Vector2(c.x * 64.0 + 32.0, c.y * 64.0 + 32.0)

func _ready() -> void:
	_build_visuals()
	FarmSystem.plot_updated.connect(_on_plot_updated)
	EventBus.crop_harvested.connect(_on_harvested)

## بريق حصاد سريع فوق الخلية ثم يختفي
func _on_harvested(harvested_cell: Vector2i, _crop_id: String, _yield_v: int) -> void:
	if harvested_cell != cell:
		return
	var fx := AssetDB.anim_sprite("sparkle", 3, 10.0, 2.2)
	if fx == null:
		return
	fx.position = Vector2(0, -10)
	add_child(fx)
	fx.animation_finished.connect(fx.queue_free)
	fx.play("run")

func _build_visuals() -> void:
	var soil := Sprite2D.new()
	soil.name = "Soil"
	soil.texture = AssetDB.tex("soil_dry")
	soil.scale = Vector2(4, 4)
	add_child(soil)
	visuals["soil"] = soil
	if soil.texture == null:
		var rect := ColorRect.new()
		rect.size = Vector2(60, 60)
		rect.position = Vector2(-30, -30)
		rect.name = "SoilRect"
		add_child(rect)
		visuals["soil_rect"] = rect
	var crop := Sprite2D.new()
	crop.name = "Crop"
	crop.position = Vector2(0, -12)
	crop.scale = Vector2(2.6, 2.6)
	add_child(crop)
	visuals["crop"] = crop
	var mark := Label.new()
	mark.name = "Mark"
	mark.position = Vector2(-30, -56)
	add_child(mark)
	visuals["mark"] = mark
	_refresh()

func _on_plot_updated(updated_cell: Vector2i) -> void:
	if updated_cell == cell:
		_refresh()

func _refresh() -> void:
	var p: Dictionary = FarmSystem.get_plot(cell)
	var soil: Sprite2D = visuals["soil"]
	var soil_names := ["soil_dry", "soil_tilled", "soil_watered"]
	soil.texture = AssetDB.tex(soil_names[clampi(int(p.get("soil", 0)), 0, 2)])
	if visuals.has("soil_rect"):
		var rect: ColorRect = visuals["soil_rect"]
		rect.color = [Color("4a3a2a"), Color("5a4632"), Color("3a2c1e")][clampi(int(p.get("soil", 0)), 0, 2)]
	var crop_sprite: Sprite2D = visuals["crop"]
	var crop_id: String = p.get("crop_id", "")
	if crop_id != "":
		var crop: Dictionary = DataDB.get_record("crops", crop_id)
		var ratio := FarmSystem.growth_ratio(cell)
		var stage: int = clampi(int(ratio * 3.0), 0, 3)
		var kind := "moonroot" if crop_id == "moonroot" else "turnip"
		crop_sprite.texture = AssetDB.tex("crop_%s_%d" % [kind, stage])
	else:
		crop_sprite.texture = null
	var mark: Label = visuals["mark"]
	mark.text = "💧" if p.get("watered", false) else ""

func interact_with(_player: Node) -> void:
	var p: Dictionary = FarmSystem.get_plot(cell)
	var crop_id: String = p.get("crop_id", "")
	if crop_id != "":
		if FarmSystem.is_ready(cell):
			var result := FarmSystem.harvest(cell)
			if not result.is_empty():
				UIManager.push_notification("حصاد", "%s ×%d" % [DataDB.get_record("items", result["item_id"]).get("name_ar", result["item_id"]), result["amount"]], "good")
		else:
			var crop: Dictionary = DataDB.get_record("crops", crop_id)
			var remaining := maxi(1, int(crop.get("days_to_grow", 4)) - int(p.get("days_watered", 0)))
			UIManager.push_notification(crop.get("name_ar", crop_id), "تحتاج %d أيام سقي أخرى." % remaining, "info")
		return
	# زرع: أول بذرة متوفرة في المخزون
	for item_id in DataDB.ids("items"):
		var item: Dictionary = DataDB.get_record("items", item_id)
		if item.get("kind", "") == "seed" and InventorySystem.has_item(item_id, 1):
			var crop_id2: String = item.get("crop_id", "")
			if crop_id2 != "":
				FarmSystem.plant(cell, crop_id2, item_id)
			return
	UIManager.push_notification("تربة محروثة", "لا بذور في المخزون. اسوق في قرية الصمت.", "info")

func apply_tool(tool_id: String, _player: Node) -> void:
	match tool_id:
		"tool_hoe":
			FarmSystem.till(cell)
		"tool_can":
			FarmSystem.water(cell)
		"tool_knife":
			if FarmSystem.has_plot(cell):
				FarmSystem.harvest(cell)
