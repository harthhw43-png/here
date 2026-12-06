extends Node2D
const AssetDB = preload("res://src/gfx/asset_db.gd")
## الحظيرة — تفاعل مع الحيوانات: إطعام، جمع المنتجات، فحص البيض.
## في فصل 2: سلوك "الشهود" يظهر بصرياً هنا.

var animal_id: String = ""
var species: String = "chicken"
var _animal_sprite: AnimatedSprite2D = null

func setup(a_id: String, s: String) -> void:
	animal_id = a_id
	species = s

func _ready() -> void:
	_animal_sprite = AssetDB.anim_sprite(species, 2, 2.5, 1.8)
	if _animal_sprite != null:
		_animal_sprite.position = Vector2(0, 18)
		_animal_sprite.z_index = 1
		add_child(_animal_sprite)
	var body := AssetDB.sprite("coop", 3.2)
	if body != null:
		add_child(body)
	else:
		var rect := ColorRect.new()
		rect.color = Color("7a5a3a")
		rect.size = Vector2(56, 40)
		rect.position = Vector2(-28, -30)
		add_child(rect)
		var roof := ColorRect.new()
		roof.color = Color("5a4028")
		roof.size = Vector2(64, 10)
		roof.position = Vector2(-32, -38)
		add_child(roof)
	var label := Label.new()
	label.position = Vector2(-30, 12)
	label.add_theme_font_override("font", UIManager.font)
	label.add_theme_font_size_override("font_size", 12)
	add_child(label)
	set_meta("label", label)
	AnimalSystem.herd_changed.connect(_refresh)
	_refresh()

func _refresh() -> void:
	var a: Dictionary = AnimalSystem.animals.get(animal_id, {})
	var label: Label = get_meta("label", Label.new())
	if a.is_empty():
		label.text = ""
		return
	if _animal_sprite != null:
		if a.is_empty():
			_animal_sprite.visible = false
		elif bool(a.get("product_ready", false)):
			_animal_sprite.visible = true
			_animal_sprite.play("run")
		else:
			_animal_sprite.visible = true
			_animal_sprite.stop()
			_animal_sprite.frame = 0
	var txt: String = AnimalSystem.mood_text(animal_id)
	if bool(a.get("product_ready", false)):
		txt = "جاهز! " + txt
	if int(a.get("witness", 0)) >= 2 and GameState.chapter >= 2:
		txt = "... " + txt
	label.text = txt
	label.add_theme_color_override("font_color", Color("e8c060") if bool(a.get("product_ready", false)) else Color("c8b898"))

func interact_with(_player: Node) -> void:
	var a: Dictionary = AnimalSystem.animals.get(animal_id, {})
	if a.is_empty():
		return
	if bool(a.get("product_ready", false)):
		var product := AnimalSystem.collect_product(animal_id)
		if product != "":
			UIManager.push_notification("جمعت", DataDB.get_record("items", product).get("name_ar", product), "good")
		# فرصة فحص بيض مرمّز
		if a.get("species", "") == "chicken" and a.get("moon_symbol", "") != "":
			AnimalSystem.inspect_egg(animal_id)
		return
	if not bool(a.get("fed_today", false)):
		AnimalSystem.feed(animal_id)
		return
	UIManager.push_notification(a.get("name_ar", ""), "مزاجها: " + AnimalSystem.mood_text(animal_id) + ". شبعت اليوم.", "info")

func apply_tool(tool_id: String, _player: Node) -> void:
	if tool_id == "tool_bells" and species == "chicken":
		HuntSystem.start_night_hunt()
		UIManager.push_notification("الأجراس", "رنّت الأجراس أمام الدجاج... انتظر النمط.", "mystery")
