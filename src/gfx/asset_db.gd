extends RefCounted
## قاعدة أصول السبرايتات — أطلس بكسل آرت مولّد + خريطة أسماء.
## كل الممثلين يسحبون من هنا؛ عند غياب الاسم تُرجع null ويعتمد الممثل شكل الهندسي الاحتياطي.

static var _atlas: Texture2D = null
static var _map: Dictionary = {}

const ATLAS_PATH := "res://assets/gen/sprites.png"
const MAP_PATH := "res://assets/gen/sprites.json"

static func _ensure() -> void:
	if _atlas != null:
		return
	if not ResourceLoader.exists(ATLAS_PATH):
		return
	_atlas = load(ATLAS_PATH)
	var txt := FileAccess.get_file_as_string(MAP_PATH)
	var parsed = JSON.parse_string(txt)
	if parsed is Dictionary:
		_map = parsed

static func has(sprite_name: String) -> bool:
	_ensure()
	return _map.has(sprite_name)

## نسيج مقصوص من الأطلس
static func tex(sprite_name: String) -> AtlasTexture:
	_ensure()
	if not _map.has(sprite_name):
		return null
	var e: Dictionary = _map[sprite_name]
	var t := AtlasTexture.new()
	t.atlas = _atlas
	t.region = Rect2(e["x"], e["y"], e["w"], e["h"])
	return t

## سبرايت ثابت جاهز (مقياس 2 = 32 بكسل افتراضياً)
static func sprite(sprite_name: String, scale := 2.0) -> Sprite2D:
	var t := tex(sprite_name)
	if t == null:
		return null
	var s := Sprite2D.new()
	s.texture = t
	s.scale = Vector2(scale, scale)
	return s

## حركات من أسماء prefix_0, prefix_1...
static func frames(prefix: String, count: int, fps := 5.0, loop := true) -> SpriteFrames:
	_ensure()
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	sf.add_animation("run")
	sf.set_animation_speed("run", fps)
	sf.set_animation_loop("run", loop)
	var added := 0
	for i in range(count):
		var t := tex(prefix + "_" + str(i))
		if t == null:
			continue
		sf.add_frame("run", t)
		added += 1
	return sf if added > 0 else null

## سبرايت متحرك جاهز
static func anim_sprite(prefix: String, count: int, fps := 5.0, scale := 2.0) -> AnimatedSprite2D:
	var sf := frames(prefix, count, fps)
	if sf == null:
		return null
	var a := AnimatedSprite2D.new()
	a.sprite_frames = sf
	a.scale = Vector2(scale, scale)
	a.play("run")
	return a

## ظل بيضاوي تحت الممثلين
static func shadow() -> Sprite2D:
	return sprite("shadow", 2.0)
