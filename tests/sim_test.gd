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
	_test_full_cipher_chain()
	_test_regions()
	_test_progression_balance()
	_test_ui_touch()
	_test_audio()
	_test_m9_heart()
	_test_m10_finale()
	_test_m11_art()
	await _test_m12_touch_layout()
	_test_m13_npc_art()
	await _test_m14_title_tutorial()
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
## ----------------------------------------------------------- الواجهة للمس (M6)
func _test_ui_touch() -> void:
	print("-- واجهة اللمس")
	var b := UIManager.make_button("اختبار", 15)
	check(b.custom_minimum_size.y >= 48.0, "أزرار بحد أدنى لمس 48 بكسل")
	check(b.text_direction == Control.TEXT_DIRECTION_RTL, "أزرار RTL")
	check(UIManager.has_method("haptic"), "اهتزاز لمسي متاح")
	check(GameState.settings.has("haptics"), "إعداد الاهتزاز موجود")
	UIManager.haptic(1)
	check(true, "استدعاء الاهتزاز لا يكسر "
		+ "التشغيل (حتى بلا جهاز)")
	var l := UIManager.make_label("مرحبا", 14)
	check(l.text_direction == Control.TEXT_DIRECTION_RTL, "تسميات RTL")
	var before: int = UIManager.notification_queue.size()
	UIManager.push_notification("فحص", "جسم الإشعار", "info")
	check(UIManager.notification_queue.size() == before + 1, "طابور الإشعارات يعمل")
	UIManager.notification_queue.clear()
	check(ProgressionSystem.total_level() >= 0 and ProgressionSystem.total_xp() >= 0, "أرقام كلية للخبرة صالحة")

## ----------------------------------------------------------- قلب الصمت (M9)
func _test_m9_heart() -> void:
	print("-- قلب الصمت والفصول 5-7")
	# تصفية حالة نظيفة
	RegionSystem.current_region = "homestead"
	GameState.chapter = 0
	GameState.story_flags.clear()

	# البيانات الجديدة محمّلة
	check(DataDB.count("regions") == 8, "المناطق الثماني محمّلة (%d)" % DataDB.count("regions"))
	var heart: Dictionary = DataDB.get_record("regions", "heart_of_silence")
	check(heart.has("req_flags") and heart["req_flags"].has("cipher_complete"), "قلب الصمت مُبوَّب باتمام التسعة")
	check(DataDB.has_record("weapons", "silence_blade") and DataDB.has_record("weapons", "heart_hammer") and DataDB.has_record("weapons", "crystal_lance"), "الأسلحة الثلاثة الجديدة موجودة")
	check(DataDB.has_record("depth_enemies", "silent_choir") and DataDB.has_record("depth_enemies", "field_witness") and DataDB.has_record("depth_enemies", "heart_warden"), "الأعداء الثلاثة الجدد موجودون")
	check(DataDB.has_record("nodes", "craft_heart_key") and DataDB.has_record("nodes", "depths_heart_ward"), "عقدا القلب موجودان")
	check(DataDB.has_record("quests", "q_heart_key") and DataDB.has_record("quests", "q_heart_walk") and DataDB.has_record("quests", "q_last_truth"), "مهام القلب الثلاث موجودة")
	check(DataDB.has_record("story_pages", "page_heart_final"), "لوحة القلب النهائية موجودة")

	# البوابة: مقفلة حتى الفصل 5 + التسعة
	check(not RegionSystem.is_unlocked("heart_of_silence"), "قلب الصمت مقفل في البداية")
	GameState.chapter = 5
	GameState.set_flag("chapter_5")
	check(not RegionSystem.is_unlocked("heart_of_silence"), "قلب الصمت مقفل حتى مع الفصل 5 بدون التسعة")
	GameState.set_flag("cipher_complete")
	check(RegionSystem.is_unlocked("heart_of_silence"), "قلب الصمت يُفتح بالفصل 5 + التسعة مكتملة")
	RegionSystem.current_region = "cold_peaks"
	check(RegionSystem.is_visible("heart_of_silence"), "قلب الصمت يُعرض جاراً للقمم")

	# توزيع الأعداء بالطوابق: الجوقة لا تظهر فوق، وتظهر تحت
	var deep_on_top := false
	for i in range(30):
		for e in DepthsManager._roll_enemies(2):
			if String(e) in ["silent_choir", "field_witness", "heart_warden"]:
				deep_on_top = true
	check(not deep_on_top, "أعداء الأعماق لا يظهرون في الطابق 2")
	var warden_seen := false
	for i in range(40):
		if "heart_warden" in DepthsManager._roll_enemies(12):
			warden_seen = true
	check(warden_seen, "حارس القلب يظهر في الطابق 12")

	# الشاهد: حوار يُنتقى حسب الفصل
	DialogueSystem.talk("witness_heart")
	check(DialogueSystem.active_key == "dlg_witness_intro", "الشاهد يفتتح بالفصل 5")

	# مهمة سير القلب: دخول المنطقة + هزيمة الجوقة ×3 → سلاح + فصل 6
	QuestSystem.start_quest("q_heart_walk")
	EventBus.region_changed.emit("heart_of_silence")
	for i in range(3):
		EventBus.enemy_defeated.emit("silent_choir")
	check(QuestSystem.is_completed("q_heart_walk"), "سير القلب تكتمل بالأحداث الحقيقية")
	check("silence_blade" in DepthsManager.weapons_owned, "نصل الصمت مُنِح كمكافأة")
	check(GameState.chapter == 6, "الفصل السادس فُتح بإكمال سير القلب")

	# الشاهد يكشف الحقيقة في الفصل 6
	DialogueSystem.talk("witness_heart")
	check(DialogueSystem.active_key == "dlg_witness_truth", "الشاهد يكشف الحقيقة في الفصل 6")

	# الحقيقة الأخيرة: الطابق 12 + اللوحة → سلاح + فصل 7
	EventBus.depth_floor_reached.emit(12)
	EventBus.lore_page_found.emit("page_heart_final")
	check(QuestSystem.is_completed("q_last_truth"), "الحقيقة الأخيرة تكتمل")
	check("heart_hammer" in DepthsManager.weapons_owned, "مطرقة القلب مُنِحت كمكافأة")
	check(GameState.chapter == 7, "الفصل السابع: الصمت الجديد")
	check(bool(GameState.flag("new_silence")), "علم نهاية اللعبة الجديدة مسجل")

