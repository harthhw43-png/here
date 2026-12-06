extends Control
## عصا اللمس الافتراضية — متجه حركة للاندرويد.
## اللاعب يقرأ TouchJoystick.vector إضافة إلى لوحة المفاتيح.

static var vector: Vector2 = Vector2.ZERO
static var active_touch: int = -1

var center: Vector2 = Vector2.ZERO
var knob: ColorRect
var base: ColorRect
const RADIUS := 70.0

func _ready() -> void:
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	mouse_filter = Control.MOUSE_FILTER_STOP
	base = ColorRect.new()
	base.color = Color(1, 1, 1, 0.12)
	base.size = Vector2(RADIUS * 2, RADIUS * 2)
	base.position = Vector2(-RADIUS, -RADIUS)
	add_child(base)
	knob = ColorRect.new()
	knob.color = Color(1, 1, 1, 0.35)
	knob.size = Vector2(44, 44)
	knob.position = Vector2(-22, -22)
	add_child(knob)
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	offset_left = 30
	offset_top = -170
	offset_right = 170
	offset_bottom = -30
	custom_minimum_size = Vector2(RADIUS * 2, RADIUS * 2)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			active_touch = event.index
			_update_knob(event.position)
		elif event.index == active_touch:
			active_touch = -1
			vector = Vector2.ZERO
			knob.position = Vector2(-22, -22)
	elif event is InputEventScreenDrag and event.index == active_touch:
		_update_knob(event.position)

func _update_knob(touch_pos: Vector2) -> void:
	var local := touch_pos - size / 2.0
	var dir := local.limit_length(RADIUS)
	vector = dir / RADIUS
	knob.position = dir + Vector2(-22, -22)
