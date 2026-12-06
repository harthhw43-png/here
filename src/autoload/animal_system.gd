extends Node
## نظام الحيوانات — الدجاج، الأبقار، الأغنام، والإوز.
## الغريب هنا: الحيوانات ليست مجرد إنتاج. لكل حيوان "مزاج"، "مشاهدة" (witness)،
## وذاكرة. تتصرف كأنها تُراقَب — وهذا مفتاح فصل 2 من القصة.
## الوراثة (Genetics): تزاوج الدجاج يمرر سمات — إحداها "قراءة رموز البيض".

signal herd_changed()

var animals: Dictionary = {}   # animal_id -> dict

# animal = {
#   "species": String, "name_ar": String, "mood": int (0..100),
#   "fed_today": bool, "product_ready": bool, "product_id": String,
#   "genes": Dictionary, "age_days": int, "witness": int (0..3),
#   "moon_symbol": String (بعض الدجاج تضع بيضاً مرمّزاً)
# }

const MOOD_NAMES := ["غاضبة", "متوترة", "عادية", "مرتاحة", "سعيدة"]

func spawn_animal(species: String, genes: Dictionary = {}, custom_name: String = "") -> String:
	var species_data: Dictionary = DataDB.get_record("animals", species)
	if species_data.is_empty():
		return ""
	var id := species + "_" + str(Time.get_ticks_msec()) + "_" + str(animals.size())
	animals[id] = {
		"species": species,
		"name_ar": custom_name if custom_name != "" else species_data.get("name_ar", species),
		"mood": 50,
		"fed_today": false,
		"product_ready": false,
		"product_id": "",
		"genes": genes,
		"age_days": 0,
		"witness": 0,
		"moon_symbol": "",
	}
	herd_changed.emit()
	return id

func feed(animal_id: String) -> bool:
	var a: Dictionary = animals.get(animal_id, {})
	if a.is_empty() or a.get("fed_today", false):
		return false
	var species_data: Dictionary = DataDB.get_record("animals", a["species"])
	var food_item: String = species_data.get("food_item", "feed_basic")
	if not InventorySystem.remove_item(food_item, 1):
		EventBus.notification.emit("لا علف", "تحتاج: " + DataDB.get_record("items", food_item).get("name_ar", food_item), "warn")
		return false
	a["fed_today"] = true
	a["mood"] = clampi(int(a.get("mood", 50)) + 12, 0, 100)
	animals[animal_id] = a
	EventBus.animal_fed.emit(animal_id)
	herd_changed.emit()
	_maybe_set_product(animal_id)
	return true

func _maybe_set_product(animal_id: String) -> void:
	var a: Dictionary = animals.get(animal_id, {})
	var species_data: Dictionary = DataDB.get_record("animals", a["species"])
	if not species_data.has("product_id"):
		return
	# المنتج يتطلب عدة أيام متتالية من الطعام — الإيقاع البطيء
	var streak := int(a.get("feed_streak", 0)) + 1
	a["feed_streak"] = streak
	var required := int(species_data.get("product_days", 1))
	if streak >= required:
		a["product_ready"] = true
		a["product_id"] = species_data["product_id"]
		EventBus.animal_product_ready.emit(animal_id, species_data["product_id"])
	animals[animal_id] = a

func collect_product(animal_id: String) -> String:
	var a: Dictionary = animals.get(animal_id, {})
	if not a.get("product_ready", false):
		return ""
	var product_id: String = a["product_id"]
	if a["species"] == "chicken":
		# البيض المرمّز: فقط دجاج حامل لرمز قمر يضعه
		if a.get("moon_symbol", "") != "" and int(a.get("symbol_remaining", 0)) > 0:
			a["symbol_remaining"] = int(a.get("symbol_remaining", 0)) - 1
			InventorySystem.collect_egg(animal_id, {"moon_symbol": a["moon_symbol"]})
		else:
			InventorySystem.collect_egg(animal_id, {})
		EventBus.egg_laid.emit(animal_id, {"moon_symbol": a.get("moon_symbol", "")})
	else:
		InventorySystem.add_item(product_id, 1)
		# الأيدٍ الماهرة: احتمال منتج إضافي
		if randf() < ProgressionSystem.effect_value("product_plus"):
			InventorySystem.add_item(product_id, 1)
		EventBus.animal_product_collected.emit(animal_id, product_id)
	if a["species"] == "cow":
		GameState.stats["milk_collected"] += 1
	# خبرة بيئية: كل منتج يغذّي شجرة القطيع قليلاً
	ProgressionSystem.add_xp("herd", 4.0)
	a["product_ready"] = false
	a["product_id"] = ""
	a["feed_streak"] = 0
	a["mood"] = clampi(int(a.get("mood", 50)) + 5, 0, 100)
	animals[animal_id] = a
	herd_changed.emit()
	return product_id