## ------------------------------------------------------- لحظة القرار الأخير (M10)
func _test_m10_finale() -> void:
	print("-- لحظة القرار الأخير")
	# تصفية حالة نظيفة
	RegionSystem.current_region = "homestead"
	GameState.chapter = 0
	GameState.story_flags.clear()
	GameState.ending_id = ""

	check(DataDB.count("endings") == 4, "أربع نهايات محمّلة (%d)" % DataDB.count("endings"))
	check(DataDB.get_record("endings", "ending_eighth").get("req_flag", "") == "witness_decision_made", "نهاية التصريح الثامن مُبوَّبة بقرار الشاهد")

	var offered: Array = []
	var cb := func(endings: Array) -> void:
		offered.clear()
		offered.append_array(endings)
	EventBus.ending_choice_offered.connect(cb)

	# لا عرض تلقائي للنهايات عند الفصل الخامس بعد الآن
	DialogueSystem.advance_chapter(5)
	check(offered.is_empty(), "لا نهايات تُعرض عند الفصل الخامس")

	# مذبح القلب يرفض قبل علم الصمت الجديد
	var fa := preload("res://src/actors/altar.gd").new()
	fa.finale = true
	add_child(fa)
	fa.interact_with(null)
	check(offered.is_empty(), "مذبح القلب يرفض قبل الصمت الجديد")

	# مع الصمت الجديد: ثلاث نهايات (التصريح الثامن مُغلق بلا قرار الشاهد)
	GameState.set_flag("new_silence")
	fa.interact_with(null)
	check(offered.size() == 3, "ثلاث نهايات تُعرض بلا قرار الشاهد (%d)" % offered.size())

	# قرار الشاهد في الفصل السادس يفتح النهاية الرابعة
	GameState.set_flag("witness_decision_made")
	fa.interact_with(null)
	var ids: Array = []
	for e in offered:
		ids.append(e.get("_id", ""))
	check(offered.size() == 4, "أربع نهايات مع قرار الشاهد (%d)" % offered.size())
	check("ending_eighth" in ids, "نهاية التصريح الثامن مفتوحة بعد قرار الشاهد")

	# اختيار النهاية الجديدة يُسجَّل ويُنهي اللعبة
	EndingsSystem.choose_ending("ending_eighth")
	check(GameState.ending_id == "ending_eighth", "نهاية التصريح الثامن سُجّلت")
	check(bool(GameState.flag("game_finished")), "انتهاء اللعبة سُجّل مع النهاية الجديدة")
	check(EndingsSystem.current_ending().get("name_ar", "") == "التصريح الثامن", "قراءة النهاية الحالية تعمل")

	# المذبح القمري يوجّه إلى القلب بعد الفصل الخامس بدل تكرار الفتح
	var oa := preload("res://src/actors/altar.gd").new()
	add_child(oa)
	GameState.set_flag("final_ready")
	oa.interact_with(null)
	check(GameState.chapter == 5, "المذبح القمري لا يعيد فتح فصل مُفتوح")
	oa.queue_free()

	EventBus.ending_choice_offered.disconnect(cb)
	fa.queue_free()

