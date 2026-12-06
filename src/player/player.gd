extends CharacterBody2D
const AssetDB = preload("res://src/gfx/asset_db.gd")
## اللاعب — حركة، تفاعل، استخدام أدوات.
## الإيقاع: كل أداة تستهلك طاقة. الطاقة هي العقبة اليومية الأولى.

const SPEED := 220.0
const TOOL_ENERGY := 2.0

var facing: Vector2 = Vector2.DOWN
var interaction_range: float = 46.0
var tool_cooldown: float = 0.0
var can_move: bool = true
var _sprite: AnimatedSprite2D = null
var _last_dir: String = "down"

@onready var interact_area: Area2D = null

const TouchJoystick := preload("res://src/ui/touch_joystick.gd")

func _ready() -> void:
	add_to_group("player")
	_build_visuals()
	_build_interact_area()

func _build_visuals() -> void:
	var sh := AssetDB.shadow()
	if sh != null:
		sh.position = Vector2(0, 14)
		add_child(sh)
	_sprite = AnimatedSprite2D.new()
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for dir: String in ["down", "up", "left", "right"]:
		sf.add_animation(dir)
		sf.set_animation_speed(dir, 6.0)
		sf.set_animation_loop(dir, true)
		for f in 2:
			var t := AssetDB.tex("farmer_%s_%d" % [dir, f])
			if t != null:
				sf.add_frame(dir, t)
	_sprite.sprite_frames = sf
	_sprite.scale = Vector2(2.4, 2.4)
	_sprite.play("down")
	add_child(_sprite)
	if _sprite.sprite_frames == null or _sprite.sprite_frames.get_frame_count("down") == 0:
		# احتياطي هندسي إن غاب الأطلس
		_sprite.queue_free()
		_sprite = null
		var body := ColorRect.new()
		body.color = Color("d8b24a")
		body.size = Vector2(26, 34)
		body.position = Vector2(-13, -28)
		add_child(body)

func _build_interact_area() -> void:
	interact_area = Area2D.new()
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = interaction_range
	shape.shape = circle
	interact_area.add_child(shape)
	interact_area.collision_layer = 0
	interact_area.collision_mask = 2
	add_child(interact_area)

func _physics_process(delta: float) -> void:
	tool_cooldown = maxf(0.0, tool_cooldown - delta)
	if not can_move:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if TouchJoystick.vector.length() > 0.15:
		dir = TouchJoystick.vector
	velocity = dir * SPEED
	if dir != Vector2.ZERO:
		facing = dir.normalized()
		_update_walk_anim(dir)
	elif _sprite != null and _sprite.is_playing():
		_sprite.stop()
		_sprite.frame = 0
	move_and_slide()

func _update_walk_anim(dir: Vector2) -> void:
	if _sprite == null:
		return
	var d := "down"
	if absf(dir.x) > absf(dir.y):
		d = "right" if dir.x > 0 else "left"
	else:
		d = "down" if dir.y > 0 else "up"
	if d != _last_dir:
		_last_dir = d
		_sprite.play(d)
	elif not _sprite.is_playing():
		_sprite.play(d)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		try_interact()
	elif event.is_action_pressed("use_tool"):
		use_current_tool()
	elif event.is_action_pressed("tool_next"):
		InventorySystem.cycle_tool()
	elif event.is_action_pressed("journal"):
		UIManager.toggle_journal()

func nearest_interactable() -> Node:
	var best: Node = null
	var best_dist := interaction_range + 8.0
	for area in interact_area.get_overlapping_areas():
		var owner_node := area.get_parent()
		if owner_node == null or not owner_node.has_method("interact_with"):
			continue
		var d: float = owner_node.global_position.distance_to(global_position)
		if d < best_dist:
			best_dist = d
			best = owner_node
	return best

func try_interact() -> void:
	if tool_cooldown > 0.0:
		return
	var target := nearest_interactable()
	if target != null:
		tool_cooldown = 0.25
		target.interact_with(self)

func use_current_tool() -> void:
	if tool_cooldown > 0.0:
		return
	# مواجهة السمك الجارية: زر الأداة يسحب الخيط
	if HuntSystem.active_fight:
		HuntSystem.pull(0.28)
		return
	var tool_id := InventorySystem.selected_tool_id()
	if tool_id == "":
		EventBus.notification.emit("بلا أداة", "افتح شجرة الحرفة لأول أداة لك.", "info")
		return
	tool_cooldown = 0.35
	if not GameState.spend_energy(TOOL_ENERGY):
		return
	var target := nearest_interactable()
	if target != null and target.has_method("apply_tool"):
		target.apply_tool(tool_id, self)
	else:
		apply_tool_to_ground(tool_id)

## الأكل: أول منتج محصول قابل للأكل في المخزون يستعيد الطاقة
func eat_food() -> void:
	for item_id in DataDB.ids("items"):
		var item: Dictionary = DataDB.get_record("items", item_id)
		var food_energy := int(item.get("energy", 0))
		if food_energy > 0 and InventorySystem.has_item(item_id, 1):
			InventorySystem.remove_item(item_id, 1)
			AudioManager.play_sfx("eat")
			GameState.restore_energy(float(food_energy))
			GameState.heal_player(float(food_energy) * 0.3)
			EventBus.notification.emit("أكلت", item.get("name_ar", item_id) + " — طاقة +%d" % food_energy, "good")
			return
	EventBus.notification.emit("لا أكل", "لا شيء صالح للأكل في الحقيبة. احصد أو اشترِ.", "warn")

## الأدوات الأرضية: تُطبّق على الخلية الأقرب في اتجاه النظر
func target_cell() -> Vector2i:
	var probe := global_position + facing * 40.0
	return Vector2i((probe / 64.0).floor())

func apply_tool_to_ground(tool_id: String) -> void:
	var cell := target_cell()
	match tool_id:
		"tool_hoe":
			if not FarmSystem.till(cell):
				EventBus.notification.emit("لا يمكن الحرث", "هنا تراب صلب أو محصول قائم.", "info")
		"tool_can":
			if not FarmSystem.water(cell):
				EventBus.notification.emit("سقي", "لا شيء يسقى هنا.", "info")
		"tool_knife":
			pass
		_:
			pass
