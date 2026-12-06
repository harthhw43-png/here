extends Node
## نظام الصيد — الصيد في نهر القرية، المستنقع المالح، وصيد الليل (الأجراس).
## يتبع منطقة الصيد، السمك حسب المنطقة/الموسم/الطور الزمني، ونظام شدّ (tension).

signal bite_started(fish_id: String)
signal catch_resolved(fish_id: String, success: bool)
signal bell_rung(bell_id: int)

var current_zone: String = "river_village"
var tension: float = 0.0           # شد الخيط 0..1
var active_fight: bool = false
var fight_fish_id: String = ""
var fight_hp: float = 0.0
var fight_duration: float = 0.0
var night_mode: bool = false       # صيد الليل بالأجراس — رموز قمر صوتية

const TENSION_SAFE := [0.25, 0.75]

## نطاق الشد الآمن الفعلي — القبضة الواسعة توسّعه
func tension_safe() -> Array:
	var w := float(ProgressionSystem.effect_value("tension_wide"))
	return [TENSION_SAFE[0] - w, TENSION_SAFE[1] + w]

func set_zone(zone_id: String) -> void:
	current_zone = zone_id
	EventBus.hunt_zone_changed.emit(zone_id)

## اختيار سمكة حسب: المنطقة، الموسم، الطور، العُدة
func roll_fish() -> String:
	var candidates: Array[String] = []
	for id in DataDB.ids("fish"):
		var f: Dictionary = DataDB.get_record("fish", id)
		if f.get("zones", []).has(current_zone) or current_zone == "depths_pool":
			if f.get("seasons", GameState.SEASONS).has(GameState.season):
				var phases = f.get("phases", ["day", "night", "dusk", "dawn"])
				if phases.has(TimeSystem.phase) or night_mode:
					# وزن الندرة
					var weight := int(f.get("weight", 10))
					for i in range(weight):
						candidates.append(id)
	if candidates.is_empty():
		return ""
	return candidates.pick_random()

func start_fight(fish_id: String) -> void:
	var f: Dictionary = DataDB.get_record("fish", fish_id)
	if f.is_empty():
		return
	fight_fish_id = fish_id
	fight_hp = float(f.get("hp", 3))
	fight_duration = float(f.get("fight_seconds", 8.0))
	tension = 0.5
	active_fight = true
	EventBus.bite_started.emit(fish_id)

func pull(strength: float) -> void:
	if not active_fight:
		return
	tension = clampf(tension + strength, 0.0, 1.0)
	var safe: Array = tension_safe()
	if tension < safe[0]:
		fight_hp -= 0.05
	elif tension > safe[1]:
		fight_hp -= 0.02
	else:
		fight_hp -= 0.12

func _process(delta: float) -> void:
	if not active_fight:
		return
	fight_duration -= delta
	tension = clampf(tension - delta * 0.15, 0.0, 1.0)
	if fight_duration <= 0.0:
		resolve(fight_hp <= 0.0)
	elif fight_hp <= 0.0:
		resolve(true)

func resolve(success: bool) -> void:
	var fish_id := fight_fish_id
	active_fight = false
	if success:
		var f: Dictionary = DataDB.get_record("fish", fish_id)
		InventorySystem.add_item(f.get("item_id", "fish_generic"), 1)
		# الطُّعم والعُقد: احتمال سمكة إضافية
		if randf() < ProgressionSystem.effect_value("catch_plus"):
			InventorySystem.add_item(f.get("item_id", "fish_generic"), 1)
		GameState.stats["fish_caught"] += 1
		EventBus.fish_caught.emit(fish_id, int(f.get("rarity", 1)))
		# خبرة بيئية: كل صيدة ناجحة تغذّي شجرة الصيد
		ProgressionSystem.add_xp("hunt", 7.0)
	catch_resolved.emit(fish_id, success)

## صيد الليل بالأجراس — مطابقة نمط صوتي. كل مطابقة ناجحة تكشف جزءاً من رمز قمر.
const NIGHT_PATTERNS := [
	[1, 3, 2], [2, 1, 3, 2], [3, 3, 1, 2, 1], [1, 2, 3, 1, 3, 2],
	[2, 3, 1, 1, 3, 2, 1], [3, 1, 2, 3, 1, 2, 3, 1],
	[1, 3, 2, 1, 3, 1, 2, 3], [2, 1, 1, 3, 2, 3, 1, 2],
	[3, 2, 1, 3, 1, 1, 2, 3, 2],
]
var night_pattern: Array = []
var night_input: Array = []
var night_active: bool = false

func start_night_hunt() -> void:
	night_pattern = NIGHT_PATTERNS[min(GameState.chapter, NIGHT_PATTERNS.size() - 1)]
	night_input = []
	night_active = true
	night_mode = true

func night_ring(bell_id: int) -> void:
	if not night_active:
		return
	bell_rung.emit(bell_id)
	night_input.append(bell_id)
	if night_input.size() >= night_pattern.size():
		var ok := true
		for i in range(night_pattern.size()):
			if night_input[i] != night_pattern[i]:
				ok = false
				break
		night_active = false
		night_mode = false
		if ok:
			# نجاح النمط الصوتي: يكشف ويفرغ الهلال الثالث في آن
			CipherSystem.route_event("night_hunt_success")

func to_save() -> Dictionary:
	return {"current_zone": current_zone}

func from_save(data: Dictionary) -> void:
	current_zone = data.get("current_zone", "river_village")
