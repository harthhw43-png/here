extends Node2D
const AssetDB = preload("res://src/gfx/asset_db.gd")
## بقعة صيد — تفاعل مع صنارة يبدأ مواجهة السمك.
## الواجهة (شريط الشد) في HUD؛ المنطق في HuntSystem.

func _ready() -> void:
	var water := AssetDB.sprite("fishing_spot", 3.0)
	if water != null:
		add_child(water)
	else:
		var rect := ColorRect.new()
		rect.color = Color("2a5a7a")
		rect.size = Vector2(96, 48)
		rect.position = Vector2(-48, -24)
		add_child(rect)
		var ripples := Label.new()
		ripples.text = "≈ ≈ ≈"
		ripples.position = Vector2(-24, -18)
		ripples.add_theme_font_size_override("font_size", 14)
		ripples.add_theme_color_override("font_color", Color("6a9aba"))
		add_child(ripples)

func interact_with(_player: Node) -> void:
	if not ProgressionSystem.is_unlocked("hunt", "hunt_rod"):
		UIManager.push_notification("بلا صنارة", "تحتاج صنارة. افتح عقدة الصنارة من شجرة الصيد.", "warn")
		return
	if HuntSystem.active_fight:
		return
	var fish_id := HuntSystem.roll_fish()
	if fish_id == "":
		UIManager.push_notification("لا حراك", "الماء صامت الآن. جرّب طوراً آخر من اليوم.", "info")
		return
	HuntSystem.start_fight(fish_id)

func apply_tool(tool_id: String, _player: Node) -> void:
	if tool_id == "tool_rod":
		interact_with(_player)
