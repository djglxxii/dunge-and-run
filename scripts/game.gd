extends Node3D

const Cells = preload("res://scripts/cells.gd")
const HUD = preload("res://scripts/hud.gd")
const FLASH = preload("res://scripts/flash.gdshader")
var HEROES = ["Brom", "Vera", "Orrin", "Nia"]
const NAMES = ["Crustguard", "Wickling", "Salt Skitter", "Salt Gaoler"]
var HP = [100, 76, 52, 68]
var ACT = ["Axe", "Slash", "Bolt", "Smite", "Intercept", "Lunge", "Frost", "Mend"]
var cells
var expedition = false
var ranger = false
var wear = 0
var level = 1
var caller
var hud = HUD.new()
var tile = Vector2i(4, 6)
var facing = 0
var order = [0, 1, 2, 3]
var hp = HP.duplicate()
var energy = [100., 100., 100., 100.]
var cooldown = [0, 0, 0, 0]
var cast_cd = [0, 0, 0, 0, 0]
var hurt = [0., 0., 0., 0.]

var enemies = []
var target
var seen = {}
var engaged = false

var help = false
var done = ""

var shield = 0.0
var message = ""
var notice = 0.
var motion = 0.
var start_pos
var start_angle
var goal_angle = 0.
var time = 0.
var loot = false
var cleared = false
var audio = []
var audio_i = 0
var flash = 0.
var bell_light

# Hero slots are stable when the formation changes. Roster-specific progress
# uses identity() so Vera and Ash never share gear, skill or cooldowns.
const WEAPONS = [
	["Axe", "Bow"], ["Daggers", "Sling"], ["Bolt", "Staff"], ["Smite", "Mace"], ["Bow", "Knives"]
]
const POWER = [[24, 15], [16, 14], [18, 21], [14, 22], [20, 15]]
const COST = [[22, 13], [9, 10], [8, 15], [7, 17], [13, 8]]
const SKILL_COST = [18, 20, 15, 16]
const RECOVERY = [2, 2, 2, 2]
# Monster initiative before the d10: Crustguard, Wickling, Salt Skitter, Salt Gaoler.
const QUICKNESS = [7, 11, 13, 9]
const TRAITS = ["Resists physical", "Resists fire", "Weak to magic", "Armored until exposed"]
const LORE = [
	"Drowned sentries still standing watch.",
	"A bell bearer that calls the drowned.",
	"Fast scavengers drawn to open wounds.",
	"The last keeper of the submerged prison."
]
var fatigue = 0
var mana = [100., 100., 100., 100.]
var alternate = [false, false, false, false, false]
var journal = {}
var history = []
var page = ""
var entry = 0
var speed = 1
var spent = {}
var switched = {}
var guarding = {}
var channel = {}
var charges = [0, 0, 3, 3]
var venom = [0., 0., 0., 0.]
var round_no = 0
var enemy_side = false
# Strict initiative. Every hero and every awake monster holds one place in
# queue, sorted by "init". Entries are {"hero": slot} or {"foe": enemy}.
var queue = []
var turn_at = -1
var current
var had_turn = {}
var acting
var acted = false
var wait = 0.
var surprise = 0
var failures = 0
var grace = 0.
var opener = ""
var smoke = 1
var retarget = -1
# "mend" or "grace" while the active healer is choosing an ally.
var ally_pick = ""

# Presentation. Actions resolve through timed beats so a hit lands on the frame
# its animation connects, and input waits until the beats run out. Tests turn
# staging off to resolve every action at once.
var staged = true
var beats = []
var freeze = 0.
var shake = 0.
var thud = 0.
var kick = 0.
var pulse = 0.
var turn_clock = 0.
# Short-lived effects for the HUD: dictionaries with "kind", "t" and "len".
var fx = []
var tally = 0
var blow = ""
# The bar as it stood when a button was pressed, kept on screen while it plays out.
var held = []
var pressed = -1
var ghost = [100., 76., 52., 68.]
# Attack looks by weapon, skill or cast: style, wind-up seconds, launch and impact cues.
const LOOKS = {
	"Axe": ["axe", .17, "heave", "chop"],
	"Daggers": ["blade", .11, "swing", "slice"],
	"Knives": ["blade", .11, "swing", "slice"],
	"Mace": ["mace", .17, "heave", "thud"],
	"Staff": ["staff", .14, "swing", "thud"],
	"Bow": ["arrow", .16, "bow", "thunk"],
	"Sling": ["arrow", .16, "bow", "thunk"],
	"Bolt": ["bolt", .2, "zap", "spark"],
	"Smite": ["smite", .22, "zap", "spark"],
	"Lunge": ["thrust", .14, "swing", "slice"],
	"Frost": ["frost", .22, "zap", "shatter"],
	"Crush": ["cleave", .3, "heave", "boom"],
	"Volley": ["rain", .34, "bow", "thunk"],
	"Flare": ["flare", .4, "zap", "boom"],
	"Trap": ["trap", 0., "heave", "slam"]
}
# Synthesised cues: seconds, then layers of [wave, from, to, decay, gain, delay].
# "s" glides a sine between two pitches. "n" is noise through a low-pass that
# opens from one setting to the other. Decay 0 swells and fades over the sound.
const SOUNDS = {
	"swing": [.17, [["n", .08, .55, 0, .32, 0]]],
	"heave": [.26, [["n", .04, .3, 0, .42, 0], ["s", 70, 130, 0, .2, 0]]],
	"whiff": [.2, [["n", .4, .08, 0, .3, 0]]],
	"slice":
	[.2, [["n", .85, .5, 30, .65, 0], ["s", 1900, 800, 34, .16, 0], ["s", 190, 60, 24, .7, 0]]],
	"chop":
	[.32, [["s", 175, 40, 13, 1., 0], ["n", .45, .2, 24, .8, 0], ["s", 720, 300, 42, .2, 0]]],
	"thud": [.34, [["s", 125, 34, 11, 1.1, 0], ["n", .18, .08, 18, .8, 0]]],
	"boom":
	[.62, [["s", 100, 26, 6, 1.2, 0], ["n", .12, .04, 7, 1., 0], ["n", .7, .3, 32, .5, 0]]],
	"crit":
	[
		.5,
		[["s", 1320, 1320, 9, .3, 0], ["s", 1987, 1987, 11, .22, 0], ["s", 2640, 2640, 14, .12, 0]]
	],
	"clang":
	[
		.36,
		[
			["s", 523, 523, 15, .4, 0],
			["s", 1318, 1318, 18, .3, 0],
			["s", 2141, 2141, 22, .2, 0],
			["n", .7, .7, 46, .5, 0]
		]
	],
	"bow": [.22, [["s", 430, 160, 20, .6, 0], ["n", .5, .5, 50, .3, 0]]],
	"thunk": [.24, [["s", 215, 75, 24, .9, 0], ["n", .35, .2, 36, .6, 0]]],
	"zap": [.26, [["s", 280, 1500, 0, .32, 0], ["n", .7, .7, 0, .16, 0]]],
	"spark":
	[.36, [["s", 900, 190, 12, .45, 0], ["n", .6, .3, 16, .5, 0], ["s", 145, 48, 14, .7, 0]]],
	"shatter":
	[
		.42,
		[
			["n", .9, .6, 14, .55, 0],
			["s", 2400, 2100, 18, .14, 0],
			["s", 3150, 2800, 20, .1, .03],
			["s", 165, 55, 16, .6, 0]
		]
	],
	"hurt": [.32, [["s", 108, 36, 12, 1.1, 0], ["n", .22, .1, 20, .7, 0]]],
	"slam":
	[.6, [["s", 86, 24, 6, 1.3, 0], ["n", .16, .05, 8, 1.1, 0], ["s", 300, 120, 30, .3, 0]]],
	"growl": [.24, [["n", .1, .22, 0, .38, 0], ["s", 62, 104, 0, .3, 0]]],
	"die": [.62, [["s", 230, 38, 5, .6, 0], ["n", .3, .05, 6, .7, 0]]],
	"heal":
	[.55, [["s", 660, 660, 7, .32, 0], ["s", 990, 990, 7, .28, .09], ["s", 1320, 1320, 8, .2, .18]]],
	"guard":
	[.3, [["s", 330, 330, 14, .35, 0], ["s", 495, 495, 14, .28, 0], ["n", .3, .3, 30, .3, 0]]],
	"tick": [.09, [["s", 880, 880, 60, .22, 0]]],
	# A soft footfall: heard on every tile, so it stays under everything else.
	"step": [.11, [["n", .07, .025, 34, .13, 0], ["s", 74, 46, 42, .1, 0]]]
}
# Built once and shared: synthesis is too slow to repeat for every new game.
static var bank = {}

