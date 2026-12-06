extends Node
## حالة اللعبة المركزية — مصدر الحقيقة الوحيد لكل الحالة المستمرة.
## أنظمة أخرى قد تقرأ من هنا، ولا تكتب إلا عبر دوالّها العامة.

signal state_changed(what: String)

# ---------------------------------------------------------------- الملف الشخصي
var player_name: String = "الزارع السابع"
var day: int = 1
var season: String = "الحرث"        # المواسم الأربعة بأسماء القرية
var year: int = 1
var chapter: int = 0                # 0 برولوج، 1..4 فصول، 5 إبيلوغ
var ending_id: String = ""          # يُملأ في الفصل الرابع

# ---------------------------------------------------------------- الفلوس والسمعة
var money: int = 50
var reputation: int = 0             # سمعة القرية: تفتح محتوى

# ---------------------------------------------------------------- الحالة الحالية
var mode: String = "farm"           # farm | depths | menu
var current_region: String = "homestead"
var energy: float = 100.0
var energy_max: float = 100.0
var hp: float = 100.0
var hp_max: float = 100.0

# ---------------------------------------------------------------- أعلام القصة
# flag_name -> value (bool/int/String). كلها تُحفظ وتُستعاد.
var story_flags: Dictionary = {}

# ---------------------------------------------------------------- إحصاءات حية
var stats: Dictionary = {
	"crops_harvested": 0,
	"eggs_collected": 0,
	"milk_collected": 0,
	"fish_caught": 0,
	"depths_runs": 0,
	"depths_deaths": 0,
	"depths_best_floor": 0,
	"days_survived": 0,
	"anomalies_noticed": 0,   # كم غرابة لاحظها اللاعب فعلياً — يغذي القصة
	" NPCs_talked": {},
}

# ---------------------------------------------------------------- تخصيص
var settings: Dictionary = {
	"music_volume": 0.8,
	"sfx_volume": 0.9,
	"font_scale": 1.0,
	"haptics": true,  # اهتزاز لمسي عند الأفعال المهمة — أندرويد
	"touch_hints": true,
	"anomaly_eye": false,  # "عين الشذوذ": إبراز الشذوذات — تُفتح لاحقاً
}

const SEASONS := ["الحرث", "البنور", "الحصيد", "السكون"]
const DAYS_PER_SEASON := 7

func is_night() -> bool:
	return TimeSystem.phase == "night"

func advance_day() -> void:
	day += 1
	stats["days_survived"] += 1
	var season_index := SEASONS.find(season)
	var day_in_season := ((day - 1) % DAYS_PER_SEASON) + 1
	if day_in_season == 1 and day > 1:
		season_index = (season_index + 1) % SEASONS.size()
		if season_index == 0:
			year += 1
			EventBus.season_changed.emit(season, year)
		season = SEASONS[season_index]
		EventBus.season_changed.emit(season, year)
	state_changed.emit("date")

func day_in_season() -> int:
	return ((day - 1) % DAYS_PER_SEASON) + 1

func energy_ratio() -> float:
	return clampf(energy / maxf(energy_max, 1.0), 0.0, 1.0)

func spend_energy(amount: float) -> bool:
	if energy < amount:
		EventBus.notification.emit("مرهق", "طاقتك لا تكفي. نم قليلاً أو كل شيئاً.", "warn")
		return false
	energy -= amount
	state_changed.emit("energy")
	return true

func restore_energy(amount: float) -> void:
	energy = minf(energy + amount, energy_max)
	state_changed.emit("energy")

func damage_player(amount: float) -> void:
	hp = maxf(hp - amount, 0.0)
	EventBus.player_damaged.emit(int(amount), int(hp))
	if hp <= 0.0:
		EventBus.notification.emit("أغمضت عينيك", "استيقظت عند البئر... لا تتذكر كيف عادت.", "danger")
		hp = hp_max * 0.5
		# الموت خارج العمق يكلف يوماً — عقوبة بطيئة وليست قاسية
		advance_day()
		EventBus.day_started.emit(day, season)
	state_changed.emit("hp")

func heal_player(amount: float) -> void:
	hp = minf(hp + amount, hp_max)
	EventBus.player_healed.emit(int(amount), int(hp))
	state_changed.emit("hp")

# ---------------------------------------------------------------- الأعلام القصوية
func set_flag(flag: String, value: Variant = true) -> void:
	story_flags[flag] = value
	EventBus.story_flag_set.emit(flag, value)
	state_changed.emit("flags")

func flag(flag: String) -> Variant:
	return story_flags.get(flag, false)

func flag_int(flag: String, default: int = 0) -> int:
	var v = story_flags.get(flag, default)
	return int(v) if v is int or v is float or (v is String and v.is_valid_int()) else default

func bump_counter(flag: String) -> int:
	var v := flag_int(flag) + 1
	set_flag(flag, v)
	return v

func noticed_anomaly(anomaly_id: String) -> void:
	var key := "anomaly_" + anomaly_id
	if not story_flags.get(key, false):
		set_flag(key, true)
		stats["anomalies_noticed"] += 1
		EventBus.notification.emit("شيء ما...", "لاحظتَ شيئاً لا يضاهى شيء.", "mystery")

func anomaly_noticed(anomaly_id: String) -> bool:
	return story_flags.get("anomaly_" + anomaly_id, false)

# ---------------------------------------------------------------- الحفظ والاستعادة
func to_save() -> Dictionary:
	return {
		"player_name": player_name,
		"day": day, "season": season, "year": year, "chapter": chapter,
		"ending_id": ending_id, "money": money, "reputation": reputation,
		"mode": mode, "current_region": current_region,
		"energy": energy, "energy_max": energy_max, "hp": hp, "hp_max": hp_max,
		"story_flags": story_flags, "stats": stats, "settings": settings,
	}

func from_save(data: Dictionary) -> void:
	player_name = data.get("player_name", player_name)
	day = int(data.get("day", day))
	season = data.get("season", season)
	year = int(data.get("year", year))
	chapter = int(data.get("chapter", chapter))
	ending_id = data.get("ending_id", "")
	money = int(data.get("money", money))
	reputation = int(data.get("reputation", reputation))
	mode = data.get("mode", mode)
	current_region = data.get("current_region", current_region)
	energy = data.get("energy", energy)
	energy_max = data.get("energy_max", energy_max)
	hp = data.get("hp", hp)
	hp_max = data.get("hp_max", hp_max)
	story_flags = data.get("story_flags", {})
	stats = data.get("stats", stats)
	var loaded_settings: Dictionary = data.get("settings", {})
	for key in settings:
		if loaded_settings.has(key):
			settings[key] = loaded_settings[key]
	state_changed.emit("all")
