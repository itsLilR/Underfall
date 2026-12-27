extends Node
## Short tones made in code, like the HTML version's oscillators.

const RATE := 22050
var on := false
var cache := {}
var players: Array[AudioStreamPlayer] = []
var next := 0
var last_ms := 0
var ting_ms := 0

# ---- music: a soft 16 s loop, made in code a little each frame so nothing stalls
const M_RATE := 11025
const M_SECS := 16
const M_BUDGET := 5000   # samples worked on in one frame
var tune: AudioStreamPlayer
var want_tune := false
var jobs: Array = []     # notes still to be written: [start, length, freq, loudness, held]
var at_ := 0             # how far into the first of them
var mix := PackedFloat32Array()
var bytes := PackedByteArray()
var packed := 0

func music(v: bool) -> void:
	want_tune = v
	if tune == null:
		return
	if not v:
		tune.stop()
	elif tune.stream != null:
		tune.play()
	elif mix.is_empty():
		_score()

## four chords of four seconds (Am, F, C, G), each held softly, with plucked notes over them
func _score() -> void:
	mix.resize(M_RATE * M_SECS)
	bytes = PackedByteArray()
	packed = 0
	jobs = []
	at_ = 0
	var chords := [[110.0, 130.81, 164.81], [87.31, 110.0, 130.81], [130.81, 164.81, 196.0], [98.0, 123.47, 146.83]]
	var plucks := [[440.0, 523.25, 659.25, 523.25], [349.23, 440.0, 523.25, 440.0], [392.0, 523.25, 659.25, 783.99], [392.0, 493.88, 587.33, 493.88]]
	for c in 4:
		for f in chords[c]:
			jobs.append([c * 4 * M_RATE, 4 * M_RATE, f, 0.055, true])
		for i in 4:
			jobs.append([int((c * 4 + i + (0.5 if i == 3 else 0.0)) * M_RATE), int(1.4 * M_RATE), plucks[c][i], 0.07, false])

func _process(_delta: float) -> void:
	if mix.is_empty() or (tune != null and tune.stream != null):
		return
	var budget := M_BUDGET
	var n := mix.size()
	while budget > 0 and not jobs.is_empty():
		var j: Array = jobs[0]
		var start: int = j[0]
		var length: int = j[1]
		var f: float = j[2]
		var v: float = j[3]
		var held: bool = j[4]
		var stop_ := mini(length, at_ + budget)
		for i in range(at_, stop_):
			var t := float(i) / M_RATE
			var env: float
			if held:  # swell in and fade out, so one chord hands over to the next
				env = minf(1.0, t / 0.8) * minf(1.0, (float(length - i) / M_RATE) / 0.8)
			else:     # a soft strike that dies away
				env = minf(1.0, t / 0.012) * exp(-t * 3.2) * minf(1.0, float(length - i) / 800.0)
			mix[(start + i) % n] += sin(t * f * TAU) * env * v
		budget -= stop_ - at_
		at_ = stop_
		if at_ >= length:
			jobs.pop_front()
			at_ = 0
	if not jobs.is_empty():
		return
	if bytes.is_empty():
		bytes.resize(n * 2)
	while budget > 0 and packed < n:
		bytes.encode_s16(packed * 2, int(clampf(mix[packed], -1.0, 1.0) * 32767))
		packed += 1
		budget -= 1
	if packed < n:
		return
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = M_RATE
	w.data = bytes
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	tune.stream = w
	if want_tune:
		tune.play()

func _ready() -> void:
	tune = AudioStreamPlayer.new()
	add_child(tune)
	if want_tune:
		_score()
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
