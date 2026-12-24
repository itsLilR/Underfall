extends Node
## First thing that runs: swaps in the newest downloaded update, then starts the game.
## An update is a signed pack of files. One that twice fails to start is dropped for the one before it.
## Nothing here may mention a game class: they must load after the pack is in.

const SHELL := 1  # raise when an update needs something only a newer APK has
const APP_CODE := 2  # the same number as version/code in export_presets.cfg
const DIR := "user://update/"

func _ready() -> void:
	Engine.set_meta("shell", SHELL)
	Engine.set_meta("app_code", APP_CODE)
	DirAccess.make_dir_recursive_absolute(DIR)
	var st := _read()
	var base := str(ProjectSettings.get_setting("application/config/version", "0"))
	var running := base
	if st.has("next") and FileAccess.file_exists(DIR + "next.pck"):
		if st.has("now"):
			DirAccess.rename_absolute(DIR + "now.pck", DIR + "prev.pck")
			st.prev = st.now
		DirAccess.rename_absolute(DIR + "next.pck", DIR + "now.pck")
		st.now = st.next
		st.erase("next")
		st.tries = 0
	while st.has("now"):
		var v := str(st.now.v)
		if not _newer(v, base):  # the APK has caught up
			DirAccess.remove_absolute(DIR + "now.pck")
			st.erase("now")
			break
		if int(st.get("tries", 0)) < 2 and FileAccess.get_sha256(DIR + "now.pck") == str(st.now.sha):
			st.tries = int(st.get("tries", 0)) + 1
			_write(st)
			if ProjectSettings.load_resource_pack(DIR + "now.pck"):
				running = v
				break
		st.bad = v
		st.tries = 0
		st.erase("now")
		DirAccess.remove_absolute(DIR + "now.pck")
		if st.has("prev") and DirAccess.rename_absolute(DIR + "prev.pck", DIR + "now.pck") == OK:
			st.now = st.prev
		st.erase("prev")
	if str(st.get("last", "")) != running:  # no update ever runs without a copy of the save first
		_backup(str(st.get("last", "")))
		st.last = running
	_write(st)
	get_tree().change_scene_to_file.call_deferred("res://main.tscn")

func _read() -> Dictionary:
	var q = JSON.parse_string(FileAccess.get_file_as_string(DIR + "state.json")) if FileAccess.file_exists(DIR + "state.json") else null
	return q if q is Dictionary else {}

func _write(st: Dictionary) -> void:
	var f := FileAccess.open(DIR + "state.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(st))

## the newest 5 copies of the save are kept
func _backup(from: String) -> void:
	if not FileAccess.file_exists("user://save.json"):
		return
	DirAccess.make_dir_recursive_absolute("user://backups")
	var names := Array(DirAccess.get_files_at("user://backups"))
	names.sort()
	while names.size() > 4:
		DirAccess.remove_absolute("user://backups/" + names.pop_front())
	DirAccess.copy_absolute("user://save.json", "user://backups/%d-from-%s.json" % [int(Time.get_unix_time_from_system()), from if from else "first"])

static func _newer(a: String, b: String) -> bool:
	var x := a.split(".")
	var y := b.split(".")
	for i in maxi(x.size(), y.size()):
		var m := int(x[i]) if i < x.size() else 0
		var n := int(y[i]) if i < y.size() else 0
		if m != n:
			return m > n
	return false
