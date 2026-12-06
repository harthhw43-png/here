extends Node2D
const AssetDB = preload("res://src/gfx/asset_db.gd")
var finale := false
## مذبح القمم الباردة — مكان القرار الأول، ومذبح قلب الصمت — مكان القرار الأخير.
## القمم: عند اكتمال التسعة وتجهّز اللاعب، التفاعل يفتح الفصل 5 (قلب الصمت).
## القلب (finale): بعد الفصل السابع وعلم new_silence، التفاعل يعرض النهايات.

func _ready() -> void:
	var body := AssetDB.sprite("finale_altar" if finale else "altar", 3.4)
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
	if finale:
		glow.text = "✶"
		glow.add_theme_color_override("font_color", Color("c46a8a"))

func interact_with(_player: Node) -> void:
	if finale:
		_interact_finale()
		return
	if GameState.ending_id != "":
		UIManager.push_notification("المذبح", "قرارك اتُّخذ. لا رجوع.", "mystery")
		return
	if not bool(GameState.flag("final_ready")):
		UIManager.push_notification("المذبح القمري", "النقش ينتظر من فُكّ التسعة وصنع المنجل.", "mystery")
		return
	if GameState.chapter >= 5:
		UIManager.push_notification("المذبح القمري", "مهمتك هنا انتهت. وراء القمم انفتح قلبٌ ينبض — القرار الأخير هناك، لا هنا.", "story")
		return
	UIManager.push_notification("المذبح القمري", "ضوء القمر يمر عبر المنجل... تعرف ما يجب فعله.", "story")
	DialogueSystem.advance_chapter(5)

func _interact_finale() -> void:
	if GameState.ending_id != "":
		UIManager.push_notification("مذبح القلب", "قرارك اتُّخذ. القلب هدأ.", "mystery")
		return
	if not bool(GameState.flag("new_silence")):
		UIManager.push_notification("مذبح القلب", "القلب ينبض... لكن الحقيقة لم تكتمل بعد. الشاهد ينتظرك، والعمق يخفي لوحتها.", "mystery")
		return
	EndingsSystem.offer_finale()

func apply_tool(_tool_id: String, _player: Node) -> void:
	pass
