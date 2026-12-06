extends Node2D
## بوابة منطقة — تحويل اللاعب إلى المنطقة المجاورة بشروطها.

var target_region: String = ""
var direction: int = 1

func setup(target: String, dir: int = 1) -> void:
	target_region = target
	direction = dir

func _ready() -> void:
	var gate := ColorRect.new()
	gate.color = Color(0.9, 0.85, 0.6, 0.5)
	gate.size = Vector2(26, 120)
	gate.position = Vector2(-13, -60)
	add_child(gate)
	var lbl := Label.new()
	lbl.position = Vector2(-40, -86)
	lbl.add_theme_font_override("font", UIManager.font)
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	add_child(lbl)
	set_meta("lbl", lbl)
	RegionSystem.region_changed.connect(func(_r): _refresh())
	_refresh()

func _refresh() -> void:
	var lbl: Label = get_meta("lbl", Label.new())
	var r: Dictionary = DataDB.get_record("regions", target_region)
	var unlocked := RegionSystem.is_unlocked(target_region)
	lbl.text = RegionSystem.region_name(target_region) if unlocked else "✖"
	lbl.add_theme_color_override("font_color", Color(0.9, 0.85, 0.6) if unlocked else Color(0.7, 0.4, 0.4))

func interact_with(player: Node) -> void:
	if RegionSystem.travel(target_region):
		var spawn := RegionSystem.spawn_point(target_region)
		spawn.x -= direction * 60.0
		player.global_position = spawn

func apply_tool(_tool_id: String, _player: Node) -> void:
	pass