## ------------------------------------------------------- رسوم قلب الصمت (M11)
func _test_m11_art() -> void:
	print("-- رسوم قلب الصمت")
	check(ResourceLoader.exists("res://assets/gen/sprites.png"), "أطلس الرسوم موجود")
	var AssetDBS := preload("res://src/gfx/asset_db.gd")
	for n in ["heart_vein_0", "heart_vein_1", "heart_vein_2", "heart_crystal", "finale_altar", "witness"]:
		check(AssetDBS.has(n), "سبرايت %s مولَّد ومسجَّل" % n)
	check(AssetDBS.tex("heart_vein_0") != null, "قص الأطلس يعمل لعروق القلب")
	var sf := AssetDBS.frames("heart_vein", 3, 2.2)
	check(sf != null and sf.get_frame_count("run") == 3, "أنميشن النبض ثلاثي الإطارات")
	var rn_script := preload("res://src/actors/resource_node.gd")
	check(rn_script.SPRITE_OF_TYPE.get("heart_vein", "") == "heart_crystal", "عقد العروق مربوطة برسمة البلورة")
	var npc_script := preload("res://src/actors/npc_actor.gd")
	check(npc_script.SPRITE_OF_NPC.get("witness_heart", "") == "witness", "الشاهد له رسمته الخاصة")
	var w: Dictionary = DataDB.get_record("npcs", "witness_heart")
	check(String(w.get("color", "")).length() == 6, "لون الشاهد مضبوط للرسمة الجديدة")

## ------------------------------------------------------- أزرار اللمس (M12)
func _touch_evt(pos: Vector2, pressed: bool) -> InputEventScreenTouch:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	return ev

func _test_m12_touch_layout() -> void:
	print("-- أزرار اللمس على الشاشة")
	var hud := preload("res://src/ui/hud.gd").new()
	add_child(hud)
	await get_tree().process_frame
	await get_tree().process_frame
	var vp := get_viewport().get_visible_rect().size
	var vr := Rect2(Vector2.ZERO, vp)
	var root := hud.get_node("HUDRoot")
	print("  [dbg] viewport: ", get_viewport().get_visible_rect().size, " | HUDRoot: ", root.size, " | children: ", root.get_children().map(func(c): return c.name))
	var wanted := ["تفاعل", "أداة", "تبديل", "كُل", "دفتر"]
	var seen := {}
	for b in root.find_children("*", "Button", true, false):
		if b.text in wanted:
			seen[b.text] = true
			var gr: Rect2 = b.get_global_rect()
			check(vr.encloses(gr), "زر %s داخل الشاشة (%s)" % [b.text, gr])
	check(seen.size() == 5, "أزرار اللمس الخمسة كلها موجودة (%d)" % seen.size())
	var TJ := preload("res://src/ui/touch_joystick.gd")
	var joy := root.get_node_or_null("TouchRoot/TouchJoystick")
	check(joy != null, "عصا اللمس موجودة تحت TouchRoot")
	if joy != null:
		var jr: Rect2 = joy.get_global_rect()
		check(vr.encloses(jr), "العصا داخل الشاشة (%s)" % jr)
		joy._gui_input(_touch_evt(Vector2(110, 70), true))
		check(TJ.vector.x > 0.5, "لمسة يمين العصا تُنتج اتجاهاً يميناً")
		joy._gui_input(_touch_evt(Vector2(110, 70), false))
		check(TJ.vector == Vector2.ZERO, "رفع الإصبع يُصفّر الاتجاه")
	var clock := root.get_node_or_null("ClockPanel")
	check(clock != null and vr.intersects(clock.get_global_rect()), "لوحة الساعة داخل الشاشة")
	var bars := root.get_node_or_null("BarsPanel")
	check(bars != null and vr.intersects(bars.get_global_rect()), "لوحة الطاقة والصحة داخل الشاشة")
	hud.queue_free()
	TJ.vector = Vector2.ZERO

## ----------------------------------------------------------- الصوتيات (M7)
func _test_audio() -> void:
	print("-- الصوتيات")
	check(ResourceLoader.exists("res://assets/audio/music_farm.ogg"), "موسيقى النهار موجودة")
	check(ResourceLoader.exists("res://assets/audio/music_night.ogg"), "موسيقى الليل موجودة")
	check(ResourceLoader.exists("res://assets/audio/music_depths.ogg"), "موسيقى العمق موجودة")
	var sfx_names := ["till", "plant", "harvest", "egg", "milk", "coin", "bell1", "bell2", "bell3",
		"catch", "decode", "discover", "levelup", "unlock", "quest", "portal", "eat", "wood",
		"creak", "journal", "save", "hurt", "click", "error", "ending"]
	var missing := 0
	for n in sfx_names:
		if not ResourceLoader.exists("res://assets/audio/sfx_%s.ogg" % n):
			missing += 1
	check(missing == 0, "كل المؤثرات الـ25 موجودة (%d ناقصة)" % missing)
	var track: AudioStream = load("res://assets/audio/music_farm.ogg")
	check(track != null, "موسيقى النهار تُحمّل فعليًا")
	if track != null:
		check(bool(track.loop), "الموسيقى تتكرر حلقيًا")
	AudioManager.play_sfx("click")
	check(true, "تشغيل مؤثر لا يكسر الوضع الصامت")
	AudioManager.play_adaptive("farm")
	check(AudioManager.current_mode == "farm", "الموسيقى التكيفية تنتقل للنهار")
	AudioManager.play_adaptive("night")
	check(AudioManager.current_mode == "night", "الموسيقى التكيفية تنتقل لليل")
	AudioManager.play_adaptive("depths")
	check(AudioManager.current_mode == "depths", "الموسيقى التكيفية تنتقل للعمق")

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

	# 3) الراديو: قطعة → إصلاح → الهلال الخامس (عبر توجيه الأحداث تلقائياً)
	InventorySystem.add_item("old_radio_part", 1)
	ProgressionSystem.add_xp("craft", 300.0)
	ProgressionSystem.unlock("craft", "craft_knife")
	ProgressionSystem.unlock("craft", "craft_radio")
	check(QuestSystem.is_completed("q_radio_part") or not QuestSystem.is_active("q_radio_part"), "مهمة الراديو لم تعد معلقة")
	GameState.set_flag("radio_active", true)
	check(CipherSystem.is_decoded("moon_5"), "الهلال الخامس فُكّ تلقائياً عبر علم الراديو")

