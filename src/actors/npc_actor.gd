extends Node2D
## ممثل NPC في العالم — الحوار عبر DialogueSystem، وشكل يتبدل حسب الفصل.

var npc_id: String = ""

func setup(id: String) -> void:
	npc_id = id

func _ready() -> void:
	var npc: Dictionary = DataDB.get_record("npcs", npc_id)
	var body := ColorRect.new()
	body.color = Color(npc.get("color", "8a8a8a"))
	body.size = Vector2(24, 32)
	body.position = Vector2(-12, -26)
	add_child(body)
	var head := ColorRect.new()
	head.color = Color("e0c8a0")
	head.size = Vector2(18, 14)
	head.position = Vector2(-9, -36)
	add_child(head)
	var name_label := Label.new()
	name_label.text = npc.get("name_ar", npc_id)
	name_label.position = Vector2(-40, -60)
	name_label.add_theme_font_override("font", UIManager.font)
	name_label.add_theme_font_size_override("font_size", 13)
	name_label.add_theme_color_override("font_color", Color("e8e2d0"))
	add_child(name_label)
	EventBus.chapter_advanced.connect(func(_c): _refresh_look())

func _refresh_look() -> void:
	# في الفصل 3: شخصيات القرية تصبح أكثر صمتاً — نغيّر لونهم قليلاً
	var npc: Dictionary = DataDB.get_record("npcs", npc_id)
	var body := get_child(0)
	if body is ColorRect:
		body.color = Color(npc.get("color_late", npc.get("color", "8a8a8a"))) if GameState.chapter >= 3 else Color(npc.get("color", "8a8a8a"))

func interact_with(_player: Node) -> void:
	DialogueSystem.talk(npc_id)

func apply_tool(_tool_id: String, _player: Node) -> void:
	pass
