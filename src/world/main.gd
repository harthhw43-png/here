extends Node2D
const AssetDB = preload("res://src/gfx/asset_db.gd")
## المشهد الرئيسي — عالم متصل من مناطق على محور أفقي، كل منطقة Node2D مستقلة.
## البوابات بين المناطق مشروطة ببيانات regions.json.
## تحسين أندرويد: تُعرض المنطقة الحالية وجيرانها فقط.

const SoilCell := preload("res://src/farm/soil_cell.gd")
const Coop := preload("res://src/actors/coop.gd")
const Well := preload("res://src/actors/well.gd")
const NpcActor := preload("res://src/actors/npc_actor.gd")
const PlayerScript := preload("res://src/player/player.gd")
const Hud := preload("res://src/ui/hud.gd")
const DialogueBox := preload("res://src/ui/dialogue_box.gd")
const Journal := preload("res://src/ui/journal.gd")
const ShopBox := preload("res://src/ui/shop_box.gd")
const ShopCounter := preload("res://src/actors/shop_counter.gd")
const RadioActor := preload("res://src/actors/radio_actor.gd")
const Bed := preload("res://src/actors/bed.gd")
const FishingSpot := preload("res://src/actors/fishing_spot.gd")
const OldCoop := preload("res://src/actors/old_coop.gd")
const Portal := preload("res://src/actors/portal.gd")
const ResourceNode := preload("res://src/actors/resource_node.gd")
const Altar := preload("res://src/actors/altar.gd")

const PHASE_COLORS := {
	"dawn": Color(0.82, 0.76, 0.66),
	"day": Color(1.0, 1.0, 1.0),
	"dusk": Color(0.95, 0.72, 0.55),
	"night": Color(0.30, 0.34, 0.48),
}

const REGION_GROUND := {
	"homestead": Color("3a5a2a"),
	"village_silence": Color("4a4a3a"),
	"hanging_forest": Color("24401e"),
	"marsh_salt": Color("3a4a42"),
	"cold_peaks": Color("6a7280"),
}

var player: CharacterBody2D
var world_root: Node2D
var camera: Camera2D
var canvas_mod: CanvasModulate
var region_nodes: Dictionary = {}   # region_id -> Node2D

func _ready() -> void:
	_build_world()
	_build_ui()
	_boot_intro()
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.day_started.connect(_on_new_day)
	EventBus.region_changed.connect(_apply_region_visibility)
	_apply_region_visibility(RegionSystem.current_region)

func _region_node(region_id: String) -> Node2D:
	if region_nodes.has(region_id):
		return region_nodes[region_id]
	var node := Node2D.new()
	node.name = "Region_" + region_id
	node.position = Vector2(RegionSystem.world_x(region_id), 0)
	world_root.add_child(node)
	region_nodes[region_id] = node
	# أرض المنطقة: عشب مبلط، وطين ملوّن فوقه بشفافية لهوية كل منطقة
	var ground := Sprite2D.new()
	ground.texture = AssetDB.tex("soil_grass")
	if ground.texture != null:
		ground.region_enabled = true
		ground.region_rect = Rect2(0, 0, 700 / 4.0, 960 / 4.0)
		ground.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		ground.centered = false
		ground.scale = Vector2(4, 4)
		node.add_child(ground)
		var tint := ColorRect.new()
		tint.color = REGION_GROUND.get(region_id, Color("3a5a2a"))
		tint.color.a = 0.35
		tint.size = Vector2(700, 960)
		node.add_child(tint)
	else:
		var rect := ColorRect.new()
		rect.color = REGION_GROUND.get(region_id, Color("3a5a2a"))
		rect.size = Vector2(700, 960)
		node.add_child(rect)
	var sign_label := Label.new()
	sign_label.text = RegionSystem.region_name(region_id)
	sign_label.position = Vector2(250, 40)
	sign_label.add_theme_font_override("font", UIManager.font)
	sign_label.add_theme_font_size_override("font_size", 22)
	sign_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.22))
	node.add_child(sign_label)
	return node

func _build_world() -> void:
	world_root = Node2D.new()
	world_root.name = "WorldRoot"
	add_child(world_root)

	canvas_mod = CanvasModulate.new()
	canvas_mod.color = PHASE_COLORS["dawn"]
	add_child(canvas_mod)

	_build_homestead()
	_build_village()
	_build_hanging_forest()
	_build_marsh_salt()
	_build_cold_peaks()
	_build_heart_of_silence()
	_build_portals()

	player = PlayerScript.new()
	player.position = RegionSystem.spawn_point("homestead")
	player.collision_layer = 1
	world_root.add_child(player)

	camera = Camera2D.new()
	camera.zoom = Vector2(1.6, 1.6)
	camera.position_smoothing_enabled = true
	player.add_child(camera)
	camera.make_current()

