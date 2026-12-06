extends Node2D
## المشهد الرئيسي — يجمع العالم: المزرعة، القرية، النهر، البئر، الحظائر، اللاعب، الواجهات.
## الليل البصري: CanvasModulate يتبع طور اليوم — المزرعة الدافئة تحوّل لقرية حذرة.

const SoilCell := preload("res://src/farm/soil_cell.gd")
const Coop := preload("res://src/actors/coop.gd")
const Well := preload("res://src/actors/well.gd")
const NpcActor := preload("res://src/actors/npc_actor.gd")
const PlayerScript := preload("res://src/player/player.gd")
const Hud := preload("res://src/ui/hud.gd")
const DialogueBox := preload("res://src/ui/dialogue_box.gd")
const Journal := preload("res://src/ui/journal.gd")
const ShopBox := preload("res://src/ui/shop_box.gd")
const EndingOverlay := preload("res://src/ui/ending_overlay.gd")
const ShopCounter := preload("res://src/actors/shop_counter.gd")
const RadioActor := preload("res://src/actors/radio_actor.gd")
const Bed := preload("res://src/actors/bed.gd")
const FishingSpot := preload("res://src/actors/fishing_spot.gd")
const OldCoop := preload("res://src/actors/old_coop.gd")

# ألوان الأطوار — هوية بصرية لكل وقت
const PHASE_COLORS := {
	"dawn": Color(0.82, 0.76, 0.66),
	"day": Color(1.0, 1.0, 1.0),
	"dusk": Color(0.95, 0.72, 0.55),
	"night": Color(0.30, 0.34, 0.48),
}

var player: CharacterBody2D
var world_root: Node2D
var camera: Camera2D
var canvas_mod: CanvasModulate

func _ready() -> void:
	_build_world()
	_build_ui()
	_boot_intro()
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.chapter_advanced.connect(func(_c): _sync_radio_visual())

func _build_world() -> void:
	world_root = Node2D.new()
	world_root.name = "WorldRoot"
	add_child(world_root)

	canvas_mod = CanvasModulate.new()
	canvas_mod.color = PHASE_COLORS["dawn"]
	add_child(canvas_mod)

	# أرض المزرعة
	var ground := ColorRect.new()
	ground.color = Color("3a5a2a")
	ground.size = Vector2(700, 800)
	world_root.add_child(ground)

	# القرية — أرض مختلفة
	var village := ColorRect.new()
	village.color = Color("4a4a3a")
	village.position = Vector2(700, 0)
	village.size = Vector2(700, 800)
	world_root.add_child(village)
	var village_sign := Label.new()
	village_sign.text = "قرية الصمت"
	village_sign.position = Vector2(950, 60)
	village_sign.add_theme_font_override("font", UIManager.font)
	village_sign.add_theme_font_size_override("font_size", 22)
	village_sign.add_theme_color_override("font_color", Color(1, 1, 1, 0.25))
	world_root.add_child(village_sign)

	# النهر — حافة المزرعة الجنوبية
	var river := ColorRect.new()
	river.color = Color("2a5a7a")
	river.position = Vector2(0, 800)
	river.size = Vector2(1400, 160)
	world_root.add_child(river)

	# شبكة التربة (مزرعة البداية 8×6)
	var farm_origin := Vector2i(1, 1)
	for x in range(8):
		for y in range(6):
			var cell := farm_origin + Vector2i(x, y)
			FarmSystem.plots[cell] = {"soil": FarmSystem.SOIL_DRY, "crop_id": "", "growth": 0.0, "days_watered": 0, "moist_days": 0}
	for cell in FarmSystem.plots:
		var sc := SoilCell.new()
		sc.setup(cell)
		world_root.add_child(sc)

	# مبنى المزرعة والسرير
	var house := ColorRect.new()
	house.color = Color("7a5a3a")
	house.position = Vector2(420, 180)
	house.size = Vector2(120, 90)
	world_root.add_child(house)
	var roof := ColorRect.new()
	roof.color = Color("5a4028")
	roof.position = Vector2(410, 160)
	roof.size = Vector2(140, 24)
	world_root.add_child(roof)
	var bed := Bed.new()
	bed.position = Vector2(460, 260)
	world_root.add_child(bed)

	# البئر
	var well := Well.new()
	well.position = Vector2(160, 620)
	world_root.add_child(well)

	# حظائر: دجاجتان في البداية
	for i in range(2):
		var coop := Coop.new()
		coop.position = Vector2(320 + i * 90, 560)
		var genes := {}
		if i == 0:
			genes = {"lunar_lineage": 1}
		var a_id := AnimalSystem.spawn_animal("chicken", genes)
		coop.setup(a_id, "chicken")
		world_root.add_child(coop)

	# الحظيرة القديمة (مصدر قطعة الراديو)
	var old_coop := OldCoop.new()
	old_coop.position = Vector2(560, 700)
	world_root.add_child(old_coop)

	# بقعة الصيد
	var fishing := FishingSpot.new()
	fishing.position = Vector2(300, 860)
	world_root.add_child(fishing)

	# ---------------------------------------------------------------- القرية
	_spawn_npc("neighbor_old_man", Vector2(900, 400))
	_spawn_npc("shopkeeper", Vector2(1030, 430))
	_spawn_npc("radio_keeper", Vector2(880, 640))
	var shop := ShopCounter.new()
	shop.position = Vector2(1000, 500)
	world_root.add_child(shop)
	var radio := RadioActor.new()
	radio.position = Vector2(880, 560)
	world_root.add_child(radio)

	# اللاعب
	player = PlayerScript.new()
	player.position = Vector2(200, 300)
	player.collision_layer = 1
	world_root.add_child(player)

	camera = Camera2D.new()
	camera.zoom = Vector2(1.6, 1.6)
	camera.position_smoothing_enabled = true
	player.add_child(camera)
	camera.make_current()

func _spawn_npc(npc_id: String, pos: Vector2) -> void:
	var npc := NpcActor.new()
	npc.setup(npc_id)
	npc.position = pos
	world_root.add_child(npc)

func _build_ui() -> void:
	add_child(Hud.new())
	add_child(DialogueBox.new())
	add_child(Journal.new())
	add_child(ShopBox.new())
	add_child(EndingOverlay.new())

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

func _sync_radio_visual() -> void:
	for child in world_root.get_children():
		if child.has_method("_refresh"):
			child.call("_refresh")