var combat_rng = RandomNumberGenerator.new()


func _ready():
	if not expedition:
		cells = Cells.new()
		add_child(cells)
		cells.cam.position = eye()
		spawn(0, Vector2i(4, 5), 185, -.67)
		spawn(1, Vector2i(4, 5), 58, 1.15)
		target = enemies[0]
		bell_light = cells.light_at(Vector3.ZERO, cells.AMBER, 1, 2.8)
		reveal()
		caller = enemies[1]
	var layer = CanvasLayer.new()
	add_child(layer)
	hud.g = self
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in 8:
		var a = AudioStreamPlayer.new()
		add_child(a)
		audio.append(a)
	if bank.is_empty():
		build_sounds()


static func build_sounds():
	for freq in [92, 164, 280, 440, 660, 880]:
		var wave = AudioStreamWAV.new()
		wave.format = AudioStreamWAV.FORMAT_16_BITS
		wave.mix_rate = 22050
		var bytes = PackedByteArray()
		bytes.resize(22050)
		for i in 11025:
			var t = i / 22050.
			var v = sin(TAU * freq * t) + .32 * sin(TAU * freq * 2.014 * t)
			if freq < 200:
				v += randf_range(-1, 1) * exp(-t * 10)
			bytes.encode_s16(i * 2, int(v * 5500 * exp(-t * (15 if freq < 400 else 8))))
		wave.data = bytes
		bank[freq] = wave
	for title in SOUNDS:
		bank[title] = synth(SOUNDS[title])


static func synth(recipe):
	var rate = 22050
	var count = int(recipe[0] * rate)
	var mix = PackedFloat32Array()
	mix.resize(count)
	for layer in recipe[1]:
		var from = int(layer[5] * rate)
		var span = float(count - from)
		var phase = 0.
		var low = 0.
		for n in range(from, count):
			var u = (n - from) / span
			var t = (n - from) / float(rate)
			var level = pow(sin(u * PI), 2.)
			if layer[3]:
				level = exp(-t * layer[3]) * minf(1., t * 600.)
			var v
			if layer[0] == "n":
				var open = lerpf(layer[1], layer[2], u)
				low += (randf_range(-1, 1) - low) * open
				v = low / sqrt(open)
			else:
				# Pitch moves fastest at the start, like a struck drum.
				phase += TAU * lerpf(layer[1], layer[2], 1. - (1. - u) * (1. - u)) / rate
				v = sin(phase)
			mix[n] += v * level * layer[4]
	var bytes = PackedByteArray()
	bytes.resize(count * 2)
	for n in count:
		var tail = minf(1., (count - n) / 300.)
		bytes.encode_s16(n * 2, int(tanh(mix[n] * 1.4) * 12000 * tail))
	var wave = AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = rate
	wave.data = bytes
	return wave


# Named cues vary slightly in pitch so repeated blows never sound identical.
func sound(f, pitch = 1.):
	var a = audio[audio_i % audio.size()]
	audio_i += 1
	a.stream = bank[f]
	a.pitch_scale = pitch * (randf_range(.94, 1.06) if f is String else 1.)
	a.play()


func effect(kind, data, seconds):
	data.kind = kind
	data.t = 0.
	data.len = seconds
	fx.append(data)


# Run fn after a delay. Without staging it runs now, in the same order.
func after(delay, fn):
	if not staged or delay <= 0:
		fn.call()
		return
	var at = 0
	while at < beats.size() and beats[at][0] <= delay:
		at += 1
	beats.insert(at, [delay, fn])


func busy():
	return not beats.is_empty()


# A hit-stop holds every due beat so a second blow never lands inside the first.
func run_beats(dt):
	for b in beats:
		b[0] -= dt
	while beats and beats[0][0] <= 0 and freeze <= 0:
		beats.pop_front()[1].call()


# Freeze the action for a moment and shake the camera.
func jolt(stop, amount, punch = 0.):
	if staged:
		freeze = maxf(freeze, stop)
		shake = maxf(shake, amount)
		kick = punch if absf(punch) > absf(kick) else kick


# Hold the turn for a beat so the result can be read before play moves on.
func finish(i, delay):
	after(delay, pass_turn.bind(i))


func pass_turn(i):
	if engaged:
		spend(i)


func eye():
	return cells.world(tile) + Vector3.UP * 1.62 - cells.world(Cells.DIR[facing]) * .13


func reveal():
	seen[tile] = true
	for d in Cells.DIR:
		for n in range(1, 4):
			if not cells.walkable(tile + d * n):
				break
			seen[tile + d * n] = true


func spawn(kind, p, life, x):
	var pos = cells.world(p) + Vector3(x, 0, -.44 if kind == 1 else 0.)
	var sprite = cells.monster(kind, pos)
	enemies.append(
		{
			"kind": kind,
			"tile": p,
			"hp": life,
			"max": life,
			"sprite": sprite,
			"pos": sprite.position,
			"wind": 0,
			"phase": false,
			"called": false,
			"dir": 2,
			"alert": false,
			"turns": 0,
			"hit": 0.,
			"jolt": 0.,
			"lunge": -1.,
			"reach": .26,
			"heavy": false,
			"death": 0.,
			"fell": sprite.position,
			"ghost": float(life),
			"step": 1.3,
			"awake": false,
			"exposed": 0.,
			"reward": -1
		}
	)


func tell(s):
	if engaged:
		log_event(s)
	message = s
	notice = 2.6


