extends Node
## مدير العمق — الطبقة الروغلايك.
## نزول = تشغيلة (run) عبر طوابق إجرائية من الغرف المتصلة.
## الموت يفقد الغنائم غير المُحصّنة فقط؛ المزرعة آمنة دائماً.
## كل طابق يفتح عمقاً قصصياً — عظام، لوحات، سجلات المزارعين الستة.

signal run_state_changed()

enum RoomType { COMBAT, TREASURE, STORY, WELL, EXIT, BOSS }

var in_run: bool = false
var floor_index: int = 1
var run_seed: int = 0
var run_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var hp: float = 100.0
var hp_max: float = 100.0
var boons: Array[String] = []           # تعديلات هذه التشغيلة
var collected_loot: Dictionary = {}     # item_id -> amount (يُفقد جزئياً عند الموت)
var secured_loot: Dictionary = {}       # غنائم مُحصّنة (تُنقذ عند البئر)
var weapons_owned: Array[String] = []
var current_weapon: String = "scythe_basic"
var rooms: Dictionary = {}              # room_id -> {type, pos, edges, visited, cleared}
var current_room: String = ""
var story_pages_found: Array[String] = []

const MAX_FLOORS := 12

func start_run() -> bool:
	if in_run:
		return false
	# بوابة: العمق يُفتح بعقدة depths_entry فقط
	if not ProgressionSystem.is_unlocked("depths", "depths_entry"):
		EventBus.notification.emit("مغلق", "البئر لا يستجيب. تحتاج حبلاً أطول.", "warn")
		return false
	in_run = true
	# ذاكرة العضلات: البداية من طابق أبعد
	floor_index = 1 + int(ProgressionSystem.effect_value("start_floor"))
	run_seed = int(Time.get_unix_time_from_system())
	run_rng.seed = run_seed
	hp_max = 100.0 + float(ProgressionSystem.tree_level("depths")) * 8.0 + ProgressionSystem.effect_value("depths_hp")
	hp = hp_max
	boons = []
	collected_loot = {}
	secured_loot = {}
	rooms = _generate_floor(floor_index)
	current_room = _entry_room()
	GameState.mode = "depths"
	GameState.stats["depths_runs"] += 1
	GameState.set_flag("depths_visited", true)
	EventBus.depth_run_started.emit(floor_index, run_seed)
	EventBus.ui_mode_requested.emit("depths")
	run_state_changed.emit()
	return true

