class_name Sim
extends RefCounted
## The game rules, with no drawing. One call to step() is one 16.6 ms tick, as in the HTML version.

const W := Data.W
const Goals := preload("res://scripts/goals.gd")
const CS := Data.CS
const C := Data.C
const OX := Data.OX
const HP := 10.044  # how tough all rock is: 7% softer than 10.8
const SHOCK := 1.5
const DRONE_T := 22
const DRONE_ROCK := 8.0  # drones on rock (their share of a boss is set apart, further down)
const FLOOR := 60        # metres a minute the run to your first boss of a dive never stays under
const LIFT_STEP := 1.3   # damage on rock grows this much for every 10 s spent under it
const LIFT_STUCK := 5.0  # and this much for 10 s in which next to nothing broke at all
const STUCK_ROCKS := 30
const FLOOR_AFTER := 30  # past that first boss the pace to stay above is gentler,
const EASE_PAST := 250   # and it lasts for this many metres
const SWARM_HIT := 4.0    # during Drone swarm every drone's shot on rock is this much harder
const SWARM_BOSS := 7.0   # and the drones' part of the damage on a boss is this many times bigger
const AIMED := 1.8
const BUNDLE := 3          # perk levels handed out at once, so the choice comes up a third as often
const WISP_HP := 6         # taps (or quarter-seconds of aim) to catch a treasure wisp
const WISP_STAYS := 11.0   # real seconds it flits about
const WISP_REACH := 48.0  # how near a tap has to land: wider than its wings, as it is on the move
const WISP_STILL := 0.4   # real seconds it hangs still after a hit, so the next tap finds it
const WISP_PACE := 0.75   # how fast it flits
const WISP_WORTH := 200.0  # metres of digging its gold is worth: about a minute late in a dive
const WISP_PIECES := 3     # gear pieces a crystal wisp carries
const POW_STAYS := 8.0    # real seconds a capsule floats before it is gone
const POW_FADE := 3.0     # it fades over the last of them
const SLOT_FLY := 16      # ticks a capsule takes to reach the slot
const FRENZY := 600       # ticks each power-up lasts
const SWARM := 720
const STOP := 720
const FRENZY_X := 2.5     # all damage during Frenzy
const DIE_HIT := 34       # ticks from losing to the boss's strike landing
const DIE_SHOW := 115     # and to the screen that says so
const BOOM_T := 150       # how long a broken boss takes to blow apart: 2.5 s at any speed
const BOOM_BANG := 60     # it shakes and pops until here, then goes up all at once
const HUNT_WEAK := 1.75   # the weak spot bonus with the Hunter core
const OVER_CELL := 60     # ticks a blue cell adds to a running overdrive: one second
const WEAK := 1.5          # laser damage while your aim runs through the glowing patch
const WEAK_REACH := 90.0   # how far past the first block it stops on the aim still counts
const BANG_BOSS := 0.45   # share of a boss's health Big bang takes, on any difficulty
const BANG_R := 17        # and the radius, in metres, of the circle of rock it clears under the drill
const BOSS_EVERY := 500  # metres between boss rocks
# the Vault warden, the sixth boss: it shields itself each time it drops to these shares of its health
const WARD_AT := [0.75, 0.5, 0.25]
const WARD_NEED := 60    # ticks your aim has to rest on the lit seal to break a shield,
const WARD_GROW := 10    # and more for each rank it has gained
const WARD_T := 480      # a shield left alone fades by itself after 8 s, so it never locks a fight
const EXPOSED_T := 180   # a broken shield leaves it open for 3 s,
const EXPOSED_X := 1.5   # taking this much more damage
const WARDEN_TIME := 900 # it gets 15 s longer than the others
const WARDEN_HARD := 1.6 # its health multiplier, never rolled,
const WARDEN_STEP := 0.1   # up this much for each time you have beaten it,
const WARDEN_RANKS := 5  # this many times at most
const DEEP_END := 60000  # metres past the push where rock and gold stop growing: further overflows
const BOSS_QUICK := 30.0  # seconds a fight takes with the aim on its weak spot throughout,
const BOSS_LONG := 60.0   # and with no aim on it at all
# how the weapons that fire on their own share that minute; more levels, perks or gear do not change it
const BOSS_DRONE := 0.375
const BOSS_ARC := 0.375
const BOSS_MORTAR := 0.375
const BOSS_BLAST := 0.02  # health an explosion or falling rock takes when one reaches it
const BOSS_STRAY := 0.1   # and the most all of those together take in one fight
const BOSS_OPEN := 9      # rows of rock cleared for the creature to move in
const BOSS_TIME := 2700   # ticks to break it in: 45 s
# each fight rolls how hard it is: [name, how often, least and most its health is multiplied by]
const BOSS_HARDS := [["Normal", 0.6, 1.35, 1.85], ["Close call", 0.25, 2.2, 2.6], ["Enraged", 0.15, 2.7, 3.0]]
const SWEEP_SHARE := 0.375 # what the laser does to a boss on auto, following it, against your own aim: as much as each other weapon
const EVEN_EVERY := 300   # ticks between the weapons being evened out on rock
const EVEN_GAIN := 1.5    # how hard each correction pushes
const EVEN_KEEP := 0.8    # how much of the earlier stretches still counts at each one
const EVEN_LOW := 0.02    # the least and most a weapon is turned down or up to get there
const EVEN_HIGH := 50.0
const GRUDGE := 0.15      # more damage against a boss for each time it has beaten you
const GRUDGE_MAX := 5
const LEVEL_EDGE := 0.01  # more damage against bosses for each perk level,
const LEVEL_MAX := 0.5    # up to this
const SKILL_EDGE := 0.01  # and for each level in a damage skill,
const SKILL_MAX := 0.1    # up to this
const DAMAGE_SKILLS := ["b1", "s1", "b2", "s2", "b3", "s3", "h3", "a4", "deep"]
const DEEP_BOSS := 0.04   # and each boss deeper has this much more health,
const DEEP_MAX := 0.5     # up to this
const BOSS_PAST := 250  # metres past a warped-to boss before the skipped depth pays out
const BOSS_ROWS := 6
const TITLE := 170    # ticks the new ground's title card stays up
const BOSS_NEAR := 5    # metres short of a creature's pocket at which all the rock over it gives way
const BOSS_C0 := 6       # the columns it covers, wide enough to stop the drill
const BOSS_C1 := 28
const BOSS_TOUGH := 1.5  # its health, against the same patch of plain rock
var boss_aimed := false   # the laser is on the boss because you put it there
var boss_hard := 1.0     # this fight's health multiplier, and which of BOSS_HARDS it is
var boss_kind := 0
var boss_lost := 0       # the boss that has just beaten you; the dive has to be ended
var retried := false     # this dive is a retry, so there is nothing to warp to
var base_m := 0          # depth a retry dive started at, which pays no bolts
var boss_done := 0       # no boss rock starts at or above this depth: broken, or warped past
var boss_at := 0         # the one taking damage, and what it has left
var boss_hp := 0.0
var boss_t := 0          # ticks this fight has run; -1 if it began before fights were timed
var ward := 0            # the warden's shield: aim ticks still needed to break it, 0 when down
var ward_t := 0          # ticks before it fades by itself
var wards := 0           # shields raised this fight
var exposed_t := 0       # ticks left of being open after a broken shield
var boss_hot := false     # a laser is on the creature
var stream_on := false    # one of the steady beams is stopping on it
var lost_t := 999         # ticks since the boss beat you; high for a save that was already lost
var boom = null           # a boss blowing apart: what, where and for how long
var boss_weak := false   # your aim is running through its glowing patch
var top_gap := 0.0       # how much lower the top bar sits on a taller screen
var stream_weak := false
var tap_weak := 0
var tap_on := 0           # ticks a tapped beam that struck it is still showing
var cap = null            # the capsule in the air: {kind, t, x}
var slot_t := 0           # ticks left of a capsule flying to the slot, and where it was tapped
var slot_from := Vector2.ZERO
var slot_to := 0          # and which slot it is flying to
var slot_bang := false    # a stored Big bang has gone off in this fight: only one a fight
var wisp = null           # a treasure wisp in flight: {kind (0 gold, 1 crystal), t, hp, x, y, hurt}
var wisp_in := 60.0       # real seconds of digging until the next one
var cap_in := 75.0        # real seconds of digging until the next one
var frenzy := 0
var swarm := 0
var stop := 0
var boss_pow := false     # a power-up helped this fight, so it sets no best time
var boss_cap := false     # this fight has had its capsule
var boss_stray := 0.0     # health explosions and falling rock have taken this fight, as a share
var fight_s := 0.0
var start_boss := 0      # the boss this dive warped to, 0 after an ordinary warp
var skip_m := 0          # metres that warp gave away, paying nothing until BOSS_PAST beyond the boss
var rock0 := 0           # rocks broken before this dive; -1 if the save did not say
const DRAG_EASE := 0.08  # how much of the way to the finger the aim moves each tick
const DRAG_STEP := 4.0   # and never more than this far, so a fast swipe is followed, not jumped to
const TIP := 32.0
const HOLD := 7
const HULL := 12.0
# how tough each kind is: air, rock, gold, red gem (soft, to burst ahead of the drill), blue cell, crate, boss
const STRENGTH := [0.0, 10.0, 10.0, 3.6, 8.0, 16.0, 10.0]
const GEM_SEE := 12  # lightning knows of red gems this close to where it strikes,
const HOP := 6.5     # and no jump of it is longer than this, in blocks
const AIM_GEM := 8   # while you aim, a red gem this far on along the beam is popped at once
const UPT := 94.0
const PICK := 2500.0
const QUICK := 750.0
const BOOST := 25.0
const PUSH := 500  # a dive that reaches full boost moves the hard rock this many metres down
const FAST := 500  # metres a minute: no boost above this, and a new dive is warped past it
const CRATER := 2.0  # how far a red gem breaks, in blocks
const GEMS := 0.7    # how often they turn up
const HIST := 10  # dive depths kept for the Records page
const MASTERY := [5, 15, 30]  # beats of one boss that each pay a skill point
const TROPHY_AT := 30  # and beats that earn its trophy, a small boost for good (Data.TROPHIES)
const SLOW := 20  # metres a minute: full boost
const MARKS := 19  # a depth mark every 10 s, so the speed is averaged over 3 minutes
const PERCH := [Vector2(-31, 0), Vector2(31, 0), Vector2(-48, -10), Vector2(48, -10), Vector2(-31, 19), Vector2(31, 19), Vector2(-48, 9), Vector2(48, 9), Vector2(-66, -1), Vector2(66, -1), Vector2(-66, 17), Vector2(66, 17)]

class Row:
	var t := PackedByteArray()  # 0 air, 1 rock, 2 gold, 3 explosive, 4 energy, 5 crate
	var h := PackedFloat64Array()  # deep rock outgrows 32 bits
	var f := PackedByteArray()  # flash
	var m := PackedFloat64Array()  # strength when new
	var k := PackedByteArray()  # fall countdown
	func _init() -> void:
		t.resize(C)
		h.resize(C)
		f.resize(C)
		k.resize(C)

signal sound(freq: float, dur: float, vol: float, wave: String, end: float)
signal gold_ting(freq: float)
signal moment(k: String)  # a big one: see CUES in sfx.gd
signal buzz(ms: int)
signal bought(i: int)
signal dealt(options: Array)
signal piece_found(slot: int, k: int)

const STATS := ["m", "rock", "gold", "ore", "fall", "big", "over", "slam", "crate", "card", "lvl", "days", "hours", "dives", "gun", "hand", "spec", "full", "core", "work", "bossk", "pow", "wisp"]
var quiet := false  # a menu is open: perks are taken at once and nothing sounds
var fresh := {}  # gear pieces found and not looked at yet
var stars := 0
var new_piece := false

var rng := RandomNumberGenerator.new()
# saved for good
var gear := {"v": 2, "gv": 2, "st": {}, "ach": {}, "auto": true, "pick": true, "prio": "balanced", "aim": "stick", "best": 0, "last": 0, "push": 0, "warp": {}, "sum": {}, "boss": {}, "boss_warp": {}, "grudge": {}, "after": {}, "boss_best": 0, "boss_clock": {}, "warp_due": 0, "soft": 1.0, "away_due": 0.0, "slot": -1, "slot2": -1, "copies": {}, "missions": {}, "memory": -1, "slot_side": "right", "news_seen": "", "pow": 0.0, "sp": 0, "tree": {}, "lv": [1, 1, 1, 1], "eq": [0, 0, 0, 0], "own": [1, 1, 1, 1], "parts": 30.0, "gc": 1, "log": {}, "best0": 0, "hist": [], "snd": false, "mus": false, "vol_snd": 0.7, "vol_mus": 0.7, "vib": true, "nag": false, "nagNo": false, "day": "", "look": "blocks"}
# this dive
var seed_ := 0
var rows := {}
var cut_r := 0
var cr := 0
var guns := [1, 1, 1, 1]  # weapon levels
var have := {}
var xp := 0.0
var lvl := 1
var ore := 0.0
var front := 0
var charge := 0
var over := 0
var over_full := 1  # the length its bar counts down from
var over_room := 0  # ticks that blue cells can still add to it
var fast := 0
var earned := 0.0  # boost this dive has earned by slowing down; never drops
var warping := false
var marks: Array[int] = []
var lift := 1.0      # the run-up to the first boss: extra damage on rock, never on the boss
var lift_from := 0   # where the drill was 10 s ago
var lift_rock := 0   # and how many rocks had been broken by then
var beaten := false  # a boss has been broken this dive, so the run-up is over
var ease_to := 0     # the depth the gentler stretch after it ends at
var tally := PackedFloat64Array([0, 0, 0, 0, 0, 0])
var by := 0
# rock only: each weapon's damage is turned up or down until all four do about the same
var even := PackedFloat64Array([1, 1, 1, 1])
var even_got := PackedFloat64Array([0, 0, 0, 0])  # what each has done lately, without its gear set
var even_raw := PackedFloat64Array([0, 0, 0, 0])

var picking := false  # a perk choice is on screen
var options: Array = []
var fav := ""
var pick_ms := PICK
var speed := 1.0

var tick := 0
var ship := {"x": 150.0, "y": -90.0, "ax": 0.0, "ay": 1.0, "kick": 0}
var cam := -210.0
var want := 150.0
var taps := 0
var shake := 0.0
var chain := 0
var ch_t := 0
var banner := 0
var title_t := 0      # ticks left of the title card for new ground
var title_layer := 0
var banner_text := ""
var note := ""
var layer := 0
var rush := 1.0
var up_t := 0
var up_i := 0
var carry := 0.0
var xc := 0
var xp_t := 0
var side := 1.0
var glide := Vector2(150, 0)
var sweep: Array = []
var stream: Array = []
var held = null  # Vector2 in screen space while a finger aims
const STICK_R := 85.0     # how far the joystick knob travels
const STICK_MOST := 1.3   # and how far that leans the beam from straight down
var stick_at := Vector2(150, 475)  # where the fixed joystick sits, in screen space
var stick = null  # {angle} while a thumb is on the joystick: the beam's angle from straight down
var pinned := false  # a finger is down: the drill stays where it is
var look = null  # {x, y, t}
var fall := {"n": 0, "v": 0.0, "x": 0.0, "y": 0.0, "t": 0}
var gifts: Array = []
var orbs: Array = []
var loot: Array = []
var beams: Array = []
var bolts: Array = []
var shells: Array = []
var booms: Array = []
var rings: Array = []
var txt: Array = []
const HIT_COL := ["ffb057", "8ff5ff", "ff7a55", "c9f27b", "ff5a7a", "c9a2ff"]  # as on the damage screen
var hits: Array = []  # damage numbers coming off the creature
var hurt := PackedFloat64Array([0, 0, 0, 0, 0, 0])  # damage not yet shown, by kind
var hit_n := 0
var spark: Array = []
var gt := {"v": 0.0, "x": 0.0, "y": 0.0}

