extends Node
## Short tones made in code, like the HTML version's oscillators.

const RATE := 22050
var on := false
var cache := {}
var players: Array[AudioStreamPlayer] = []
var next := 0
var last_ms := 0
var ting_ms := 0

# ---- music: two loops, one for digging and one for boss fights ----
const TUNES := ["res://music/dig.wav", "res://music/boss.wav"]
const M_VOL := -12.0     # under the game's own sounds
var tune: AudioStreamPlayer
var want_tune := false
var fight := false

func music(v: bool) -> void:
	want_tune = v
	if tune == null:
		return
	if v:
		_play_tune()
	else:
		tune.stop()

## called every frame: the other loop takes over when a fight starts or ends
func boss(v: bool) -> void:
	if v == fight:
		return
	fight = v
	if want_tune and tune != null:
		_play_tune()

func _play_tune() -> void:
	var w: AudioStreamWAV = load(TUNES[1 if fight else 0])
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = int(w.get_length() * w.mix_rate)
	tune.stream = w
	tune.play()

func _ready() -> void:
	tune = AudioStreamPlayer.new()
	add_child(tune)
	tune.volume_db = M_VOL
	if want_tune:
		_play_tune()
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)

func ting(freq: float) -> void:
	## gold tings: at most 2 a second
	if Time.get_ticks_msec() - ting_ms < 500:
		return
	ting_ms = Time.get_ticks_msec()
	ping(freq, 0.09, 0.04, "triangle", 0)

func ping(f: float, d: float, v: float, wave: String, end: float) -> void:
	var now := Time.get_ticks_msec()
	if not on or now - last_ms < 18:
		return
	last_ms = now
	var p := players[next]
	next = (next + 1) % players.size()
	p.stream = stream(f, d, v, wave, end)
	p.play()

## the tone for these settings, made once and kept
func stream(f: float, d: float, v: float, wave: String, end: float) -> AudioStreamWAV:
	if f > 300:
		f *= 0.63
		end *= 0.63
	var key := "%d %.2f %.3f %s %d" % [int(f), d, v, wave, int(end)]
	if not cache.has(key):
		cache[key] = _tone(f, d, v * 0.7, wave, end)
	return cache[key]

func _tone(f: float, d: float, v: float, wave: String, end: float) -> AudioStreamWAV:
	var n := int(d * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	var hiss := 0.0  # smoothed noise, for blasts: the lower the pitch, the duller
	for i in n:
		var t := float(i) / RATE
		var freq := f * pow(end / f, t / d) if end > 0 else f
		phase += freq / RATE
		var x := fposmod(phase, 1.0)
		var s := sin(x * TAU) if wave == "sine" else absf(x * 4 - 2) - 1
		if wave == "noise":
			hiss += (randf() * 2.0 - 1.0 - hiss) * clampf(freq / 420.0, 0.03, 1.0)
			s = hiss * 2.4
		# quick rise over 14 ms, then an exponential fall
		var env := 0.0008 * pow(v / 0.0008, t / 0.014) if t < 0.014 else v * pow(0.0008 / v, (t - 0.014) / maxf(0.001, d - 0.014))
		data.encode_s16(i * 2, int(clampf(s * env, -1, 1) * 32767))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w
