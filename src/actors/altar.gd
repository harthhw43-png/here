extends Node2D
const AssetDB = preload("res://src/gfx/asset_db.gd")
## مذبح القمم الباردة — مكان القرار النهائي.
## عند اكتمال التسعة وتجهّز اللاعب: التفاعل هنا يدخل لحظة الاختيار (الفصل 5).

func _ready() -> void:
	var body := AssetDB.sprite("altar", 3.4)
	if body != null:
		add_child(body)
	else:
		var slab := ColorRect.new()
		slab.color = Color("8a8a96")
		slab.size = Vector2(64, 24)
		slab.position = Vector2(-32, -12)
		add_child(slab)
		var pillar := ColorRect.new()
		pillar.color = Color("6a6a76")
		pillar.size = Vector2(20, 56)
		pillar.position = Vector2(-10, -68)
		add_child(pillar)
	var glow := Label.new()
	glow.text = "☾"
	glow.position = Vector2(-8, -96)
	glow.add_theme_font_size_override("font_size", 22)
	glow.add_theme_color_override("font_color", Color("d8b24a"))
	add_child(glow)

func interact_with(_player: Node) -> void:
	if GameState.ending_id != "":
		UIManager.push_notification("المذبح", "قرارك اتُّخذ. لا رجوع.", "mystery")
		return
	if not bool(GameState.flag("final_ready")):
		UIManager.push_notification("المذبح القمري", "النقش ينتظر من فُكّ التسعة وصنع المنجل.", "mystery")
		return
	UIManager.push_notification("المذبح القمري", "ضوء القمر يمر عبر المنجل... تعرف ما يجب فعله.", "story")
	DialogueSystem.advance_chapter(5)

func apply_tool(_tool_id: String, _player: Node) -> void:
	pass