func _init() -> void:
	for k in STATS:
		gear.st[k] = 0
	rng.randomize()
	seed_ = int(rng.randf() * 9999)

func r_() -> float:
	return rng.randf()

# ---- the same seeded noise as the HTML version, so a saved dive shows the same rock ----
static func _s32(v: int) -> int:
	v &= 0xFFFFFFFF
	return v - 0x100000000 if v >= 0x80000000 else v

static func hashf(x: int, y: int, s: int) -> float:
	var h := _s32(_s32(x * 374761393) + _s32(y * 668265263) + _s32(s * 974711))
	h = _s32((h ^ ((h & 0xFFFFFFFF) >> 13)) * 1274126177)
	return float((h ^ ((h & 0xFFFFFFFF) >> 16)) & 0xFFFFFFFF) / 4294967296.0

static func noise(x: float, y: float, s: int) -> float:
	var X := floori(x)
	var Y := floori(y)
	var f := x - X
	var g := y - Y
	var u := f * f * (3 - 2 * f)
	var v := g * g * (3 - 2 * g)
	var a := hashf(X, Y, s)
	var b := hashf(X + 1, Y, s)
	var c := hashf(X, Y + 1, s)
	var d := hashf(X + 1, Y + 1, s)
	return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v

# ---- numbers ----
func sk(k: String) -> int:
	return 1 if k == "root" else int(gear.tree.get(k, 0))

func n(k: String) -> int:
	return int(have.get(k, 0))

func pc(i: int, k: int) -> int:
	return 1 if int(gear.eq[i]) == k else 0

## how many pieces of a set are worn
func set_worn(k: int) -> int:
	var worn := 0
	for i in 4:
		worn += pc(i, Data.SETS[k].at[i])
	return worn

func has_set(k: int, need: int) -> bool:
	return set_worn(k) >= need or (need == 2 and int(gear.memory) == k and all_pieces())

## every gear piece found, which opens Set memory
func all_pieces() -> bool:
	return gear.own.all(func(v): return int(v) == (1 << Data.PIECES) - 1)

## the set whose two-piece bonus counts without wearing it, or -1. It does not add to a worn one
func memory_waiting() -> bool:  # open, and no set picked yet
	return all_pieces() and int(gear.memory) < 0

func memory() -> int:
	return int(gear.memory) if all_pieces() else -1

## how often a boss has been beaten, and whether that has earned its trophy
func beats(k: int) -> int:
	return int(gear.log.get(str(k), {}).get("n", 0))

func trophy(k: int) -> bool:
	return beats(k) >= TROPHY_AT

## the set for each weapon, in the order damage is counted: laser, arc, mortar, drones
const SET_OF := [Data.HUNTER, Data.TEMPEST, Data.INFERNO, Data.SWARM_SET]
const SET_X := 1.25

func set_x(k: int) -> float:
	return SET_X if k < SET_OF.size() and has_set(SET_OF[k], 2) else 1.0

## what four pieces add to their own weapon on rock: the second burst, the quicker strikes, the extra drone
func four_x(k: int) -> float:
	if k >= SET_OF.size() or not has_set(SET_OF[k], 4):
		return 1.0
	if k == 1:
		return 1.3
	if k == 2:
		return 2.0
	return float(drones()) / (drones() - 1) if k == 3 else 1.0

func drone_x() -> float:  # Nest hull
	return 1.25 if pc(1, 5) else 1.0

func weak_x() -> float:  # Hunter core
	return HUNT_WEAK if pc(2, 5) else WEAK

func zap_every() -> int:  # ticks between lightning strikes
	return roundi((30 if n("storm") else 45) / (1.3 if has_set(Data.TEMPEST, 4) else 1.0))

func over_gold() -> int:
	return 3 if has_set(Data.PROSPECT, 4) else 2

func bay() -> int:
	return ceili(sk("s3") / 2.0)

func deep_x() -> float:
	return pow(1.08, sk("deep")) * (1.0 + float(gear.pow) / 100.0)

func star_x() -> float:
	return 1.0 + 0.01 * stars

## every boost to gold that counts for all blocks, while digging and while away
func gold_x() -> float:
	return gm(3) * (1 + 0.1 * sk("h1")) * deep_x() * star_x() * (1.0 + 0.05 * n("riches")) * (1.15 if has_set(Data.PROSPECT, 2) else 1.0) * (1.1 if trophy(1) else 1.0) * Goals.boost(self, 1)

## and the ones for gold nuggets only
func nugget_x() -> float:
	return pow(1.6, n("gold")) * (1 + 0.5 * pc(3, 2))

func count_stars() -> void:
	stars = 0
	for v in gear.ach.values():
		stars += int(v)

func stat(k: String, v: float = 1.0) -> void:
	gear.st[k] = float(gear.st.get(k, 0)) + v

func gm(i: int) -> float:
	return 1.0 + 0.1 * (int(gear.lv[i]) - 1)

func mult(r: int) -> float:
	return 0.7 * pow(1.0085, clampi(r - int(gear.push), 0, DEEP_END))

func tough(r: int) -> float:
	return HP * pow(1.011, clampi(r - int(gear.push), 0, DEEP_END))

## the same for rock, which the Stone titan's trophy softens (a boss's health is not touched)
func rock_tough(r: int) -> float:
	return tough(r) * (0.95 if trophy(2) else 1.0)

func raw(i: int) -> float:
	return Data.GUNS[i].b * pow(1.26, guns[i] - 1) * pow(2.0, int(guns[i] / 10)) * deep_x()

func pw(i: int) -> float:
	var s := [float(sk("b1")), float(sk("s1")), float(sk("s2")), 1.5 * (sk("s3") >> 1)]
	return raw(i) * (1.0 + 0.1 * s[i]) * (1.0 + 0.1 * sk("h3")) * gm(2 if i % 2 else 0) * (1.0 + 0.03 * n("power"))

func price(i: int) -> float:
	return Data.GUNS[i].cost * pow(1.34, guns[i] - 1)

## Gold is counted in full inside, so digging keeps its pace. What you see is in a coin
## that grows with your weapon levels: a level's price goes up 1% on screen, not 34%.
const SEEN_UP := 1.01
const SHOWN := 2.0  # and every amount of gold on screen is this many times that coin

func coin() -> float:
	var sum := 0
	var top := 0
	for g in guns:
		sum += g
		top = maxi(top, g)
	# one weapon far ahead of the rest must not blow its price up again
	return pow(1.34 / SEEN_UP, maxf(sum / 4.0, top - 6.0) - 1.0)

func seen(v: float) -> float:
	return v / coin() * SHOWN

static func level_need(l: int) -> float:
	return 650.0 * pow(1.07, l - 1)

## XP to the next pick. A pick is paid for when its first level would have been, so it is BUNDLE
## levels' worth of XP but never leaves you weaker than picking one level at a time did
func need() -> float:
	var sum := 0.0
	for l in range(maxi(1, lvl - BUNDLE + 1), lvl + 1):
		sum += level_need(l)
	return sum

func cells_needed() -> int:
	return 4 if sk("s4") else 6

static func points_at(m: int) -> int:
	## point n is reached at 5n² + 45n metres: 50, 110, 180, 260...
	return int((sqrt(2025.0 + 20.0 * m) - 45.0) / 10.0)

func lances(t := -1) -> int:
	## 1 laser, or 2/4/6 with Twin laser (half each side). The Twin bit gear gives each of its two tips the same number: 2, or 4/6/8
	if t < 0:
		t = n("twin")
	return 2 * (t + pc(0, 3)) if t else 1 + pc(0, 3)

func drones() -> int:
	return 2 + n("drone") + bay() + pc(2, 4) + (1 if has_set(Data.SWARM_SET, 4) else 0) + (4 if swarm else 0)

func upt() -> float:
	return UPT / (1.0 + 0.15 * sk("a3"))

func prio() -> Array:
	return Data.PRIOS.get(gear.prio, Data.PRIOS.balanced)

func target() -> int:
	var w: Array = prio()[1]
	var b := 0
	var best := 999999
	for i in 4:
		var at: int = guns[i] - (4 if w[i] > 1 else 0)
		if at < best:
			best = at
			b = i
	return b

# ---- world ----
## which of the five grounds a depth is in
static func layer_of(m: int) -> int:
	return posmod(floori(float(m) / Data.LAY), Data.LAYERS.size())

func row(r: int) -> Row:
	var q: Row = rows.get(r)
	if q != null:
		return q
	q = Row.new()
	var tf := rock_tough(r)
	var ground := layer_of(r)
	for c in C:
		var t := 0
		if r >= floori(noise(c * 0.13, 0, seed_) * 9) and noise(c * 0.09 + r * 0.06, r * 0.1 - c * 0.05, seed_ + 2) < 0.735:
			var h := hashf(c, r, seed_ + 5)
			if h < (0.0055 if ground == 3 else 0.004) * GEMS:  # red gems: rare, as each one blows a big hole
				t = 3
			elif h >= 0.011 and h < (0.026 if ground == 1 else 0.02):  # blue cells
				t = 4
			else:
				t = 2 if noise(c * 0.15 + r * 0.12 + 30, r * 0.16 - c * 0.11, seed_ + 7) * 0.8 + noise(c * 0.4, r * 0.4, seed_ + 8) * 0.2 > (0.66 if ground == 2 else 0.7) else 1
		q.t[c] = t
		q.h[c] = STRENGTH[t] * tf
	if posmod(r, 60) == 35 and r > cr:
		var c := 5 + floori(hashf(r, 3, seed_ + 9) * 24)
		q.t[c] = 5
		q.h[c] = 16 * tf
	var r0 := r - posmod(r, BOSS_EVERY)
	if not warping and r0 >= BOSS_EVERY and r - r0 < BOSS_OPEN and r0 > boss_done:
		for c in C:  # an open pocket for the creature, wall to wall
			q.t[c] = 0
			q.h[c] = 0
	q.m = q.h.duplicate()
	if r < cut_r:
		q.t.fill(0)
	rows[r] = q
	return q

func solid(c: int, r: int) -> bool:
	return r >= 0 and c >= 0 and c < C and row(r).t[c] > 0

static func cx(c: int) -> float:
	return OX + (c + 0.5) * CS

static func cy(r: int) -> float:
	return (r + 0.5) * CS

static func cell(x: float, y: float) -> Vector2i:
	return Vector2i(floori((x - OX) / CS), floori(y / CS))

func _play(f: float, d := 0.12, v := 0.08, wave := "triangle", end := 0.0) -> void:
	if not quiet:
		sound.emit(f, d, v, wave, end)

func _mark(k: String) -> void:
	if not quiet:
		moment.emit(k)

func pit(i: int) -> float:
	const SC := [0, 2, 4, 7, 9]
	return 174.614 * pow(2.0, (SC[i % 5] + 12 * floori(mini(i, 24) / 5.0)) / 12.0)

func kill(c: int, r: int, b := 1.0) -> float:
	var q := row(r)
	var t: int = q.t[c]
	if t == 0 or t == 6:
		return 0.0
	xc += 1
	if xc >= 10:
		if orbs.size() > 70:
			orbs[int(r_() * 70)].v += xc
		else:
			orbs.append({"x": cx(c), "y": cy(r), "a": (r_() - 0.5) * 3, "b": -1 - r_() * 2, "l": 0, "v": float(xc)})
		xc = 0
	q.t[c] = 0
	chain += 1
	ch_t = 50
	stat("rock")
	if t == 2:
		stat("gold")
	var v: float = [0, 1, 7, 2, 3, 6][t] * mult(r) * b * (over_gold() if over else 1) * (nugget_x() if t == 2 else 1.0) * gold_x()
	var x := cx(c)
	var y := cy(r)
	var hu: float = Data.LAYERS[posmod(floori(float(r) / Data.LAY), 5)][1]
	carry += v
	stat("ore", v)
	stat("coin2", seen(v))
	if loot.size() > 150:
		ore += carry
		carry = 0
	elif t > 1 or r_() < 0.45:
		var m := 2 if t == 2 else 1
		var vv := carry
		carry = 0
		for i in m:
			var col: Color = Color("ffd35c") if t == 2 else (Color("8ff5ff") if t == 4 else hsl(hu + r_() * 18 - 9, 0.85, (52 + r_() * 24) / 100.0))
			loot.append({"x": x + r_() * 6 - 3, "y": y + r_() * 6 - 3, "a": (r_() - 0.5) * 3.4, "b": -r_() * 2.6 - 0.3, "l": 0, "s": 3.6 if t == 2 else 2.8 + r_() * 2.4, "v": vv / m, "c": col})
	if t == 2:
		gt.v += seen(v)  # as it reads now: buying a level before it shows must not change it
		gt.x = x
		gt.y = y
	if t == 1 and n("vol") and booms.size() < 8 and r_() < 0.006 * n("vol"):
		booms.append({"c": c, "r": r, "d": 2.8, "p": tough(r) * 0.6, "w": 5, "s": 4})
	if t == 3:
		booms.append({"c": c, "r": r, "d": CRATER * (1 + 0.1 * sk("b5")), "p": INF, "w": 12, "s": 4, "crater": true})  # always the same size hole
	if t == 5:
		cr = maxi(cr, r)
		gifts.append({"x": x, "y": y, "l": 0})
	if t == 4 and over and over_room > 0:
		var more := mini(OVER_CELL, over_room)
		over_room -= more
		over += more
		over_full = maxi(over_full, over)  # never over full, so the bar always moves
		_play(880, 0.07, 0.05, "triangle", 1318.5)
	elif t == 4 and not over:
		charge += 1
		if charge >= cells_needed():
			over = 420 + (n("over") + pc(2, 3)) * 180 + sk("s5") * 60 + (120 if trophy(4) else 0)
			over_full = over
			over_room = over  # so it can at most double
			charge = 0
			banner = 90
			banner_text = "Overdrive"
			stat("over")
			note = ""
			if pc(2, 1):
				booms.append({"c": c, "r": r, "d": 7.5, "p": tough(r) * 2, "w": 3, "s": 4})
			shake = 10
			_play(pit(12), 0.3, 0.1)
	return v

static func hsl(h: float, s: float, l: float) -> Color:
	h = fposmod(h, 360.0)
	var a := s * minf(l, 1 - l)
	var f := func(k0: float) -> float:
		var k := fposmod(k0 + h / 30.0, 12.0)
		return l - a * maxf(-1.0, minf(k - 3, minf(9 - k, 1.0)))
	return Color(f.call(0.0), f.call(8.0), f.call(4.0))

func boss_max(r0: int) -> float:
	return 10 * tough(r0) * (BOSS_C1 - BOSS_C0) * BOSS_ROWS * BOSS_TOUGH