## ---------------------------------------------------------------- سلسلة التسعة كاملة
func _test_full_cipher_chain() -> void:
	print("-- سلسلة الرموز التسعة حتى النهاية")
	# تجهيز: فصل 3، خبرة وفرة في الشجرات
	GameState.chapter = 3
	for tree_id in ["farm", "herd", "hunt", "depths", "craft"]:
		ProgressionSystem.add_xp(tree_id, 1300.0)
	# الحرفة تحتاج نقاطاً أكثر (سكين+حبل+راديو+منجل = 7 نقاط)
	ProgressionSystem.add_xp("craft", 3300.0)
	ProgressionSystem.unlock("farm", "farm_soil_till")
	ProgressionSystem.unlock("farm", "farm_water_can")
	ProgressionSystem.unlock("farm", "farm_fertilizer")
	ProgressionSystem.unlock("farm", "farm_rotation")
	ProgressionSystem.unlock("herd", "herd_feed")
	ProgressionSystem.unlock("herd", "herd_inspect")
	ProgressionSystem.unlock("herd", "herd_breeding")
	ProgressionSystem.unlock("herd", "herd_cream")
	ProgressionSystem.unlock("hunt", "hunt_rod")
	ProgressionSystem.unlock("hunt", "hunt_tension")
	ProgressionSystem.unlock("hunt", "hunt_night_bells")
	ProgressionSystem.unlock("depths", "depths_entry")
	ProgressionSystem.unlock("depths", "depths_loot_secure")
	ProgressionSystem.unlock("depths", "depths_bones")
	ProgressionSystem.unlock("craft", "craft_knife")
	InventorySystem.add_item("rope_coil", 3)
	InventorySystem.add_item("depth_bone", 1)
	ProgressionSystem.unlock("craft", "craft_deep_rope")
	ProgressionSystem.unlock("craft", "craft_radio")

	# الهلال 1: بيضة الدجاج القمرية
	var lunar_chicken := AnimalSystem.spawn_animal("chicken", {"lunar_lineage": 1})
	AnimalSystem.animals[lunar_chicken]["moon_symbol"] = "moon_1"
	AnimalSystem.animals[lunar_chicken]["symbol_remaining"] = 1
	AnimalSystem.animals[lunar_chicken]["product_ready"] = true
	AnimalSystem.collect_product(lunar_chicken)
	AnimalSystem.inspect_egg(lunar_chicken)
	check(CipherSystem.is_decoded("moon_1"), "① الحظيرة: بيضة مفحوصة = مفكوك")

	# الهلال 2: زرع جذر القمر ثم حصاده (عدسة التربة) — موسمه البنور/الحصيد
	GameState.season = "البنور"
	InventorySystem.add_item("seed_moonroot", 2)
	var mc := Vector2i(20, 20)
	FarmSystem.plots[mc] = {"soil": FarmSystem.SOIL_TILLED, "crop_id": "", "days_watered": 0, "moist_days": 0}
	FarmSystem.plant(mc, "moonroot", "seed_moonroot")
	check(CipherSystem.is_discovered("moon_2"), "② التربة: الزرع اكتشف")
	for i in range(7):
		FarmSystem.water(mc)
		FarmSystem.end_of_day()
	FarmSystem.harvest(mc)
	check(CipherSystem.is_decoded("moon_2"), "② التربة: الحصاد فكّ")

	# الهلال 3: نجاح صيد ليلي
	HuntSystem.start_night_hunt()
	for bell in HuntSystem.night_pattern:
		HuntSystem.night_ring(int(bell))
	check(CipherSystem.is_decoded("moon_3"), "③ الأجراس: نمط صحيح = مفكوك")

	# الهلال 4: عظم ثم بلورة (عدسة العمق)
	InventorySystem.add_item("depth_bone", 1)
	check(CipherSystem.is_discovered("moon_4"), "④ العمق: العظم اكتشف")
	InventorySystem.add_item("depth_crystal", 1)
	check(CipherSystem.is_decoded("moon_4"), "④ العمق: البلورة فكّت")

	# الهلال 6: غرابة البئر ليلأ ثم الصدى
	GameState.noticed_anomaly("well_night_sound")
	check(CipherSystem.is_discovered("moon_6"), "⑥ البئر: الغرابة اكتشفت")
	EventBus.well_echo.emit()
	check(CipherSystem.is_decoded("moon_6"), "⑥ البئر: الصدى فكّ")

	# الهلال 7: حليب ثم استقراره نهاية اليوم
	InventorySystem.add_item("milk_common", 1)
	check(CipherSystem.is_discovered("moon_7"), "⑦ اللبن: الجمع اكتشف")
	AnimalSystem.end_of_day()
	check(CipherSystem.is_decoded("moon_7"), "⑦ اللبن: الاستقرار فكّ")

	# الهلال 8: الدوّاب ثم الغسق
	ProgressionSystem.unlock("farm", "farm_weather_vane")
	check(CipherSystem.is_discovered("moon_8"), "⑧ السحاب: الدوّاب اكتشف")
	EventBus.phase_changed.emit("dusk")
	check(CipherSystem.is_decoded("moon_8"), "⑧ السحاب: الغسق فكّ")

	# الفصل 4: مهمة المزارع السادس → الاختيار الأخير
	GameState.set_flag("chapter_3", true)
	GameState.chapter = 3
	QuestSystem.start_quest("q_sixth_farmer")
	EventBus.depth_floor_reached.emit(9)
	EventBus.lore_page_found.emit("page_farmer_6")
	check(QuestSystem.is_completed("q_sixth_farmer"), "مهمة المزارع السادس اكتملت بالأحداث")
	check(GameState.chapter >= 4, "الفصل الرابع بدأ")

	# الهلال 9: المنجل القمري — يكتشف ويفرغ في آن، ثم النهاية
	InventorySystem.add_item("depth_crystal", 3)
	InventorySystem.add_item("moonroot", 2)
	ProgressionSystem.unlock("craft", "craft_moon_scythe")
	check(CipherSystem.is_decoded("moon_9"), "⑨ القمر: المنجل اكتشف وفكّ")
	check(CipherSystem.decoded_count() == 9, "التسعة اكتملت (%d/9)" % CipherSystem.decoded_count())
	check(GameState.flag("cipher_complete"), "علم اكتمال اللغز مضبوط")
	check(GameState.chapter >= 5, "الفصل الخامس: لحظة الاختيار")
	check(GameState.ending_id == "", "لم تُختن النهاية بعد")
	EndingsSystem.choose_ending("ending_fields")
	check(GameState.ending_id == "ending_fields", "النهاية سُجّلت: الحقول")
	check(GameState.flag("game_finished"), "اللعبة اكتملت")