func can_see(e):
	if not e or e.hp <= 0:
		return false
	var d = e.tile - tile
	var along = int(Vector2(d).dot(Vector2(Cells.DIR[facing])))
	if along < 1 or along > 5:
		return false
	if abs(Vector2(d).dot(Vector2(Cells.DIR[(facing + 1) % 4]))) > along:
		return false
	for i in range(1, along * 4):
		if not cells.walkable(
			Vector2i(Vector2(tile).lerp(Vector2(e.tile), i / (4. * along)).round())
		):
			return false
	return true


func cycle():
	var choices = enemies.filter(valid)
	if choices.size():
		select_target(choices[(choices.find(target) + 1) % choices.size()])


func occupied(p):
	for e in enemies:
		if e.hp > 0 and e.tile == p:
			return true
	return false


func identity(i):
	return i


func attributes(i):
	return [40, 40, 40, 40, 40, 40, 40]


func training(_i):
	return 0


func weapon(i):
	return WEAPONS[identity(i)][int(alternate[identity(i)])]


func max_energy():
	return 100. - fatigue * .4


func adjacent(e):
	return e.hp > 0 and e.tile - tile in Cells.DIR


func valid(e):
	return e and e.hp > 0 and can_see(e) and (not engaged or e.awake)


func facing_target():
	for e in enemies:
		if adjacent(e) and e.tile == tile + Cells.DIR[facing]:
			return e
	return null


func select_target(e):
	if e and e.hp > 0:
		target = e
		if retarget >= 0 and not reach_error(6 if retarget == 2 else retarget, e):
			channel[retarget].target = e
			retarget = -1


# Slot of the hero whose turn it is, or -1 during enemy turns and exploration.
func active_hero():
	return current.hero if current and current.has("hero") else -1


func choice():
	return engaged and not done and motion <= 0 and active_hero() >= 0 and not busy()


func ready_for(i):
	return choice() and active_hero() == i and hp[i] > 0


func available(i):
	return ready_for(i) and not channel.has(i)


# Party-wide moves (turning, fleeing) spend the active hero's action.
func has_turn():
	return choice()


func turn_error(i):
	if engaged and choice() and active_hero() != i:
		tell("%s’s turn" % HEROES[active_hero()])


func known(e):
	if not journal.has(e.kind):
		journal[e.kind] = {
			"kills": 0, "max": e.max, "skills": [], "traits": [], "drops": [], "zones": []
		}
	return journal[e.kind]


func record(e, field, value):
	var list = known(e)[field]
	if not list.has(value):
		list.append(value)


func log_event(s):
	history.append(s)
	if history.size() > 30:
		history.pop_front()


func zone():
	return "Bell chamber"


func observe(e):
	record(e, "zones", zone())


func reset_combat():
	engaged = false
	enemy_side = false
	queue.clear()
	turn_at = -1
	current = null
	had_turn.clear()
	acting = null
	acted = false
	spent.clear()
	guarding.clear()
	switched.clear()
	channel.clear()
	retarget = -1
	ally_pick = ""
	beats.clear()
	blow = ""
	held = []
	pressed = -1
	shield = 0
	surprise = 0
	hud.selected = -1
	for e in enemies:
		e.wind = 0
		e.exposed = 0


func line_clear(a, b):
	if a.x != b.x and a.y != b.y:
		return false
	while a != b:
		a += (b - a).sign()
		if not cells.walkable(a):
			return false
	return true


func detect():
	if engaged or grace > 0 or done:
		return
	var close = enemies.filter(adjacent)
	if close.is_empty():
		return
	reset_combat()
	engaged = true
	failures = 0
	var foe = close[0]
	var behind = foe.tile == tile - Cells.DIR[facing]
	var stealth = 0
	var alert = 0
	for i in 4:
		if hp[i] > 0:
			stealth += (attributes(i)[1] - (9 if weapon(i) in ["Axe", "Mace"] else 2))
			alert += attributes(i)[4]
	var edge = stealth / 4 - 37 + (18 if tile == foe.tile - Cells.DIR[foe.dir] else 0)
	edge -= 18 if foe.alert else 0
	var ambush = combat_rng.randi_range(-50, 50) + edge - (26 if behind else 0) + (alert / 4 - 40)
	surprise = 1 if ambush >= 44 else (-1 if ambush <= -44 else 0)
	for e in close:
		e.awake = true
		e.alert = true
		observe(e)
	alert_nearby()
	if not valid(target):
		target = facing_target()
	var entries = []
	for i in 4:
		entries.append({"hero": i})
	for e in enemies:
		if e.hp > 0 and e.awake:
			entries.append({"foe": e})
	for entry in entries:
		entry.init = initiative(entry)
	entries.sort_custom(func(a, b): return a.init > b.init)
	sound(280)
	arrange(entries)
	if engaged:
		opener = (
			"Ambush!   /   Enemies lose round 1"
			if surprise > 0
			else (
				"Ambushed!   /   Party loses round 1"
				if surprise < 0
				else "Contact   /   %s first" % entry_name(current)
			)
		)
		tell(opener)


func initiative(entry):
	var base = (
		QUICKNESS[entry.foe.kind] if entry.has("foe") else attributes(entry.hero)[1] / 4.
	)
	# The fraction only breaks ties.
	return base + combat_rng.randi_range(1, 10) + combat_rng.randf() * .1


func entry_name(entry):
	if not entry:
		return ""
	return HEROES[entry.hero] if entry.has("hero") else NAMES[entry.foe.kind]


# Start round one with a sorted initiative order. Tests use this to fix an order.
func arrange(entries):
	queue = entries
	turn_at = -1
	round_no = 1
	spent.clear()
	had_turn.clear()
	next_turn()


func alert_nearby():
	for e in enemies:
		if e.hp <= 0:
			continue
		var dist = e.tile.distance_to(tile)
		if dist <= 2.1 or (dist <= 5 and line_clear(e.tile, tile)):
			e.awake = true
			e.alert = true


# Reinforcements roll initiative when they join. A newcomer that sorts ahead of
# the current turn waits for the next round.
func enlist():
	for e in enemies:
		if e.hp <= 0 or not e.awake:
			continue
		if queue.any(func(x): return x.has("foe") and is_same(x.foe, e)):
			continue
		var entry = {"foe": e}
		entry.init = initiative(entry)
		var at = 0
		while at < queue.size() and queue[at].init >= entry.init:
			at += 1
		queue.insert(at, entry)
		if at <= turn_at:
			turn_at += 1


func skips(entry):
	if entry.has("hero"):
		return hp[entry.hero] <= 0 or (round_no == 1 and surprise < 0)
	return entry.foe.hp <= 0 or (round_no == 1 and surprise > 0)


func new_round():
	round_no += 1
	surprise = 0
	spent.clear()
	queue = queue.filter(func(x): return x.has("hero") or x.foe.hp > 0)
	turn_at = -1
	alert_nearby()
	enlist()
	turn_at = 0


func next_turn():
	enemy_side = false
	acting = null
	current = null
	ally_pick = ""
	blow = ""
	held = []
	pressed = -1
	turn_clock = 0.
	hud.selected = -1
	if not engaged or done:
		return
	enlist()
	for _n in queue.size() * 2 + 2:
		turn_at += 1
		if turn_at >= queue.size():
			new_round()
		var entry = queue[turn_at]
		if skips(entry):
			continue
		current = entry
		if entry.has("foe"):
			begin_enemy(entry.foe)
			return
		begin_hero(entry.hero)
		if done or not engaged:
			return
		if hp[entry.hero] > 0:
			return
		current = null