## where the creature on the boss rock has got to: its weak spot, and the middle of it
## which creature waits at this depth
static func beast(r0: int) -> int:
	return posmod(r0 / BOSS_EVERY - 1, Data.BOSSES.size())

## the depth of the boss being fought, or of the next one
func _boss_r0() -> int:
	return boss_at if boss_at else (front + 2) / BOSS_EVERY * BOSS_EVERY

## its own clock, so Time stop freezes it
func _boss_clock() -> int:
	return boss_t if boss_t >= 0 else tick

## a number from 0 to 1 that is always the same for the same step, for the moth's darting
static func _spot(k: int, salt: float) -> float:
	return fposmod(sin(k * 12.9898 + salt) * 43758.5453, 1.0)

## where the creature is: each kind moves its own way
func boss_spot() -> Vector2:
	var t := _boss_clock()
	var r0 := _boss_r0()
	var top := r0 * CS
	match beast(r0):
		0:  # Shellback: dashes across, waits at the wall, scuttles back
			var x := 150.0 + 80.0 * clampf(sin(t * 0.028) * 1.7, -1.0, 1.0)
			return Vector2(x, top + 34.0 + (2.0 if (t / 6) % 2 else 0.0))
		1:  # Fang wyrm: a long wave
			return Vector2(150.0 + 58.0 * sin(t * 0.013), top + 34.0 + 15.0 * sin(t * 0.062))
		2:  # Stone titan: lifts, steps, lands, stands
			var f := fposmod(t / 80.0, 1.0)
			var k := floori(t / 80.0)
			var go := clampf(f / 0.6, 0.0, 1.0)
			var a := (k + smoothstep(0.0, 1.0, go)) * 0.75
			return Vector2(150.0 + 72.0 * sin(a), top + 40.0 - 12.0 * sin(PI * go))
		5:  # Vault warden: a slow figure of eight
			return Vector2(150.0 + 56.0 * sin(t * 0.017), top + 36.0 + 9.0 * sin(t * 0.034))
		3:  # Gloom moth: darts to a new spot, then hovers
			var k := t / 70
			var go := smoothstep(0.0, 1.0, clampf(fposmod(t, 70.0) / 22.0, 0.0, 1.0))
			var from_ := Vector2(72.0 + 156.0 * _spot(k - 1, 1.0), top + 24.0 + 26.0 * _spot(k - 1, 2.0)) if k > 0 else Vector2(150.0, top + 36.0)
			var to := Vector2(72.0 + 156.0 * _spot(k, 1.0), top + 24.0 + 26.0 * _spot(k, 2.0))
			return from_.lerp(to, go) + Vector2(3.0 * sin(t * 0.31), 2.0 * sin(t * 0.47))
	# Abyss jelly: one quick push upwards, then a slow sink
	var ph := fposmod(t, 100.0) / 100.0
	var y := 46.0 - 26.0 * smoothstep(0.0, 1.0, ph / 0.22) if ph < 0.22 else 20.0 + 26.0 * (ph - 0.22) / 0.78
	return Vector2(150.0 + 62.0 * sin(t * 0.009), top + y)

## the wyrm turns its head the way it is going
func boss_flip() -> bool:
	return beast(_boss_r0()) == 1 and cos(_boss_clock() * 0.013) > 0.0

## blocks a row of the drawing is pushed sideways: walking legs, trailing tentacles
static func boss_dx(kind: int, row: int, t: int) -> int:
	if kind == 0 and row >= 13:
		return 1 if ((t / 6) + row) % 2 else -1
	if kind == 4 and row >= 9:
		return roundi(sin(t * 0.09 + row * 0.7))
	return 0

## blocks a column of the drawing is pushed down: the wyrm's body, the titan's arms, the moth's wings
static func boss_dy(kind: int, col: int, width: int, t: int) -> int:
	var out := col - width / 2
	if kind == 1 and col > 10:
		return roundi(1.6 * sin(t * 0.12 - col * 0.35))
	if kind == 2 and absi(out) > 8:
		return roundi(sin(t * 0.08)) * signi(out)
	if kind == Data.WARDEN_KIND and absi(out) > 7:  # its plates float, one up while the other is down
		return roundi(sin(t * 0.07) * signi(out))
	if kind == 3 and absi(out) > 2:
		return roundi(sin(t * 0.24) * (absi(out) - 2) / 3.5)
	return 0

var _mid := Vector2.ZERO
var _box := Rect2()
var _kind := 0
var _flip := false
var _anim := 0
var _shaped := Vector3i(-1, -1, -1)

## where the creature is, worked out once a tick
func _shape() -> void:
	var now := Vector3i(tick, boss_t, boss_at)
	if now == _shaped:
		return
	_shaped = now
	_mid = boss_spot()
	_kind = beast(boss_at)
	_flip = boss_flip()
	_anim = _boss_clock()
	var art: Array = Data.BOSSES[_kind].art
	var size := Vector2(art[0].length() + 6, art.size() + 6) * Data.BOSS_PIX
	_box = Rect2(_mid - size / 2.0, size)

## whether a point is on one of the blocks the creature is drawn with
## the block of the creature's picture under a point, whether or not anything is drawn there
func boss_cell(p: Vector2) -> Vector2i:
	_shape()
	var art: Array = Data.BOSSES[_kind].art
	var w: int = art[0].length()
	var at := ((p - _mid) / Data.BOSS_PIX + Vector2(w, art.size()) / 2.0).floor()
	var x := int(at.x)
	var y := int(at.y) - boss_dy(_kind, w - 1 - x if _flip else x, w, _anim)
	if y < 0 or y >= art.size():
		return Vector2i(-99, -99)
	x -= boss_dx(_kind, y, _anim)
	if _flip:
		x = w - 1 - x
	return Vector2i(x, y)

func boss_touch(p: Vector2) -> bool:
	_shape()
	if not _box.has_point(p):  # nothing to check: keeps the beams cheap
		return false
	var at := boss_cell(p)
	var art: Array = Data.BOSSES[_kind].art
	return at.y >= 0 and at.x >= 0 and at.x < art[0].length() and art[at.y][at.x] != "."

## the Vault warden, whether it is the one being fought
func warden() -> bool:
	return boss_at > 0 and beast(boss_at) == Data.WARDEN_KIND

## times it has been beaten, as far as that makes it tougher
func rank() -> int:
	return mini(beats(Data.WARDEN_KIND), WARDEN_RANKS)

func ward_need() -> int:
	return WARD_NEED + WARD_GROW * rank()

## the seal to aim at: it jumps across once, halfway through breaking a shield
func seal() -> int:
	return (wards + (1 if ward * 2 <= ward_need() else 0)) % 2

## the blocks your aim has to run through: the weak spot, or the lit seal while the shield is up
func spots(kind: int) -> Array:
	if ward > 0 and warden() and kind == Data.WARDEN_KIND:
		return [Data.BOSSES[kind].seals[seal()]]
	return Data.BOSSES[kind].core

func _raise_ward() -> void:
	wards += 1
	ward = ward_need()
	ward_t = WARD_T
	exposed_t = 0
	shake = maxf(shake, 8)
	buzz.emit(80)
	_play(160, 0.3, 0.12, "sine", 420)

func _ward_tick() -> void:
	exposed_t = maxi(0, exposed_t - 1)
	if ward == 0:
		return
	if boss_weak:
		ward -= 1
		if ward == 0:  # broken by you
			exposed_t = EXPOSED_T
			shake = maxf(shake, 10)
			buzz.emit(150)
			_play(520, 0.3, 0.12, "noise", 90)
			return
	if stop == 0:  # Time stop holds the shield's clock too
		ward_t -= 1
		if ward_t <= 0:
			ward = 0

## on the glowing patch, or the block beside it that its halo covers
func weak_at(p: Vector2) -> bool:
	var at := boss_cell(p)
	for c in spots(_kind):
		if maxi(absi(c.x - at.x), absi(c.y - at.y)) <= 1:
			return true
	return false

## does a beam that stopped on the creature point on through its glowing patch?
func weak_line(e: Dictionary) -> bool:
	if boss_at == 0 or warping or not e.has("boss"):
		return false
	var from_ := Vector2(e.x, e.y)
	var dir := Vector2(e.ux, e.uy)
	var s := 0.0
	while s <= WEAK_REACH:
		if weak_at(from_ + dir * s):
			return true
		s += 2.0
	return false

## a laser stops at the first block of the creature in its way
func boss_cut(from_: Vector2, e: Dictionary) -> Dictionary:
	if boss_at == 0 or warping:
		return e
	var line := Vector2(e.x, e.y) - from_
	var long := line.length()
	var dir := line / maxf(1.0, long)
	var s := 10.0
	while s <= long:
		var p := from_ + dir * s
		if boss_touch(p):
			return {"x": p.x, "y": p.y, "ux": dir.x, "uy": dir.y, "o": e.o, "boss": true}
		s += 2.0
	return e

## true once the digging has broken into the rock just over the creature's pocket
func _exposed(r0: int) -> bool:
	for r in [r0 - 2, r0 - 1]:
		var q: Row = rows.get(r)  # not made yet means not dug yet
		if q == null:
			continue
		for c in range(2, C - 2):
			if q.t[c] == 0 and q.m[c] > 0:  # rock that was there and is gone, not a natural hollow
				return true
	return false

## everything left above and beside the creature breaks at once, so the fight starts straight away
func _open_up(r0: int) -> void:
	var broke := false
	for r in range(maxi(0, maxi(cut_r, front - 40)), r0 + BOSS_OPEN):
		var q := row(r)
		for c in C:
			if q.t[c] == 0 or q.t[c] == 6:
				continue
			if q.t[c] == 3:  # no red gem blasts in the middle of the rush
				q.t[c] = 1
			kill(c, r)
			broke = true
	if broke:
		shake = maxf(shake, 10)
		_play(130, 0.34, 0.12, "sine", 55)

func _boss_tick() -> void:
	if warping or boss_lost:
		return
	if boss_at == 0:
		var next := maxi(BOSS_EVERY, (boss_done / BOSS_EVERY + 1) * BOSS_EVERY)
		if front < next and (front >= next - BOSS_NEAR or _exposed(next)):
			_open_up(next)
		var r0 := (front + 2) / BOSS_EVERY * BOSS_EVERY
		if r0 < BOSS_EVERY or r0 <= boss_done or front < r0 - 2:
			return
		_open_up(r0)  # a collapse can carry the depth straight here, past the check above
		boss_at = r0
		boss_hp = boss_max(r0)
		boss_t = 0
		var roll := r_()
		boss_kind = 0 if roll < BOSS_HARDS[0][1] else (1 if roll < BOSS_HARDS[0][1] + BOSS_HARDS[1][1] else 2)
		boss_hard = lerpf(BOSS_HARDS[boss_kind][2], BOSS_HARDS[boss_kind][3], r_())
		ward = 0
		wards = 0
		exposed_t = 0
		if warden():  # the same fight every time, a rank harder for each win
			boss_kind = 0
			boss_hard = WARDEN_HARD + WARDEN_STEP * rank()
		boss_pow = frenzy > 0 or swarm > 0
		boss_cap = false
		slot_bang = false
		boss_stray = 0.0
		hurt.fill(0)
		fight_s = 0.0
		_mark("boss")
		# what the next warp hands back if this is the deepest boss the dive meets
		if r0 > int(gear.boss.get("r0", 0)):
			gear.boss = {"r0": r0, "ore": ore, "xp": xp, "lvl": lvl, "charge": charge, "g": guns.duplicate(), "have": have.duplicate()}
	if quiet:  # behind a menu the whole fight waits
		return
	if boss_t >= 0 and stop == 0:  # Time stop holds the clock and the creature
		boss_t += 1
		if beast(boss_at) == 2 and boss_t % 80 == 48:
			shake = maxi(shake, 5)
	# the laser counts in full only when you aim or tap it there
	boss_aimed = tap_on > 0 or (stream_on and held != null)
	boss_hot = stream_on or tap_on > 0
	# only your own aim finds the weak spot: auto play never gets the bonus
	boss_weak = tap_weak > 0 or (stream_weak and held != null)
	tap_on = maxi(0, tap_on - 1)
	tap_weak = maxi(0, tap_weak - 1)
	_ward_tick()
	var full := boss_max(boss_at)
	if boss_hot:
		_boss_hurt(full * (1.0 / BOSS_QUICK - 1.0 / BOSS_LONG) / 60.0 * (1.0 if boss_aimed else SWEEP_SHARE) * (weak_x() if boss_weak else 1.0), 0)
	var every := zap_every()
	if tick % every == 0:
		var mid := boss_spot()
		bolts.append({"p": jag(ship.x, ship.y + 20, mid.x, mid.y), "l": 24, "w": 3.0, "d": false})
		for j in 3:
			spark.append({"x": mid.x, "y": mid.y, "a": r_() * 3 - 1.5, "b": -r_() * 2.2, "l": 14 + r_() * 10, "c": Color("a5ecff")})
		_boss_hurt(full * BOSS_ARC / BOSS_LONG * (30 if n("storm") else 45) / 60.0, 1)
	if tick % int(18 * speed) == 0:
		_show_hits()
	if boss_hp <= 0:
		_boss_break(boss_at)
	elif boss_t >= boss_time():
		boss_lost = boss_at
		lost_t = 0
		beams = []
		bolts = []
		stream = []
		cap = null
		buzz.emit(300)
		_mark("lost")

## damage to the creature from one of the six kinds, as the damage screen lists them
func _boss_hurt(amount: float, kind: int) -> void:
	if boss_at == 0 or quiet or boss_lost:
		return
	amount *= boss_edge()
	amount *= set_x(kind)
	if has_set(Data.HUNTER, 4):
		amount *= 1.15
	if frenzy:
		amount *= FRENZY_X
	var down := 0.0  # the health this blow cannot go under
	if warden():
		if ward > 0:
			return
		if exposed_t > 0:
			amount *= EXPOSED_X
		if wards < WARD_AT.size():
			down = boss_max(boss_at) * WARD_AT[wards]
	amount = clampf(amount, 0.0, maxf(0.0, boss_hp - down))
	boss_hp -= amount
	tally[kind] += amount
	hurt[kind] += amount
	if down > 0.0 and boss_hp <= down * 1.000001:  # not even Big bang skips a shield
		_raise_ward()

## where numbers appear around the creature, in turn, so they do not pile up or cover its name
const HIT_AT := [Vector2(-70, -2), Vector2(70, -2), Vector2(-42, 36), Vector2(42, 36), Vector2(-74, 22), Vector2(74, 22), Vector2(0, 44)]

func _hit_text(amount: float, col: Color, big := false, kind := -1) -> void:
	var share := amount / boss_max(boss_at) * 100.0 if boss_at else 0.0
	if quiet or share < 0.05:
		return
	var off: Vector2 = Vector2(0, -40) if big else HIT_AT[hit_n % HIT_AT.size()]
	hit_n += 1
	var at := boss_spot() + off
	if at.x < 28 or at.x > 272:  # by a wall: below the creature instead
		at = Vector2(boss_spot().x - signf(off.x) * 24, at.y - 24)
	var hot := frenzy > 0 and not big  # Frenzy turns them red
	hits.append({"x": clampf(at.x, 28, 272), "y": at.y, "l": 30, "s": Data.whole(amount), "c": Color("ff4a3a") if hot else col, "big": big, "hot": hot, "k": kind})