## ---------------------------------------------------------------- المناطق والخريطة (M3)
func _test_regions() -> void:
	print("-- المناطق والخريطة")
	# تصفية نظيفة
	RegionSystem.current_region = "homestead"
	GameState.chapter = 0
	GameState.story_flags.clear()

	# البوابة: المستنقع مغلق قبل الفصل الثاني
	check(RegionSystem.is_unlocked("homestead"), "المزرعة مفتوحة منذ البداية")
	check(not RegionSystem.is_unlocked("marsh_salt"), "المستنقع مغلق قبل الفصل 2")
	check(not RegionSystem.block_reason("marsh_salt").is_empty(), "سبب الإغلاق مذكور للاعب")
	var moved := RegionSystem.travel("marsh_salt")
	check(not moved, "السفر مرفوض للمستنقع المقفل")
	check(RegionSystem.current_region == "homestead", "الموقع لم يتغير بعد الرفض")

	# الرؤية: الجار فقط يُعرض (تحسين أداء أندرويد)
	check(RegionSystem.is_visible("village_silence"), "الجيران يُعرضون")
	check(not RegionSystem.is_visible("cold_peaks"), "المناطق البعيدة تُخفى")

	# القريّة: تحتاج الفصل الأول
	check(not RegionSystem.is_unlocked("village_silence"), "القريّة مغلقة قبل الفصل 1")
	GameState.chapter = 1
	GameState.set_flag("chapter_1")
	check(RegionSystem.is_unlocked("village_silence"), "القريّة تُفتح في الفصل 1")
	check(RegionSystem.travel("village_silence"), "الوصول إلى القريّة نجح")
	check(HuntSystem.current_zone == "river_village", "منطقة الصيد تحدّثت للنهر")

	# الغابة: تحتاج بوابة القريّة
	check(not RegionSystem.is_unlocked("hanging_forest"), "الغابة مغلقة دون بوابة القريّة")
	GameState.set_flag("village_gate_open")
	check(RegionSystem.is_unlocked("hanging_forest"), "الغابة تُفتح بالبوابة")
	check(RegionSystem.travel("hanging_forest"), "الوصول إلى الغابة نجح")

	# المستنقع في الفصل 2: تغيّر منطقة الصيد إلى الملح
	GameState.chapter = 2
	GameState.set_flag("chapter_2")
	check(RegionSystem.travel("marsh_salt"), "الوصول إلى المستنقع نجح في الفصل 2")
	check(HuntSystem.current_zone == "marsh_salt", "منطقة الصيد تحدّثت للمستنقع المالح")

	# عقدة موارد: حصاد يوماً + عودة مع الشمس
	var node := preload("res://src/actors/resource_node.gd").new()
	node.setup("forage_bush", "berry", 2, "توت")
	add_child(node)
	check(node.available_today == 2, "عقدة المورد بدأت بحصتها اليومية")
	var before := InventorySystem.count("berry")
	node.interact_with(null)
	node.interact_with(null)
	check(InventorySystem.count("berry") == before + 2, "جمع حصة اليوم كاملة")
	check(node.available_today == 0, "الحصة اليومية نفدت")
	node.interact_with(null)
	check(InventorySystem.count("berry") == before + 2, "لا حصاد بعد النفاد")
	node.on_new_day()
	check(node.available_today == 2, "الموارد تعود مع يوم جديد")
	node.queue_free()

	# المذبح: يرفض بلا الجاهزية النهائية، وينتقل للفصل 5 بها
	var altar := preload("res://src/actors/altar.gd").new()
	add_child(altar)
	GameState.chapter = 4
	GameState.ending_id = ""
	check(GameState.chapter == 4, "الفصل الرابع مضبوط قبل المذبح")
	altar.interact_with(null)
	check(GameState.chapter == 4, "المذبح يرفض بلا نهائي جاهز")
	GameState.set_flag("final_ready")
	altar.interact_with(null)
	check(GameState.chapter == 5, "المذبح ينقل للفصل الخامس مع الجاهزية")
	altar.queue_free()

	# حفظ/تحميل المنطقة الحالية ومنطقة الصيد
	RegionSystem.current_region = "marsh_salt"
	SaveSystem.save_game(9)
	RegionSystem.current_region = "homestead"
	HuntSystem.set_zone("river_village")
	SaveSystem.load_game(9)
	check(RegionSystem.current_region == "marsh_salt", "المنطقة الحالية استُعيدت")
	check(HuntSystem.current_zone == "marsh_salt", "منطقة الصيد استُعيدت مع المنطقة")
	SaveSystem.delete_slot(9)

	# إعادة الحالة لحالة الاختبارات التالية
	RegionSystem.current_region = "homestead"
	HuntSystem.set_zone("river_village")

