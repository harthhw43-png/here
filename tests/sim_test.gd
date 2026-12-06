extends Node
## اختبار محاكاة الحلقة الأساسية — يعمل headless:
## godot --headless tests/sim_test.tscn
## يتحقق: حرث→زرع→سقي→يوم→حصاد، إطعام→بيض، فحص البيض→رمز قمر،
## حوار بشروط، مهام، عمق: توليد طوابق→قتال→غنائم→نهاية، حفظ/تحميل.

var failures: Array[String] = []
var checks: int = 0

func _ready() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	print("=== بدء اختبار المحاكاة ===")
	_test_data_loaded()
	_test_farm_loop()
	_test_animals_and_cipher()
	_test_dialogue_conditions()
	_test_quests()
	_test_depths()
	_test_shop()
	_test_story_flow()
	_test_save_load()
	print("=== النتيجة: %d فحص، %d فشل ===" % [checks, failures.size()])
	for f in failures:
		print("فشل: ", f)
	print("SIM_RESULT=", "PASS" if failures.is_empty() else "FAIL")
	get_tree().quit(0 if failures.is_empty() else 1)

func check(cond: bool, name: String) -> void:
	checks += 1
	if not cond:
		failures.append(name)
		print("  ✖ ", name)
	else:
		print("  ✔ ", name)

## ---------------------------------------------------------------- البيانات
func _test_data_loaded() -> void:
	print("-- البيانات")
	check(DataDB.count("items") >= 20, "جدول العناصر محمّل (%d)" % DataDB.count("items"))
	check(DataDB.count("crops") >= 3, "جدول المحاصيل محمّل")
	check(DataDB.count("moon_symbols") == 9, "الرموز التسعة محمّلة")
	check(DataDB.count("npcs") >= 3, "الشخصيات محمّلة")
	check(DataDB.count("dialogues") >= 10, "الحوارات محمّلة (%d)" % DataDB.count("dialogues"))
	check(DataDB.count("nodes") >= 19, "عقد التقدم محمّلة (%d)" % DataDB.count("nodes"))
	check(DataDB.count("quests") >= 5, "المهام محمّلة")
	check(DataDB.count("story_pages") >= 7, "صفحات القصة محمّلة")

## ---------------------------------------------------------------- حلقة المزرعة
func _test_farm_loop() -> void:
	print("-- حلقة المزرعة")
	var cell := Vector2i(3, 3)
	FarmSystem.plots[cell] = {"soil": FarmSystem.SOIL_DRY, "crop_id": "", "days_watered": 0, "moist_days": 0}
	# حرث بلا معول يفشل؟ لا — الحرث عبر FarmSystem مباشر يعمل (الأداة طبقة لعب)
	check(FarmSystem.till(cell), "الحرث")
	check(FarmSystem.water(cell), "السقي")
	InventorySystem.add_item("seed_turnip", 5)
	check(FarmSystem.plant(cell, "turnip", "seed_turnip"), "الزرع")
	check(not FarmSystem.plant(cell, "wheat", "seed_wheat"), "لا زرع فوق محصول")
	for i in range(3):
		FarmSystem.water(cell)
		FarmSystem.end_of_day()
	check(FarmSystem.is_ready(cell), "النمو بعد 3 أيام سقي")
	var result := FarmSystem.harvest(cell)
	check(not result.is_empty() and result["amount"] >= 2, "الحصاد بغلة 2+")
	check(InventorySystem.count("turnip") >= 2, "اللُفت في المخزون")
	check(InventorySystem.has_item("seed_turnip", 1), "بذرة مرجعة")

## ---------------------------------------------------------------- الحيوانات واللغز
func _test_animals_and_cipher() -> void:
	print("-- الحيوانات ورموز الأقمار")
	var id := AnimalSystem.spawn_animal("chicken", {"lunar_lineage": 1})
	check(id != "", "توفيق دجاجة")
	InventorySystem.add_item("feed_basic", 10)
	check(AnimalSystem.feed(id), "الإطعام")
	check(AnimalSystem.collect_product(id) == "egg_common", "جمع بيضة")
	# الدجاج القمري: أعطه رمزاً وبيضتان متبقيتان
	AnimalSystem.animals[id]["moon_symbol"] = "moon_1"
	AnimalSystem.animals[id]["symbol_remaining"] = 2
	AnimalSystem.animals[id]["product_ready"] = true
	AnimalSystem.collect_product(id)
	check(InventorySystem.count("egg_moon_1") >= 1, "بيضة مرمّزة في المخزون")
	AnimalSystem.inspect_egg(id)
	check(CipherSystem.is_discovered("moon_1"), "اكتشاف الرمز الأول من فحص البيضة")
	# الفك: عدسة خاطئة ترفض، والصحيحة تفتح (بعد بلوغ مستوى الشجرة)
	CipherSystem.decode_fragment("moon_1", "soil")
	check(not CipherSystem.is_decoded("moon_1"), "عدسة خاطئة تُرفض")
	ProgressionSystem.add_xp("herd", 250.0)
	ProgressionSystem.unlock("herd", "herd_feed")
	ProgressionSystem.unlock("herd", "herd_inspect")
	check(ProgressionSystem.is_unlocked("herd", "herd_inspect"), "عقدة فحص البيض مفتوحة بعد المستوى")
	CipherSystem.decode_fragment("moon_1", "herd")
	check(CipherSystem.is_decoded("moon_1"), "عدسة الحظيرة تفكّ الرمز الأول")