## hits are grouped into short bursts, so fast lasers do not flood the screen
func _show_hits() -> void:
	for k in 6:
		# the laser shows one number at a time, so an old one is never read against the new
		if k == 0 and boss_at and hurt[0] >= boss_max(boss_at) * 0.0005:
			hits = hits.filter(func(h): return h.k != 0)
		_hit_text(hurt[k], Color(HIT_COL[k]), false, k)
		hurt[k] = 0.0

## a blast or a falling chunk that reaches it: capped, or a collapse would end the fight at once
func _boss_stray(kind: int) -> void:
	if boss_stray < BOSS_STRAY - 0.001:
		boss_stray += BOSS_BLAST
		_boss_hurt(boss_max(boss_at) * BOSS_BLAST, kind)

## whether a blast this wide, centred here, reaches the creature
func _boss_near(x: float, y: float, reach: float) -> bool:
	return boss_at != 0 and Vector2(x, y).distance_to(boss_spot()) <= reach + 26.0

## ticks left to beat the best time for this boss, or -1 when there is no clock
func boss_limit() -> int:
	if boss_at == 0 or boss_t < 0:
		return -1
	return maxi(0, boss_time() - boss_t)

## ticks to break a boss in: the Boss clock skill adds a second a level
func boss_time() -> int:
	return BOSS_TIME + (WARDEN_TIME if warden() else 0) + 60 * sk("k1") + (180 if has_set(Data.HUNTER, 4) else 0) + (300 if trophy(0) else 0)

## ticks a timed power-up lasts: the Long power-ups skill adds a second a level
func lasting(base: int) -> int:
	return base + 60 * sk("k2")

## the extra damage earned by losing to this boss
func grudge(r0: int) -> float:
	return GRUDGE * mini(int(gear.grudge.get(str(r0), 0)), GRUDGE_MAX)

## what your damage skills add against bosses (a part of their full value, so fights stay fights)
func skill_edge() -> float:
	var levels := 0
	for k in DAMAGE_SKILLS:
		levels += sk(k)
	return minf(SKILL_EDGE * levels, SKILL_MAX)

## all your extra damage against this boss: levels, skills, and the grudge for losses to it
func boss_bonus(r0: int) -> float:
	return minf(LEVEL_EDGE * lvl, LEVEL_MAX) + skill_edge() + grudge(r0)

static func boss_depth(r0: int) -> float:
	return 1.0 + minf(DEEP_BOSS * maxi(0, r0 / BOSS_EVERY - 1), DEEP_MAX)

## how much each hit counts: the bonus raises it; depth and a harder roll lower it
func boss_edge() -> float:
	return (1.0 + boss_bonus(boss_at)) / (boss_hard * boss_depth(boss_at))

## what you had at a boss, for a retry to hand back
func _snapshot() -> Dictionary:
	return {"ore": ore, "xp": xp, "lvl": lvl, "charge": charge, "g": guns.duplicate(), "have": have.duplicate()}

## how often each creature has been beaten, the quickest fight and the deepest one
static func mastery(beats: int) -> int:
	var level := 0
	for at in MASTERY:
		if beats >= at:
			level += 1
	return level

## pays the skill points a boss's record has earned and not yet had; returns how many
func _pay_mastery(e: Dictionary) -> int:
	var due := mastery(int(e.n)) - int(e.get("paid", 0))
	if due <= 0:
		return 0
	e.paid = mastery(int(e.n))
	gear.sp = int(gear.sp) + due
	return due

func _log_boss(r0: int) -> int:
	var key := str(beast(r0))
	var e: Dictionary = gear.log.get(key, {"n": 0, "best": 0.0, "deep": 0})
	e.n = int(e.n) + 1
	e.deep = maxi(int(e.deep), r0)
	if boss_t > 0 and (float(e.best) == 0.0 or boss_t / 60.0 < float(e.best)):
		e.best = boss_t / 60.0
	gear.log[key] = e
	return _pay_mastery(e)

func _boss_break(r0: int) -> void:
	if not beaten:  # the first one this dive: a gentler run-up carries on a little past it
		ease_to = r0 + EASE_PAST
	beaten = true
	_show_hits()  # the last blow
	boss_hot = false
	var at := boss_spot()  # read before the fight is put away
	boom = {"kind": beast(r0), "x": at.x, "y": at.y, "flip": boss_flip(), "t": 0, "due": 0.0}
	shells = []
	stream = []
	var won := boss_kind > 0  # a hard one beaten
	var sentinel := beast(r0) == Data.WARDEN_KIND
	ward = 0
	exposed_t = 0
	var mastered := _log_boss(r0)
	stat("bossk")
	stop = 0
	gear.grudge.erase(str(r0))
	gear.after[str(r0)] = _snapshot()
	boss_done = r0 + BOSS_ROWS - 1
	boss_at = 0
	# a boss broken before pays bolts only
	var points := 1 + r0 / BOSS_EVERY if r0 > int(gear.boss_best) else 0
	gear.boss_best = maxi(int(gear.boss_best), r0)
	var parts := r0 / 20 * (3 if sentinel else (2 if won else 1))  # a hard one doubles the bolts, the warden trebles them
	if sentinel:
		points *= 2
	gear.sp = int(gear.sp) + points
	gear.parts += parts
	banner = 0  # the words come with the bang
	banner_text = "%s beaten" % BOSS_HARDS[boss_kind][0] if won else "Boss broken"
	if mastered:
		banner_text = "%s mastery %d of %d" % [Data.BOSSES[beast(r0)].name, mastery(int(gear.log[str(beast(r0))].n)), MASTERY.size()]
	var won_points := points + mastered
	note = "+%d skill point%s, +%d bolts" % [won_points, "" if won_points == 1 else "s", parts] if won_points else "+%d bolts" % parts
	if beats(beast(r0)) == TROPHY_AT and beast(r0) < Data.TROPHIES.size():
		banner_text = "%s trophy" % Data.BOSSES[beast(r0)].name
		note = Data.TROPHIES[beast(r0)]
	shake = 8
	buzz.emit(120)
	_play(220, 0.25, 0.12, "noise", 60)

## the moment a broken boss goes up
func _boss_bang() -> void:
	var at := Vector2(boom.x, boom.y)
	banner = 150
	shake = 30
	buzz.emit(600)
	rings.append({"x": at.x, "y": at.y, "r": 10.0, "m": 180.0, "c": Color8(255, 150, 230), "f": true})
	rings.append({"x": at.x, "y": at.y, "r": 4.0, "m": 130.0, "c": Color8(255, 170, 60), "f": true})
	rings.append({"x": at.x, "y": at.y, "r": 1.0, "m": 260.0, "c": Color.WHITE, "f": false})
	for i in 110:
		var a := r_() * TAU
		var v := 1.0 + r_() * 4.5
		spark.append({"x": at.x + (r_() - 0.5) * 90, "y": at.y + (r_() - 0.5) * 40, "a": cos(a) * v, "b": sin(a) * v, "l": 30 + r_() * 40, "c": Color8(255, 170, 235) if i % 2 else Color8(255, 196, 90)})
	_mark("boom")
	_mark("win")

## a broken boss blows apart while everything else holds its breath, at the same pace on any speed
## setting. False once it is over
func _kaboom() -> bool:
	boom.due += 1.0 / speed
	while boom.due >= 1.0:
		boom.due -= 1.0
		boom.t += 1
		if boom.t < BOOM_BANG and boom.t % 9 == 1:  # little blasts across the body
			shake = maxf(shake, 4.0 + 5.0 * boom.t / BOOM_BANG)
			buzz.emit(40)
			_play(190 + boom.t * 3, 0.16, 0.13, "noise", 90)
			for i in 9:
				var a := r_() * TAU
				spark.append({"x": boom.x + (hashf(boom.t, 1, 5) - 0.5) * 80, "y": boom.y + (hashf(boom.t, 2, 5) - 0.5) * 40, "a": cos(a) * 2.0, "b": sin(a) * 2.0, "l": 12 + r_() * 12, "c": Color8(255, 196, 90)})
		elif boom.t == BOOM_BANG:
			_boss_bang()
		if shake > 0:
			shake -= 0.6
		if banner > 0:
			banner -= 1
		_pickups()
		_effects()
		if boom.t > BOOM_T:
			boom = null
			return false
	return true

func dmg(c: int, r: int, p: float) -> void:
	if not solid(c, r):
		return
	var q := row(r)
	if frenzy:
		p *= FRENZY_X
	p *= lift * set_x(by) * Goals.boost(self, 0)
	if by < 4 and p < INF:
		var fair: float = p * even[by]
		# a laser you aim yourself is never turned down: it is how you cut through a wall
		p *= maxf(even[0], 1.0) if by == 0 and held != null else even[by]
		even_got[by] += maxf(0, minf(fair, q.h[c])) / (set_x(by) * four_x(by))  # so a worn set stays ahead
	tally[by] += maxf(0, minf(p, q.h[c]))
	q.f[c] = 6
	q.h[c] -= p
	if q.h[c] <= 0:
		kill(c, r)

func area(c0: int, r0: int, d: float, p: float) -> void:
	var m := ceili(d)
	for i in range(-m, m + 1):
		for j in range(-m, m + 1):
			var q := sqrt(i * i + j * j)
			if q <= d:
				dmg(c0 + i, r0 + j, p * (1 - q / d * 0.5))

func turn(x: float, y: float, k: float, most: float) -> void:
	var a := atan2(ship.ay, ship.ax)
	var d := atan2(y, x) - a
	d -= TAU * roundf(d / TAU)
	var b := a + clampf(d * k, -most, most)
	ship.ax = cos(b)
	ship.ay = sin(b)

func release() -> void:
	if held != null:
		look = {"x": glide.x, "y": glide.y, "t": 40}  # stays where the aim got to
		held = null

# ---- power-ups ----
## where the capsule is on the screen: drifting down as it runs out
func cap_at() -> Vector2:
	return Vector2(cap.x + 24.0 * sin(cap.t * 1.7), 150.0 + cap.t / POW_STAYS * 280.0)

func tap_cap(p: Vector2) -> bool:
	if cap == null or warping or boom != null or p.distance_to(cap_at()) > 30.0:
		return false
	var free := range(slots()).filter(func(i): return slot(i) < 0)
	if free.size():
		slot_to = free[0]
		_put(slot_to, cap.kind)
		slot_from = cap_at()
		slot_t = SLOT_FLY
		cap = null
		buzz.emit(30)
		_play(pit(16), 0.2, 0.08, "sine")
	elif use_power(cap.kind):  # no room for another: it goes off at once
		cap = null
	return true

## one slot, or two with the Spare slot skill
func slots() -> int:
	return 2 if sk("slot2") else 1

## the power-up put by in a slot, or -1. It is kept until used, through new dives and closing the game
func slot(i := 0) -> int:
	return int(gear.slot2 if i else gear.slot)

func _put(i: int, k: int) -> void:
	gear["slot2" if i else "slot"] = k

## beside the joystick, on the side picked in Settings
func slot_at(i := 0) -> Vector2:  # the second one sits above the first
	return Vector2(24.0 if gear.slot_side == "left" else 276.0, stick_at.y - 56.0 * i)

func tap_slot(p: Vector2) -> bool:
	if warping:
		return false
	for i in slots():
		if slot(i) >= 0 and p.distance_to(slot_at(i)) <= 24.0:
			var k := slot(i)
			if k == 2 and boss_at and slot_bang:  # two of them and the fight's own would end a boss at once
				txt.append({"x": 150.0, "y": ship.y + 100, "l": 90, "s": "One stored Big bang a fight", "c": Data.POWERS[2][2], "big": false})
			elif use_power(k):
				_put(i, -1)
				slot_bang = slot_bang or (k == 2 and boss_at > 0)
			return true
	return false

func _drop() -> void:
	var kinds := [0, 1, 2]
	if boss_at and boss_limit() > 0:  # the clock only runs once there is a best time
		kinds.append(3)
	cap = {"kind": kinds[int(r_() * kinds.size())], "t": 0.0, "x": (48.0 if r_() < 0.5 else 252.0) if boss_at else 60.0 + r_() * 180.0}
	_play(pit(14), 0.35, 0.07, "sine")

## false, and nothing is spent, when it would do nothing now
func use_power(k: int) -> bool:
	if boom != null or boss_lost:
		return false
	if k == 3 and (boss_at == 0 or boss_limit() <= 0):
		txt.append({"x": 150.0, "y": ship.y + 100, "l": 90, "s": "Time stop is for boss fights", "c": Data.POWERS[3][2], "big": false})
		return false
	if boss_at:
		boss_pow = true
	match k:
		0: frenzy = lasting(FRENZY)
		1: swarm = lasting(SWARM)
		2:
			if boss_at:
				var mid := boss_spot()
				var part := minf(boss_hp, boss_max(boss_at) * BANG_BOSS)
				boss_hp -= part
				tally[4] += part
				_hit_text(part, Color("ffd34d"), true)
				rings.append({"x": mid.x, "y": mid.y, "r": 8.0, "m": 90.0, "c": Color8(255, 190, 130), "f": true})
				shake = 12
				_play(130, 0.34, 0.14, "sine", 55)
			else:
				_big_bang()
		3: stop = lasting(STOP)
	stat("pow")
	banner = 90
	banner_text = Data.POWERS[k][0]
	note = Data.POWERS[k][1]
	buzz.emit(40)
	_play(pit(12), 0.3, 0.1)
	return true

## on rock: everything inside a circle centred under the drill, BANG_R metres out
func _big_bang() -> void:
	by = 4
	var mid := Vector2(clampf(ship.x, 80, 220), front * CS)
	for r in range(maxi(0, front - BANG_R), front + BANG_R + 1):
		for c in C:
			if mid.distance_to(Vector2(cx(c), cy(r))) <= BANG_R * CS:
				dmg(c, r, INF)
	by = 0
	for part in [1.0, 0.65, 0.35]:  # rings out to the edge of the blast
		rings.append({"x": mid.x, "y": mid.y, "r": 8.0, "m": BANG_R * CS * part, "c": Color8(255, 190, 130), "f": true})
	shake = 14
	_play(130, 0.34, 0.14, "sine", 55)

func _powers() -> void:
	frenzy = maxi(0, frenzy - 1)
	swarm = maxi(0, swarm - 1)
	stop = maxi(0, stop - 1)
	slot_t = maxi(0, slot_t - 1)
	if warping or quiet:  # nobody could tap one behind a menu, so they wait
		return
	var s := 1.0 / (60.0 * speed)  # real seconds in one tick
	if cap != null:
		cap.t += s
		if cap.t >= POW_STAYS:
			cap = null
		return
	if boss_at:
		fight_s += s
		if not boss_cap and fight_s >= 6.0:
			boss_cap = true
			_drop()
		return
	cap_in -= s * (1.5 if layer_of(front) == 4 else 1.0) * (1.15 if trophy(3) else 1.0)  # Amber root and the Gloom moth's trophy: capsules come sooner
	if cap_in <= 0:
		cap_in = 60.0 + r_() * 30.0
		_drop()