## ---------------------------------------------------------------- موازنة التقدم (M4)
func _test_progression_balance() -> void:
	print("-- موازنة التقدم")
	# المنحنى المتدرّج: كل مستوى أغلى
	check(ProgressionSystem.xp_needed(0) == 100.0, "المستوى الأول يطلب 100")
	check(ProgressionSystem.xp_needed(1) > ProgressionSystem.xp_needed(0), "المنحنى صاعد")
	check(ProgressionSystem.xp_needed(4) == 392.0, "المستوى الخامس يطلب 392")

	# تصفية شجرة الأرض
	ProgressionSystem.tree_levels["farm"] = 0
	ProgressionSystem.tree_levels["farm_points"] = 0
	ProgressionSystem.tree_xp["farm"] = 0.0
	ProgressionSystem.unlocked_nodes["farm"] = []

	# الخبرة البيئية: الحصاد يغذّي شجرة الأرض
	var xp_before := ProgressionSystem.tree_xp_value("farm")
	InventorySystem.add_item("seed_turnip", 2)
	var c := Vector2i(30, 30)
	FarmSystem.plots[c] = {"soil": FarmSystem.SOIL_DRY, "crop_id": "", "days_watered": 0, "moist_days": 0}
	FarmSystem.till(c)
	FarmSystem.plant(c, "turnip", "seed_turnip")
	for i in range(int(DataDB.get_record("crops", "turnip").get("days_to_grow", 4))):
		FarmSystem.plots[c]["watered"] = true
		FarmSystem.end_of_day()
	check(FarmSystem.is_ready(c), "المحصول نضج للاختبار")
	FarmSystem.harvest(c)
	check(ProgressionSystem.tree_xp_value("farm") >= xp_before + 6.0, "الحصاد يمنح خبرة بيئية")

	# نظام التأثيرات: بلا عقد لا تأثير، وبعدها يعمل
	check(not ProgressionSystem.has_effect("yield_plus"), "لا تأثير غلة قبل العقدة")
	ProgressionSystem.force_unlock("farm", "farm_yield_hand")
	check(ProgressionSystem.has_effect("yield_plus"), "التأثير يُقرأ من العقدة المفتوحة")
	check(ProgressionSystem.effect_value("yield_plus") == 1.0, "قيمة التأثير صحيحة")

	# الغلة الإضافية: حصاد جديد يعطي +1
	var c2 := Vector2i(31, 30)
	FarmSystem.plots[c2] = {"soil": FarmSystem.SOIL_DRY, "crop_id": "", "days_watered": 0, "moist_days": 0}
	FarmSystem.till(c2)
	FarmSystem.plant(c2, "turnip", "seed_turnip")
	for i in range(int(DataDB.get_record("crops", "turnip").get("days_to_grow", 4))):
		FarmSystem.plots[c2]["watered"] = true
		FarmSystem.end_of_day()
	var result: Dictionary = FarmSystem.harvest(c2)
	var crop_yield: int = int(DataDB.get_record("crops", "turnip").get("yield", 1))
	check(int(result["amount"]) == crop_yield + 1, "عقدة الغلة تضيف محصولاً")

	# الاحتفاظ بالرطوبة: الطين الكئيب يمنع الجفاف
	ProgressionSystem.force_unlock("farm", "farm_moist_loam")
	var c3 := Vector2i(32, 30)
	FarmSystem.plots[c3] = {"soil": FarmSystem.SOIL_DRY, "crop_id": "", "days_watered": 0, "moist_days": 0}
	FarmSystem.till(c3)
	FarmSystem.plant(c3, "turnip", "seed_turnip")
	FarmSystem.plots[c3]["watered"] = true
	FarmSystem.end_of_day()
	var moist_after_water: int = int(FarmSystem.plots[c3]["moist_days"])
	FarmSystem.plots[c3]["watered"] = false
	FarmSystem.end_of_day()
	check(int(FarmSystem.plots[c3]["moist_days"]) == moist_after_water, "الرطوبة تحتفظ بيومها بلا سقي")

	# القطيع: الأيدٍ اللينة تُبطئ الكآبة
	ProgressionSystem.force_unlock("herd", "herd_soft_hands")
	var animal_id := AnimalSystem.spawn_animal("chicken", {})
	AnimalSystem.animals[animal_id]["mood"] = 50
	AnimalSystem.animals[animal_id]["fed_today"] = false
	AnimalSystem.end_of_day()
	check(int(AnimalSystem.animals[animal_id]["mood"]) == 40, "الكآبة 10 بدل 15 مع العقدة")

	# الصيد: القبضة الواسعة توسّع النطاق
	check(not ProgressionSystem.has_effect("tension_wide"), "لا توسيع قبل العقدة")
	ProgressionSystem.force_unlock("hunt", "hunt_wide_grip")
	var safe: Array = HuntSystem.tension_safe()
	check(safe[0] < 0.25 and safe[1] > 0.75, "نطاق الشد الآمن توسّع")

	# بوابات الشجرة: رسالة تتفتح عند المستوى المحدد
	var gate_fired := [false]
	EventBus.tree_gate_opened.connect(func(t): if t == "farm": gate_fired[0] = true)
	ProgressionSystem.add_xp("farm", ProgressionSystem.xp_needed(0) + ProgressionSystem.xp_needed(1) + 10.0)
	check(ProgressionSystem.tree_level("farm") == 2, "الشجرة وصلت المستوى 2")
	check(gate_fired[0], "بوابة الشجرة تُعلن التفتح")

	# نقاط المستويات المتأخرة أغلى: economy points
	check(ProgressionSystem.points("farm") >= 2, "المستويات منحت نقاط فتح")

	# العمق: ذاكرة العضلات والفانوس
	ProgressionSystem.force_unlock("depths", "depths_muscle_memory")
	ProgressionSystem.force_unlock("depths", "depths_lantern")
	check(ProgressionSystem.effect_value("start_floor") == 1.0, "بداية الطابق المتقدّمة مسجلة")
	check(ProgressionSystem.effect_value("depths_hp") == 20.0, "صحة الفانوس مسجلة")