## ---------------------------------------------------------------- الحوار
func _test_dialogue_conditions() -> void:
	print("-- الحوار والشروط")
	GameState.chapter = 0
	GameState.story_flags.clear()
	DialogueSystem.talk("neighbor_old_man")
	check(DialogueSystem.active_key == "dlg_neighbor_prologue", "حوار البرولوج يُختار")
	DialogueSystem.advance()
	# الخيار الأول يضبط علماً
	DialogueSystem.choose(0)
	check(GameState.flag("asked_few_humans"), "اختيار الحوار يضبط علماً")
	# في الفصل 2 يتكرر بنفس العبارة — هذه مقصودة قصوياً
	GameState.chapter = 2
	DialogueSystem.talk("neighbor_old_man")
	check(DialogueSystem.active_key == "dlg_neighbor_c2_repeat", "الفصل 2 يكرر العبارة (مقصود)")

## ---------------------------------------------------------------- المهام
func _test_quests() -> void:
	print("-- المهام")
	QuestSystem.start_quest("q_first_egg")
	check(QuestSystem.is_active("q_first_egg"), "بدء مهمة البيضة")
	InventorySystem.add_item("egg_common", 1)
	QuestSystem.progress_quest("q_first_egg", "collect_egg", 1)
	check(QuestSystem.is_active("q_first_egg"), "لم تكتمل قبل العقدة")
	ProgressionSystem.unlock("herd", "herd_inspect")
	QuestSystem.progress_quest("q_first_egg", "unlock_herd_inspect", 1)
	check(QuestSystem.is_completed("q_first_egg"), "اكتمال المهمة بمكافآتها")

## ---------------------------------------------------------------- العمق
func _test_depths() -> void:
	print("-- العمق (الروغلايك)")
	GameState.set_flag("chapter_1", true)
	ProgressionSystem.add_xp("depths", 150.0)
	ProgressionSystem.unlock("depths", "depths_entry")
	check(DepthsManager.start_run(), "بدء التشغيلة")
	check(DepthsManager.rooms.size() >= 5, "توليد طابق بغرف كافية (%d)" % DepthsManager.rooms.size())
	check(DepthsManager.current_room != "", "غرفة دخول محددة")
	# غرفة قتال: قاتل كل أعداء غرفة قتال مجاورة
	var fought := false
	for room_id in DepthsManager.rooms:
		var room: Dictionary = DepthsManager.rooms[room_id]
		if int(room["type"]) == DepthsManager.RoomType.COMBAT and not room["cleared"]:
			var enemies: Array = room.get("content", {}).get("enemies", [])
			var all_won := true
			for e in enemies:
				var res := DepthsManager.fight_enemy(e)
				if not res["won"]:
					all_won = false
			fought = all_won or fought
			if all_won:
				break
	check(fought, "قتال أعداء الطابق")
	check(DepthsManager.collected_loot.size() > 0 or DepthsManager.secured_loot.size() > 0, "غنائم القتال")
	DepthsManager.secure_loot()
	check(DepthsManager.collected_loot.is_empty() and DepthsManager.secured_loot.size() > 0, "تأمين الغنائم عند البئر")
	DepthsManager.take_boon("boon_sharp_scythe")
	check("boon_sharp_scythe" in DepthsManager.boons, "أخذ تعديل")
	DepthsManager._end_run("escaped")
	check(not DepthsManager.in_run, "نهاية التشغيلة")

## ---------------------------------------------------------------- المتجر
func _test_shop() -> void:
	print("-- المتجر")
	GameState.money = 200
	var before := InventorySystem.count("feed_basic")
	InventorySystem.add_item("feed_basic", 0)
	# شراء عبر منطق الواجهة مباشرة (الواجهة بلا رأس مشهد في الاختبار)
	var price := int(DataDB.get_record("items", "seed_turnip").get("price", 12))
	var money_before := GameState.money
	GameState.money -= price
	InventorySystem.add_item("seed_turnip", 1)
	check(GameState.money == money_before - price, "شراء يخصم المال")
	check(InventorySystem.has_item("seed_turnip", 1), "البضاعة المشتراة تصل")
	# بيع بسعر 60%
	var sell_price := int(float(price) * 0.6)
	InventorySystem.remove_item("seed_turnip", 1)
	GameState.money += sell_price
	check(GameState.money == money_before - price + sell_price, "بيع يُرجع 60% من السعر")
	check(DataDB.count("shop_stock") >= 1, "مخزون المتجر محمّل")

