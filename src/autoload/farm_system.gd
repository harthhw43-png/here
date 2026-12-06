extends Node
## نظام المزرعة — التربة، الزرع، السقي، النمو، الحصاد، الدورة الزراعية.
## التربة: شبكة خلايا (TileMap coords). كل خلية لها حالة مستقلة.
## المحاصيل تتبع مسار نمو (stages) وأيام نمو معدّلة بـ: السقي، الموسم، السماد، البذرة الجينية.

signal plot_updated(cell: Vector2i)
signal plot_list_changed()

const SOIL_DRY := 0
const SOIL_TILLED := 1
const SOIL_WATERED := 2

var plots: Dictionary = {}   # Vector2i -> plot Dictionary

# plot = {
#   "soil": int, "watered": bool, "crop_id": String, "growth": float,
#   "days_watered": int, "fertilizer": String, "gene": String,
#   "moist_days": int (للـ crop rotation وللتيبّس)
# }

func get_plot(cell: Vector2i) -> Dictionary:
	return plots.get(cell, {})

func has_plot(cell: Vector2i) -> bool:
	return plots.has(cell)

## الحرث: يحوّل تربة جافة إلى محروثة
func till(cell: Vector2i) -> bool:
	var p: Dictionary = plots.get(cell, {"soil": SOIL_DRY, "crop_id": "", "growth": 0.0})
	if p.get("soil", SOIL_DRY) != SOIL_DRY:
		return false
	if p.has("crop_id") and p["crop_id"] != "":
		return false
	p["soil"] = SOIL_TILLED
	p["watered"] = false
	p["crop_id"] = ""
	p["growth"] = 0.0
	p["days_watered"] = 0
	p["fertilizer"] = ""
	p["gene"] = ""
	p["moist_days"] = 0
	plots[cell] = p
	EventBus.soil_tilled.emit(cell)
	plot_updated.emit(cell)
	return true

## السقي
func water(cell: Vector2i) -> bool:
	var p: Dictionary = plots.get(cell, {})
	if p.get("soil", SOIL_DRY) == SOIL_DRY:
		return false
	p["watered"] = true
	plots[cell] = p
	EventBus.watered.emit(cell)
	plot_updated.emit(cell)
	return true

## الزرع: يتطلب بذرة في المخزون + موسم مناسب (إلا داخل دفيئة)
func plant(cell: Vector2i, crop_id: String, seed_item_id: String) -> bool:
	var p: Dictionary = plots.get(cell, {})
	if p.get("soil", SOIL_DRY) == SOIL_DRY:
		return false
	if p.get("crop_id", "") != "":
		return false
	var crop: Dictionary = DataDB.get_record("crops", crop_id)
	if crop.is_empty():
		return false
	if not crop.get("seasons", []).has(GameState.season) and not p.get("greenhouse", false):
		EventBus.notification.emit("موسم خاطئ", crop.get("name_ar", crop_id) + " لا تنمو في " + GameState.season, "warn")
		return false
	if not InventorySystem.remove_item(seed_item_id, 1):
		return false
	p["crop_id"] = crop_id
	p["growth"] = 0.0
	p["days_watered"] = 0
	p["planted_day"] = GameState.day
	plots[cell] = p
	EventBus.crop_planted.emit(cell, crop_id)
	plot_updated.emit(cell)
	return true

func growth_ratio(cell: Vector2i) -> float:
	var p: Dictionary = plots.get(cell, {})
	var crop: Dictionary = DataDB.get_record("crops", p.get("crop_id", ""))
	if crop.is_empty():
		return 0.0
	return clampf(float(p.get("days_watered", 0)) / float(crop.get("days_to_grow", 4)), 0.0, 1.0)

func is_ready(cell: Vector2i) -> bool:
	return growth_ratio(cell) >= 1.0

## الحصاد — الغلة تتأثر بالجودة (سماد/عناية) وعلى البيض: بذرة جينية
func harvest(cell: Vector2i) -> Dictionary:
	var p: Dictionary = plots.get(cell, {})
	var crop_id: String = p.get("crop_id", "")
	if crop_id == "" or not is_ready(cell):
		return {}
	var crop: Dictionary = DataDB.get_record("crops", crop_id)
	var yield_amount: int = int(crop.get("yield", 1))
	if p.get("fertilizer", "") != "":
		yield_amount += 1
	yield_amount += int(ProgressionSystem.effect_value("yield_plus"))
	var result := {
		"item_id": crop.get("harvest_item", crop_id),
		"amount": yield_amount,
		"crop_id": crop_id,
		"quality": 1 if p.get("fertilizer", "") != "" else 0,
		"seed_return": crop.get("seed_item", ""),
	}
	InventorySystem.add_item(result["item_id"], yield_amount)
	if result["seed_return"] != "":
		InventorySystem.add_item(result["seed_return"], 1)
	# حجر المشط: احتمال بذرة إضافية من الحصاد
	if result["seed_return"] != "" and randf() < ProgressionSystem.effect_value("seed_save_chance"):
		InventorySystem.add_item(result["seed_return"], 1)
	GameState.stats["crops_harvested"] += yield_amount
	# خبرة بيئية: كل حصاد يغذّي شجرة الأرض قليلاً — الوتيرة البطيئة من العمل اليومي
	ProgressionSystem.add_xp("farm", 6.0)
	p["crop_id"] = ""
	p["growth"] = 0.0
	p["days_watered"] = 0
	if crop.get("regrows", false):
		p["crop_id"] = crop_id
		p["days_watered"] = int(crop.get("days_to_grow", 4)) - int(crop.get("regrow_days", 2))
	plots[cell] = p
	EventBus.crop_harvested.emit(cell, crop_id, yield_amount)
	plot_updated.emit(cell)
	return result

