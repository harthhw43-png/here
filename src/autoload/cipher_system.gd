extends Node
## نظام اللغز الممتد — "رموز الأقمار التسعة".
## لغز واحد يتفرع من أول بيضة في البرولوج حتى آخر شاشة في الفصل الرابع.
## كل رمز قمر (moon_1..moon_9) يُكتشف عبر نظام لعب واحد، ويُفكّ عبر "عدسة" نظام لعب آخر.
## الاكتشاف (discover) ≠ الفك (decode): يجب أن يصل اللاعب بقدراته إلى العدسة المناسبة.

signal lens_state_changed()

# symbol_id -> { discovered: bool, decoded: bool, discovered_by: String, decoded_by: String }
var symbols: Dictionary = {}

# العدسات — كل عدسة هي قدرة لعب تُفتح بشجرة تقدم
const LENSES := {
	"herd": {"name_ar": "عدسة الحظيرة", "desc_ar": "فحص البيض بعناية يكشف النقش", "req_node": "herd_inspect"},
	"soil": {"name_ar": "عدسة التربة", "desc_ar": "نمط الزرع في الخلايا المتتالية", "req_node": "farm_rotation"},
	"hunt_night": {"name_ar": "عدسة الأجراس", "desc_ar": "نغمات صيد الليل", "req_node": "hunt_night_bells"},
	"depths": {"name_ar": "عدسة العمق", "desc_ar": "عظام وأنقاض أرض العمق", "req_node": "depths_bones"},
	"radio": {"name_ar": "عدسة الإذاعة", "desc_ar": "الترددات القديمة بين المحطات", "req_node": "craft_radio"},
	"well": {"name_ar": "عدسة البئر", "desc_ar": "صدى الماء حين ينزل الحبل كاملاً", "req_node": "craft_deep_rope"},
	"milk": {"name_ar": "عدسة اللبن", "desc_ar": "طبقات القشدة حين تستقر", "req_node": "herd_cream"},
	"cloud": {"name_ar": "عدسة السحاب", "desc_ar": "أشكال الغيوم في أطوار معينة", "req_node": "farm_weather_vane"},
	"moonlight": {"name_ar": "عدسة القمر", "desc_ar": "ضوء القمر عبر عدسة المنجل", "req_node": "craft_moon_scythe"},
}

func _ready() -> void:
	for i in range(1, 10):
		symbols["moon_%d" % i] = {
			"discovered": false, "decoded": false,
			"discovered_by": "", "decoded_by": "",
		}
	_connect_event_routing()

## الحبكة التنفيذية للغز: كل رمز له discover_via وdecode_via في البيانات.
## الأحداث تأتي من أنظمة اللعب الحقيقية — لا يوجد فك يدوي بلا فعل لعب.
func _connect_event_routing() -> void:
	EventBus.item_gained.connect(func(item_id, _a): _route_event("item_gained:" + item_id))
	EventBus.crop_planted.connect(func(_c, crop_id): _route_event("crop_planted:" + crop_id))
	EventBus.crop_harvested.connect(func(_c, crop_id, _y): _route_event("crop_harvested:" + crop_id))
	EventBus.node_unlocked.connect(func(_t, node_id): _route_event("node_unlocked:" + node_id))
	EventBus.story_flag_set.connect(func(flag, _v): _route_event("flag:" + flag))
	EventBus.phase_changed.connect(func(phase): _route_event("phase:" + phase))
	EventBus.milk_settled.connect(func(): _route_event("milk_settled"))
	EventBus.well_echo.connect(func(): _route_event("well_echo"))

func route_event(event_key: String) -> void:
	for symbol_id in symbols:
		var rec: Dictionary = DataDB.get_record("moon_symbols", symbol_id)
		if rec.get("discover_via", "") == event_key and not symbols[symbol_id]["discovered"]:
			discover_symbol(symbol_id, "event")
		if rec.get("decode_via", "") == event_key and symbols[symbol_id]["discovered"] and not symbols[symbol_id]["decoded"]:
			decode_fragment(symbol_id, _correct_lens(symbol_id))

func _route_event(event_key: String) -> void:
	route_event(event_key)

## اكتشاف رمز (أول رؤية للنقش) — عبر أي نظام
func discover_symbol(symbol_id: String, source_system: String) -> void:
	if not symbols.has(symbol_id):
		return
	var s: Dictionary = symbols[symbol_id]
	if s["discovered"]:
		return
	s["discovered"] = true
	s["discovered_by"] = source_system
	EventBus.moon_symbol_discovered.emit(symbol_id, source_system)
	ProgressionSystem.add_xp("cipher", 25.0)
	_notify_progress(symbol_id, true)

