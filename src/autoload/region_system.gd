extends Node
## نظام المناطق — الخريطة الكبيرة المقسمة.
## كل منطقة لها موقع عالمي (world_x) وبوابة مشروطة (الفصل + أعلام).
## تحسين الأداء لأندرويد: المناطق البعيدة تُخفى — يُعرض الحالي والجيران فقط.

signal region_changed(region_id: String)
signal travel_blocked(region_id: String, reason: String)

var current_region: String = "homestead"

func _ready() -> void:
	EventBus.day_started.connect(func(_d, _s): pass)

## هل المنطقة مفتوحة حسب بياناتها؟
func is_unlocked(region_id: String) -> bool:
	var r: Dictionary = DataDB.get_record("regions", region_id)
	if r.is_empty():
		return false
	if r.has("req_chapter") and GameState.chapter < int(r["req_chapter"]):
		return false
	for f in r.get("req_flags", {}):
		if not bool(GameState.flag(f)):
			return false
	return true

func region_name(region_id: String) -> String:
	return DataDB.get_record("regions", region_id).get("name_ar", region_id)

func block_reason(region_id: String) -> String:
	var r: Dictionary = DataDB.get_record("regions", region_id)
	if r.has("req_chapter") and GameState.chapter < int(r["req_chapter"]):
		return "تُفتح في الفصل %d." % int(r["req_chapter"])
	for f in r.get("req_flags", {}):
		if not bool(GameState.flag(f)):
			return r.get("locked_hint_ar", "مغلق الآن.")
	return ""

## السفر عبر بوابة
func travel(region_id: String) -> bool:
	if region_id == current_region:
		return true
	if not is_unlocked(region_id):
		var reason := block_reason(region_id)
		EventBus.travel_blocked.emit(region_id, reason)
		EventBus.notification.emit("الطريق مغلق", reason, "warn")
		return false
	current_region = region_id
	var r: Dictionary = DataDB.get_record("regions", region_id)
	if r.has("hunt_zone"):
		HuntSystem.set_zone(r["hunt_zone"])
	EventBus.region_changed.emit(region_id)
	EventBus.notification.emit("وصلت: " + region_name(region_id), r.get("desc_ar", ""), "info")
	return true

## تحسين الأداء: هل تُعرض هذه المنطقة؟ (الحالية أو جار مباشر)
func is_visible(region_id: String) -> bool:
	var visible_chain := ["homestead", "village_silence", "hanging_forest", "marsh_salt", "cold_peaks", "heart_of_silence"]
	var idx := visible_chain.find(current_region)
	if idx == -1:
		return true
	for i in range(max(0, idx - 1), min(visible_chain.size(), idx + 2)):
		if visible_chain[i] == region_id:
			return true
	return false

## مواقع العالم
func world_x(region_id: String) -> float:
	return float(DataDB.get_record("regions", region_id).get("world_x", 0))

func spawn_point(region_id: String) -> Vector2:
	var sp = DataDB.get_record("regions", region_id).get("spawn", [120, 300])
	return Vector2(sp[0], sp[1]) + Vector2(world_x(region_id), 0)

func to_save() -> Dictionary:
	return {"current_region": current_region}

func from_save(data: Dictionary) -> void:
	current_region = data.get("current_region", "homestead")