# ---- treasure wisps: now and then one flits past, and only tapping or aiming at it catches it ----
func _wisp() -> void:
	if warping or quiet:
		return
	if boss_at or boss_lost or boom != null or front < 60:
		wisp = null
		return
	var s := 1.0 / (60.0 * speed)  # real seconds in one tick
	if wisp == null:
		wisp_in -= s
		if wisp_in <= 0:
			wisp_in = 100.0 + r_() * 80.0
			wisp = {"kind": 1 if r_() < 0.3 else 0, "t": 0.0, "hp": WISP_HP, "path": 0.0, "still": 0.0, "x": 150.0, "y": ship.y + 170.0, "hurt": 0}
			_play(pit(17), 0.5, 0.09, "sine")
			_wisp_move()
		return
	wisp.t += s
	wisp.still = maxf(0.0, wisp.still - s)
	if wisp.still == 0.0:
		wisp.path += s * WISP_PACE
	wisp.hurt = maxi(0, int(wisp.hurt) - 1)
	if wisp.t >= WISP_STAYS:
		wisp = null
		return
	_wisp_move()
	if (held != null or stick != null) and tick % 15 == 0:  # the beam you are steering crosses it
		var from_ := Vector2(ship.x, ship.y)
		var dir := Vector2(ship.ax, ship.ay).normalized()
		var to := Vector2(wisp.x, wisp.y) - from_
		if to.dot(dir) > 0 and absf(to.cross(dir)) < 18.0:
			_wisp_hit()

func _wisp_move() -> void:
	var t: float = wisp.path
	wisp.x = 150.0 + sin(t * 1.3 + 1.0) * 100.0
	wisp.y = ship.y + 165.0 + sin(t * 2.7) * 55.0

## a tap, in screen space like the power-up capsule
func tap_wisp(p: Vector2) -> bool:
	if wisp == null or warping or p.distance_to(Vector2(wisp.x, wisp.y - cam)) > WISP_REACH:
		return false
	_wisp_hit()
	buzz.emit(30)
	return true

## the gold a whole gold wisp is worth here
func wisp_gold() -> float:
	return WISP_WORTH * (Meta.ROCK_M + Meta.NUGGET_M * nugget_x()) * mult(front) * gold_x()

func _wisp_hit() -> void:
	wisp.hp -= 1
	wisp.hurt = 6
	wisp.still = WISP_STILL
	var at := Vector2(wisp.x, wisp.y)
	_play(pit(10 + WISP_HP - wisp.hp), 0.15, 0.08, "sine")
	for i in 6:
		var a := r_() * TAU
		spark.append({"x": at.x, "y": at.y, "a": cos(a) * 1.6, "b": sin(a) * 1.6, "l": 16 + r_() * 10})
	if wisp.kind == 0:  # every hit shakes some gold loose
		var v := wisp_gold() / WISP_HP
		ore += v
		stat("ore", v)
		stat("coin2", seen(v))
		txt.append({"x": clampf(at.x, 60, 240), "y": at.y - 14, "l": 40, "s": "+" + Data.fmt(maxf(1.0, seen(v))), "c": Color("ffe08a"), "big": false})
	if wisp.hp > 0:
		return
	stat("wisp")
	var words := ""
	if wisp.kind == 0:
		words = "Gold wisp caught! +" + Data.fmt(maxf(1.0, seen(wisp_gold())))
	else:
		var got := 0
		for i in WISP_PIECES:
			var q := Goals.add_copy(self)
			if not q.is_empty():
				got += 1
				_copy_news(q, clampf(at.x, 80, 220))
		var bolts_ := 2 * cache_bolts()
		gear.parts += bolts_
		words = "Crystal wisp! +%d bolts%s" % [bolts_, ", %d gear pieces" % got if got else ""]
	txt.append({"x": 150.0, "y": ship.y + 110, "l": 150, "s": words, "c": Color("ffe08a"), "big": true})
	rings.append({"x": at.x, "y": at.y, "r": 6.0, "m": 90.0, "c": Color8(255, 220, 130), "f": true})
	shake = 9
	buzz.emit(60)
	wisp = null

## the timed power-ups running now, for the bars under the overdrive one:
## name, seconds left, share left, colour
func timers() -> Array:
	var out := []
	for e in [[frenzy, 0, lasting(FRENZY)], [swarm, 1, lasting(SWARM)], [stop, 3, lasting(STOP)]]:
		if e[0] > 0:
			out.append([Data.POWERS[e[1]][0], ceili(e[0] / 60.0 / speed), clampf(float(e[0]) / e[2], 0.0, 1.0), Data.POWERS[e[1]][2]])
	return out

# ---- the joystick ----
## where a beam at this angle ends: on the creature if it crosses it, else the first rock or the shaft wall.
## Leftover rock in front of the creature does not block it, the same as a dragged aim.
func swing_point(angle: float) -> Vector2:
	var dir := Vector2(sin(angle), cos(angle))
	var p := Vector2(ship.x, ship.y) + dir * 26.0
	var rock = null
	for i in 90:
		if boss_at and boss_touch(p):
			return p + dir * 3.0  # a little inside, so it stays on as the creature moves
		var at := cell(p.x, p.y)
		if rock == null and solid(at.x, at.y):
			rock = p
			if boss_at == 0:
				break
		if p.x < 4 or p.x > 296:
			break
		p += dir * 3.0
	return p if rock == null else rock

## thumb off the joystick: straight back to sweeping by itself
func drop_stick() -> void:
	if stick == null:
		return
	stick = null
	held = null
	look = null
	glide.x = clampf(glide.x, 4, 296)

# ---- beams ----
func ray(x: float, y: float, o := 0.0) -> Dictionary:
	var dx: float = x - ship.x
	var dy: float = y - ship.y
	var d := sqrt(dx * dx + dy * dy)
	if d == 0:
		d = 1
	var ux := dx / d
	var uy := dy / d
	return cast(ship.x - uy * o, ship.y + ux * o, ux, uy, o)

func cast(sx: float, sy: float, ux: float, uy: float, o: float) -> Dictionary:
	var s := 10.0
	while s < 760:
		var X := sx + ux * s
		var Y := sy + uy * s
		var at := cell(X, Y)
		if X < -20 or X > 320:
			break
		if solid(at.x, at.y):
			return {"x": X, "y": Y, "c": at.x, "r": at.y, "ux": ux, "uy": uy, "o": o}
		s += 4
	return {"x": sx + ux * 420, "y": sy + uy * 420, "ux": ux, "uy": uy, "o": o}

func aim_rock(e: Dictionary, o := 0.0) -> Dictionary:
	if e.has("c"):
		return e
	var best := Vector2.ZERO
	var bd := 1e18
	for y in range(maxi(0, floori((ship.y + 20) / CS)), front + 30):
		if pow(maxf(0, cy(y) - ship.y), 2) > bd:
			break
		var t := row(y).t
		for c in C:
			if t[c]:
				var d := Vector2(cx(c) - ship.x, cy(y) - ship.y).length_squared()
				if d < bd:
					bd = d
					best = Vector2(cx(c), cy(y))
	if bd == 1e18:
		return e
	var u := (best - Vector2(ship.x, ship.y)).normalized()
	return cast(ship.x, ship.y, u.x, u.y, o)

func meet(e: Dictionary, o: float) -> Dictionary:
	var x: float = e.x - e.uy * o * 0.3
	var y: float = e.y + e.ux * o * 0.3
	if not e.has("c"):
		var out := e.duplicate()
		out.x = x
		out.y = y
		out.o = o
		return out
	var at := cell(x, y)
	return {"x": x, "y": y, "c": at.x, "r": at.y, "ux": e.ux, "uy": e.uy, "o": o}

## how far to the side of the drill's middle beam number q of k starts
func lane(q: int, k: int) -> float:
	if pc(0, 3) and k % 2 == 0:  # Twin bit: half the beams come out of each tip
		var each := k / 2
		var gap := minf(5.0, 10.0 / maxf(1, each - 1))  # narrow, so the two bundles stay apart
		return (-11.0 if q < each else 11.0) + (q % each - (each - 1) / 2.0) * gap
	return (q - (k - 1) / 2.0) * minf(17.0, 44.0 / maxf(1, k - 1))

func jag(x1: float, y1: float, x2: float, y2: float) -> PackedVector2Array:
	var p := PackedVector2Array([Vector2(x1, y1)])
	var cnt := maxi(2, ceili(Vector2(x2 - x1, y2 - y1).length() / 9))
	for i in range(1, cnt):
		p.append(Vector2(x1 + (x2 - x1) * i / cnt + (r_() - 0.5) * 6, y1 + (y2 - y1) * i / cnt + (r_() - 0.5) * 6))
	p.append(Vector2(x2, y2))
	return p

func arc(x: float, y: float) -> void:
	var at := cell(x, y)
	var seen := {}
	var path: Array[Vector2i] = [at]
	var forks := n("fork") + pc(2, 2)
	var gems: Array[Vector2i] = []
	for r in range(maxi(0, at.y - GEM_SEE), at.y + GEM_SEE + 1):
		var q := row(r)
		for c in C:
			if q.t[c] == 3 and Vector2(c - at.x, r - at.y).length() <= GEM_SEE:
				gems.append(Vector2i(c, r))
	_run(at, 9, 2.4, seen, path, gems)
	for f in forks:
		var j: Vector2i = path[mini(path.size() - 1, 1 + f)]
		_run(j, 5, 1.8, seen, path, gems)
	_play(1046.5, 0.22, 0.035, "sine", 587.3)

## the red gem you are aiming at: the first one on from where the beam lands, within a block or two of its line
func _pop_aimed(h: Dictionary) -> void:
	var at := cell(h.x, h.y)
	var dir := Vector2(h.ux, h.uy)
	var best := Vector2i(-999, -999)
	var bs := 1e9
	for u in range(-AIM_GEM, AIM_GEM + 1):
		for v in range(-AIM_GEM, AIM_GEM + 1):
			var d := Vector2(u, v)
			var on := d.dot(dir)
			if on < -2 or on > AIM_GEM or absf(d.cross(dir)) > 2.5 or on >= bs or not solid(at.x + u, at.y + v):
				continue
			if row(at.y + v).t[at.x + u] == 3:
				bs = on
				best = Vector2i(at.x + u, at.y + v)
	if best.x == -999:
		return
	bolts.append({"p": jag(h.x, h.y, cx(best.x), cy(best.y)), "l": 24, "w": 2.4, "d": false})
	by = 1
	dmg(best.x, best.y, INF)
	by = 0
	_play(1046.5, 0.22, 0.035, "sine", 587.3)

func _run(from_: Vector2i, m: int, w: float, seen: Dictionary, path: Array[Vector2i], gems: Array[Vector2i]) -> void:
	var c := from_.x
	var r := from_.y
	for i in m:
		var best := Vector2i(-999, -999)
		var bs := HOP
		for g in gems:  # the nearest red gem still standing, if a jump reaches it
			if not seen.has(g) and solid(g.x, g.y) and Vector2(g.x - c, g.y - r).length() < bs:
				bs = Vector2(g.x - c, g.y - r).length()
				best = g
		if best.x == -999:
			bs = 1e9
		for u in range(-4, 5) if best.x == -999 else []:
			for v in range(-4, 6):
				if u * u + v * v < 5 or seen.has(Vector2i(c + u, r + v)) or not solid(c + u, r + v):
					continue
				var q := row(r + v)
				var t: int = q.t[c + u]
				var s := sqrt(u * u + v * v) + r_() * 7 - (9 if t > 1 else 0) - (5 if q.h[c + u] < STRENGTH[t] * rock_tough(r + v) * 0.99 else 0)
				if s < bs:
					bs = s
					best = Vector2i(c + u, r + v)
		if best.x == -999:
			break
		seen[best] = true
		bolts.append({"p": jag(cx(c), cy(r), cx(best.x), cy(best.y)), "l": 24, "w": maxf(1, w - i * 0.12), "d": false})
		by = 1
		var zap := pw(1) * Data.BAL[1]
		area(best.x, best.y, 1.6, zap)
		dmg(best.x, best.y, zap)
		by = 0
		for j in 3:
			spark.append({"x": cx(best.x), "y": cy(best.y), "a": r_() * 3 - 1.5, "b": -r_() * 2.2, "l": 14 + r_() * 10, "c": Color("a5ecff")})
		c = best.x
		r = best.y
		if w > 2:
			path.append(best)

func hit(e: Dictionary, z: float) -> void:
	if not e.has("c"):
		return
	# with Twin laser the Twin bit counts as two levels of it, one for each tip
	z *= Data.BAL[0] * pow(1 + n("twin") + pc(0, 3) * (2 if n("twin") else 1), 0.95) / lances()
	if r_() < 0.05 * sk("b3"):
		z *= 3
		for i in 4:
			spark.append({"x": e.x, "y": e.y, "a": r_() * 3 - 1.5, "b": -r_() * 2.5, "l": 26.0})
	area(e.c, e.r, 2.3 + (n("grind") + pc(1, 3)) * 0.7, pw(0) * z)
	if pc(0, 1):
		area(e.c, e.r, 4.2, pw(0) * 0.7 * z)
	for i in range(1, 7 + (n("deep") + pc(0, 2)) * 5):
		var at := cell(e.x + e.ux * i * CS, e.y + e.uy * i * CS)
		dmg(at.x, at.y, pw(0) * 0.75 * z)
		dmg(at.x + (1 if i & 1 else -1), at.y, pw(0) * 0.3 * z)

# ---- mortar ----
func surface(x: float, other: float) -> float:
	var c := clampi(cell(x, 0).x, 0, C - 1)
	for y in range(maxi(0, floori(cam / CS) + 4), front + 24):
		if solid(c, y):
			return cy(y)
	return other

func ledge(a: int, b: int, lo := 0, hi := C) -> Vector2i:
	## highest rock still standing between rows a and b, nearest the ship; x = -1 when there is none
	var near: float = ship.x
	for y in range(maxi(0, a), b):
		var t := row(y).t
		var k := -1
		var bd := 1e9
		for c in range(lo, hi):
			if t[c]:
				var d := absf(cx(c) - near)
				if d < bd:
					bd = d
					k = c
		if k >= 0:
			return Vector2i(k, y)
	return Vector2i(-1, -1)

func lob(h: Dictionary, auto := false) -> void:
	var m := 3 + n("shell") * 2 + pc(0, 4) * 2
	var high := ledge(floori(cam / CS) + 4, front - 2) if auto else Vector2i(-1, -1)
	var mx: float = cx(high.x) if high.x >= 0 else h.x
	for i in m:
		var j := i - (m - 1) / 2.0
		var x := clampf(mx + j * 30 + (r_() - 0.5) * (12.0 if j else 4.0), 8, 292)
		var shell := {"x": ship.x, "y": ship.y, "x0": ship.x, "y0": ship.y, "x1": x, "y1": surface(x, h.y) + r_() * 8 if auto else h.y + r_() * 24, "t": 0, "d": 30 + absf(j) * 5}
		if auto and boss_at:  # the volley goes for the creature, sharing the mortar's part between its shells
			shell.boss = boss_max(boss_at) * BOSS_MORTAR / BOSS_LONG * 90.0 / 60.0 / m
		shells.append(shell)