func begin_hero(i):
	if had_turn.has(i):
		cooldown[i] = maxi(0, int(cooldown[i]) - 1)
		cast_cd[identity(i)] = maxi(0, cast_cd[identity(i)] - 1)
		var rate = (.084 + attributes(i)[2] * .001) * (1. - fatigue * .005)
		energy[i] = minf(
			max_energy(), energy[i] + max_energy() * (rate + (.24 if guarding.has(i) else 0.))
		)
	had_turn[i] = true
	# Defend and Guard last until this hero acts again.
	guarding.erase(i)
	switched.erase(i)
	if i == 0:
		shield = 0
	tick_venom(i, 4.)
	if not valid(target):
		target = facing_target()
	sound("tick")


func begin_enemy(e):
	enemy_side = true
	acting = e
	acted = false
	wait = .36


func spend(i):
	spent[i] = true
	next_turn()


# Space: complete a pending cast, otherwise defend.
func end_turn():
	var i = active_hero()
	if not choice():
		return
	if channel.has(i):
		progress(i)
	else:
		defend(i)


func defend(i):
	turn_error(i)
	if available(i):
		guarding[i] = true
		sound("guard")
		effect("card", {"hero": i, "text": "Defend", "hue": Color("61f4ef"), "small": true}, .8)
		finish(i, .24)


func move(step, turn):
	if motion > 0 or done:
		return
	if engaged:
		if not turn:
			return tell("Engaged   •   Flee to break contact")
		if not has_turn():
			return tell("Turning uses a hero’s action")
	var h = active_hero()
	start_pos = eye()
	start_angle = goal_angle
	if turn:
		facing = posmod(facing + turn, 4)
		goal_angle -= turn * PI / 2
	else:
		var dest = tile + Cells.DIR[(facing + step) % 4]
		if not cells.walkable(dest) or occupied(dest):
			return tell("Passage blocked")
		tile = dest
		sound("step")
		reveal()
	motion = .23
	if engaged:
		spend(h)
	else:
		detect()


func swap(a, b):
	if a == b:
		return
	var i = order[a]
	var j = order[b]
	var h = active_hero()
	if engaged:
		# The active hero trades places with a partner, who keeps their own turn.
		if not available(h) or h not in [i, j]:
			return tell("Swap the active hero with a partner")
		var partner = j if h == i else i
		if hp[partner] <= 0 or channel.has(partner) or min(energy[i], energy[j]) < 10:
			return tell("Swap needs a ready partner and 10 stamina each")
		energy[i] -= 10
		energy[j] -= 10
	order[a] = j
	order[b] = i
	sound(280)
	if engaged:
		finish(h, .22)


func switch_set(i):
	if hp[i] <= 0:
		return
	if engaged and (not ready_for(i) or switched.has(i) or channel.has(i)):
		return tell("Switch free once on this hero’s turn • finish channeling first")
	var id = identity(i)
	alternate[id] = not alternate[id]
	switched[i] = true
	sound(280)
	tell(HEROES[i] + "   /   " + weapon(i))


func escape_path():
	# Prefer a clear retreat behind the party. Never cross a monster or wall.
	var path = []
	var p = tile
	for n in 3:
		for offset in [2, 1, 3, 0]:
			var dest = p + Cells.DIR[(facing + offset) % 4]
			if dest != tile and not path.has(dest) and cells.walkable(dest) and not occupied(dest):
				path.append(dest)
				p = dest
				break
		if path.size() <= n:
			break
	return path


func odds():
	if escape_path().is_empty():
		return 0
	var score = 28 + failures * 17 - int(fatigue * .3)
	for i in 4:
		score += (
			int(attributes(i)[1] / 4.) - (12 if hp[i] <= 0 else (5 if hp[i] < HP[i] * .4 else 0))
		)
	for e in enemies.filter(adjacent):
		score -= [2, 0, 6, 34][e.kind]
	return clampi(score, 5, 100)


func flee(use_smoke = false):
	var h = active_hero()
	if not has_turn():
		return tell("Flee on a hero’s turn")
	var chance = odds()
	if not chance:
		return tell("Surrounded   •   Clear an exit first")
	if use_smoke:
		if smoke <= 0:
			return tell("No smoke left")
		smoke -= 1
	elif combat_rng.randi_range(1, 100) > chance:
		failures += 1
		tell("Escape failed   •   Next attempt %d%%" % odds())
		sound("whiff")
		finish(h, .3)
		return
	var path = escape_path()
	reset_combat()
	grace = 3.
	for p in path:
		tile = p
		reveal()
		on_retreat_step(p)
	start_pos = null
	cells.cam.position = eye()
	cells.cam.rotation.y = goal_angle
	tell("Escaped   •   3 seconds to regroup")
	sound(660)


func on_retreat_step(_p):
	pass


func attack_type(a):
	if a in [4, 7]:
		return "Support"
	if a == 6:
		return "Spell"
	match weapon(a % 4):
		"Bow", "Sling":
			return "Ranged"
		"Bolt", "Smite":
			return "Spell"
	return "Melee"


func reach_error(a, e):
	if a in [4, 7]:
		return ""
	if not valid(e):
		return "Face a living target"
	if attack_type(a) == "Melee":
		if order.find(a % 4) > 1:
			return "Rear row   •   Switch to a ranged set"
		if e.tile != tile + Cells.DIR[facing]:
			return "Melee needs a foe directly ahead"
		if (
			e.kind == 1
			and enemies.any(func(f): return f.hp > 0 and f.kind == 0 and f.tile == e.tile)
		):
			return "The Crustguard protects this rank"
	return ""


func dual(i):
	return weapon(i) in ["Knives", "Daggers"]


func cost(a):
	if a >= 4:
		return SKILL_COST[a - 4]
	return COST[identity(a)][int(alternate[identity(a)])] * (2 if dual(a) else 1)


func interrupt_odds(i, e):
	return clampi(
		65 + training(i) + int((attributes(i)[3] - 40) * .6) - [8, 0, 3, 32][e.kind], 10, 95
	)


func pay(i, amount, magic):
	if magic:
		mana[i] -= amount
	else:
		energy[i] = maxf(0, energy[i] - amount)


func wounded():
	var h = -1
	for i in 4:
		if hp[i] > 0 and hp[i] < HP[i] and (h < 0 or hp[i] * HP[h] < hp[h] * HP[i]):
			h = i
	return h


