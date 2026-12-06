extends Node
## مدير الصوت — موسيقى تكيفية بين وضعي النهار والعمق + مؤثرات.
## الملفات الصوتية تُضاف لاحقاً في assets/audio؛ النظام يعمل حتى بلا ملفات (وضع صامت آمن).

var music_players: Array[AudioStreamPlayer] = []
var sfx_pool: Array[AudioStreamPlayer] = []
var current_track: String = ""
var current_mode: String = ""      # farm | depths | night | silence
var music_enabled: bool = true
var _crossfade_tween: Tween

const SFX_POOL_SIZE := 8

func _ready() -> void:
	for i in range(2):
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		p.volume_db = -60.0
		add_child(p)
		music_players.append(p)
	for i in range(SFX_POOL_SIZE):
		var s := AudioStreamPlayer.new()
		s.bus = "SFX"
		add_child(s)
		sfx_pool.append(s)
	EventBus.ui_mode_requested.connect(_on_mode_requested)
	EventBus.phase_changed.connect(_on_phase_changed)
	_connect_gameplay_sfx()

## السيمفونية: كل حدث لعب حقيقي له صوت — الحبكة والصوت وجهان لعملة واحدة
func _connect_gameplay_sfx() -> void:
	EventBus.soil_tilled.connect(func(_c): play_sfx("till"))
	EventBus.crop_planted.connect(func(_c, _id): play_sfx("plant"))
	EventBus.crop_harvested.connect(func(_c, _id, _y): play_sfx("harvest"))
	EventBus.animal_product_collected.connect(func(_a, product_id):
		play_sfx("egg" if product_id in ["egg", "egg_moon"] else "milk"))
	EventBus.fish_caught.connect(func(_f, _r): play_sfx("catch"))
	EventBus.player_damaged.connect(func(_a, _h): play_sfx("hurt"))
	RegionSystem.region_changed.connect(func(_r): play_sfx("portal"))
	EventBus.quest_completed.connect(func(_q, _r): play_sfx("quest"))
	EventBus.moon_symbol_discovered.connect(func(_s, _src): play_sfx("discover"))
	EventBus.moon_fragment_decoded.connect(func(_s, _l): play_sfx("decode"))
	EventBus.depth_run_ended.connect(func(res, _s): play_sfx("ending" if res == "escaped" else "creak"))
	EventBus.day_ended.connect(func(_d, _s): play_sfx("save"))
	ProgressionSystem.level_up.connect(func(_t, _l): play_sfx("levelup"))
	ProgressionSystem.node_unlocked.connect(func(_t, _n): play_sfx("unlock"))
	HuntSystem.bell_rung.connect(func(n): play_sfx("bell%d" % clampi(n, 1, 3)))



func _on_mode_requested(mode: String) -> void:
	match mode:
		"depths":
			play_adaptive("depths")
		"farm", "journal", "menu":
			if GameState.is_night():
				play_adaptive("night")
			else:
				play_adaptive("farm")

func _on_phase_changed(phase: String) -> void:
	if GameState.mode != "farm":
		return
	match phase:
		"night", "dusk":
			play_adaptive("night")
		_:
			play_adaptive("farm")

## الموسيقى التكيفية: طبقتان تتبادلان بنعومة (crossfade)
func play_adaptive(track_name: String) -> void:
	if track_name == current_mode or not music_enabled:
		return
	current_mode = track_name
	var stream := _load_track(track_name)
	if stream == null:
		return
	var next_player: AudioStreamPlayer
	if music_players[0].playing:
		next_player = music_players[1] if music_players[1].playing == false else music_players[0]
	else:
		next_player = music_players[0]
	var old_player: AudioStreamPlayer = music_players[1] if next_player == music_players[0] else music_players[0]
	next_player.stream = stream
	next_player.volume_db = -40.0
	next_player.play()
	_crossfade_tween = create_tween().set_parallel(true)
	_crossfade_tween.tween_property(next_player, "volume_db", linear_to_db(GameState.settings.get("music_volume", 0.8)), 2.0)
	_crossfade_tween.tween_property(old_player, "volume_db", -50.0, 2.0)
	_crossfade_tween.chain().tween_callback(old_player.stop)
	current_track = track_name

func _load_track(track_name: String) -> AudioStream:
	var path := "res://assets/audio/music_%s.ogg" % track_name
	if not ResourceLoader.exists(path):
		return null
	var stream: AudioStream = load(path)
	if stream != null and "loop" in stream:
		stream.loop = true
	return stream

var _sfx_cache: Dictionary = {}
var _last_played: Dictionary = {}   # sfx_name -> msec، مانع تكرار سريع

func play_sfx(sfx_name: String, volume_db: float = 0.0) -> void:
	var path := "res://assets/audio/sfx_%s.ogg" % sfx_name
	if not _sfx_cache.has(path):
		_sfx_cache[path] = ResourceLoader.exists(path)
	if not _sfx_cache[path]:
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_played.get(sfx_name, -1000)) < 60:
		return
	_last_played[sfx_name] = now
	for p in sfx_pool:
		if not p.playing:
			if p.stream == null or p.stream.resource_path != path:
				p.stream = load(path)
			p.volume_db = volume_db + linear_to_db(GameState.settings.get("sfx_volume", 0.9))
			p.play()
			return

func set_music_volume(v: float) -> void:
	GameState.settings["music_volume"] = clampf(v, 0.0, 1.0)
	for p in music_players:
		if p.playing:
			p.volume_db = linear_to_db(maxf(GameState.settings["music_volume"], 0.01))

func set_sfx_volume(v: float) -> void:
	GameState.settings["sfx_volume"] = clampf(v, 0.0, 1.0)

func to_save() -> Dictionary:
	return {"music_enabled": music_enabled}

func from_save(data: Dictionary) -> void:
	music_enabled = bool(data.get("music_enabled", true))