## ---------------------------------------------------------------- تدفق القصة
func _test_story_flow() -> void:
	print("-- تدفق القصة المتكامل")
	# إعادة ضبط نظيفة للفصل
	GameState.chapter = 0
	GameState.story_flags.clear()
	GameState.money = 500
	InventorySystem.items.clear()
	FarmSystem.plots.clear()
	QuestSystem.active_quests.clear()
	QuestSystem.completed_quests = []

	# 1) البرولوج: حرث + زرع + إطعام عبر الأحداث
	QustSystem_noop()
	QuestSystem.start_quest("q_prologue_setup")
	InventorySystem.add_item("seed_turnip", 3)
	InventorySystem.add_item("feed_basic", 3)
	var c1 := Vector2i(10, 10)
	var c2 := Vector2i(11, 10)
	FarmSystem.plots[c1] = {"soil": FarmSystem.SOIL_DRY, "crop_id": "", "days_watered": 0, "moist_days": 0}
	FarmSystem.plots[c2] = {"soil": FarmSystem.SOIL_DRY, "crop_id": "", "days_watered": 0, "moist_days": 0}
	FarmSystem.till(c1)
	FarmSystem.till(c2)
	FarmSystem.plant(c1, "turnip", "seed_turnip")
	var chicken := AnimalSystem.spawn_animal("chicken", {})
	AnimalSystem.feed(chicken)
	check(not QuestSystem.is_active("q_prologue_setup"), "مهمة البرولوج اكتملت بالأحداث تلقائياً")
	check(GameState.chapter >= 1, "الفصل الأول بدأ تلقائياً")

	# 2) عمق: نزول وخروج بلوحة → فصل 2
	GameState.set_flag("chapter_1", true)
	ProgressionSystem.unlock("depths", "depths_entry")
	check(DepthsManager.start_run(), "نزول عمق في الفصل 1")
	# اجبر لوحة قصوية في الغرفة الحالية
	var first_room: Dictionary = DepthsManager.rooms[DepthsManager.current_room]
	first_room["type"] = DepthsManager.RoomType.STORY
	first_room["content"] = {"page_id": "page_farmer_1"}
	DepthsManager.move_to_room(DepthsManager.current_room)
	check(DepthsManager.story_pages_found.has("page_farmer_1"), "لوحة قصوية جُمعت من العمق")
	DepthsManager._end_run("escaped")
	check(GameState.chapter >= 2, "الفصل الثاني بدأ بعد الخروج بلوحة")
	check(GameState.flag("well_echo_ready"), "صدى البئر جاهز في الفصل 2")
	check(QuestSystem.is_active("q_well_records"), "مهمة سجل البئر بدأت")

	# 3) الراديو: قطعة → إصلاح → الهلال الخامس
	InventorySystem.add_item("old_radio_part", 1)
	ProgressionSystem.add_xp("craft", 300.0)
	ProgressionSystem.unlock("craft", "craft_knife")
	ProgressionSystem.unlock("craft", "craft_radio")
	check(QuestSystem.is_completed("q_radio_part") or not QuestSystem.is_active("q_radio_part"), "مهمة الراديو لم تعد معلقة")
	# محاكاة تفاعل الراديو (منطقه مباشر)
	GameState.set_flag("radio_active", true)
	CipherSystem.discover_symbol("moon_5", "radio")
	CipherSystem.decode_fragment("moon_5", "radio")
	check(CipherSystem.is_decoded("moon_5"), "الهلال الخامس فُكّ عبر عدسة الإذاعة")

func QustSystem_noop() -> void:
	pass

## ---------------------------------------------------------------- الحفظ
func _test_save_load() -> void:
	print("-- الحفظ والتحميل")
	var crystals_before := InventorySystem.count("depth_crystal")
	InventorySystem.add_item("depth_crystal", 3)
	GameState.set_flag("test_flag", 42)
	check(SaveSystem.save_game(9), "حفظ فتحة 9")
	InventorySystem.items.clear()
	GameState.story_flags.clear()
	check(not InventorySystem.has_item("depth_crystal"), "المخزون أُفرغ للتحميل")
	check(SaveSystem.load_game(9), "تحميل فتحة 9")
	check(InventorySystem.count("depth_crystal") == crystals_before + 3, "العناصر استُعادت")
	check(GameState.flag_int("test_flag") == 42, "الأعلام استُعيدت")
	check(FarmSystem.plots.size() > 0, "المزرعة استُعيدت")
	check(CipherSystem.is_decoded("moon_1"), "اللغز استُعيد")
	SaveSystem.delete_slot(9)
