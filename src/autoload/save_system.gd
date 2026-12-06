extends Node
## نظام الحفظ — حفظ/تحميل JSON من user:// مع فتحات متعددة وحفظ تلقائي.
## كل نظام له to_save()/from_save(). الحفظ يجمعها كلها في ملف واحد.

const SAVE_VERSION := 1
const AUTO_SLOT := 0

func _ready() -> void:
	EventBus.day_ending.connect(_on_day_ending)
	EventBus.depth_run_ended.connect(_on_run_ended)

func save_slot_path(slot: int) -> String:
	return "user://save_%d.json" % slot

func save_game(slot: int = 1) -> bool:
	var data := {
		"version": SAVE_VERSION,
		"timestamp": Time.get_datetime_string_from_system(),
		"game_state": GameState.to_save(),
		"time": TimeSystem.to_save(),
		"inventory": InventorySystem.to_save(),
		"farm": FarmSystem.to_save(),
		"animals": AnimalSystem.to_save(),
		"hunt": HuntSystem.to_save(),
		"progression": ProgressionSystem.to_save(),
		"cipher": CipherSystem.to_save(),
		"dialogue": DialogueSystem.to_save(),
		"quests": QuestSystem.to_save(),
		"depths": DepthsManager.to_save(),
		"region": RegionSystem.to_save(),
	}
	var f := FileAccess.open(save_slot_path(slot), FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	EventBus.game_saved.emit(slot)
	return true

func load_game(slot: int = 1) -> bool:
	var path := save_slot_path(slot)
	if not FileAccess.file_exists(path):
		return false
	var text := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(text)
	if parsed == null or not (parsed is Dictionary):
		return false
	GameState.from_save(parsed.get("game_state", {}))
	TimeSystem.from_save(parsed.get("time", {}))
	InventorySystem.from_save(parsed.get("inventory", {}))
	FarmSystem.from_save(parsed.get("farm", {}))
	AnimalSystem.from_save(parsed.get("animals", {}))
	HuntSystem.from_save(parsed.get("hunt", {}))
	ProgressionSystem.from_save(parsed.get("progression", {}))
	CipherSystem.from_save(parsed.get("cipher", {}))
	DialogueSystem.from_save(parsed.get("dialogue", {}))
	QuestSystem.from_save(parsed.get("quests", {}))
	DepthsManager.from_save(parsed.get("depths", {}))
	RegionSystem.from_save(parsed.get("region", {}))
	var reg: Dictionary = DataDB.get_record("regions", RegionSystem.current_region)
	if reg.has("hunt_zone"):
		HuntSystem.set_zone(reg["hunt_zone"])
	EventBus.game_loaded.emit(slot)
	return true

func slot_exists(slot: int) -> bool:
	return FileAccess.file_exists(save_slot_path(slot))

func has_any_save() -> bool:
	return slot_exists(1) or slot_exists(AUTO_SLOT)

func delete_slot(slot: int) -> void:
	if slot_exists(slot):
		DirAccess.remove_absolute(save_slot_path(slot))

func _on_day_ending(_day: int) -> void:
	FarmSystem.end_of_day()
	AnimalSystem.end_of_day()
	save_game(AUTO_SLOT)

func _on_run_ended(_result: String, _summary: Dictionary) -> void:
	save_game(AUTO_SLOT)