## فك رمز — يتطلب العدسة الصحيحة (نظام اللعب الذي يفكّه)
## خريطة الرمز -> عدسة الفك. اللاعب يتعلمها تجريبياً من ملاحظات الدفتر.
func decode_fragment(symbol_id: String, lens_system: String) -> void:
	if not symbols.has(symbol_id):
		return
	var s: Dictionary = symbols[symbol_id]
	if not s["discovered"]:
		return
	if s["decoded"]:
		return
	var correct_lens: String = _correct_lens(symbol_id)
	if lens_system != correct_lens:
		EventBus.notification.emit("لا يطابق", "هذه العدسة لا تقرأ هذا النقش.", "info")
		return
	# شرط إضافي: امتلاك عقدة العدسة
	var lens: Dictionary = LENSES.get(correct_lens, {})
	var req_node: String = lens.get("req_node", "")
	if req_node != "" and not ProgressionSystem.is_unlocked(_tree_of(req_node), req_node):
		EventBus.notification.emit("عمرك لا يكفي", "أداتك الحالية لا تستطيع قراءة هذا النقش.", "info")
		return
	s["decoded"] = true
	s["decoded_by"] = lens_system
	EventBus.moon_fragment_decoded.emit(symbol_id, lens_system)
	ProgressionSystem.add_xp("cipher", 60.0)
	_notify_progress(symbol_id, false)
	_check_completion()

func try_decode(symbol_id: String, lens_system: String) -> bool:
	decode_fragment(symbol_id, lens_system)
	return symbols.get(symbol_id, {}).get("decoded", false)

func _correct_lens(symbol_id: String) -> String:
	var rec: Dictionary = DataDB.get_record("moon_symbols", symbol_id)
	return rec.get("lens", "herd")

func _tree_of(node_id: String) -> String:
	# اشتقاق الشجرة من بادئة العقدة: farm_ | herd_ | hunt_ | depths_ | craft_
	if node_id.begins_with("farm_"): return "farm"
	if node_id.begins_with("herd_"): return "herd"
	if node_id.begins_with("hunt_"): return "hunt"
	if node_id.begins_with("depths_"): return "depths"
	if node_id.begins_with("craft_"): return "craft"
	return "farm"

## الحالة العامة
func discovered_count() -> int:
	var n := 0
	for s in symbols.values():
		if s["discovered"]: n += 1
	return n

func decoded_count() -> int:
	var n := 0
	for s in symbols.values():
		if s["decoded"]: n += 1
	return n

func is_discovered(symbol_id: String) -> bool:
	return symbols.get(symbol_id, {}).get("discovered", false)

func is_decoded(symbol_id: String) -> bool:
	return symbols.get(symbol_id, {}).get("decoded", false)

func symbol_hint(symbol_id: String) -> String:
	var s: Dictionary = symbols.get(symbol_id, {})
	if not s.get("discovered", false):
		return "لم ترَ هذا الرمز بعد."
	if s.get("decoded", false):
		return "مفكوك."
	var rec: Dictionary = DataDB.get_record("moon_symbols", symbol_id)
	return rec.get("hint_ar", "النقش غامض.")

func _notify_progress(symbol_id: String, discovery: bool) -> void:
	var rec: Dictionary = DataDB.get_record("moon_symbols", symbol_id)
	var title := "رمز جديد!" if discovery else "فُكّ رمز!"
	var body: String = rec.get("name_ar", symbol_id) + " — " + symbol_hint(symbol_id)
	EventBus.notification.emit(title, body, "mystery")
	EventBus.cipher_progress_changed.emit(decoded_count(), 9)

func _check_completion() -> void:
	if decoded_count() >= 9:
		GameState.set_flag("cipher_complete", true)
		EventBus.cipher_complete.emit()
		EventBus.notification.emit("التسعة اكتملت", "الرموز التسعة صارت جملة... أنت تعرف ما حدث للبشر الآن.", "mystery")

func to_save() -> Dictionary:
	return {"symbols": symbols}

func from_save(data: Dictionary) -> void:
	var saved: Dictionary = data.get("symbols", {})
	for k in saved:
		if symbols.has(k):
			symbols[k].merge(saved[k], true)