## الوراثة — تزاوج دجاجتين: يمزج الجينات ويحتمل تمرير رمز قمر
func breed(a_id: String, b_id: String) -> String:
	var a: Dictionary = animals.get(a_id, {})
	var b: Dictionary = animals.get(b_id, {})
	if a.is_empty() or b.is_empty():
		return ""
	if a["species"] != b["species"]:
		return ""
	if a["species"] != "chicken":
		EventBus.notification.emit("لا يمكن", "هذا النوع لا يتكاثر في الحظيرة.", "warn")
		return ""
	# الطاقة والقلق: التكاثر يحتاج مزاجاً مرتفعاً
	if int(a.get("mood", 0)) < 60 or int(b.get("mood", 0)) < 60:
		EventBus.notification.emit("غير مستعدة", "الحيوانات بحاجة مزاج مرتفع (60+).", "info")
		return ""
	var genes := {}
	var ga: Dictionary = a.get("genes", {})
	var gb: Dictionary = b.get("genes", {})
	for g in ga:
		genes[g] = ga[g] if randf() < 0.5 else gb.get(g, ga[g])
	for g in gb:
		if not genes.has(g) and randf() < 0.5:
			genes[g] = gb[g]
	var child_id := spawn_animal(a["species"], genes)
	if child_id == "":
		return ""
	animals[child_id]["mood"] = 60
	# الوراثة الخاصة: بعض السلالات تحمل رموزاً
	if ga.get("lunar_lineage", 0) > 0 or gb.get("lunar_lineage", 0) > 0:
		animals[child_id]["genes"]["lunar_lineage"] = 1
	herd_changed.emit()
	EventBus.animal_bred.emit(a_id, b_id, child_id)
	return child_id

## فحص بيض الدجاج الحامل لرمز — عدسة الحظيرة: فحص = اكتشاف وفك معاً
func inspect_egg(animal_id: String) -> void:
	var a: Dictionary = animals.get(animal_id, {})
	if a.is_empty():
		return
	if a.get("moon_symbol", "") != "" and int(a.get("symbol_remaining", 0)) > 0:
		EventBus.item_inspected.emit("egg_" + a["moon_symbol"])
		CipherSystem.route_event("egg_inspect_moon")
	else:
		EventBus.item_inspected.emit("egg_common")

## نهاية اليوم
func end_of_day() -> void:
	# عدسة اللبن: حليب هادئ يستقر — الطبقات ترسم قوساً
	if ProgressionSystem.is_unlocked("herd", "herd_cream") and InventorySystem.has_item("milk_common"):
		EventBus.milk_settled.emit()
	for id in animals:
		var a: Dictionary = animals[id]
		var species_data: Dictionary = DataDB.get_record("animals", a["species"])
		a["age_days"] = int(a.get("age_days", 0)) + 1
		# الجوع يقلل المزاج — الأيدٍ اللينة تُبطئ النزول
		if not a.get("fed_today", false):
			var decay := 15 - int(ProgressionSystem.effect_value("mood_slow"))
			a["mood"] = clampi(int(a.get("mood", 50)) - decay, 0, 100)
		a["fed_today"] = false
		# "الشهود": الحيوانات تلاحظ الشذوذ. في فصل 2 تتزايد نظراتها.
		if GameState.chapter >= 2:
			if randf() < 0.12:
				a["witness"] = clampi(int(a.get("witness", 0)) + 1, 0, 3)
				EventBus.animal_mood_changed.emit(id, int(a["mood"]))
		animals[id] = a
	herd_changed.emit()

func mood_text(animal_id: String) -> String:
	var a: Dictionary = animals.get(animal_id, {})
	var m := int(a.get("mood", 50))
	if m >= 80: return MOOD_NAMES[4]
	elif m >= 60: return MOOD_NAMES[3]
	elif m >= 40: return MOOD_NAMES[2]
	elif m >= 20: return MOOD_NAMES[1]
	return MOOD_NAMES[0]

func count_species(species: String) -> int:
	var n := 0
	for id in animals:
		if animals[id].get("species", "") == species:
			n += 1
	return n

func to_save() -> Dictionary:
	return {"animals": animals}

func from_save(data: Dictionary) -> void:
	animals = data.get("animals", {})
	herd_changed.emit()