## توليد طابق: مخطط غرف على شبكة، متصل، مع خروج وبئر وكنوز
func _generate_floor(floor_num: int) -> Dictionary:
	var out: Dictionary = {}
	var room_count: int = clampi(4 + floor_num * 2, 5, 16)
	var grid := {}
	var positions: Array[Vector2i] = []
	var start := Vector2i.ZERO
	grid[start] = true
	positions.append(start)
	# نمو عشوائي متصل (random walk متفرع)
	while positions.size() < room_count:
		var base: Vector2i = positions[run_rng.randi_range(0, positions.size() - 1)]
		var dirs := [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
		var d: Vector2i = dirs[run_rng.randi_range(0, 3)]
		var next: Vector2i = base + d
		if grid.has(next):
			continue
		grid[next] = true
		positions.append(next)
	# تعيين الأنواع
	var entry_room := ""
	for i in range(positions.size()):
		var pos: Vector2i = positions[i]
		var type: int = RoomType.COMBAT
		if pos == start:
			type = RoomType.EXIT
			entry_room = "room_%d_%d" % [pos.x, pos.y]
		elif i == positions.size() - 1:
			type = RoomType.BOSS if floor_num % 3 == 0 else RoomType.TREASURE
		out["room_%d_%d" % [pos.x, pos.y]] = {
			"pos": [pos.x, pos.y],
			"type": type,
			"visited": pos == start,
			"cleared": pos == start,
			"edges": [],
			"floor": floor_num,
			"content": {},
		}
	# ربط الحواف بين الخلايا المتجاورة
	for room_id in out:
		var pos := Vector2i(out[room_id]["pos"][0], out[room_id]["pos"][1])
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var nid := "room_%d_%d" % [pos.x + d.x, pos.y + d.y]
			if out.has(nid):
				out[room_id]["edges"].append(nid)
	# محتوى الغرف
	for room_id in out:
		var room: Dictionary = out[room_id]
		match int(room["type"]):
			RoomType.TREASURE:
				room["content"] = {"loot_table": "depths_loot_t%d" % clampi(floor_num, 1, 4)}
			RoomType.COMBAT:
				room["content"] = {"enemies": _roll_enemies(floor_num)}
			RoomType.STORY:
				room["content"] = {"page_id": _roll_story_page(floor_num)}
			RoomType.WELL:
				room["content"] = {}
			RoomType.BOSS:
				room["content"] = {"boss_id": "depths_boss_%d" % clampi(floor_num / 3, 1, 4)}
	EventBus.depth_floor_generated.emit(floor_num, out.size())
	return out

func _roll_enemies(floor_num: int) -> Array:
	var n := clampi(1 + floor_num / 2, 1, 5)
	var pool: Array = []
	for id in DataDB.ids("depth_enemies"):
		# أعداء الأعماق السفلى لا يظهرون في الطوابق العليا (min_floor في البيانات)
		if floor_num >= int(DataDB.get_record("depth_enemies", id).get("min_floor", 1)):
			pool.append(id)
	if pool.is_empty():
		return []
	var out := []
	for i in range(n):
		out.append(pool[run_rng.randi_range(0, pool.size() - 1)])
	return out

func _roll_story_page(floor_num: int) -> String:
	# صفحات القصة: سجلات المزارعين الستة — تُوزّع حسب العمق
	var pages: Array[String] = []
	for id in DataDB.ids("story_pages"):
		var p: Dictionary = DataDB.get_record("story_pages", id)
		if int(p.get("min_floor", 1)) <= floor_num:
			pages.append(id)
	if pages.is_empty():
		return ""
	var not_found: Array[String] = []
	for p in pages:
		if p not in story_pages_found:
			not_found.append(p)
	if not_found.is_empty():
		return ""
	return not_found[run_rng.randi_range(0, not_found.size() - 1)]

func _entry_room() -> String:
	for room_id in rooms:
		if int(rooms[room_id]["type"]) == RoomType.EXIT:
			return room_id
	return rooms.keys()[0] if rooms.size() > 0 else ""

func move_to_room(room_id: String) -> void:
	if not rooms.has(room_id):
		return
	current_room = room_id
	rooms[room_id]["visited"] = true
	run_state_changed.emit()
	var room: Dictionary = rooms[room_id]
	match int(room["type"]):
		RoomType.STORY:
			var page_id: String = room.get("content", {}).get("page_id", "")
			if page_id != "" and page_id not in story_pages_found:
				story_pages_found.append(page_id)
				var page: Dictionary = DataDB.get_record("story_pages", page_id)
				EventBus.lore_page_found.emit(page_id)
				EventBus.notification.emit("لوحة قديمة", page.get("title_ar", page_id), "mystery")
				ProgressionSystem.add_xp("depths", 30.0)
		RoomType.WELL:
			secure_loot()

## قتال مبسّط قائم على السلاح والتعديلات — النسخة المنطقية (الشكل البصري لاحقاً)
func fight_enemy(enemy_id: String) -> Dictionary:
	var e: Dictionary = DataDB.get_record("depth_enemies", enemy_id)
	var weapon: Dictionary = DataDB.get_record("weapons", current_weapon)
	var enemy_hp: float = float(e.get("hp", 10)) * (1.0 + 0.15 * (floor_index - 1))
	var enemy_dmg: float = float(e.get("dmg", 5))
	var turns := 0
	while enemy_hp > 0.0 and hp > 0.0 and turns < 50:
		turns += 1
		enemy_hp -= float(weapon.get("dmg", 5)) * _boon_damage_mult()
		hp -= enemy_dmg * _boon_defense_mult()
	var won := enemy_hp <= 0.0
	if won:
		rooms[current_room]["cleared"] = true
		EventBus.enemy_defeated.emit(enemy_id)
		# غنائم
		for item in e.get("loot", {}):
			var amt := int(e["loot"][item])
			collected_loot[item] = int(collected_loot.get(item, 0)) + amt
			InventorySystem.add_item(item, amt)
		ProgressionSystem.add_xp("depths", 12.0)
		run_state_changed.emit()
	else:
		_end_run("died")
	return {"won": won, "turns": turns}

func _boon_damage_mult() -> float:
	var m := 1.0
	for b in boons:
		var bd: Dictionary = DataDB.get_record("boons", b)
		m += float(bd.get("dmg_mult", 0.0))
	return m

func _boon_defense_mult() -> float:
	var m := 1.0
	for b in boons:
		var bd: Dictionary = DataDB.get_record("boons", b)
		m += float(bd.get("dmg_taken_mult", 0.0))
	return max(0.1, m)

## بئر الطابق: يُحصّن الغنائم + يشفي قليلاً + يتيح النزول
func secure_loot() -> void:
	for item in collected_loot:
		secured_loot[item] = int(secured_loot.get(item, 0)) + collected_loot[item]
	collected_loot = {}
	hp = minf(hp + hp_max * 0.35, hp_max)
	run_state_changed.emit()
	EventBus.notification.emit("بئر العمق", "غنائمك الآن آمنة. الطبقة التالية تنتظر.", "good")

func descend() -> bool:
	if not _current_room_is_exit() and not _current_room_cleared():
		EventBus.notification.emit("مغلق", "طابقك لم يُطهَّر بعد.", "warn")
		return false
	if floor_index >= MAX_FLOORS:
		_end_run("escaped")
		return true
	floor_index += 1
	rooms = _generate_floor(floor_index)
	current_room = _entry_room()
	GameState.stats["depths_best_floor"] = maxi(GameState.stats["depths_best_floor"], floor_index)
	EventBus.depth_floor_reached.emit(floor_index)
	run_state_changed.emit()
	return true

func _current_room_is_exit() -> bool:
	return int(rooms.get(current_room, {}).get("type", -1)) == int(RoomType.EXIT)

func _current_room_cleared() -> bool:
	return bool(rooms.get(current_room, {}).get("cleared", false))

func take_boon(boon_id: String) -> void:
	if boon_id in boons:
		return
	boons.append(boon_id)
	EventBus.boon_taken.emit(boon_id)
	ProgressionSystem.add_xp("depths", 8.0)

func offer_boons(count: int = 3) -> Array:
	count += int(ProgressionSystem.effect_value("boon_extra"))
	var pool := DataDB.ids("boons")
	var out: Array = []
	for i in range(min(count, pool.size())):
		var b: String = pool[run_rng.randi_range(0, pool.size() - 1)]
		if b not in out and b not in boons:
			out.append(b)
	if out.size() > 0:
		EventBus.boon_offered.emit(out)
	return out

func equip_weapon(weapon_id: String) -> void:
	if weapon_id in weapons_owned or weapon_id == current_weapon:
		current_weapon = weapon_id
		EventBus.weapon_changed.emit(weapon_id)
		return
	weapons_owned.append(weapon_id)
	current_weapon = weapon_id
	EventBus.weapon_changed.emit(weapon_id)

func _end_run(result: String) -> void:
	if not in_run:
		return
	in_run = false
	# نقل الغنائم: الآمنة دائماً، غير الآمنة تُفقد جزئياً عند الموت
	if result == "died":
		GameState.stats["depths_deaths"] += 1
		for item in collected_loot:
			var keep := int(collected_loot[item] / 2)
			if keep > 0:
				secured_loot[item] = int(secured_loot.get(item, 0)) + keep
		collected_loot = {}
	var summary := {
		"result": result, "floor": floor_index,
		"loot": secured_loot, "pages": story_pages_found.duplicate(),
	}
	# الحبكة التنفيذية: الخروج من العمق بلوحة قصوية يدفع الفصول
	var pages_found: Array = summary["pages"]
	if result == "escaped" and not pages_found.is_empty():
		if GameState.chapter == 1:
			DialogueSystem.advance_chapter(2)
		elif GameState.chapter == 2 and pages_found.size() >= 4:
			DialogueSystem.advance_chapter(3)
	story_pages_found = []
	GameState.mode = "farm"
	EventBus.depth_run_ended.emit(result, summary)
	EventBus.ui_mode_requested.emit("farm")
	run_state_changed.emit()

func retreat() -> void:
	_end_run("retreated")

func to_save() -> Dictionary:
	return {
		"in_run": in_run, "floor_index": floor_index, "run_seed": run_seed,
		"hp": hp, "hp_max": hp_max, "boons": boons,
		"collected_loot": collected_loot, "secured_loot": secured_loot,
		"weapons_owned": weapons_owned, "current_weapon": current_weapon,
		"story_pages_found": story_pages_found,
	}

func from_save(data: Dictionary) -> void:
	in_run = bool(data.get("in_run", false))
	floor_index = int(data.get("floor_index", 1))
	run_seed = int(data.get("run_seed", 0))
	run_rng.seed = run_seed
	hp = data.get("hp", 100.0)
	hp_max = data.get("hp_max", 100.0)
	boons = []
	for b in data.get("boons", []):
		boons.append(String(b))
	collected_loot = data.get("collected_loot", {})
	secured_loot = data.get("secured_loot", {})
	weapons_owned = []
	for w in data.get("weapons_owned", []):
		weapons_owned.append(String(w))
	current_weapon = data.get("current_weapon", "scythe_basic")
	story_pages_found = []
	for p in data.get("story_pages_found", []):
		story_pages_found.append(String(p))
	if in_run:
		rooms = _generate_floor(floor_index)
		current_room = _entry_room()
		GameState.mode = "depths"
