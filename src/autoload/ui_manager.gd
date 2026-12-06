extends Node
## مدير الواجهة — العنصر الأهم كما قرّرنا.
## وضعان بصريان كليان: "نهار المزرعة" (دافئ، هادئ) و"العمق" (أحمر/أسود، محموم).
## كل الشاشات تُبنى برمجياً هنا مع الخط العربي، وجاهزة للتوسع.

signal ui_state_changed(mode: String)

const FONT_PATH := "res://assets/fonts/NotoSansArabic.ttf"

var font: Font = null
var theme_cache: Dictionary = {}
var current_mode: String = "farm"
var notification_queue: Array[Dictionary] = []
var journal_open: bool = false

# ألوان الوضعين — الهوية البصرية للانقسام
const THEME_DAY := {
	"bg": Color("1a2418"),
	"panel": Color("2a3a26"),
	"accent": Color("d8b24a"),
	"text": Color("e8e2d0"),
	"danger": Color("c05a3a"),
	"mystery": Color("7a6ab0"),
	"good": Color("6aa84f"),
	"warn": Color("c9903a"),
	"info": Color("5a8ab0"),
}
const THEME_DEPTHS := {
	"bg": Color("140a0c"),
	"panel": Color("2a1216"),
	"accent": Color("b03a3a"),
	"text": Color("d8c8c0"),
	"danger": Color("e05a4a"),
	"mystery": Color("9a7ad0"),
	"good": Color("5a9a6a"),
	"warn": Color("c9803a"),
	"info": Color("6a7ab0"),
}

func _ready() -> void:
	if ResourceLoader.exists(FONT_PATH):
		font = load(FONT_PATH)
	EventBus.ui_mode_requested.connect(set_mode)
	EventBus.notification.connect(push_notification)
	process_mode = Node.PROCESS_MODE_ALWAYS

func set_mode(mode: String) -> void:
	if journal_open and mode != "journal":
		journal_open = false
	current_mode = mode
	ui_state_changed.emit(mode)

func colors() -> Dictionary:
	return THEME_DEPTHS if current_mode == "depths" else THEME_DAY

func theme_color(key: String) -> Color:
	return colors().get(key, Color.WHITE)

## الخط العربي بأحجام متدرجة
func get_font() -> Font:
	return font

func make_label(text: String, size: int = 18, color_key: String = "text") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", int(size * GameState.settings.get("font_scale", 1.0)))
	l.add_theme_color_override("font_color", theme_color(color_key))
	l.text_direction = Control.TEXT_DIRECTION_RTL
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l

func make_button(text: String, size: int = 18) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", int(size * GameState.settings.get("font_scale", 1.0)))
	b.text_direction = Control.TEXT_DIRECTION_RTL
	# حجم لمس مريح: أدنى ارتفاع 48 بكسل لكل الأزرار (إرشادات أندرويد)
	b.custom_minimum_size = Vector2(0, 48)
	b.pressed.connect(func(): haptic(18))
	return b

## اهتزاز لمسي قصير — يُحترم إعداد haptics
func haptic(ms: int = 30) -> void:
	if not bool(GameState.settings.get("haptics", true)):
		return
	Input.vibrate_handheld(ms)

func make_panel(color_key: String = "panel") -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = theme_color(color_key)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	p.add_theme_stylebox_override("panel", sb)
	return p

## ---------------------------------------------------------------- الإشعارات
func push_notification(title: String, body: String, kind: String = "info") -> void:
	notification_queue.append({"title": title, "body": body, "kind": kind})
	if notification_queue.size() == 1:
		_show_next_notification()

func _show_next_notification() -> void:
	if notification_queue.is_empty():
		return
	var notif: Dictionary = notification_queue[0]
	var root := get_tree().current_scene
	if root == null:
		return
	var panel := make_panel("panel")
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	var vp_size := get_viewport().get_visible_rect().size
	panel.position = Vector2(vp_size.x / 2 - 180, 60)
	panel.custom_minimum_size = Vector2(360, 0)
	var vb := VBoxContainer.new()
	vb.add_child(make_label(notif["title"], 20, notif["kind"]))
	vb.add_child(make_label(notif["body"], 15))
	panel.add_child(vb)
	# شريط تمييز جانبي بلون النوع (جيد/غموض/خطر/معلومة)
	var accent := ColorRect.new()
	accent.color = theme_color(notif["kind"])
	accent.custom_minimum_size = Vector2(5, 0)
	panel.add_child(accent)
	root.add_child(panel)
	if notif["kind"] in ["good", "mystery", "danger"]:
		haptic(35)
	var tw := create_tween()
	# دخول منزلق من الأعلى ثم بقاء ثم خفوت
	panel.modulate.a = 0.0
	var target_y := panel.position.y
	panel.position.y = target_y - 26.0
	tw.set_parallel(true)
	tw.tween_property(panel, "modulate:a", 1.0, 0.25)
	tw.tween_property(panel, "position:y", target_y, 0.25).set_ease(Tween.EASE_OUT)
	tw.set_parallel(false)
	tw.tween_interval(2.4)
	tw.tween_property(panel, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func():
		notification_queue.pop_front()
		panel.queue_free()
		_show_next_notification()
	)

## ---------------------------------------------------------------- الدفتر (Journal)
func toggle_journal() -> void:
	journal_open = not journal_open
	AudioManager.play_sfx("journal")
	set_mode("journal" if journal_open else ("depths" if GameState.mode == "depths" else "farm"))
