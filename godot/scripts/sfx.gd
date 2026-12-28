extends Node
## Short tones made in code, like the HTML version's oscillators.

const RATE := 22050
const TO_KEY := 0.7491535  # five semitones down: turns Sim.pit's F scale into C, the key of the music
var on := false
var cache := {}
var players: Array[AudioStreamPlayer] = []
var next := 0
var last_ms := 0
var ting_ms := 0

# ---- volume: the Settings sliders. 0.7 is where they start, and plays everything as it was mixed
const MIXED := 0.7
var vol := MIXED
var music_vol := MIXED

## the slider's 0 to 1 as loudness; squared, so the steps sound even
static func loud(v: float) -> float:
	return pow(v / MIXED, 2.0)

# ---- music: two loops, one for digging and one for boss fights. Both fade, and both make room for a cue
const TUNES := ["res://music/dig.wav", "res://music/boss.wav"]
const HUSH := -1         # no tune: the drill is lost, a boss is blowing up, or the ship is warping
const DIG := 0
const FIGHT := 1
const M_LOUD := 0.25     # under the game's own sounds
const M_SOFT := 0.45     # and quieter again behind the dive summary
const FADE_OUT := 0.3    # seconds from full to silent
const FADE_IN := [1.5, 0.12]  # digging creeps back in, a fight bursts in
const DYING := 1.1       # how long the fight tune takes to run down when the drill is lost
var tunes: Array[AudioStreamPlayer] = []
var gain := [0.0, 0.0]   # how far each tune is faded in
var want_tune := false
var playing := HUSH
var level := 1.0
var rest := 0.0          # seconds the music still waits for a cue
var dying := false

func music(v: bool) -> void:
	want_tune = v
	if not v:
		for i in tunes.size():
			_silence(i)

## called every frame with the tune that fits what is on screen
func mood(which: int, soft := false) -> void:
	playing = which
	level = M_SOFT if soft else 1.0

func _silence(i: int) -> void:
	gain[i] = 0.0
	tunes[i].stop()
	tunes[i].pitch_scale = 1.0
	if i == FIGHT:
		dying = false

func _process(delta: float) -> void:
	rest = maxf(0.0, rest - delta)
	if not want_tune:
		return
	for i in tunes.size():
		var goal := level if i == playing and rest <= 0.0 else 0.0
		var secs: float = FADE_IN[i] if goal > gain[i] else (DYING if dying and i == FIGHT else FADE_OUT)
		gain[i] = move_toward(gain[i], goal, delta / secs)
		var p := tunes[i]
		if gain[i] <= 0.0:
			if p.playing:
				_silence(i)
			continue
		if not p.playing:
			p.play()  # from the top, so a fight or a dive opens on the first bar
		p.volume_linear = gain[i] * M_LOUD * loud(music_vol)
		if dying and i == FIGHT:
			p.pitch_scale = lerpf(0.45, 1.0, gain[i])

# ---- cues: a short tune or effect for each big moment, made by tests/cues.py
# loudness, how long the music waits for it, and whether it is a tune. A tune also plays when only
# the music is on; an effect needs Sound
const CUES := {
	"boss": [0.36, 0.95, true],    # a boss appears
	"boom": [0.6, 0.0, false],     # a broken boss goes up
	"win": [0.34, 2.6, true],      # and the fanfare for it
	"lost": [0.22, 0.0, false],    # out of time: the drill runs down
	"crash": [0.6, 0.0, false],    # the boss's strike lands
	"lose": [0.34, 2.8, true],
	"end": [0.34, 1.9, true],      # a dive ends
	"best": [0.34, 2.5, true],     # and it was the deepest yet
	"warp": [0.3, 0.0, true],
	"land": [0.34, 0.9, true],     # out of the warp
}
var cue_streams := {}
var cue_tune: AudioStreamPlayer
var cue_fx: AudioStreamPlayer

func cue(k: String) -> void:
	var c: Array = CUES[k]
	rest = maxf(rest, c[1])
	if not (on or (c[2] and want_tune)):
		return
	var p := cue_tune if c[2] else cue_fx
	p.stream = cue_streams[k]
	p.volume_linear = c[0] * loud(vol if on else music_vol)
	p.play()

func _player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	add_child(p)
	return p

func _ready() -> void:
	for path in TUNES:
		var w: AudioStreamWAV = load(path)
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = int(w.get_length() * w.mix_rate)
		var p := _player()
		p.stream = w
		tunes.append(p)
	for k in CUES:
		cue_streams[k] = load("res://music/%s_cue.wav" % k)
	cue_tune = _player()
	cue_fx = _player()
	for i in 10:
		players.append(_player())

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
	p.volume_linear = loud(vol)
	p.play()

## the tone for these settings, made once and kept
func stream(f: float, d: float, v: float, wave: String, end: float) -> AudioStreamWAV:
	if f > 300:
		f *= TO_KEY
		end *= TO_KEY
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