## ---------------------------------------------------------------- المناطق
func _build_homestead() -> void:
	var region := _region_node("homestead")
	# شبكة التربة 8×6
	for x in range(8):
		for y in range(6):
			var cell := Vector2i(x, y)
			FarmSystem.plots[cell] = {"soil": FarmSystem.SOIL_DRY, "crop_id": "", "growth": 0.0, "days_watered": 0, "moist_days": 0}
	for cell in FarmSystem.plots:
		var sc := SoilCell.new()
		sc.setup(cell)
		region.add_child(sc)
	# البيت والسرير
	var house := ColorRect.new()
	house.color = Color("7a5a3a")
	house.position = Vector2(420, 180)
	house.size = Vector2(120, 90)
	region.add_child(house)
	var roof := ColorRect.new()
	roof.color = Color("5a4028")
	roof.position = Vector2(410, 160)
	roof.size = Vector2(140, 24)
	region.add_child(roof)
	var bed := Bed.new()
	bed.position = Vector2(460, 260)
	region.add_child(bed)
	# البئر
	var well := Well.new()
	well.position = Vector2(160, 620)
	region.add_child(well)
	# حظائر: دجاجتان
	for i in range(2):
		var coop := Coop.new()
		coop.position = Vector2(320 + i * 90, 560)
		var genes := {}
		if i == 0:
			genes = {"lunar_lineage": 1}
		var a_id := AnimalSystem.spawn_animal("chicken", genes)
		coop.setup(a_id, "chicken")
		region.add_child(coop)
	# الحظيرة القديمة
	var old_coop := OldCoop.new()
	old_coop.position = Vector2(560, 700)
	region.add_child(old_coop)
	# النهر وبقعة الصيد (أسفل المزرعة والقرية)
	var river := ColorRect.new()
	river.color = Color("2a5a7a")
	river.position = Vector2(0, 800)
	river.size = Vector2(1400, 160)
	world_root.add_child(river)
	var wave := AssetDB.sprite("fishing_spot", 3.0)
	if wave != null:
		wave.modulate = Color(1, 1, 1, 0.22)
		for wx in range(0, 1400, 96):
			for wy in [816, 880, 928]:
				var wl := Sprite2D.new()
				wl.texture = wave.texture
				wl.position = Vector2(wx + 48, wy)
				wl.scale = Vector2(3, 3)
				wl.modulate = wave.modulate
				world_root.add_child(wl)
	var fishing := FishingSpot.new()
	fishing.position = Vector2(300, 860)
	region.add_child(fishing)

func _build_village() -> void:
	var region := _region_node("village_silence")
	_spawn_npc_in(region, "neighbor_old_man", Vector2(200, 400))
	_spawn_npc_in(region, "shopkeeper", Vector2(330, 430))
	_spawn_npc_in(region, "radio_keeper", Vector2(180, 640))
	var shop := ShopCounter.new()
	shop.position = Vector2(300, 500)
	region.add_child(shop)
	var radio := RadioActor.new()
	radio.position = Vector2(180, 560)
	region.add_child(radio)

func _build_hanging_forest() -> void:
	var region := _region_node("hanging_forest")
	# أشجار للجو العام
	for i in range(6):
		var tree := AssetDB.sprite("tree", 3.6)
		if tree != null:
			tree.position = Vector2(80 + i * 105, 130)
			tree.modulate = Color(0.75, 0.85, 0.75)
			region.add_child(tree)
		else:
			var rect := ColorRect.new()
			rect.color = Color("1a3018")
			rect.position = Vector2(80 + i * 105, 90)
			rect.size = Vector2(26, 90)
			region.add_child(rect)
	_build_region_content(region, "hanging_forest")

func _build_marsh_salt() -> void:
	var region := _region_node("marsh_salt")
	_build_region_content(region, "marsh_salt")
	# ضباب المستنقع
	var fog := ColorRect.new()
	fog.color = Color(0.65, 0.7, 0.75, 0.18)
	fog.size = Vector2(700, 960)
	region.add_child(fog)

func _build_cold_peaks() -> void:
	var region := _region_node("cold_peaks")
	# قمم
	for i in range(4):
		var peak := ColorRect.new()
		peak.color = Color("8a92a0")
		peak.position = Vector2(60 + i * 160, 60)
		peak.size = Vector2(120, 60)
		region.add_child(peak)
	_build_region_content(region, "cold_peaks")
	var content: Dictionary = DataDB.get_record("region_content", "cold_peaks")
	if content.has("altar"):
		var altar := Altar.new()
		altar.position = Vector2(content["altar"][0], content["altar"][1])
		region.add_child(altar)