func act(a, e = null, ally = -1):
	var i = a % 4
	if a == 7 and ally < 0 and ally_pick == "mend":
		ally_pick = ""
		return tell("Mend cancelled")
	if not engaged:
		return tell("Make contact to attack")
	turn_error(i)
	if not ready_for(i):
		return
	if channel.has(i):
		return progress(i)
	var reason = reach_error(a, e)
	if reason:
		return tell(reason)
	if a >= 4 and cooldown[i] > 0:
		return tell("Skill recovering")
	if a == 7 and wounded() < 0:
		return tell("No wounds to mend")
	var magic = a >= 6
	var low = (mana[i] if magic else energy[i]) < cost(a)
	if low and a >= 4:
		return tell("Insufficient " + ("mana" if magic else "stamina"))
	if a == 7:
		if ally < 0:
			ally_pick = "mend"
			return tell("Mend   •   Choose an ally")
		if ally_error(ally, true):
			return tell(ally_error(ally, true))
	pay(i, cost(a), magic)
	if a >= 4:
		cooldown[i] = RECOVERY[i]
	if expedition:
		practice(i, e, a)
	var lead = .1
	match a:
		4:
			shield = 1
			tell("Brom guards the party")
			sound("guard")
			effect("card", {"hero": 0, "text": "Guard", "hue": Color("61f4ef"), "small": true}, .8)
		7:
			heal(35, ally)
		_:
			var damage = base_damage(a)
			var at = e.sprite.position
			lead = swing(i, at, look(a))
			after(lead, land.bind(i, e, damage, low, false, a))
			if a < 4 and dual(i):
				after(.16, second.bind(i, e, at, look(a)))
				lead += .16
				after(lead, land.bind(i, e, damage, low, true, a))
	finish(i, lead + .32)


func base_damage(a):
	var i = a % 4
	var damage = (
		(POWER[identity(i)][int(alternate[identity(i)])] if a < 4 else (35 if a == 5 else 26))
		+ attack_bonus(i)
	)
	return maxi(1, ceili(damage * (1. - wear * .002)))


func look(a):
	if a == 6:
		return "Frost"
	if a == 5 and attack_type(5) == "Melee":
		return "Lunge"
	return weapon(a % 4)


# The off-hand follows only if the first strike left something standing.
func second(i, e, at, style):
	if e.hp > 0:
		swing(i, at, style, true)


# Start an attack animation. Returns the seconds until it connects.
func swing(i, at, style, flip = false):
	var spec = LOOKS[style]
	blow = style
	effect(
		"swing",
		{"look": spec[0], "pos": at, "w": spec[1], "flip": flip, "hero": i},
		spec[1] + .24
	)
	sound(spec[2])
	return spec[1]


# The attack connects. Rolling here keeps the result on the frame of impact.
func land(i, e, damage, low, offhand, a):
	if offhand and e.hp <= 0:
		return
	if a == 6 and e.wind:
		if combat_rng.randi_range(1, 100) <= interrupt_odds(i, e):
			e.wind = 0
			e.called = true
			e.exposed = 1
			tell("Frost   •   Interrupted")
			effect("num", {"pos": e.sprite.position, "text": "Interrupted", "side": 0}, 1.1)
		else:
			tell("Interrupt resisted")
	hit_roll(i, e, damage, low, offhand, a)


func knows(e):
	return journal.get(e.kind, {}).get("traits", []).has(TRAITS[e.kind])


# Type matchups. With sure off, only traits the bestiary already lists apply.
func versus(e, damage, spell, sure = true):
	if not sure and not knows(e):
		return damage
	if spell and e.kind == 2:
		return ceili(damage * 1.4)
	if not spell and e.kind == 0:
		return ceili(damage * .83)
	return damage


func armored(e, damage, sure = true):
	if e.kind != 3 or not (sure or knows(e)):
		return damage
	return damage * 2 if e.exposed > 0 else ceili(damage * .6)


# Damage of a clean main-hand hit, from what the party has learned so far.
func estimate(a, e):
	var i = a % 4
	var damage = base_damage(a)
	if a < 4 and energy[i] < cost(a):
		damage = ceili(damage * .45)
	return armored(e, versus(e, damage, a == 6 or attack_type(a) == "Spell", false), false)


func cast_estimate(i, e):
	var damage = [65, 54, 86, 0][i]
	if i == 2 and e.kind == 1 and knows(e):
		damage = 42
	return armored(e, damage, false)


# Heal the chosen ally. A missing or fallen choice falls back to the most wounded.
func heal(amount, h = -1, title = "Mend"):
	if h < 0 or hp[h] <= 0:
		h = wounded()
	if h >= 0:
		var before = hp[h]
		hp[h] = mini(HP[h], hp[h] + amount)
		effect(
			"card",
			{"hero": h, "text": "+%d" % (hp[h] - before), "hue": Color.GREEN_YELLOW, "glow": true},
			1.
		)
		tell(title + "   •   " + HEROES[h])
	sound("heal")


func ally_error(h, instant):
	if h < 0 or h > 3 or hp[h] <= 0:
		return "Healing cannot revive the fallen"
	if instant and hp[h] >= HP[h]:
		return HEROES[h] + " is unhurt"
	return ""


# Resolve the pending ally choice for Mend or Grace.
func pick_ally(h):
	var kind = ally_pick
	if not kind or not ready_for(active_hero()):
		return
	var reason = ally_error(h, kind == "mend")
	if reason:
		return tell(reason)
	ally_pick = ""
	if kind == "mend":
		act(7, null, h)
	elif channel.has(3):
		channel[3].ally = h
		progress(3)
	else:
		start_cast(3, h)


func hit_roll(i, e, damage, low, offhand, a):
	var accuracy = 94 + int((attributes(i)[1] - 35) / 3.)
	if low:
		accuracy -= 35
		damage = ceili(damage * .45)
	if offhand:
		accuracy -= maxi(0, 24 - training(i))
		damage = ceili(damage * minf(.95, .52 + training(i) * .02))
	if combat_rng.randi_range(1, 100) > accuracy:
		tell(HEROES[i] + "   •   Miss")
		tally += 1
		effect("num", {"pos": e.sprite.position, "text": "Miss", "side": tally % 2 * 2 - 1}, .8)
		sound("whiff")
		return
	var crit = combat_rng.randi_range(1, 100) <= (9 if dual(i) else 4)
	if crit:
		damage = ceili(damage * 1.5)
	var spell = a == 6 or attack_type(a) == "Spell"
	var changed = versus(e, damage, spell)
	var mark = ""
	if changed != damage:
		mark = "Weak" if changed > damage else "Resist"
		record(e, "traits", TRAITS[e.kind])
	damage_enemy(e, changed, i, attack_type(a), false, crit, mark)


func damage_enemy(e, damage, i, kind, area = false, crit = false, mark = ""):
	if e.kind == 3:
		mark = "Exposed" if e.exposed > 0 else "Armored"
		damage = armored(e, damage)
		record(e, "traits", TRAITS[3])
	log_event("%s   •   %s   −%d HP" % [HEROES[i], NAMES[e.kind], damage])
	e.hp = maxi(0, e.hp - damage)
	var dead = e.hp <= 0
	var spec = LOOKS.get(blow, LOOKS.Axe)
	# Heavier blows shake harder, pop bigger numbers and hold the frame longer.
	var power = clampf(damage / 40., .3, 1.8) * (1.3 if crit else 1.)
	var at = e.sprite.position
	e.hit = .34
	e.jolt = power
	tally += 1
	effect("burst", {"look": spec[0], "pos": at, "power": power, "crit": crit}, .42)
	effect(
		"num",
		{
			"pos": at,
			"text": str(damage),
			"mark": mark,
			"crit": crit,
			"power": power,
			"hero": i,
			"type": kind,
			"side": tally % 2 * 2 - 1
		},
		1.05
	)
	sound(spec[3])
	if crit:
		sound("crit")
	jolt(.035 + .045 * power + (.08 if dead else 0.), .014 + .03 * power, .5 * power)
	if dead:
		e.death = .6
		e.fell = at
		sound("die")
		effect("burst", {"look": "death", "pos": at, "power": 1.2, "crit": false}, .75)
		known(e).kills += 1
		if expedition:
			on_kill(e)
			if e.reward >= 0:
				record(e, "drops", "Breakwater" if e.kind == 3 else "Gold")
		if target == e:
			target = null
			cycle()
		if not area and not enemies.any(adjacent):
			victory()


