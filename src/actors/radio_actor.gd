extends Node2D
const AssetDB = preload("res://src/gfx/asset_db.gd")
## الراديو — جهاز القرية القديم.
## ترددات: البث الرسمي (7)، ترددات ميتة (ضجيج)، والتردد الميت الحقيقي (5.2)
## الذي لا يُسمع إلا بعد إصلاح الراديو — ويحمل الهلال الخامس.

var static_noise_label: Label

func _ready() -> void:
	var body := AssetDB.sprite("radio", 2.6)
	if body != null:
		add_child(body)
	else:
		var rect := ColorRect.new()
		rect.color = Color("4a3a3a")
		rect.size = Vector2(48, 34)
		rect.position = Vector2(-24, -26)
		add_child(rect)
		var dial := ColorRect.new()
		dial.color = Color("d8b24a")
		dial.size = Vector2(8, 8)
		dial.position = Vector2(-4, -14)
		add_child(dial)
	static_noise_label = Label.new()
	static_noise_label.position = Vector2(-70, 14)
	static_noise_label.add_theme_font_override("font", UIManager.font)
	static_noise_label.add_theme_font_size_override("font_size", 12)
	static_noise_label.add_theme_color_override("font_color", Color("a89a8a"))
	add_child(static_noise_label)
	_refresh()

func _refresh() -> void:
	var radio_active: bool = bool(GameState.flag("radio_active"))
	if radio_active:
		static_noise_label.text = "التردد الميت يهمس..."
		static_noise_label.add_theme_color_override("font_color", Color("b08ad0"))
	else:
		static_noise_label.text = "طنين ثابت — شيء ما مكسور داخله."

func interact_with(_player: Node) -> void:
	var radio_active: bool = bool(GameState.flag("radio_active"))
	if not radio_active:
		UIManager.push_notification("الراديو", "يشحن لكن لا يعمل. قطعة داخلية ناقصة. ربما في حظيرة قديمة.", "info")
		GameState.noticed_anomaly("radio_broken")
		return
	# بعد الإصلاح: التردد الميت → اكتشاف وفك الهلال الخامس عبر عدسة الإذاعة
	CipherSystem.discover_symbol("moon_5", "radio")
	CipherSystem.decode_fragment("moon_5", "radio")
	UIManager.push_notification("التردد الميت", "«...المركب السادس غارق أيضاً... يسمعني أحد؟...»", "mystery")
	GameState.noticed_anomaly("radio_dead_frequency")
	_refresh()

func apply_tool(_tool_id: String, _player: Node) -> void:
	pass