## نهاية اليوم: النمو والجفاف والذبول
func end_of_day() -> void:
	for cell in plots:
		var p: Dictionary = plots[cell]
		if p.get("crop_id", "") != "":
			if p.get("watered", false):
				p["days_watered"] = int(p.get("days_watered", 0)) + 1
				p["moist_days"] = int(p.get("moist_days", 0)) + 1
				var crop: Dictionary = DataDB.get_record("crops", p["crop_id"])
				var ratio := float(p["days_watered"]) / float(crop.get("days_to_grow", 4))
				if ratio >= 1.0:
					EventBus.crop_grown.emit(cell, p["crop_id"])
			else:
				# الطين الكئيب: التربة تحتفظ برطوبتها يوماً إضافياً
				if not ProgressionSystem.has_effect("water_retain"):
					p["moist_days"] = int(p.get("moist_days", 0)) - 1
				var crop2: Dictionary = DataDB.get_record("crops", p["crop_id"])
				# الذبول: عذاب متدرج — نزع الرطوبة 3 أيام يقتل المحصول
				if int(p.get("moist_days", 0)) <= -3:
					EventBus.crop_withered.emit(cell, p["crop_id"])
					p["crop_id"] = ""
					p["days_watered"] = 0
					p["moist_days"] = 0
		p["watered"] = false
	plots_dirty()

func plots_dirty() -> void:
	for cell in plots:
		plot_updated.emit(cell)
	plot_list_changed.emit()

## السماد
func fertilize(cell: Vector2i, fert_item: String) -> bool:
	var p: Dictionary = plots.get(cell, {})
	if p.get("soil", SOIL_DRY) == SOIL_DRY:
		return false
	if p.get("fertilizer", "") != "":
		return false
	if fert_item != "fertilizer_basic":
		return false
	if not InventorySystem.remove_item(fert_item, 1):
		return false
	p["fertilizer"] = "basic"
	plots[cell] = p
	plot_updated.emit(cell)
	return true

## الدورة الزراعية (Crop Rotation) — تُفتح بشجرة الأرض لاحقاً
## كل محصول له "قيمة استنزاف" — زراعة نفس المحصول متتالية تقلل الغلة
func rotation_penalty(cell: Vector2i) -> float:
	var p: Dictionary = plots.get(cell, {})
	var last: String = p.get("last_crop", "")
	if last == "":
		return 1.0
	var crops_same := int(p.get("same_crop_count", 0))
	if crops_same >= 3:
		return 0.6
	elif crops_same == 2:
		return 0.8
	return 1.0

func to_save() -> Dictionary:
	var serial := {}
	for cell in plots:
		serial[str(cell)] = {
			"cell": [cell.x, cell.y],
			"soil": plots[cell].get("soil", 0),
			"watered": plots[cell].get("watered", false),
			"crop_id": plots[cell].get("crop_id", ""),
			"days_watered": plots[cell].get("days_watered", 0),
			"moist_days": plots[cell].get("moist_days", 0),
			"fertilizer": plots[cell].get("fertilizer", ""),
			"gene": plots[cell].get("gene", ""),
			"last_crop": plots[cell].get("last_crop", ""),
			"same_crop_count": plots[cell].get("same_crop_count", 0),
			"greenhouse": plots[cell].get("greenhouse", false),
		}
	return {"plots": serial}

func from_save(data: Dictionary) -> void:
	plots.clear()
	var serial: Dictionary = data.get("plots", {})
	for key in serial:
		var d: Dictionary = serial[key]
		var cell := Vector2i(d.get("cell", [0, 0])[0], d.get("cell", [0, 0])[1])
		plots[cell] = {
			"soil": int(d.get("soil", 0)),
			"watered": bool(d.get("watered", false)),
			"crop_id": d.get("crop_id", ""),
			"days_watered": int(d.get("days_watered", 0)),
			"moist_days": int(d.get("moist_days", 0)),
			"fertilizer": d.get("fertilizer", ""),
			"gene": d.get("gene", ""),
			"last_crop": d.get("last_crop", ""),
			"same_crop_count": int(d.get("same_crop_count", 0)),
			"greenhouse": bool(d.get("greenhouse", false)),
		}
	plot_list_changed.emit()
