extends Node
## Versioned saves with checksum, atomic replace and automatic recovery from a backup.
const VERSION := 3
const SLOTS := ["autosave", "slot1", "slot2", "slot3"]
var _auto := 0.0
var dir := "user://saves"      ## the tests use a folder of their own

func _path(slot: String) -> String: return "%s/%s.json" % [dir, slot]

func write(slot: String, data: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(dir)
	var body := JSON.stringify(data)
	var doc := JSON.stringify({"version": VERSION, "sum": body.sha256_text(), "body": body, "stamp": Time.get_datetime_string_from_system(false, true)})
	var tmp := _path(slot) + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Save failed: %s" % error_string(FileAccess.get_open_error()))
		return false
	f.store_string(doc)
	f.close()
	if _parse(tmp).is_empty(): return false
	if FileAccess.file_exists(_path(slot)):
		# a readable save becomes the backup; anything else is set aside, never silently replaced
		var good := not _parse(_path(slot)).is_empty()
		DirAccess.copy_absolute(_path(slot), _path(slot) + (".bak" if good else ".old"))
	return DirAccess.rename_absolute(tmp, _path(slot)) == OK

func _parse(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(path)) != OK or not j.data is Dictionary: return {}
	var d: Dictionary = j.data
	if not (d.has("body") and d.has("sum")) or String(d.body).sha256_text() != d.sum: return {}
	if int(d.get("version", 1)) > VERSION: return {}          # written by a newer game, see is_newer()
	if j.parse(d.body) != OK or not j.data is Dictionary: return {}
	var out: Dictionary = _migrate(j.data, int(d.get("version", 1)))
	out["_stamp"] = d.get("stamp", "")
	return out

func _migrate(b: Dictionary, from: int) -> Dictionary:
	if from < 2 and not b.has("photos"): b["photos"] = 0
	return b

func read(slot: String) -> Dictionary:
	var d := _parse(_path(slot))
	if d.is_empty():
		d = _parse(_path(slot) + ".bak")
		if not d.is_empty(): d["_recovered"] = true
	return d

func is_newer(slot: String) -> bool:
	if not FileAccess.file_exists(_path(slot)): return false
	var j := JSON.new()
	return j.parse(FileAccess.get_file_as_string(_path(slot))) == OK and j.data is Dictionary and int(j.data.get("version", 1)) > VERSION

func latest() -> String:
	var best := ""
	var stamp := ""
	for s in SLOTS:
		var d := read(s)
		if not d.is_empty() and String(d._stamp) >= stamp:
			stamp = d._stamp
			best = s
	return best

func save_game(slot: String) -> bool:
	if not is_instance_valid(Game.player): return false
	var ok := write(slot, Game.to_dict())
	if slot != "autosave": Game.toast.emit("Game saved" if ok else "Saving failed")
	return ok

func _process(dt: float) -> void:
	if not is_instance_valid(Game.player) or get_tree().paused or Game.testing: return
	_auto += dt
	if _auto > 90.0:
		_auto = 0.0
		save_game("autosave")

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and is_instance_valid(Game.player) and not Game.testing:
		save_game("autosave")