func fire(x: float, y: float) -> void:
	## one tap, at world position x, y
	if boss_lost or boom != null:
		return
	taps += 1
	chain = 0
	var h := aim_rock(ray(x, y))
	turn(h.ux, h.uy, 0.6, 0.8)
	look = {"x": x, "y": y, "t": 150}
	_play(523.25, 0.14, 0.06, "sine", 293.7)
	var k := lances()
	for q in k:
		var o := lane(q, k)
		var e := boss_cut(Vector2(ship.x - h.uy * o, ship.y + h.ux * o), meet(h, o))
		if e.has("boss"):
			tap_on = 16
			if weak_line(e):
				tap_weak = 16
		beams.append({"x": e.x, "y": e.y, "l": 16, "w": 8.0, "o": e.o})
		hit(e, 1)
		if pc(0, 1):
			rings.append({"x": e.x, "y": e.y, "r": 8.0, "m": 4.2 * CS, "c": Color8(255, 140, 90), "f": true})
		if e.has("c"):
			for i in 5:
				spark.append({"x": e.x, "y": e.y, "a": -e.ux * r_() * 1.6 + r_() * 2 - 1, "b": -e.uy * r_() * 1.6 + r_() * 2 - 1, "l": 18 + r_() * 10})
	ship.kick = 6
	shake = maxf(shake, 1.5)
	if over or n("storm") or taps % 3 == 0:
		arc(h.x, h.y)
	if (taps % 2 == 0 if over else taps % 6 == 0):
		lob(h)

# ---- the ship on its own ----
func top_at(x: float) -> int:
	var c := clampi(cell(x, 0).x, 0, C - 1)
	for y in range(maxi(0, floori((ship.y + 20) / CS)), front + 12):
		if solid(c, y):
			return y
	return front + 12

func in_rock(x: float, y: float) -> bool:
	for i in 8:
		var a := i * TAU / 8
		var at := cell(x + cos(a) * HULL, y + sin(a) * HULL)
		if solid(at.x, at.y):
			return true
	var mid := cell(x, y)
	return solid(mid.x, mid.y)

func go(dx: float, dy: float) -> bool:
	var m := maxi(1, ceili(sqrt(dx * dx + dy * dy) / 4))
	dx /= m
	dy /= m
	var free := in_rock(ship.x, ship.y)
	var stop := false
	for i in m:
		if free or not in_rock(ship.x + dx, ship.y + dy):
			ship.x += dx
			ship.y += dy
		else:
			stop = true
			if absf(dx) > 0.05 and not in_rock(ship.x + dx, ship.y):
				ship.x += dx
			elif absf(dy) > 0.05 and not in_rock(ship.x, ship.y + dy):
				ship.y += dy
			else:
				break
	return stop

func fan(k: int) -> Array:
	var w := 300.0 / k
	var ang: Array[float] = []
	sweep.resize(k)
	for i in k:
		var lo := i * w
		var hi := lo + w
		if sweep[i] == null:
			sweep[i] = {"x": lo + w / 2, "d": -1.0 if i % 2 else 1.0}
		var f: Dictionary = sweep[i]
		var t := top_at(f.x)
		f.x += f.d * (0.3 if t < front - 1 else (0.7 if t < front + 3 else 1.3))
		if f.x >= hi - 3:
			f.d = -1.0
		elif f.x <= lo + 3:
			f.d = 1.0
		f.x = clampf(f.x, lo + 3, hi - 3)
		ang.append(atan2(maxf(30, cy(top_at(f.x)) - ship.y), f.x - ship.x))
	ang.sort()
	ang.reverse()
	var out := []
	for i in k:
		var o := -lane(i, k)
		out.append(aim_rock(cast(ship.x - clampf(o, -1, 1) * 4, ship.y, cos(ang[i]), sin(ang[i]), o), o))
	return out

func bore() -> void:
	if look != null:
		look.t -= 1
		if look.t <= 0 or look.y < ship.y + 26:
			look = null
	if look != null and held == null and look.t < 130:
		var q := ray(look.x, look.y)
		if not q.has("c") or q.r > front + 18:
			look = null
	var on_stick := stick != null
	if on_stick:  # looked up afresh each tick, as the creature and rock move
		look = null
		var from_ := Vector2(ship.x, ship.y)
		var to := swing_point(float(stick.angle)) - from_
		if to.y < 24:  # keep the angle when the point is nearly level with the ship
			to *= 24.0 / to.y
		glide = from_ + to
		held = Vector2(glide.x, glide.y - cam)
	var at = {"x": held.x, "y": maxf(held.y + cam, ship.y + 24)} if held != null else look
	var chase := at == null and boss_at > 0 and not warping
	if on_stick:
		pass
	elif held != null:
		glide += ((Vector2(at.x, at.y) - glide) * DRAG_EASE).limit_length(DRAG_STEP)
		glide.y = maxf(glide.y, ship.y + 24)
	elif at != null:
		glide = Vector2(at.x, at.y)
	elif chase:
		var mid := boss_spot()
		glide += (Vector2(mid.x, maxf(mid.y, ship.y + 24)) - glide).limit_length(DRAG_STEP)
		glide.y = maxf(glide.y, ship.y + 24)  # it may start far above, as after loading a save
	else:
		var h := top_at(glide.x)
		glide.x += side * (0.5 if h < front - 1 else (1.1 if h < front + 3 else 2.0))
		if glide.x > 294:
			side = -1
		elif glide.x < 4:
			side = 1
		glide.y = maxf(ship.y + 30, glide.y + clampf((cy(h) - glide.y) * 0.06, -4, 4))
	var tx := glide.x
	var ty := glide.y
	if held != null or pinned:
		want = ship.x  # the drill holds still under your finger
	elif at == null:
		want = 150 + (tx - 150) * 0.7
	var k := lances()
	var ends := fan(k) if k > 1 and at == null and not chase else []
	var h: Dictionary = ends[floori(tick / 45.0) % k] if ends.size() else (ray(tx, ty) if held != null else aim_rock(ray(tx, ty)))
	if chase or ((held != null or look != null) and boss_at and boss_touch(glide) and not ends.size()):
		var to := (Vector2(tx, ty) - Vector2(ship.x, ship.y)).normalized()
		h = {"x": tx, "y": ty, "ux": to.x, "uy": to.y}
	if ends.size() and not pinned:
		want = 150
	if at != null and not h.has("c"):
		h.x = tx
		h.y = ty
	if ship.kick == 0 or look != null:
		if ends.size():
			turn(0, 1, 0.14, 0.12)
		else:
			turn(h.ux, h.uy, 0.14, 0.12)
	stream.resize(k)
	stream_on = false
	stream_weak = false
	for q in k:
		var e: Dictionary = ends[q] if ends.size() else meet(h, lane(q, k))
		var from_ := Vector2(ship.x - e.uy * e.o, ship.y + e.ux * e.o)
		e = boss_cut(from_, e)
		var o = stream[q]
		stream[q] = {"x": o.x + (e.x - o.x) * 0.18, "y": o.y + (e.y - o.y) * 0.18, "o": e.o} if o != null else {"x": e.x, "y": e.y, "o": e.o}
		var drawn := boss_cut(from_, stream[q])  # the easing must not sweep it through the creature
		if e.has("boss"):
			drawn = e
		if drawn.has("boss"):
			stream[q] = {"x": drawn.x, "y": drawn.y, "o": e.o}
			stream_on = true
			if held != null and weak_line(drawn):
				stream_weak = true
		if tick % 6 == 0:
			hit(e, (0.87 if sk("a4") else 0.58) * (AIMED * (1 + 0.1 * sk("b2")) * (1.4 if pc(1, 2) else 1.0) if held != null else 1.0))
	if (held != null or look != null) and tick % 12 == 0 and h.has("ux"):
		_pop_aimed(h)
	if tick % zap_every() == 0 or (held != null and pc(1, 1) and tick % 24 == 0 and h.has("c")):
		arc(h.x, h.y)
	if tick % 90 == 0:
		lob(h, true)

# ---- loose chunks fall ----
func thud(c: int, r: int) -> void:
	for y in range(r + 1, r + 17):
		if _boss_near(cx(c), cy(y), 0.0):
			_boss_stray(5)
		if solid(c, y) and not row(y).k[c]:
			by = 5
			area(c, y, 1.5, tough(r) * Data.BAL[5])
			by = 0
			return

func support() -> void:
	var a := maxi(0, front - 16)
	var b := front + 44
	var num := b - a + 1
	var ok := PackedByteArray()
	ok.resize(num * C)
	var st: Array[int] = []
	var rs: Array = []
	for y in num:
		rs.append(row(a + y))
	for c in C:
		if rs[num - 1].t[c]:
			ok[(num - 1) * C + c] = 1
			st.append((num - 1) * C + c)
	for y in num - 1:
		for c in C:
			if rs[y].t[c] == 6:
				ok[y * C + c] = 1
				st.append(y * C + c)
	while st.size():
		var i: int = st.pop_back()
		var c := i % C
		var r := i / C
		if c < C - 1 and not ok[i + 1] and rs[r].t[c + 1]:
			ok[i + 1] = 1
			st.append(i + 1)
		if c > 0 and not ok[i - 1] and rs[r].t[c - 1]:
			ok[i - 1] = 1
			st.append(i - 1)
		if r < num - 1 and not ok[i + C] and rs[r + 1].t[c]:
			ok[i + C] = 1
			st.append(i + C)
		if r > 0 and not ok[i - C] and rs[r - 1].t[c]:
			ok[i - C] = 1
			st.append(i - C)
	var m := 0
	for y in num - 6:
		for x in C:
			if not ok[y * C + x]:
				var q: Row = rs[y]
				if q.t[x] and not q.k[x]:
					q.k[x] = 8 + int(r_() * 8) + (num - y) % 14
					m += 1
	if m > 14:
		shake = maxf(shake, 7)
		_play(98, 0.5, 0.15, "sine", 49)

# ---- crates, perks, buying ----
func has_piece(i: int, k: int) -> bool:
	return (int(gear.own[i]) >> k) & 1 == 1

func unpack() -> void:
	stat("crate")
	var left := []
	for i in 4:
		for k in Data.PIECES:
			if not has_piece(i, k):
				left.append(Vector2i(i, k))
	_play(pit(10), 0.4, 0.07, "sine")
	var x := clampf(ship.x, 80, 220)
	if left.size() and (left.size() == (Data.PIECES - 1) * 4 or r_() < 0.4):
		var p: Vector2i = left[int(r_() * left.size())]
		gear.own[p.x] = int(gear.own[p.x]) | (1 << p.y)
		fresh[p.x * 8 + p.y] = true
		new_piece = true
		piece_found.emit(p.x, p.y)
	else:
		var p := int((8 + floori(front / 40.0)) * (1.5 if pc(3, 5) else 1.0))  # Courier engine
		gear.parts += p
		txt.append({"x": x, "y": ship.y + 100, "l": 110, "s": "Crate: +%d bolts" % p, "c": Color("ffe3b0"), "big": false})
		_copy_news(Goals.add_copy(self), x)

## says so when a duplicate piece earns a star
func _copy_news(q: Dictionary, x: float) -> void:
	if q.get("up", false):
		txt.append({"x": x, "y": ship.y + 76, "l": 150, "s": "Gear star! %d of %d" % [q.stars, Goals.STAR_AT.size()], "c": Color("ffd35c"), "big": true})
		_play(pit(15), 0.5, 0.09, "sine")

func pool() -> Array:
	var left := Data.DECK.filter(func(d): return n(d[0]) < d[2])
	return left if left.size() else Data.REPEAT.duplicate()

func cache_bolts() -> int:
	return 10 + front / 50

func deal() -> void:
	xp -= need()
	var p := pool()
	if p.is_empty():
		lvl += BUNDLE
		return
	var o := []
	while o.size() < 3 and p.size():
		var w := []
		var total := 0.0
		for d in p:
			var v: float = [6.0, 3.0, 1.6][d[3]] * (2 if d[3] and sk("h4") else 1)
			w.append(v)
			total += v
		var t := r_() * total
		var i := 0
		t -= w[i]
		while t > 0 and i < p.size() - 1:
			i += 1
			t -= w[i]
		o.append(p.pop_at(i))
	var best := -1e9
	for d in o:
		var s := _liking(d)
		if s > best:
			best = s
			fav = d[0]
	options = o
	if quiet:
		choose(fav)
		return
	picking = true
	pick_ms = QUICK if rush > 1.5 else PICK
	held = null
	_play(pit(11), 0.3, 0.1)
	dealt.emit(o)

## how much auto pick wants a perk
func _liking(d: Array) -> float:
	return (10 if prio()[2].has(d[0]) else 0) + (6 if d[0] in ["gold", "riches"] else (3 if d[0] == "power" or Data.DPS.has(d[0]) else 0)) + d[3] * 0.5 - n(d[0]) * 0.4 + r_() * 0.3

func _take(k: String) -> void:
	have[k] = n(k) + 1
	if k == "cache":
		gear.parts += cache_bolts()

## the picked perk gets all the levels it has room for, and auto pick shares out the rest
func choose(k: String) -> void:
	var left := BUNDLE
	for i in Data.perk_step(k, n(k)):
		_take(k)
		left -= 1
	for i in left:
		var p := pool()
		var best := ""
		var score := -1e9
		for d in p:
			var s := _liking(d)
			if s > score:
				score = s
				best = d[0]
		if best != "":
			_take(best)
	stat("card", BUNDLE)
	lvl += BUNDLE
	picking = false
	_play(pit(16), 0.4, 0.12)

func buy(i: int, self_ := false) -> bool:
	var p := price(i)
	if ore < p:
		return false
	ore -= p
	guns[i] += 1
	stat("lvl")
	if guns[i] % 10 == 0:
		txt.append({"x": clampf(ship.x, 80, 220), "y": ship.y + 100, "l": 110, "s": "%s power doubled" % Data.GUNS[i].n, "c": Color.WHITE, "big": true})
	if self_ and rush > 1.5:
		gold_ting.emit(pit(8 + guns[i] % 5))
	else:
		_play(pit(8 + guns[i] % 5), 0.26, 0.07, "sine")
	bought.emit(i)
	return true

# ---- ending a dive ----
static func boost_for(pace: int) -> float:
	## grows as digging slows, from nothing at FAST to all of it at SLOW
	var k := log(float(FAST) / maxi(pace, SLOW)) / log(float(FAST) / SLOW)
	return clampf(floorf(pow(maxf(k, 0.0), 3) * BOOST * 10 + 0.001) / 10.0, 0.0, BOOST)  # cubed: stopping early pays little

func gain() -> float:
	return earned

## metres a minute over the last 3 minutes, or -1 while the dive is too young to tell
func pace() -> int:
	return (marks[-1] - marks[0]) / 3 if marks.size() == MARKS else -1

# ---- time warp: what the last one reached is handed over at once ----
var warp_add := 0  # metres Warp drive put on top of this warp

## after a warp, bosses count from here; the rock not yet reached is laid again so the next one is whole
func warp_done_at() -> void:
	boss_done = front + 8
	boss_at = 0
	for r in rows.keys():
		if r > front + 8:
			rows.erase(r)
	rock0 = int(gear.st.rock)

func warp_note() -> void:
	var reached := front - warp_add
	warp_add = 0
	gear.warp = {"front": reached, "ore": ore, "xp": xp, "lvl": lvl, "charge": charge, "g": guns.duplicate(), "have": have.duplicate()}