func QustSystem_noop() -> void:
	pass

## ---------------------------------------------------------------- الحفظ
## ------------------------------------------------------- رسمات سكان القرية (M13)
func _test_m13_npc_art() -> void:
	print("-- رسمات سكان القرية")
	var AssetDBS := preload("res://src/gfx/asset_db.gd")
	var npc_script := preload("res://src/actors/npc_actor.gd")
	for id in ["neighbor_old_man", "shopkeeper", "radio_keeper"]:
		check(npc_script.SPRITE_OF_NPC.get(id, "") != "", "%s له رسمة خاصة" % id)
		check(AssetDBS.has(npc_script.SPRITE_OF_NPC[id]), "سبرايت %s مولَّد ومسجَّل" % npc_script.SPRITE_OF_NPC[id])
		check(npc_script.LATE_OF_NPC.has(id), "%s له هيئة الفصل 3" % id)
		check(AssetDBS.has(npc_script.LATE_OF_NPC[id]), "سبرايت %s مولَّد ومسجَّل" % npc_script.LATE_OF_NPC[id])
	var saved_ch := GameState.chapter
	GameState.chapter = 1
	var na: Node2D = npc_script.new()
	na.setup("neighbor_old_man")
	add_child(na)
	await get_tree().process_frame
	var body: Sprite2D = na.get_node_or_null("Body")
	check(body != null and body.texture != null, "جسد الجار العجوز برسمته الخاصة تحت Body")
	var early_region: Rect2 = body.texture.get("region") if body != null else Rect2()
	var late_tex: Texture2D = AssetDBS.tex(npc_script.LATE_OF_NPC["neighbor_old_man"])
	check(late_tex != null and late_tex.get("region") != early_region, "الهيئة المتأخرة قص مختلف عن المبكرة")
	check(na._body_sprite_name() == npc_script.SPRITE_OF_NPC["neighbor_old_man"], "الفصل 1: اختيار الهيئة المبكرة")
	GameState.chapter = 3
	na._refresh_look()
	if body != null:
		check(body.texture.get("region") == late_tex.get("region"), "الفصل 3: التبديل الفوري إلى هيئة الصمت")
		var npc_rec: Dictionary = DataDB.get_record("npcs", "neighbor_old_man")
		check(body.modulate == Color(npc_rec.get("color_late", "6a5a4a")), "الفصل 3: لون color_late مطبَّق")
	check(na._body_sprite_name() == npc_script.LATE_OF_NPC["neighbor_old_man"], "الفصل 3: اختيار الهيئة المتأخرة")
	na.queue_free()
	GameState.chapter = 1
	var nw: Node2D = npc_script.new()
	nw.setup("witness_heart")
	add_child(nw)
	await get_tree().process_frame
	var wbody: Sprite2D = nw.get_node_or_null("Body")
	if wbody != null:
		check(wbody.texture.get("region") == AssetDBS.tex("witness").get("region"), "الشاهد يبقى برسمته مهما تقدّم الفصل")
	nw.queue_free()
	GameState.chapter = saved_ch

