extends RefCounted
class_name WeekFile

const PATH := "user://week.save"

static func exists() -> bool:
	return FileAccess.file_exists(PATH)

static func read() -> Dictionary:
	if not exists():
		return {}
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null:
		return {}
	var value = file.get_var()
	return value if value is Dictionary else {}

static func day() -> int:
	return int(read().get("day", 0))