func victory():
	for i in channel.keys():
		if i == 3:
			heal(60, channel[i].ally, "Grace")
			charges[i] -= 1
		elif i < 2:
			energy[i] = minf(max_energy(), energy[i] + channel[i].cost)
		else:
			mana[i] += channel[i].cost
	reset_combat()
	cooldown.fill(0)
	cast_cd.fill(0)
	cleared = cleared or (not expedition and not enemies.any(func(e): return e.hp > 0))
	sound(880)
	tell("Victory   •   Exploration resumes" if expedition else "Chamber secured")


func cast_name(i):
	return ["Crush", "Volley", "Flare", "Grace"][i]


func study(i):
	turn_error(i)
	if available(i) and valid(target):
		record(target, "traits", TRAITS[target.kind])
		tell("Studied   •   " + TRAITS[target.kind])
		effect("num", {"pos": target.sprite.position, "text": TRAITS[target.kind], "side": 0}, 1.4)
		sound("tick", .7)
		finish(i, .3)


func start_cast(i, ally = -1):
	if channel.has(i):
		return cancel_cast(i)
	if i == 3 and ally < 0 and ally_pick == "grace":
		ally_pick = ""
		return tell("Grace cancelled")
	turn_error(i)
	if not available(i):
		return
	var amount = 24 if i < 2 else 28
	if (
		(i >= 2 and not charges[i])
		or (energy[i] if i < 2 else mana[i]) < amount
		or cast_cd[identity(i)] > 0
	):
		return tell("Need resources, a charge and a ready skill")
	if i != 3 and reach_error(6 if i == 2 else i, target):
		return tell("Face a target within reach")
	if i == 3:
		if ally < 0:
			ally_pick = "grace"
			return tell("Grace   •   Choose an ally")
		if ally_error(ally, false):
			return tell(ally_error(ally, false))
	channel[i] = {
		"target": target, "cost": amount, "tile": target.tile if target else tile, "ally": ally
	}
	pay(i, amount, i >= 2)
	if expedition:
		practice(i, target, 7 if i == 3 else i)
	var hue = Color("debaff")
	effect("card", {"hero": i, "text": cast_name(i) + "…", "hue": hue, "small": true}, .9)
	sound("zap", .6)
	finish(i, .3)


func cancel_cast(i):
	if ready_for(i) and channel.has(i):
		channel.erase(i)
		retarget = -1
		ally_pick = ""
		tell("Cancelled   •   Action available")


# The barrage stays on its original tile even if the chosen enemy dies.
func blast_area(center):
	var area = [center]
	for d in Cells.DIR:
		if cells.walkable(center + d):
			area.append(center + d)
	return area


func volley(center):
	var area = blast_area(center)
	if area.has(tile):
		for i in 4:
			if hp[i] > 0:
				wound(i, 5)
		tell("Volley splash   •   Party −5 HP")
		sound("hurt")
		jolt(.05, .03, -.5)
		thud = 6.
	for foe in enemies:
		if foe.hp > 0 and area.has(foe.tile):
			damage_enemy(foe, 54 if foe.tile == center else 28, 1, "Ranged", true)
	if not done and not enemies.any(adjacent):
		victory()


func progress(i):
	if not ready_for(i) or not channel.has(i):
		return
	var e = channel[i].target
	var center = channel[i].tile
	var ally = channel[i].ally
	if i in [0, 2] and reach_error(6 if i == 2 else i, e):
		retarget = i
		return tell("Choose a new target or cancel")
	if i == 3 and hp[ally] <= 0:
		ally_pick = "grace"
		return tell("Grace target fell   •   Choose another ally or cancel")
	channel.erase(i)
	retarget = -1
	if i >= 2:
		charges[i] -= 1
	cast_cd[identity(i)] = 3
	var lead = .1
	if i == 3:
		heal(60, ally, "Grace")
	else:
		# The barrage has no single target, so it falls on the tile itself.
		var at = cells.world(center) + Vector3.UP * 1.2 if i == 1 else e.sprite.position
		lead = swing(i, at, cast_name(i))
		after(lead, release.bind(i, e, center))
	finish(i, lead + .4)


func release(i, e, center):
	if i == 0:
		damage_enemy(e, 65, i, attack_type(i))
	elif i == 1:
		volley(center)
	else:
		if e.kind == 1:
			record(e, "traits", TRAITS[1])
		damage_enemy(
			e, 42 if e.kind == 1 else 86, i, "Spell", false, false, "Resist" if e.kind == 1 else ""
		)


# Pursue over open grid cells, including around blind corners.
func pursue(e):
	var frontier = [e.tile]
	var first = {e.tile: e.tile}
	while not frontier.is_empty():
		var p = frontier.pop_front()
		for d in Cells.DIR:
			var n = p + d
			if first.has(n) or not cells.walkable(n) or occupied(n):
				continue
			first[n] = n if p == e.tile else first[p]
			if n == tile:
				e.dir = Cells.DIR.find(first[n] - e.tile)
				e.tile = first[n]
				e.pos.x = e.tile.x * Cells.SIDE
				e.pos.z = e.tile.y * Cells.SIDE
				return
			frontier.append(n)


# The monster rears back and lunges. Damage lands when the lunge connects.
func strike(e, heavy = false):
	e.lunge = 0.
	e.reach = .42 if heavy else .26
	e.heavy = heavy
	sound("growl", .75 if heavy else 1.1)
	after(e.reach, impact.bind(e, heavy))