## to just past the deepest boss of the last dive, with what you had once it was broken
func boss_jump() -> bool:
	var r0 := int(gear.boss_warp.get("r0", 0))
	if r0 < BOSS_EVERY:
		return false
	var w: Dictionary = gear.after.get(str(r0), gear.boss_warp)
	var usual := int(gear.warp.get("front", 0))  # how far an ordinary warp would have paid for
	if usual:
		usual += sk("a5") * 20
	usual = mini(usual, r0)
	_land(w, r0 + 1)
	# the rock here is as hard as it was last dive: without that run-up nothing breaks for a minute
	lift = maxf(lift, float(gear.soft))
	gear.boss = w.duplicate(true)
	gear.boss["r0"] = r0
	gear.sp = int(gear.sp) + points_at(usual)
	start_boss = r0
	skip_m = r0 - usual
	boss_done = r0 + BOSS_ROWS - 1
	boss_at = 0
	rock0 = int(gear.st.rock)
	return true

func warp_jump() -> bool:
	var w: Dictionary = gear.warp
	if int(w.get("front", 0)) <= 0:
		return false
	warp_add = sk("a5") * 20
	_land(w, int(w.front) + warp_add)
	gear.sp = int(gear.sp) + points_at(front)
	return true

func _land(w: Dictionary, depth: int) -> void:
	front = depth
	ore = float(w.ore)
	xp = float(w.xp)
	lvl = int(w.lvl)
	charge = int(w.charge)
	for i in 4:
		guns[i] = maxi(int(guns[i]), int(w.g[i]))
	have.merge(w.have, true)
	cut_r = front
	cr = front
	rows = {}
	layer = front / Data.LAY
	ship.y = front * CS - 96
	cam = front * CS - 224
	gear.best = maxi(int(gear.best), front)

func scrap() -> int:
	return int(maxi(0, front - skip_m - base_m) / 2 * (1.0 + 0.25 * pc(3, 4)) * (1.0 + 0.1 * sk("h5")) * Goals.boost(self, 3))

## ending the dive in the middle of a fight is running away: the same restart, without the grudge
func end_dive() -> void:
	var lost := boss_lost if boss_lost else boss_at
	var soft := lift  # kept through the restart, so the way back down is not hard again
	gear.soft = soft  # and for the boss jump that may follow: see boss_jump()
	if front > 0:  # the Records page draws the last few
		gear.hist.append(front)
		while gear.hist.size() > HIST:
			gear.hist.pop_front()
	if boss_lost:
		gear.grudge[str(lost)] = mini(int(gear.grudge.get(str(lost), 0)) + 1, GRUDGE_MAX)
	_reset_dive()
	retried = lost > 0
	if lost > BOSS_EVERY:
		_retry(lost)
		if front > 0:
			lift = soft
			lift_from = front
			lift_rock = int(gear.st.get("rock", 0))

## 499 m above the boss that won, with what you had at the one before
func _retry(r0: int) -> void:
	var prev := r0 - BOSS_EVERY
	var w: Dictionary = gear.after.get(str(prev), gear.boss_warp)
	if w.is_empty():
		return
	_land(w, prev + 1)
	base_m = front
	boss_done = prev + BOSS_ROWS - 1
	boss_at = 0
	gear.boss = w.duplicate(true)
	gear.boss["r0"] = prev
	rock0 = int(gear.st.rock)

func _reset_dive() -> void:
	lost_t = 999
	boom = null
	gear.best0 = gear.best  # the depth this dive has to beat
	boss_lost = 0
	base_m = 0
	if front >= 50:
		stat("dives")
		gear.last = front
	if gain() >= BOOST:
		stat("full")
		gear.push = int(gear.push) + PUSH
	gear.parts += scrap()
	var g := gain()
	gear.pow = roundf((float(gear.pow) + g) * 10) / 10.0
	have = {}
	boss_done = 0
	boss_at = 0
	gear.boss_warp = gear.boss
	gear.boss = {}
	start_boss = 0
	skip_m = 0
	rock0 = int(gear.st.rock)
	guns = [1, 1, 1, 1]
	if sk("b4"):
		have.twin = 1
	seed_ = int(r_() * 9999)
	rows = {}
	cut_r = 0
	cr = 0
	ore = 0
	xp = 0
	front = 0
	layer = 0
	taps = 0
	charge = 0
	over = 0
	cap = null
	cap_in = 75.0
	wisp = null
	frenzy = 0
	swarm = 0
	stop = 0
	lvl = 1
	loot = []
	beams = []
	bolts = []
	shells = []
	booms = []
	rings = []
	txt = []
	hits = []
	hurt.fill(0)
	spark = []
	orbs = []
	gifts = []
	stream = []
	marks.clear()
	lift = 1.0
	lift_from = 0
	lift_rock = int(gear.st.get("rock", 0))
	beaten = false
	ease_to = 0
	fast = 0
	earned = 0
	tally.fill(0)
	ship.x = 150.0
	ship.y = -90.0
	want = 150
	cam = -210
	carry = 0
	xc = 0
	up_t = 0
	picking = false
	title_t = 0
	note = "+%s%% power for good" % str(g) if g else "New dive"
	banner = 110
	banner_text = Data.LAYERS[0][0]

# ---- one tick ----
func perch(i: int) -> Vector2:
	var k := i - (drones() - 4)
	if swarm and k >= 0:  # the swarm's own drones circle outside the usual ones, flying out as they arrive
		var out := minf(1.0, (lasting(SWARM) - swarm) / 24.0)
		var a := tick * 0.045 + k * TAU / 4
		return Vector2(clampf(ship.x + cos(a) * 82 * out, 12, 288), ship.y + 12 + sin(a) * 24 * out)
	var d: Vector2 = PERCH[i % PERCH.size()]
	return Vector2(clampf(ship.x + d.x, 8, 292), ship.y + d.y + sin(tick * 0.07 + i * 1.9) * 2)

func step() -> void:
	tick += 1
	if boom != null and not warping and _kaboom():
		return
	_powers()
	_wisp()
	_boss_tick()
	if boss_lost and lost_t < DIE_SHOW:
		lost_t += 1
		if lost_t == DIE_HIT:
			shake = 18
			buzz.emit(400)
			_mark("crash")
			_mark("lose")
			rings.append({"x": ship.x, "y": ship.y, "r": 6.0, "m": 120.0, "c": Color8(255, 150, 70), "f": true})
			rings.append({"x": ship.x, "y": ship.y, "r": 1.0, "m": 180.0, "c": Color.WHITE, "f": false})
	if ch_t > 0:
		ch_t -= 1
		if ch_t == 0:
			chain = 0
	if shake > 0:
		shake -= 0.6
	if over > 0:
		over -= 1
	if banner > 0:
		banner -= 1
	if title_t > 0 and boss_at == 0 and cap == null:  # held back for a fight or a falling capsule
		title_t -= 1
	if ship.kick > 0:
		ship.kick -= 1
	var ty := front * CS - (64.0 - top_gap if boss_at and not warping else 96.0) + sin(tick * 0.04) * 4
	var u: float = (want - ship.x) * 0.045
	var w: float = (ty - ship.y) * 0.04
	if go(u, w) and tick % 4 == 0 and Vector2(want - ship.x, ty - ship.y).length() > 14:
		var d := Vector2(want - ship.x, ty - ship.y).normalized()
		var at := cell(ship.x + d.x * 20, ship.y + d.y * 20)
		area(at.x, at.y, 2.4, raw(0) * 0.72 * gm(1) * 9 * 1.5)
	cam += (front * CS - 224 - cam) * 0.06
	if ship.y > -70 and not boss_lost and boom == null:
		bore()
	else:
		stream = []

	if tick % 22 == 0 and gt.v >= 1.0:
		if txt.size() < 5:
			txt.append({"x": gt.x, "y": gt.y, "l": 46, "s": "+" + Data.fmt(gt.v), "c": Color("ffe08a"), "big": false})
		gt.v = 0.0
	# loose scraps crumble so a few crumbs never hold up the dive
	if tick % 6 == 0:
		var b := ledge(floori(cam / CS) + 4, front - 2)
		if b.x >= 0:
			var q := row(b.y)
			var m := 0
			for t in q.t:
				if t:
					m += 1
			if m <= 5 and q.t[b.x] != 5:
				kill(b.x, b.y)
				spark.append({"x": cx(b.x), "y": cy(b.y), "a": (r_() - 0.5) * 0.8, "b": r_() * 0.6, "l": 20 + r_() * 12})
	if tick % 8 == 0:
		_advance()
	if tick % 12 == 0:
		support()
	if tick % 600 == 0:
		_run_up()
	if tick % EVEN_EVERY == 0:
		_even_out()
	# a boss fight is not the drill slowing down
	if tick % 600 == 0 and start_boss <= boss_done and boss_at == 0:
		marks.append(front)
		if marks.size() > MARKS:
			marks.pop_front()
		if marks.size() >= 7:
			fast = maxi(fast, marks[-1] - marks[-7])
		if marks.size() == MARKS and front >= 300:
			earned = maxf(earned, boost_for(pace()))
	for r in range(maxi(0, front - 20), front + 46):
		var q := row(r)
		for c in C:
			if q.f[c]:
				q.f[c] -= 1
			if q.k[c]:
				q.k[c] -= 1
				if q.k[c] == 0 and q.t[c]:
					tally[5] += maxf(0, q.h[c])
					thud(c, r)
					var v := kill(c, r, 4.0 if pc(3, 1) else 2.0)
					fall.n += 1
					fall.v += v
					fall.x += cx(c)
					fall.y += cy(r)
					fall.t = 14
	if fall.t:
		fall.t -= 1
		if fall.t == 0:
			gear.st.big = maxf(float(gear.st.get("big", 0)), fall.n)
			if fall.n > 9:
				stat("fall")
			if fall.n > 9:
				# no amount: numbers are for gold blocks, and any in the fall show their own
				txt.append({"x": clampf(fall.x / fall.n, 95, 205), "y": fall.y / fall.n, "l": 70, "s": "Collapse", "c": Color.WHITE, "big": true})
			fall = {"n": 0, "v": 0.0, "x": 0.0, "y": 0.0, "t": 0}
	if not boss_lost:
		_drones()
	_projectiles()
	_pickups()
	_effects()
	if gear.auto or warping:
		var b := target()
		if ore < price(b):
			up_t = 0
			rush = 1
		else:
			if b != up_i:
				up_i = b
				up_t = 0
			if rush < 8 and ore >= price(b) * 2:
				rush = 8  # gold piling up: skip the slow start
			up_t += 1
			if up_t >= maxf(4, upt() / rush):
				up_t = 0
				buy(b, true)
				rush = minf(24, rush * 1.3) if ore >= price(target()) else 1.0
	else:
		up_t = 0
		rush = 1
	if held != null and tick % 60 == 0:
		stat("slam")
	if xp >= need() and not picking and (not quiet or gear.pick or warping):
		deal()

## the four weapons share out their damage on rock: whatever perks, levels and bits do for one of them
## makes all four stronger together. Only a worn gear set puts its own weapon ahead
func _even_out() -> void:
	if swarm == 0 and boss_at == 0:  # Drone swarm is meant to stand out, and in a boss fight
		# the mortar and drones are on the creature, so the rock says nothing about them
		# what each would have done left alone, over the last half a minute or so: the mortar comes in
		# lumps, so shares taken one stretch at a time would leave it ahead
		for k in 4:
			even_raw[k] = even_raw[k] * EVEN_KEEP + even_got[k] / even[k]
		var sum := 0.0
		for k in 4:
			sum += even_raw[k] * even[k]
		if sum > 0:
			var step := [1.0, 1.0, 1.0, 1.0]
			var mid := 1.0
			for k in 4:
				step[k] = exp(EVEN_GAIN * (0.25 - even_raw[k] * even[k] / sum))
				# one already at its limit must not go on pushing the others the other way
				if (even[k] >= EVEN_HIGH and step[k] > 1.0) or (even[k] <= EVEN_LOW and step[k] < 1.0):
					step[k] = 1.0
				mid *= pow(step[k], 0.25)
			for k in 4:  # only the difference between them counts, so no damage is added overall
				even[k] = clampf(even[k] * step[k] / mid, EVEN_LOW, EVEN_HIGH)
	even_got.fill(0)

## rock gives way whenever digging gets too slow: until the first boss of a dive is broken, and then,
## more gently, for a stretch past it. What it has gained is kept for the rest of the dive
func _run_up() -> void:
	var got := front - lift_from
	lift_from = front
	var broke := int(gear.st.get("rock", 0)) - lift_rock
	lift_rock = int(gear.st.get("rock", 0))
	if boss_at or warping or (beaten and front >= ease_to):
		return
	var slowest := FLOOR_AFTER if beaten else FLOOR
	if got < slowest / 6:  # metres in 10 s
		# a warp can land on rock thousands of times too hard: close that gap in big steps
		lift *= LIFT_STUCK if got <= 0 and broke < STUCK_ROCKS else LIFT_STEP
	elif got > slowest / 3:
		lift = maxf(1.0, lift / LIFT_STEP)

func _advance() -> void:
	var f := front
	var top := ledge(floori(cam / CS) + 4, front + 30)
	var lim := top.y + HOLD if top.x >= 0 else front + 30
	var next_boss := maxi(BOSS_EVERY, (boss_done / BOSS_EVERY + 1) * BOSS_EVERY)
	if not warping and f <= next_boss:
		lim = mini(lim, next_boss)
	for i in 30:
		if f >= lim:
			break
		var cnt := 0
		for t in row(f).t:
			if t:
				cnt += 1
		if cnt >= C * 0.52:
			break
		f += 1
	if f > front:
		var g0 := points_at(f) - points_at(front)
		if g0:
			gear.sp = int(gear.sp) + g0
			txt.append({"x": clampf(ship.x, 80, 220), "y": ship.y + 120, "l": 110, "s": "+%d skill point%s" % [g0, "s" if g0 > 1 else ""], "c": Color("e3c6ff"), "big": true})
			_play(pit(13), 0.5, 0.07, "sine")
		stat("m", f - front)
		front = f
		if skip_m and front >= start_boss + BOSS_PAST:
			var owed := points_at(start_boss) - points_at(start_boss - skip_m)
			skip_m = 0
			if owed:
				gear.sp = int(gear.sp) + owed
				txt.append({"x": clampf(ship.x, 80, 220), "y": ship.y + 90, "l": 140, "s": "+%d skill points" % owed, "c": Color("e3c6ff"), "big": true})
		gear.best = maxi(int(gear.best), front)
		var L := front / Data.LAY
		if L > layer:
			layer = L
			title_t = TITLE
			title_layer = layer % 5
			gear.parts += 25
	cut_r = maxi(cut_r, front - 26)
	for k in rows.keys():
		if k < front - 26:
			if rows[k].t.has(5):
				cr = maxi(cr, k)
				gifts.append({"x": ship.x, "y": cam + 40, "l": 0})
			rows.erase(k)