func _build_heart_of_silence() -> void:
	var region := _region_node("heart_of_silence")
	# أرض نابضة — لون مختلف كلياً عن كل المناطق
	var pulse := ColorRect.new()
	pulse.color = Color("3a2a3a")
	pulse.position = Vector2(0, 0)
	pulse.size = Vector2(700, 960)
	region.add_child(pulse)
	# عروق القلب — خطوط مولّدة تنبض بثلاثة إطارات
	var vein_frames := AssetDB.frames("heart_vein", 3, 2.2)
	for i in range(3):
		if vein_frames != null:
			var vein := AnimatedSprite2D.new()
			vein.sprite_frames = vein_frames
			vein.scale = Vector2(2.6, 2.6)
			vein.position = Vector2(140 + i * 180, 460)
			vein.play("run")
			region.add_child(vein)
		else:
			var vein_rect := ColorRect.new()
			vein_rect.color = Color("6a4a5a")
			vein_rect.position = Vector2(140 + i * 180, 180)
			vein_rect.size = Vector2(14, 560)
			region.add_child(vein_rect)
	var fog := ColorRect.new()
	fog.color = Color(0.35, 0.25, 0.4, 0.22)
	fog.size = Vector2(700, 960)
	region.add_child(fog)
	_build_region_content(region, "heart_of_silence")
	_spawn_npc_in(region, "witness_heart", Vector2(300, 380))
	var content: Dictionary = DataDB.get_record("region_content", "heart_of_silence")
	if content.has("altar"):
		var altar := Altar.new()
		altar.finale = true
		altar.position = Vector2(content["altar"][0], content["altar"][1])
		region.add_child(altar)

func _build_region_content(region: Node2D, region_id: String) -> void:
	var content: Dictionary = DataDB.get_record("region_content", region_id)
	for node_data in content.get("resource_nodes", []):
		var rn := ResourceNode.new()
		rn.setup(node_data.get("type", "forage_bush"), node_data.get("item", "berry"), int(node_data.get("daily", 1)), node_data.get("name_ar", ""))
		rn.position = Vector2(node_data["pos"][0], node_data["pos"][1])
		region.add_child(rn)
	if content.has("fishing_spot"):
		var fishing := FishingSpot.new()
		fishing.position = Vector2(content["fishing_spot"][0], content["fishing_spot"][1])
		region.add_child(fishing)

func _build_portals() -> void:
	# بوابة متبادلة بين كل منطقتين متجاورتين على السلسلة
	var chain := ["homestead", "village_silence", "hanging_forest", "marsh_salt", "cold_peaks", "heart_of_silence"]
	for i in range(chain.size() - 1):
		var a: String = chain[i]
		var b: String = chain[i + 1]
		var p_ab := Portal.new()
		p_ab.setup(b, 1)
		p_ab.position = Vector2(RegionSystem.world_x(a) + 660, 300)
		world_root.add_child(p_ab)
		var p_ba := Portal.new()
		p_ba.setup(a, -1)
		p_ba.position = Vector2(RegionSystem.world_x(b) + 40, 300)
		world_root.add_child(p_ba)

func _spawn_npc_in(region: Node2D, npc_id: String, pos: Vector2) -> void:
	var npc := NpcActor.new()
	npc.setup(npc_id)
	npc.position = pos
	region.add_child(npc)

## ---------------------------------------------------------------- الواجهة والأحداث
func _build_ui() -> void:
	add_child(Hud.new())
	add_child(DialogueBox.new())
	add_child(Journal.new())
	add_child(ShopBox.new())
	add_child(preload("res://src/ui/ending_overlay.gd").new())
	var title := preload("res://src/ui/title_screen.gd").new()
	title.title_closed.connect(_on_title_closed)
	add_child(title)

func _on_title_closed() -> void:
	add_child(preload("res://src/ui/touch_tutorial.gd").new())

func _boot_intro() -> void:
	TimeSystem.start_day()
	await get_tree().create_timer(1.0).timeout
	UIManager.push_notification("اليوم الأول", "وصلت إلى المزرعة. الجار ترك رسالة: «العلف في الحظيرة. لا تنزل البئر.»", "story")
	await get_tree().create_timer(3.5).timeout
	UIManager.push_notification("رسالة الجار", "«وبعد... أهلاً بك. القرية هادئة. الجميع... قليلون.»", "mystery")
	GameState.noticed_anomaly("intro_few_humans")
	QuestSystem.start_quest("q_prologue_setup")

func _on_phase_changed(phase: String) -> void:
	var target: Color = PHASE_COLORS.get(phase, PHASE_COLORS["day"])
	var tw := create_tween()
	tw.tween_property(canvas_mod, "color", target, 4.0)

func _on_new_day(_day: int, _season: String) -> void:
	# عودة الموارد اليومية في كل المناطق
	for region_id in region_nodes:
		for child in region_nodes[region_id].get_children():
			if child.has_method("on_new_day"):
				child.call("on_new_day")

func _apply_region_visibility(region_id: String) -> void:
	# تحسين أندرويد: المنطقة الحالية + الجاران فقط
	for rid in region_nodes:
		region_nodes[rid].visible = RegionSystem.is_visible(rid)
