extends Node
## قاعدة البيانات — تحميل كل محتوى اللعبة من ملفات JSON.
## قاعدة التوسع: أي محتوى جديد (محصول، حيوان، سلاح، غنيمة، رمز قمر) = ملف JSON جديد، بلا كود.

signal database_ready()

const DATA_DIRS := ["res://data/gamedata", "res://data/story"]

# table_name -> { id -> Dictionary }
var _tables: Dictionary = {}

func _ready() -> void:
	_load_all()

func _load_all() -> void:
	_tables.clear()
	for dir_path in DATA_DIRS:
		var dir := DirAccess.open(dir_path)
		if dir == null:
			continue
		_scan_dir(dir, dir_path)
	database_ready.emit()

func _scan_dir(dir: DirAccess, path: String) -> void:
	dir.list_dir_begin()
	var f := dir.get_next()
	while f != "":
		if dir.current_is_dir() and not f.begins_with("."):
			_scan_dir(DirAccess.open(path + "/" + f), path + "/" + f)
		elif f.ends_with(".json"):
			_load_file(path + "/" + f)
		f = dir.get_next()
	dir.list_dir_end()

func _load_file(full_path: String) -> void:
	var text := FileAccess.get_file_as_string(full_path)
	if text.is_empty():
		push_warning("DataDB: ملف فارغ " + full_path)
		return
	var parsed = JSON.parse_string(text)
	if parsed == null or not (parsed is Dictionary):
		push_warning("DataDB: JSON غير صالح " + full_path)
		return
	var table_name: String = (full_path.get_file().get_basename())
	if not _tables.has(table_name):
		_tables[table_name] = {}
	for id in parsed:
		if parsed[id] is Dictionary:
			parsed[id]["_id"] = id
		_tables[table_name][id] = parsed[id]

## جلب سجل من جدول
func get_record(table: String, id: String) -> Dictionary:
	return _tables.get(table, {}).get(id, {})

func has_record(table: String, id: String) -> bool:
	return _tables.get(table, {}).has(id)

func table(table: String) -> Dictionary:
	return _tables.get(table, {})

func ids(table: String) -> Array:
	return _tables.get(table, {}).keys()

func count(table: String) -> int:
	return _tables.get(table, {}).size()

## فلترة سجلات بشرط: كل سجل يمرر دالة predicate(id, record) -> bool
func query(table: String, predicate: Callable) -> Array[String]:
	var out: Array[String] = []
	for id in _tables.get(table, {}):
		if predicate.call(id, _tables[table][id]):
			out.append(id)
	return out

## إعادة التحميل (أدوات التطوير)
func reload_data() -> void:
	_load_all()