## all the drones fire together, so who shoots what can be shared out with no two shots crossing
func _drones() -> void:
	if tick % (18 if pc(0, 5) else DRONE_T):  # the Hive bit's drones fire sooner
		return
	var count := drones()
	var at: Array[Vector2] = []
	for i in count:
		at.append(perch(i))
	if boss_at and not warping:
		var mid := boss_spot()
		for i in count:
			bolts.append({"p": PackedVector2Array([at[i], mid]), "l": 15, "w": 2.6, "d": true})
			# the drones share one part of the damage, however many there are
			_boss_hurt(boss_max(boss_at) * BOSS_DRONE / BOSS_LONG * DRONE_T / 60.0 * (SWARM_BOSS if swarm else 1.0) * drone_x() / count, 3)
		return
	var aims := _drone_aims(at)
	for i in count:
		var b: Vector2i = aims[i]
		if b.x < 0:
			continue
		bolts.append({"p": PackedVector2Array([at[i], Vector2(cx(b.x), cy(b.y))]), "l": 15, "w": 2.6, "d": true})
		for k in 4:
			spark.append({"x": cx(b.x), "y": cy(b.y), "a": r_() * 3 - 1.5, "b": -r_() * 2, "l": 14 + r_() * 8})
		by = 3
		area(b.x, b.y, 2.6, pw(3) * Data.BAL[3] * (SWARM_HIT if swarm else 1.0) * DRONE_ROCK * drone_x())
		by = 0

## a block for each drone: one stretch of floor each, on the highest block of a column in it
func _drone_aims(at: Array[Vector2]) -> Array[Vector2i]:
	var count := at.size()
	var order := range(count)
	order.sort_custom(func(a, b): return at[a].x < at[b].x or (at[a].x == at[b].x and a < b))
	var aims: Array[Vector2i] = []
	aims.resize(count)
	for place in count:
		var b := Vector2i(-1, -1)
		for again in 4:  # another column of the same stretch if one is dug out
			var lo := place * C / count  # no two stretches share a column
			var lane_c := mini(C - 1, lo + int(r_() * maxi(1, (place + 1) * C / count - lo)))
			for r in range(maxi(0, floori(cam / CS) + 4), front + 20):
				if solid(lane_c, r):
					b = Vector2i(lane_c, r)
					break
			if b.x >= 0:
				break
		aims[order[place]] = b
	# two shots that cross swap their blocks; each swap shortens them, so this soon settles
	for n_ in 40:
		var swapped := false
		for i in count:
			for j in range(i + 1, count):
				if aims[i].x < 0 or aims[j].x < 0:
					continue
				if Geometry2D.segment_intersects_segment(at[i], Vector2(cx(aims[i].x), cy(aims[i].y)), at[j], Vector2(cx(aims[j].x), cy(aims[j].y))) != null:
					var keep := aims[i]
					aims[i] = aims[j]
					aims[j] = keep
					swapped = true
		if not swapped:
			break
	return aims

func _projectiles() -> void:
	var keep := []
	for s in shells:
		s.t += 1
		var k: float = s.t / s.d
		if s.has("boss") and boss_at:  # it follows the creature
			var mid := boss_spot()
			s.x1 = mid.x
			s.y1 = mid.y
		s.x = s.x0 + (s.x1 - s.x0) * k
		s.y = s.y0 + (s.y1 - s.y0) * k - sin(k * PI) * 46
		if k < 1:
			keep.append(s)
			continue
		if s.has("boss"):
			_boss_hurt(s.boss * (2 if has_set(Data.INFERNO, 4) else 1), 2)
			rings.append({"x": s.x1, "y": s.y1, "r": 5.0, "m": 34.0, "c": Color8(255, 150, 110), "f": true})
			continue
		var at := cell(s.x1, s.y1)
		booms.append({"c": at.x, "r": at.y, "d": 3.5 * (1 + 0.2 * n("big") + 0.04 * sk("s2")), "p": pw(2) * (1 + 0.2 * n("big")), "w": 1, "s": 0})
		if has_set(Data.INFERNO, 4):  # and again a moment later
			booms.append({"c": at.x, "r": at.y, "d": 3.5 * (1 + 0.2 * n("big") + 0.04 * sk("s2")), "p": pw(2) * (1 + 0.2 * n("big")), "w": 10, "s": 0})
	shells = keep
	var now := booms
	booms = []
	var later := []
	for b in now:
		b.w -= 1
		if b.w > 0:
			later.append(b)
			continue
		by = b.s if b.s else 2
		var p: float = b.p * Data.BAL[by]
		var d: float = b.d * (1.0 + 0.25 * pc(1, 4))
		if b.get("crater", false):
			# everything inside breaks and nothing outside is touched, however worn the rock is
			var m := ceili(d)
			for i in range(-m, m + 1):
				for j in range(-m, m + 1):
					if i * i + j * j <= d * d:
						dmg(b.c + i, b.r + j, INF)
		else:
			area(b.c, b.r, d, p)
			area(b.c, b.r, d * SHOCK, p * 0.35)
		by = 0
		if b.s and _boss_near(cx(b.c), cy(b.r), d * CS):
			_boss_stray(4)
		rings.append({"x": cx(b.c), "y": cy(b.r), "r": 5.0, "m": d * CS * (1.2 if b.get("crater", false) else SHOCK), "c": Color8(255, 190, 130), "f": true})
		shake = maxf(shake, 9 if b.d > 4 or b.has("crater") else 5)
		_play(130, 0.34, 0.14, "sine", 55)
		for i in 8:
			var a := r_() * TAU
			var v := 0.6 + r_() * 2
			spark.append({"x": cx(b.c), "y": cy(b.r), "a": cos(a) * v, "b": sin(a) * v, "l": 18 + r_() * 14})
	booms = later + booms  # booms set off by these blasts wait their turn

func _pickups() -> void:
	var keep := []
	for o in loot:
		o.l += 1
		if o.l < 26:
			o.x += o.a
			o.y += o.b
			o.b += 0.15
		else:
			var dx: float = ship.x - o.x
			var dy: float = ship.y - o.y
			var d := sqrt(dx * dx + dy * dy)
			var v := minf(d, 1.5 + (o.l - 26) * 0.42)
			if d < 11:
				ore += o.v
				gold_ting.emit(pit(mini(24, chain / 14 + 3)))
				continue
			o.x += dx / d * v
			o.y += dy / d * v
		keep.append(o)
	loot = keep
	if xp_t > 0:
		xp_t -= 1
	keep = []
	for o in orbs:
		o.l += 1
		if o.l < 34:
			o.x = clampf(o.x + o.a, 8, 292)
			o.y += o.b
			o.a *= 0.94
			o.b = o.b * 0.94 + 0.03
		else:
			var dx: float = ship.x - o.x
			var dy: float = ship.y - o.y
			var d := sqrt(dx * dx + dy * dy)
			var v := minf(d, 1 + (o.l - 34) * 0.3)
			if d < 13:
				xp += o.v * (1 + 0.25 * pc(3, 3)) * (1 + 0.08 * sk("h2")) * Goals.boost(self, 2)
				xp_t = 8
				continue
			o.x += dx / d * v
			o.y += dy / d * v
		keep.append(o)
	orbs = keep
	keep = []
	for o in gifts:
		o.l += 1
		if o.l < 50:
			o.y -= 0.5 * (1 - o.l / 50.0)
		else:
			var dx: float = ship.x - o.x
			var dy: float = ship.y - o.y
			var d := sqrt(dx * dx + dy * dy)
			var v := minf(d, (o.l - 50) * 0.16)
			if d < 14:
				unpack()
				continue
			o.x += dx / d * v
			o.y += dy / d * v
		keep.append(o)
	gifts = keep

func _effects() -> void:
	var keep := []
	for s in spark:
		s.x += s.a
		s.y += s.b
		s.b += 0.07
		s.l -= 1
		if s.l > 0:
			keep.append(s)
	spark = keep.slice(-200) if keep.size() > 200 else keep
	keep = []
	for b in beams:
		b.l -= 1
		if b.l > 0:
			keep.append(b)
	beams = keep
	keep = []
	for b in bolts:
		b.l -= 1
		if b.l > 0:
			keep.append(b)
	bolts = keep.slice(-70) if keep.size() > 70 else keep
	keep = []
	for r in rings:
		r.r += (r.m - r.r) * 0.09 + 0.25
		if r.r < r.m:
			keep.append(r)
	rings = keep.slice(-16) if keep.size() > 16 else keep
	keep = []
	for t in txt:
		t.y = maxf(cam + top_gap + (112 if timers().size() else 98), t.y - 0.55)
		t.l -= 1
		if t.l > 0:
			keep.append(t)
	txt = keep
	keep = []
	for t in hits:
		t.y -= 0.6
		t.l -= 1
		if t.l > 0:
			keep.append(t)
	hits = keep

# ---- saving, in the same shape as the HTML version ----
func to_save() -> Dictionary:
	var d := gear.duplicate(true)
	d.ver = Data.VER
	d.speed = speed
	d.seen = int(Time.get_unix_time_from_system() * 1000)
	d.dive = {"seed": seed_, "cr": cr, "fast": fast, "marks": marks.duplicate(), "boost": earned, "front": front, "ore": ore, "xp": xp + (need() if picking else 0.0), "lvl": lvl, "charge": charge, "g": guns, "have": have, "dmg": Array(tally), "even": Array(even), "x": ship.x, "rock": _pack_rock(), "boss": [boss_done, boss_at, boss_hp, boss_t, boss_pow, boss_cap, boss_hard, boss_kind, boss_lost, slot_bang, wards, ward, ward_t, boss_stray], "base": base_m, "rock0": rock0, "od": [over, over_full, over_room], "skip": [start_boss, skip_m], "lift": [lift, beaten, ease_to]}
	return d

## the rock around the drill, two bytes a cell (what it is, health left), so reopening carries on
func _pack_rock() -> Array:
	var out := []
	for r in rows:
		if r < maxi(cut_r, front - 26):
			continue
		var q: Row = rows[r]
		var b := PackedByteArray()
		b.resize(C * 2)
		for c in C:
			b[c * 2] = q.t[c]
			b[c * 2 + 1] = clampi(ceili(q.h[c] / q.m[c] * 255), 1, 255) if q.t[c] and q.m[c] > 0 else 0
		out.append([r, Marshalls.raw_to_base64(b)])
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out

func _unpack_rock(saved: Array) -> void:
	if saved.is_empty():
		return  # a save from before 2.0.5 starts with fresh rock, as it did then
	cut_r = int(saved[0][0])
	for e in saved:
		var b := Marshalls.base64_to_raw(str(e[1]))
		if b.size() != C * 2:
			continue
		var r := int(e[0])
		var q := row(r)
		for c in C:
			var t := int(b[c * 2])
			if t > 6:
				continue
			if t == 6:
				t = 0  # the slab a boss had before 2.4.1
			if t and (q.t[c] != t or q.m[c] <= 0):
				q.m[c] = STRENGTH[t] * rock_tough(r)  # rock that fell here
			q.t[c] = t
			q.h[c] = q.m[c] * b[c * 2 + 1] / 255.0 if t else 0.0

func from_save(q: Dictionary) -> void:
	for k in gear.keys():
		if k == "st" and q.has(k):
			gear.st.merge(q.st, true)
		elif q.has(k):
			gear[k] = q[k]
	var sp := float(q.get("speed", 1.0))
	speed = sp if sp in [1.0, 1.5, 2.0] else 1.0  # the chosen game speed stays after leaving
	count_stars()
	for e in gear.log.values():  # beats recorded before mastery existed count too
		_pay_mastery(e)
	for k in ["lv", "eq", "own"]:
		gear[k] = gear[k].map(func(v): return int(v))
	if not q.has("best0"):  # a dive already under way has its own depth in the best
		gear.best0 = gear.best
	if not q.has("gc"):  # saved before 2.10.0, when high gear levels cost far more
		gear.parts = Meta.convert_bolts(gear.lv, float(gear.parts))
	if q.has("st") and not gear.st.has("coin1"):
		var had := 0
		while float(gear.st.get("ore", 0)) >= 1e5 * pow(100, had):
			had += 1
		had = maxi(had, int(gear.ach.get("ore", 0)))
		gear.st.coin1 = Meta.goal("ore", had - 1) / 2.0 if had else float(gear.st.get("ore", 0))
	if q.has("st") and not gear.st.has("coin2"):  # gold on screen doubled in 2.17: so does the total
		gear.st.coin2 = float(gear.st.get("coin1", 0)) * SHOWN
	var was = q.get("dive")
	if was is Dictionary and was.get("g", []).size() == 4:
		seed_ = int(was.seed)
		front = int(was.front)
		ore = float(was.ore)
		xp = float(was.xp)
		lvl = int(was.lvl)
		charge = int(was.charge)
		cr = int(was.get("cr", 0))
		fast = int(was.get("fast", 0))
		marks.assign(was.get("marks", []).map(func(v): return int(v)))  # or the boost stalls for 3 minutes after reopening
		# a dive saved before 0.19.2 keeps the boost its depth had earned
		earned = float(was.get("boost", 0.0 if front < 100 else minf(BOOST, floorf(1.5 * pow(front / 100.0, 1.8)) / 10.0)))
		guns = was.g.map(func(v): return int(v))
		have = was.get("have", {})
		var dm: Array = was.get("dmg", [])
		if dm.size() == 6:
			tally = PackedFloat64Array(dm)
			for i in 6:
				if not is_finite(tally[i]):
					tally[i] = 0.0  # a dive saved while deep rock was still infinite
		var ev: Array = was.get("even", [])
		if ev.size() == 4:
			even = PackedFloat64Array(ev)
			for i in 4:
				even[i] = clampf(even[i], EVEN_LOW, EVEN_HIGH) if is_finite(even[i]) else 1.0
		cut_r = front
		rows = {}
		ship.x = float(was.get("x", ship.x))
		var bs: Array = was.get("boss", [front + 40, 0, 0.0])  # an older save meets its first one a little further on
		boss_done = int(bs[0])
		boss_at = int(bs[1])
		boss_hp = float(bs[2])
		boss_t = int(bs[3]) if bs.size() > 3 else -1
		boss_pow = bool(bs[4]) if bs.size() > 4 else false
		boss_cap = bool(bs[5]) if bs.size() > 5 else false
		slot_bang = bool(bs[9]) if bs.size() > 9 else false
		wards = int(bs[10]) if bs.size() > 12 else 0
		ward = int(bs[11]) if bs.size() > 12 else 0
		ward_t = int(bs[12]) if bs.size() > 12 else 0
		boss_stray = float(bs[13]) if bs.size() > 13 else 0.0
		var od: Array = was.get("od", [0, 1, 0])
		over = int(od[0])
		over_full = maxi(1, int(od[1]))
		over_room = int(od[2])
		if boss_at:
			boss_hp = minf(boss_hp, boss_max(boss_at))
		base_m = int(was.get("base", 0))
		if bs.size() > 8:
			boss_hard = float(bs[6])
			boss_kind = int(bs[7])
			boss_lost = int(bs[8])
		elif boss_at:  # a fight from before bosses could win starts its clock afresh
			boss_t = 0
			boss_hard = 1.0
			boss_kind = 0
			boss_lost = 0
		rock0 = int(was.get("rock0", -1))
		var sm: Array = was.get("skip", [0, 0])
		start_boss = int(sm[0])
		skip_m = int(sm[1])
		var lf: Array = was.get("lift", [1.0, false])
		lift = float(lf[0])
		beaten = bool(lf[1])
		# a dive saved by 2.9.3 after its boss gets the stretch too: boss_done remembers where that was
		ease_to = int(lf[2]) if lf.size() > 2 else (boss_done - BOSS_ROWS + 1 + EASE_PAST if beaten else 0)
		lift_from = front
		lift_rock = int(gear.st.get("rock", 0))
		want = ship.x
		_unpack_rock(was.get("rock", []))
		layer = front / Data.LAY
		ship.y = front * CS - 96
		cam = front * CS - 224
