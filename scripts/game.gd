extends Node3D

const Cells = preload("res://scripts/cells.gd")
const HUD = preload("res://scripts/hud.gd")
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
var notes = []
var sounds = {}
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
	for i in 5:
		var a = AudioStreamPlayer.new()
		add_child(a)
		audio.append(a)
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
		sounds[freq] = wave


func sound(f):
	var a = audio[audio_i % audio.size()]
	audio_i += 1
	a.stream = sounds[f]
	a.play()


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
			"strike": 0.,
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
	return engaged and not done and motion <= 0 and active_hero() >= 0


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


func begin_enemy(e):
	enemy_side = true
	acting = e
	acted = false
	wait = .46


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
		sound(280)
		spend(i)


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
		sound(92)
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
		spend(h)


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
		spend(h)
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
	match a:
		4:
			shield = 1
			tell("Brom guards the party")
			sound(280)
		7:
			heal(35, ally)
		_:
			var damage = (
				(
					POWER[identity(i)][int(alternate[identity(i)])]
					if a < 4
					else (35 if a == 5 else 26)
				)
				+ attack_bonus(i)
			)
			damage = maxi(1, ceili(damage * (1. - wear * .002)))
			if a == 6 and e.wind:
				if combat_rng.randi_range(1, 100) <= interrupt_odds(i, e):
					e.wind = 0
					e.called = true
					e.exposed = 1
					tell("Frost   •   Interrupted")
				else:
					tell("Interrupt resisted")
			hit_roll(i, e, damage, low, false, a)
			if a < 4 and dual(i) and e.hp > 0:
				hit_roll(i, e, damage, low, true, a)
	if engaged:
		spend(i)


# Heal the chosen ally. A missing or fallen choice falls back to the most wounded.
func heal(amount, h = -1, title = "Mend"):
	if h < 0 or hp[h] <= 0:
		h = wounded()
	if h >= 0:
		hp[h] = mini(HP[h], hp[h] + amount)
		tell(title + "   •   " + HEROES[h])
	sound(660)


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
		return
	if combat_rng.randi_range(1, 100) <= (9 if dual(i) else 4):
		damage = ceili(damage * 1.5)
	if a == 6 or attack_type(a) == "Spell":
		if e.kind == 2:
			damage = ceili(damage * 1.4)
			record(e, "traits", TRAITS[2])
	elif e.kind == 0:
		damage = ceili(damage * .83)
		record(e, "traits", TRAITS[0])
	damage_enemy(e, damage, i, attack_type(a))


func damage_enemy(e, damage, i, kind, area = false):
	if e.kind == 3:
		damage = damage * 2 if e.exposed > 0 else ceili(damage * .6)
		record(e, "traits", TRAITS[3])
	log_event("%s   •   %s   −%d HP" % [HEROES[i], NAMES[e.kind], damage])
	e.hp = maxi(0, e.hp - damage)
	e.hit = .16
	notes.append([e.sprite.position, damage, .7, i, kind])
	sound([164, 280, 440, 660][i])
	if e.hp <= 0:
		e.sprite.hide()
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
		spend(i)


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
	spend(i)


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
	if i == 0:
		damage_enemy(e, 65, i, attack_type(i))
	elif i == 1:
		volley(center)
	elif i == 3:
		heal(60, ally, "Grace")
	else:
		if e.kind == 1:
			record(e, "traits", TRAITS[1])
		damage_enemy(e, 42 if e.kind == 1 else 86, i, "Spell")
	if engaged:
		spend(i)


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


func strike(e, heavy = false):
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
		wound(h, damage)
		tell("%s  •  %s −%d" % [NAMES[e.kind], HEROES[h], damage])
	e.strike = .31
	sound(92)


func disable_cast(i, effect):
	# The roll for landing a disabling effect has already succeeded.
	if not channel.has(i) or (effect == "Silence" and i < 2):
		return
	channel.erase(i)
	if retarget == i:
		retarget = -1
	tell(HEROES[i] + "   •   " + effect + " cancelled channeling")


func wound(i, amount):
	hp[i] = maxi(0, hp[i] - amount)
	hurt[i] = .35
	flash = .2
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
			wound(h, 2)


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
	if motion > 0:
		return
	wait -= dt * speed
	if wait > 0:
		return
	if not acted:
		acted = true
		enemy_action(acting)
		wait = .55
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
	time += dt
	motion = max(0, motion - dt)
	if start_pos != null:
		var u = smoothstep(0., 1., 1. - motion / .23)
		cells.cam.position = start_pos.lerp(eye(), u) + Vector3.UP * sin(u * PI) * .045
		cells.cam.rotation.y = lerpf(start_angle, goal_angle, u)
	cells.animate(dt)
	notice -= dt
	flash -= dt
	for n in notes:
		n[2] -= dt
	while notes.size() and notes[0][2] <= 0:
		notes.pop_front()
	for i in 4:
		hurt[i] -= dt
		if not engaged:
			tick_venom(i, dt)
			energy[i] = minf(max_energy(), energy[i] + dt * 7)
			mana[i] = minf(100., mana[i] + dt * 4)
	if engaged:
		if enemy_side:
			run_enemies(dt)
	else:
		roam(dt)
	for e in enemies:
		if e.hp <= 0:
			continue
		e.hit -= dt
		e.strike -= dt
		var pose = 2 if e.strike > 0 or e.exposed > 0 else (1 if e.wind else 0)
		e.sprite.texture = cells.frames[e.kind][pose]
		e.sprite.modulate = (
			Color(2, .45, .4)
			if e.hit > 0
			else (Color(1.4, 1.25, .9) if e == acting else Color.WHITE)
		)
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
		if e.strike > 0:
			at += at.direction_to(eye()) * .55 * sin(e.strike * 10)
		e.sprite.position = e.sprite.position.lerp(at, min(1., dt * 10))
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


func _process(delta):
	if not help and not done and not page:
		tick(min(delta, .1))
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
	for i in 4:
		if k == [KEY_W, KEY_D, KEY_S, KEY_A][i]:
			move(i, 0)
		if k == KEY_1 + i:
			if ally_pick and not (event.ctrl_pressed or event.alt_pressed or event.shift_pressed):
				pick_ally(i)
			elif event.ctrl_pressed:
				switch_set(i)
			elif event.alt_pressed:
				defend(i)
			else:
				act(i + (4 if event.shift_pressed else 0), target)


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
