extends Node2D
const AssetDB = preload("res://src/gfx/asset_db.gd")
## ممثل NPC في العالم — الحوار عبر DialogueSystem، وشكل يتبدل حسب الفصل.

var npc_id: String = ""

const SPRITE_OF_NPC := {
	"witness_heart": "witness",
	"neighbor_old_man": "npc_elder",
	"shopkeeper": "npc_shop",
	"radio_keeper": "npc_radio",
}
# هيئة الفصل 3 — القرية تصمت ويتبدّل أهلها
const LATE_OF_NPC := {
	"neighbor_old_man": "npc_elder_late",
	"shopkeeper": "npc_shop_late",
	"radio_keeper": "npc_radio_late",
}

func setup(id: String) -> void:
	npc_id = id

func _body_sprite_name() -> String:
	if GameState.chapter >= 3 and LATE_OF_NPC.has(npc_id):
		return LATE_OF_NPC[npc_id]
	return SPRITE_OF_NPC.get(npc_id, "farmer_down_0")

func _ready() -> void:
	var npc: Dictionary = DataDB.get_record("npcs", npc_id)
	var sh := AssetDB.shadow()
	if sh != null:
		sh.position = Vector2(0, 16)
		add_child(sh)
	var body := AssetDB.sprite(_body_sprite_name(), 2.2)
	if body != null:
		body.modulate = Color(npc.get("color", "8a8a8a"))
		body.name = "Body"
		add_child(body)
	else:
		var rect := ColorRect.new()
		rect.color = Color(npc.get("color", "8a8a8a"))
		rect.size = Vector2(24, 32)
		rect.position = Vector2(-12, -26)
		add_child(rect)
	var name_label := Label.new()
	name_label.text = npc.get("name_ar", npc_id)
	name_label.position = Vector2(-40, -60)
	name_label.add_theme_font_override("font", UIManager.font)
	name_label.add_theme_font_size_override("font_size", 13)
	name_label.add_theme_color_override("font_color", Color("e8e2d0"))
	add_child(name_label)
	EventBus.chapter_advanced.connect(func(_c): _refresh_look())

func _refresh_look() -> void:
	# في الفصل 3: شخصيات القرية تتبدّل هيئتها إلى نسخة الصمت + تغيّر لون خفيف
	var npc: Dictionary = DataDB.get_record("npcs", npc_id)
	var body := get_node_or_null("Body")
	var tint := Color(npc.get("color_late", npc.get("color", "8a8a8a"))) if GameState.chapter >= 3 else Color(npc.get("color", "8a8a8a"))
	if body is Sprite2D:
		if LATE_OF_NPC.has(npc_id):
			var tex := AssetDB.tex(_body_sprite_name())
			if tex != null and body.texture != tex:
				body.texture = tex
		body.modulate = tint
	elif body is ColorRect:
		body.color = tint

func interact_with(_player: Node) -> void:
	DialogueSystem.talk(npc_id)

func apply_tool(_tool_id: String, _player: Node) -> void:
	pass
