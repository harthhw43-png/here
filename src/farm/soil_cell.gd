extends Node2D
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

func _build_visuals() -> void:
	var soil := ColorRect.new()
	soil.name = "Soil"
	soil.size = Vector2(60, 60)
	soil.position = Vector2(-30, -30)
	add_child(soil)
	visuals["soil"] = soil
	var crop := Label.new()
	crop.name = "Crop"
	crop.position = Vector2(-20, -16)
	crop.size = Vector2(40, 32)
	crop.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
	var soil: ColorRect = visuals["soil"]
	match int(p.get("soil", 0)):
		0: soil.color = Color("4a3a2a")
		1: soil.color = Color("5a4632")
		2: soil.color = Color("3a2c1e")
	var crop_label: Label = visuals["crop"]
	var crop_id: String = p.get("crop_id", "")
	if crop_id != "":
		var crop: Dictionary = DataDB.get_record("crops", crop_id)
		var ratio := FarmSystem.growth_ratio(cell)
		var stages: int = maxi(int(crop.get("stages", 4)), 2)
		var stage: int = clampi(int(ratio * (stages - 1)) + (1 if ratio >= 1.0 else 0), 0, stages)
		crop_label.text = crop.get("stage_icons", ["·", "‡", "†", "✿"])[mini(stage, crop.get("stage_icons", ["·", "‡", "†", "✿"]).size() - 1)]
		crop_label.add_theme_color_override("font_color", Color("7ac96a") if ratio >= 1.0 else Color("a8c080"))
	else:
		crop_label.text = ""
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