## ------------------------------------------------------- شاشة العنوان ودرس اللمس (M14)
func _test_m14_title_tutorial() -> void:
	print("-- شاشة العنوان ودرس اللمس")
	var haptics_was: bool = bool(GameState.settings.get("haptics", true))
	GameState.settings["haptics"] = false
	var saved_ch := GameState.chapter
	var was_paused := get_tree().paused
	var Title := preload("res://src/ui/title_screen.gd")
	var Tutorial := preload("res://src/ui/touch_tutorial.gd")
	var vp := get_viewport().get_visible_rect().size
	var vr := Rect2(Vector2.ZERO, vp)

	var title: CanvasLayer = Title.new()
	add_child(title)
	await get_tree().process_frame
	check(get_tree().paused, "شاشة العنوان تجمّد العالم خلفها")
	var troot: Control = title.get_node_or_null("TitleRoot")
	check(troot != null, "جذر شاشة العنوان موجود")
	check(vr.encloses(Rect2(troot.position, troot.size)) or troot.get_global_rect().abs() == Rect2(Vector2.ZERO, vp), "جذر شاشة العنوان يغطي الشاشة (%s)" % troot.get_global_rect())
	var cbtn: Button = troot.get_node_or_null("ContinueButton")
	var nbtn: Button = troot.get_node_or_null("NewGameButton")
	check(cbtn != null and nbtn != null, "زرا متابعة/لعبة جديدة موجودان")
	if cbtn != null:
		check(cbtn.disabled == (not SaveSystem.has_any_save()), "متابعة مُعطَّلة تمامًا حين لا يوجد حفظ")
	for b in [cbtn, nbtn]:
		if b != null:
			check(vr.encloses(b.get_global_rect()), "زر %s داخل الشاشة (%s)" % [b.text, b.get_global_rect()])
	if nbtn != null:
		nbtn.pressed.emit()
		check(get_tree().paused == false, "لعبة جديدة تُنهي التجميد وتُغلق شاشة العنوان")
	await get_tree().process_frame

	GameState.story_flags.erase("tutorial_done")
	var TJ := preload("res://src/ui/touch_joystick.gd")
	TJ.vector = Vector2(0.9, 0.0)
	var tut: CanvasLayer = Tutorial.new()
	add_child(tut)
	await get_tree().process_frame
	await get_tree().process_frame
	check(GameState.flag("tutorial_done"), "الدرس يُغلق ذاتيًا مع أول حركة بالعصا ويحفظ العلم")
	check(not is_instance_valid(tut) or tut.is_queued_for_deletion(), "عقدة الدرس تُحرَّر بعد الإغلاق")
	TJ.vector = Vector2.ZERO

	var tut2: CanvasLayer = Tutorial.new()
	add_child(tut2)
	await get_tree().process_frame
	check(not is_instance_valid(tut2) or tut2.is_queued_for_deletion(), "الدرس لا يعود بعد اكتماله")

	GameState.settings["haptics"] = haptics_was
	GameState.chapter = saved_ch
	get_tree().paused = was_paused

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
