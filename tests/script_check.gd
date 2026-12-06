extends SceneTree
## فحص تجميع السكربتات داخل بيئة المشروع (بدون مشهد رئيسي)

func _init() -> void:
	var failed := 0
	var checked := 0
	var paths: Array[String] = []
	_collect("res://src", paths)
	for p in paths:
		var s: Script = load(p)
		checked += 1
		if s == null:
			print("FAIL_LOAD: ", p)
			failed += 1
		elif not s.can_instantiate():
			# بعض السكربتات لا تُنشأ مباشرة (extends Node تلقائي مقبول)
			if s.get_instance_base_type() == "" :
				print("FAIL_COMPILE: ", p)
				failed += 1
	print("CHECKED=", checked, " FAILED=", failed)
	quit(0 if failed == 0 else 1)

func _collect(dir_path: String, out: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var f := dir.get_next()
	while f != "":
		if dir.current_is_dir() and not f.begins_with("."):
			_collect(dir_path + "/" + f, out)
		elif f.ends_with(".gd"):
			out.append(dir_path + "/" + f)
		f = dir.get_next()
	dir.list_dir_end()
