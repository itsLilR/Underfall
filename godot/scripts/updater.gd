class_name Updater
extends Node
## Looks for newer versions on GitHub, downloads them and checks they carry the user's signature.
## Game updates are small packs that boot.gd swaps in at the next start; a new APK goes to Android's installer.

signal changed

const KEY := "MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEQpuQJVv4k/7qyAOfxEbz2/5/0dDZnTGduHUyCg/tBIJn01n5mDD9txO68ulJUkNVoBv6cYP/Co/MtEiMwh4WpA=="  # public half; the private half never leaves the PC
const RAW := "https://raw.githubusercontent.com/itsLilR/Underfall/main/"
const LIVE := "https://api.github.com/repos/itsLilR/Underfall/contents/godot.json"  # fresher than the raw address
const DIR := "user://update/"

var status := "idle"  # idle checking same new fail shell off
var ver := ""
var news: Array = []
var app := {}  # a newer APK: {code, name, sha256}
var app_status := "new"  # new down ask bad
var percent := 0
var checked_at := ""
var last_check := -1.0

func base_url() -> String:
	return "http://10.0.2.2:8798/" if OS.has_feature("localupdate") else RAW  # the test build talks to the PC

func _read() -> Dictionary:
	var q = JSON.parse_string(FileAccess.get_file_as_string(DIR + "state.json")) if FileAccess.file_exists(DIR + "state.json") else null
	return q if q is Dictionary else {}

func _write(st: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open(DIR + "state.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(st))

## the game drew its screens, so this version works
func started() -> void:
	var st := _read()
	if int(st.get("tries", 0)) != 0:
		st.tries = 0
		_write(st)

func later(key: String) -> void:
	var st := _read()
	st.later = key
	_write(st)

func was_later(key: String) -> bool:
	return str(_read().get("later", "")) == key

func _state(s: String) -> void:
	status = s
	changed.emit()

## one download; returns the bytes, or null. With a file name the bytes go there instead.
func _fetch(url: String, file := "", progress := false):
	var h := HTTPRequest.new()
	h.timeout = 0 if progress else 20
	h.download_file = file
	h.use_threads = true  # without this a download gets one small piece per frame, and the APK crawls
	h.download_chunk_size = 1 << 20
	h.body_size_limit = 200 << 20
	add_child(h)
	if h.request(url, ["User-Agent: game-updater", "Accept: application/vnd.github.raw+json, */*", "Cache-Control: no-cache"]) != OK:
		h.queue_free()
		return null
	var done := []
	h.request_completed.connect(func(result, code, _head, body): done.assign([result, code, body]))
	while done.is_empty():
		await get_tree().process_frame
		if progress and h.get_body_size() > 0:
			var p := int(100.0 * h.get_downloaded_bytes() / h.get_body_size())
			if p != percent:
				percent = p
				changed.emit()
	h.queue_free()
	if done[0] != HTTPRequest.RESULT_SUCCESS or done[1] != 200:
		print("update download failed: ", url, " result ", done[0], " code ", done[1])
		return null
	return done[2]

static func signed(text: String, sig: String) -> bool:
	var k := CryptoKey.new()
	if k.load_from_string("-----BEGIN PUBLIC KEY-----\n%s\n-----END PUBLIC KEY-----\n" % KEY, true) != OK:
		return false
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(text.to_utf8_buffer())
	return Crypto.new().verify(HashingContext.HASH_SHA256, h.finish(), Marshalls.base64_to_raw(sig), k)

static func newer(a: String, b: String) -> bool:
	var x := a.split(".")
	var y := b.split(".")
	for i in maxi(x.size(), y.size()):
		var m := int(x[i]) if i < x.size() else 0
		var n := int(y[i]) if i < y.size() else 0
		if m != n:
			return m > n
	return false

func _manifest():
	var urls := [base_url() + "godot.json"]
	if not OS.has_feature("localupdate"):
		urls.push_front(LIVE)
	for url in urls:
		var b = await _fetch(url)
		if b != null:
			var q = JSON.parse_string(b.get_string_from_utf8())
			if q is Dictionary and q.has("sig"):
				return q
	return null

func check() -> void:
	if OS.get_name() != "Android":
		_state("off")
		return
	if status == "checking" or app_status == "down":
		return
	last_check = Time.get_ticks_msec() / 1000.0
	_state("checking")
	var m = await _manifest()
	if m == null:
		_state("fail")
		return
	var v := str(m.get("v", ""))
	var sha := str(m.get("sha256", ""))
	var shell := int(m.get("shell", 0))
	var lines: Array = m.get("news", [])
	if not v.is_valid_filename() or not signed("underfall-godot\n%s\n%s\n%d\n%s" % [v, sha, shell, "\n".join(PackedStringArray(lines))], str(m.sig)):
		_state("fail")
		return
	checked_at = Time.get_time_string_from_system().left(5)
	app = {}
	var a = m.get("app")
	if a is Dictionary and int(a.get("code", 0)) > int(Engine.get_meta("app_code", 0)):
		if str(a.name).is_valid_filename() and signed("underfall-godot-app\n%d\n%s\n%s" % [int(a.code), a.name, a.sha256], str(a.sig)):
			app = a
	var st := _read()
	if not newer(v, Data.VER) or v == str(st.get("bad", "")):
		_state("same")
		return
	if shell > int(Engine.get_meta("shell", 0)):
		ver = v
		_state("shell")
		return
	if not (st.has("next") and str(st.next.v) == v and FileAccess.get_sha256(DIR + "next.pck") == sha):
		DirAccess.make_dir_recursive_absolute(DIR)
		var got = await _fetch(base_url() + "godot-%s.pck" % v, DIR + "part.pck")
		if got == null or FileAccess.get_sha256(DIR + "part.pck") != sha:
			DirAccess.remove_absolute(DIR + "part.pck")
			_state("fail")
			return
		DirAccess.rename_absolute(DIR + "part.pck", DIR + "next.pck")
		st = _read()
		st.next = {"v": v, "sha": sha}
		_write(st)
	ver = v
	news = lines
	_state("new")

## downloads the APK, checks it is exactly the signed one and hands it to Android, which asks before installing
func install() -> void:
	if app.is_empty() or app_status == "down":
		return
	var file := DIR + "underfall.apk"
	if not (app_status == "ask" and FileAccess.get_sha256(file) == str(app.sha256)):
		app_status = "down"
		percent = 0
		changed.emit()
		DirAccess.make_dir_recursive_absolute(DIR)
		var got = await _fetch(base_url() + "underfall-godot-%s.apk" % app.name, file, true)
		if got == null or FileAccess.get_sha256(file) != str(app.sha256):
			DirAccess.remove_absolute(file)
			app_status = "bad"
			changed.emit()
			return
	app_status = "ask"
	changed.emit()
	OS.shell_open(ProjectSettings.globalize_path(file))
