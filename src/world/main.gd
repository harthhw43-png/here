extends Node2D
## المشهد الرئيسي — يجمع العالم: المزرعة، القرية، البئر، الحظائر، اللاعب، الواجهات.
## العالم مبني برمجياً من بيانات المناطق؛ هذا يسمح بتوسيع الخريطة بلا تعديل الكود.

const SoilCell := preload("res://src/farm/soil_cell.gd")
const Coop := preload("res://src/actors/coop.gd")
const Well := preload("res://src/actors/well.gd")
const NpcActor := preload("res://src/actors/npc_actor.gd")
const PlayerScript := preload("res://src/player/player.gd")
const Hud := preload("res://src/ui/hud.gd")
const DialogueBox := preload("res://src/ui/dialogue_box.gd")
const Journal := preload("res://src/ui/journal.gd")

var player: CharacterBody2D
var world_root: Node2D
var camera: Camera2D

func _ready() -> void:
	_build_world()
	_build_ui()
	_boot_intro()

func _build_world() -> void:
	world_root = Node2D.new()
	world_root.name = "WorldRoot"
	add_child(world_root)

	# الخلفية الأرضية
	var ground := ColorRect.new()
	ground.color = Color("3a5a2a")
	ground.size = Vector2(2400, 1600)
	world_root.add_child(ground)

	# شبكة التربة الأصلية (مزرعة البداية) — خلايا 8×6
	var farm_origin := Vector2i(1, 1)
	for x in range(8):
		for y in range(6):
			var cell := farm_origin + Vector2i(x, y)
			FarmSystem.plots[cell] = {"soil": FarmSystem.SOIL_DRY, "crop_id": "", "growth": 0.0, "days_watered": 0, "moist_days": 0}
	for cell in FarmSystem.plots:
		var sc := SoilCell.new()
		sc.setup(cell)
		world_root.add_child(sc)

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

	# قرية الصمت — 3 NPCs (الجار، صاحب المتجر، الإذاعة)
	_spawn_npc("neighbor_old_man", Vector2(900, 400))
	_spawn_npc("shopkeeper", Vector2(1000, 520))
	_spawn_npc("radio_keeper", Vector2(860, 620))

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

func _boot_intro() -> void:
	# البرولوج: أول يوم — اللعبة تبدو مزرعة عادية تماماً
	TimeSystem.start_day()
	await get_tree().create_timer(1.0).timeout
	UIManager.push_notification("اليوم الأول", "وصلت إلى المزرعة. الجار ترك رسالة: «العلف في الحظيرة. لا تنزل البئر.»", "story")
	await get_tree().create_timer(3.5).timeout
	UIManager.push_notification("رسالة الجار", "«وبعد... أهلاً بك. القرية هادئة. الجميع... قليلون.»", "mystery")
	GameState.noticed_anomaly("intro_few_humans")
	# أول مهام البرولوج
	QuestSystem.start_quest("q_prologue_setup")