func impact(e, heavy):
	var dir = posmod(Cells.DIR.find(e.tile - tile) - facing, 4)
	var slots = [[0, 1], [1, 3], [2, 3], [0, 2]][dir]
	var choices = []
	for s in slots:
		if hp[order[s]] > 0:
			choices.append(order[s])
	if choices.is_empty():
		choices = order.filter(func(i): return hp[i] > 0)
	if choices.is_empty():
		return
	var who = choices[combat_rng.randi_range(0, choices.size() - 1)]
	if e.kind == 2:
		for j in choices:
			if hp[j] < hp[who]:
				who = j
	var victims = choices if heavy else [who]
	if shield and hp[0] > 0:
		victims = [0]
	var worst = 0
	var blocked = false
	for h in victims:
		var damage = (38 if heavy else [17, 10, 11, 22][e.kind]) + (5 if dir else 0)
		var accuracy = 94
		if guarding.has(h):
			accuracy -= 12
			damage = maxi(1, ceili(damage * .65) - 3)
			if combat_rng.randi_range(1, 100) <= 18:
				damage = ceili(damage * .35)
		if combat_rng.randi_range(1, 100) > accuracy:
			tell(HEROES[h] + " evaded")
			effect("card", {"hero": h, "text": "Evade", "hue": Color("fff0ca"), "small": true}, .8)
			continue
		if combat_rng.randi_range(1, 100) <= 4:
			damage = ceili(damage * 1.5)
		if shield and hp[0] > 0:
			damage = ceili(damage * .4)
		if weapon(h) == "Axe":
			damage -= 2
		if e.kind == 2:
			venom[h] = 12.
		if heavy and channel.has(h) and combat_rng.randi_range(1, 100) > attributes(h)[2]:
			disable_cast(h, "Stun")
			record(e, "skills", "Stagger")
		damage = reduce_damage(h, maxi(1, damage))
		blocked = blocked or guarding.has(h) or (shield and h == 0)
		worst = maxi(worst, damage)
		wound(h, damage)
		tell("%s  •  %s −%d" % [NAMES[e.kind], HEROES[h], damage])
	if not worst:
		sound("whiff")
		return
	sound("slam" if heavy else "hurt")
	if blocked:
		sound("clang")
	jolt(.13 if heavy else .07, (.03 + worst / 320.) * (1.5 if heavy else 1.), -.8)
	thud = minf(16., 4. + worst * .3) * (1.4 if heavy else 1.)


func disable_cast(i, effect):
	# The roll for landing a disabling effect has already succeeded.
	if not channel.has(i) or (effect == "Silence" and i < 2):
		return
	channel.erase(i)
	if retarget == i:
		retarget = -1
	tell(HEROES[i] + "   •   " + effect + " cancelled channeling")


func wound(i, amount, hue = Color("ff6b5e")):
	hp[i] = maxi(0, hp[i] - amount)
	hurt[i] = .35
	flash = maxf(flash, clampf(.12 + amount / 110., .16, .42))
	effect("card", {"hero": i, "text": "−%d" % amount, "hue": hue}, .95)
	if hp[i] == 0:
		disable_cast(i, "Fallen")
		fallen(i)
	if hp.max() == 0:
		done = "Party fallen"


func tick_venom(h, dt):
	if venom[h] > 0 and hp[h] > 0:
		var old = ceil(venom[h] / 4.)
		venom[h] = maxf(0, venom[h] - dt)
		if ceil(venom[h] / 4.) < old:
			wound(h, 2, Color.GREEN_YELLOW)


func summon(e):
	record(e, "skills", "Call Skitters")
	for p in summon_tiles():
		if cells.walkable(p) and p != tile and not occupied(p):
			spawn(2, p, 38, 0.)
			enemies.back().awake = true
			enemies.back().alert = true
	sound(880)
	tell("Skitters answer the call")


func enemy_action(e):
	if not adjacent(e):
		pursue(e)
		if adjacent(e):
			observe(e)
		return
	observe(e)
	e.turns += 1
	e.exposed = 0
	if e.wind:
		e.wind = 0
		if e.kind == 1:
			e.called = true
			summon(e)
		else:
			record(e, "skills", "Hammer sweep")
			strike(e, true)
			e.exposed = 1
		return
	if e.kind == 3 and not e.phase and e.hp <= e.max * .55:
		e.phase = true
		summon(e)
		return
	if (e.kind == 1 and not e.called) or (e.kind == 3 and e.turns % 2 == 1):
		e.wind = 1
		sound(880 if e.kind == 1 else 164)
		tell(NAMES[e.kind] + " is preparing an ability")
		return
	if e.kind in [0, 1]:
		for i in channel.keys():
			if hp[i] > 0 and not shield and (e.kind == 1 or order.find(i) < 2):
				var effect = "Silence" if e.kind == 1 else "Stun"
				if effect == "Silence" and i < 2:
					continue
				record(e, "skills", effect)
				if (
					combat_rng.randi_range(1, 100)
					<= clampi(65 - int(attributes(i)[4] * .6), 10, 90)
				):
					disable_cast(i, effect)
				else:
					tell(HEROES[i] + " resisted disruption")
				return
	record(e, "skills", "Venom bite" if e.kind == 2 else "Strike")
	strike(e)


# Each monster acts alone on its own initiative.
func run_enemies(dt):
	if motion > 0 or busy():
		return
	wait -= dt * speed
	if wait > 0:
		return
	if not acted:
		acted = true
		enemy_action(acting)
		wait = .45
		return
	next_turn()


func roam(dt):
	grace = maxf(0, grace - dt)
	detect()
	if engaged or grace > 0:
		return
	for e in enemies:
		if e.hp <= 0:
			continue
		e.step -= dt
		if e.step > 0:
			continue
		e.step = 1.55 if e.kind != 2 else 1.18
		var dist = e.tile.distance_to(tile)
		var previous = e.tile
		if e.awake or dist <= 2.1 or (dist <= 6 and line_clear(e.tile, tile)):
			e.alert = true
			e.awake = true
			pursue(e)
		elif e.kind in [0, 2]:
			for d in [e.dir, (e.dir + 1) % 4, (e.dir + 3) % 4, (e.dir + 2) % 4]:
				var p = e.tile + Cells.DIR[d]
				if cells.walkable(p) and not occupied(p) and p != tile:
					e.tile = p
					break
		if previous != e.tile:
			e.dir = Cells.DIR.find(e.tile - previous)
			e.pos.x = cells.world(e.tile).x
			e.pos.z = cells.world(e.tile).z
		detect()
		if engaged:
			return


func tick(dt):
	pulse += dt
	rumble(dt)
	# Hit-stop: the world holds still for a few frames while the camera shakes.
	if freeze > 0:
		freeze -= dt
		return
	time += dt
	turn_clock += dt
	motion = max(0, motion - dt)
	if start_pos != null:
		var u = smoothstep(0., 1., 1. - motion / .23)
		cells.cam.position = start_pos.lerp(eye(), u) + Vector3.UP * sin(u * PI) * .045
		cells.cam.rotation.y = lerpf(start_angle, goal_angle, u)
	cells.animate(dt)
	notice -= dt
	flash -= dt
	for f in fx:
		f.t += dt
	fx = fx.filter(func(f): return f.t < f.len)
	for i in 4:
		hurt[i] -= dt
		# The pale trail on a health bar drains a moment after the hit.
		if ghost[i] < hp[i]:
			ghost[i] = hp[i]
		elif hurt[i] < .1:
			ghost[i] = maxf(hp[i], ghost[i] - dt * HP[i] * .8)
		if not engaged:
			tick_venom(i, dt)
			energy[i] = minf(max_energy(), energy[i] + dt * 7)
			mana[i] = minf(100., mana[i] + dt * 4)
	run_beats(dt * (speed if enemy_side else 1))
	if engaged:
		if enemy_side:
			run_enemies(dt)
	else:
		roam(dt)
	for e in enemies:
		pose(e, dt)
	if not target or target.hp <= 0:
		cycle()
	if caller:
		bell_light.visible = caller.hp > 0
		bell_light.position = caller.sprite.position + Vector3(-.65, .25, 0)
		bell_light.light_energy = 2. + sin(time * 12) if caller.wind else .6
	if not expedition and cleared and not loot and tile.distance_to(Vector2i(4, 3)) <= 1:
		loot = true
		cells.cache.hide()
		sound(880)


