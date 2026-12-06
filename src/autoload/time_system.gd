extends Node
## نظام الوقت — قلب الإيقاع البطيء.
## اليوم يمتد من 6:00 حتى 26:00 (2:00 فجراً). كل ساعة لعبية = دقائق معدودة حقيقية.
## الأطوار: فجر / نهار / غسق / ليل — كل طور يغيّر العالم والواجهة.

signal clock_changed(hour: float)

const DAY_START_HOUR := 6.0
const DAY_END_HOUR := 26.0        # 2:00 فجراً
const MINUTES_PER_SECOND := 20.0  # سرعة الزمن القابلة للضبط حسب الإعداد

var hour: float = DAY_START_HOUR  # ساعات متصلة 6..26
var phase: String = "dawn"        # dawn | day | dusk | night
var paused: bool = false
var time_scale: float = 1.0
var running: bool = false

# حدود الأطوار (بالساعات المتصلة)
const PHASES := {
	"dawn": [6.0, 9.0],
	"day": [9.0, 18.5],
	"dusk": [18.5, 21.0],
	"night": [21.0, 26.0],
}

func start_day(start_hour: float = DAY_START_HOUR) -> void:
	hour = start_hour
	paused = false
	running = true
	_update_phase(true)
	EventBus.day_started.emit(GameState.day, GameState.season)

func stop_day() -> void:
	running = false

func _process(delta: float) -> void:
	if not running or paused:
		return
	hour += delta * (MINUTES_PER_SECOND / 60.0) * time_scale
	if hour >= DAY_END_HOUR:
		collapse()
		return
	_update_phase()
	clock_changed.emit(hour)

func _update_phase(force: bool = false) -> void:
	var new_phase := "night"
	for p in PHASES:
		if hour >= PHASES[p][0] and hour < PHASES[p][1]:
			new_phase = p
			break
	if force or new_phase != phase:
		phase = new_phase
		EventBus.phase_changed.emit(phase)

## عرض الساعة بصيغة القرية
func clock_text() -> String:
	var h := int(hour) % 24
	var m := int(fmod(hour, 1.0) * 60.0)
	var period := "فجراً"
	if h < 12: period = "صباحاً"
	elif h < 17: period = "ظهراً"
	elif h < 21: period = "مساءً"
	return "%d:%02d %s" % [h, m, period]

func is_sleep_hour() -> bool:
	return hour >= 24.0

## نهاية اليوم الإجبارية — الانهيار
func collapse() -> void:
	running = false
	EventBus.day_ending.emit(GameState.day)
	GameState.advance_day()
	EventBus.day_ended.emit(GameState.day - 1, {})
	start_day()

## النوم الاختياري — ينقضي الليل بأمان ويستعيد الطاقة
func sleep(hours: float = 6.0) -> void:
	running = false
	hour = fmod(hour + hours, DAY_END_HOUR)
	if hour < DAY_START_HOUR:
		hour = DAY_START_HOUR
		EventBus.day_ending.emit(GameState.day)
		GameState.advance_day()
		EventBus.day_ended.emit(GameState.day - 1, {})
		start_day()
	else:
		running = true
		_update_phase(true)
	GameState.restore_energy(GameState.energy_max * 0.6)

func to_save() -> Dictionary:
	return {"hour": hour, "phase": phase}

func from_save(data: Dictionary) -> void:
	hour = data.get("hour", DAY_START_HOUR)
	_update_phase(true)
