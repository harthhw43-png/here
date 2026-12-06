extends Node2D
const AssetDB = preload("res://src/gfx/asset_db.gd")
## كاونتر المتجر — فتح واجهة البيع والشراء.

func _ready() -> void:
	var counter := AssetDB.sprite("shop_counter", 3.0)
	if counter != null:
		add_child(counter)
	else:
		var rect := ColorRect.new()
		rect.color = Color("6a4a2a")
		rect.size = Vector2(64, 28)
		rect.position = Vector2(-32, -14)
		add_child(rect)
	var sign_label := Label.new()
	sign_label.text = "متجـر"
	sign_label.position = Vector2(-18, -44)
	sign_label.add_theme_font_override("font", UIManager.font)
	sign_label.add_theme_font_size_override("font_size", 14)
	sign_label.add_theme_color_override("font_color", Color("e8e2d0"))
	add_child(sign_label)

func interact_with(_player: Node) -> void:
	var shop_ui := _find_shop_ui()
	if shop_ui != null:
		shop_ui.open()
	else:
		UIManager.push_notification("المتجر", "واجهة المتجر لم تُركّب بعد.", "warn")

func _find_shop_ui() -> Node:
	for s in get_tree().root.get_children():
		if s.has_method("open_shop"):
			return s
	return null

func apply_tool(_tool_id: String, _player: Node) -> void:
	pass