func rumble(dt):
	shake = maxf(0., shake - dt * (.09 + shake * 5.))
	thud = maxf(0., thud - dt * (14. + thud * 6.))
	kick = lerpf(kick, 0., minf(1., dt * 11.))
	var cam = cells.cam
	cam.h_offset = shake * sin(pulse * 91.)
	cam.v_offset = shake * .8 * sin(pulse * 113. + 2.)
	cam.rotation.z = shake * .3 * sin(pulse * 71. + 1.)
	cam.fov = 62. - 2.4 * kick
	hud.position = Vector2(sin(pulse * 83.), sin(pulse * 101. + 1.)) * thud


# An additive overlay on the sprite. Sprite tints cannot go brighter than the art.
func glow(e, amount, hue = Color(1., .95, .85)):
	if amount <= 0:
		e.sprite.material_overlay = null
		return
	if not e.has("aura"):
		e.aura = ShaderMaterial.new()
		e.aura.shader = FLASH
		# Draw after the sprite it covers.
		e.aura.render_priority = 1
	e.aura.set_shader_parameter("sheet", e.sprite.texture.atlas)
	e.aura.set_shader_parameter("tint", hue)
	e.aura.set_shader_parameter("amount", amount)
	e.sprite.material_overlay = e.aura


# Place and tint one monster: idle bob, wind-up, lunge, recoil and death.
func pose(e, dt):
	var sprite = e.sprite
	if e.hp <= 0:
		if e.death > 0:
			# It flares, then sinks and fades.
			e.death -= dt
			var k = 1. - maxf(0., e.death) / .6
			sprite.position = e.fell + Vector3.DOWN * k * k * 1.3
			sprite.modulate = Color(1., 1. - .5 * k, 1. - .55 * k, 1. - k * k)
			glow(e, 1.5 * (1. - k * 4.))
			if e.death <= 0:
				sprite.hide()
		return
	e.hit -= dt
	if e.ghost < e.hp:
		e.ghost = e.hp
	elif e.hit < .1:
		e.ghost = maxf(e.hp, e.ghost - dt * e.max * .8)
	var lunging = e.lunge >= 0
	var frame = 2 if e.exposed > 0 or (lunging and e.lunge > e.reach * .5) else (1 if e.wind else 0)
	sprite.texture = cells.frames[e.kind][frame]
	# White-hot on contact, then red while it reels.
	sprite.modulate = Color.WHITE.lerp(Color(1, .32, .28), clampf(e.hit / .27, 0., 1.))
	if e.hit > .3:
		glow(e, 1.2)
	elif e.wind:
		# The overlay adds light before tone mapping, so a little goes a long way.
		glow(e, .05 + .035 * sin(time * 11.), Color(1., .5, .16))
	else:
		glow(e, .018 if e == acting else 0., Color(1., .85, .5))
	var at = e.pos + Vector3.UP * .025 * sin(time * 3 + e.kind)
	if not expedition and e.tile == Vector2i(4, 5) and e.kind < 2:
		var offset = (
			[-.67, 1.15][e.kind]
			if enemies[1 - e.kind].tile == e.tile and enemies[1 - e.kind].hp > 0
			else 0.
		)
		var right = cells.cam.global_basis.x
		at = cells.world(e.tile) + Vector3.UP * at.y + right * offset
		if e.kind == 1:
			at -= cells.cam.global_basis.z * .44
	var toward = at.direction_to(eye())
	var snap = false
	if lunging:
		# Rear back, drive forward to connect, then settle.
		snap = true
		e.lunge += dt * speed
		var u = e.lunge / e.reach
		var d
		if u < .6:
			d = -.24 * sin(u / .6 * PI * .5)
		elif u < 1:
			d = lerpf(-.24, 1., pow((u - .6) / .4, 2.))
		else:
			var back = (e.lunge - e.reach) / .32
			d = 1. - smoothstep(0., 1., back)
			if back >= 1:
				e.lunge = -1.
		at += toward * d * (1.05 if e.heavy else .72)
	if e.hit > 0:
		snap = true
		var k = e.hit / .34
		toward.y = 0
		at -= toward * .42 * e.jolt * k * k
		at.x += .05 * e.jolt * k * sin(pulse * 95.)
	sprite.position = at if snap else sprite.position.lerp(at, min(1., dt * 10))


func _process(delta):
	if not help and not done and not page:
		tick(min(delta, .1))
	else:
		# A pause must not leave the interface stuck mid-shake.
		hud.position = Vector2.ZERO
	hud.queue_redraw()


func menus(k):
	if page:
		if k in [KEY_B, KEY_L, KEY_ESCAPE]:
			page = ""
		elif k in [KEY_LEFT, KEY_RIGHT]:
			entry = posmod(entry + (1 if k == KEY_RIGHT else -1), 4)
		return true
	if k in [KEY_B, KEY_L]:
		page = "Bestiary" if k == KEY_B else "Battle log"
		return true
	return false


func _input(event):
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var k = event.keycode
	if not expedition and menus(k):
		return
	if ally_pick and k == KEY_ESCAPE:
		ally_pick = ""
		return tell("Heal cancelled")
	if k in [KEY_H, KEY_F1, KEY_ESCAPE]:
		help = not help
		return
	if help:
		return
	if not expedition and k == KEY_R and done:
		get_tree().reload_current_scene()
	if done:
		return
	# A swing in progress owns the moment. Only targeting and speed stay live.
	if engaged and busy() and k not in [KEY_TAB, KEY_V]:
		return
	match k:
		KEY_SPACE:
			end_turn()
		KEY_TAB:
			cycle()
		KEY_Q:
			move(0, -1)
		KEY_E:
			move(0, 1)
		KEY_R:
			move(0, 2)
		KEY_X:
			if engaged:
				flee()
			elif cleared:
				done = "Extracted"
		KEY_V:
			speed = 1 if speed == 3 else speed + 1
		KEY_5:
			if active_hero() >= 0:
				switch_set(active_hero())
	for i in 4:
		if k == [KEY_W, KEY_D, KEY_S, KEY_A][i]:
			move(i, 0)
		if k == KEY_1 + i:
			if event.ctrl_pressed:
				switch_set(i)
			elif engaged:
				press(i)


# Keys 1–4 and the action bar read one list, so a key always does what its
# button says: the active hero's actions, or the allies to choose between.
func press(n):
	var list = hud.slots()
	if not choice() or n >= list.size():
		return
	var slot = list[n]
	if not slot.on:
		return tell(slot.tip)
	held = list
	pressed = n
	match slot.cmd[0]:
		"act":
			act(slot.cmd[1], target)
		"cast":
			start_cast(slot.cmd[1])
		"def":
			defend(slot.cmd[1])
		"ally":
			pick_ally(slot.cmd[1])


func on_kill(_enemy):
	pass


func summon_tiles():
	return [Vector2i(2, 6), Vector2i(6, 6)]


func attack_bonus(_i):
	return 0


func reduce_damage(_h, amount):
	return amount


func fallen(_i):
	pass


func practice(_i, _enemy, _a):
	pass
