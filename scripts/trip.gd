extends "res://scripts/game.gd"

const Layout = preload("res://scripts/layout.gd")
const START = Layout.START
const DOWN = Layout.DOWN
const GATE = Layout.GATE
const TITLES = ["The Drowned Lock", "The Weigh House", "Gaoler’s Vault"]
const FIELDS = [
	"careers",
	"items",
	"equipment",
	"world_seed",
	"revision",
	"depth",
	"floors",
	"tile",
	"facing",
	"order",
	"hp",
	"energy",
	"gold",
	"potions",
	"wear",
	"xp",
	"level",
	"bag",
	"paid",
	"ranger",
	"hired",
	"reserve_hp",
	"reserve_energy",
	"fatigue",
	"won",
	"home",
	"shield",
	"cooldown",
	"day",
	"report"
]
const TURN_FIELDS = [
	"cast_cd",
	"smoke",
	"mana",
	"venom",
	"reserve_cd",
	"reserve_venom",
	"alternate",
	"charges",
	"journal",
	"speed"
]
const CLASSES = ["Warrior", "Rogue", "Mage", "Cleric", "Ranger"]
const BASE_HP = [100, 76, 52, 68, 74]
const STATS = [
	[51, 36, 48, 31, 35, 34, 35],
	[34, 50, 38, 34, 36, 39, 45],
	[30, 36, 32, 52, 44, 39, 34],
	[35, 34, 40, 42, 51, 38, 37],
	[38, 49, 37, 35, 39, 37, 43]
]
const PRIMARY = [0, 1, 3, 4, 1]
var careers = []
var items = []
var equipment = [-1, -1, -1, -1, -1]
var sheet = false
var focused = 0
var world_seed = randi_range(10000, 99999)
var revision = 0
var depth = 0
var floors = []
var state = {}
var home = true
var won = false
var gold = 40
var potions = 3
var xp = 0
var paid = {}
var bag = []
var hired = false
var reserve_hp = 74
var reserve_energy = 100.
var reserve_cd = 0
var reserve_venom = 0.
var hazard
var trigger_tile
var day = 1
var report = "Choose a service or depart for the Brine Cells."
var dialog = ""
var seed_text = ""
var full_map = false
var slot_path = "user://brine_trip_2"
var saving = true


func _ready():
	expedition = true
	for i in 5:
		careers.append({"xp": 0, "stress": 0, "injury": 0, "practice": 0})
	super()
	if saving and FileAccess.file_exists(slot_path + ".auto"):
		load_trip("auto")


func build():
	floors = []
	for d in 3:
		var f = Layout.make(world_seed + revision * 100003, d)
		if not Layout.valid(f):
			push_error("Invalid layout at seed " + str(world_seed))
			return false
		floors.append(f)
	return true


func stash():
	if home or state.is_empty():
		return
	state.escape_time = grace
	state.live = []
	for e in enemies:
		var data = {}
		for k in [
			"tile",
			"kind",
			"hp",
			"max",
			"dir",
			"phase",
			"called",
			"alert",
			"turns",
			"step",
			"awake",
			"exposed",
			"reward"
		]:
			data[k] = e[k]
		state.live.append(data)


func dispose():
	if cells and is_instance_valid(cells):
		cells.free()
	cells = null
	fx.clear()
	freeze = 0.
	shake = 0.
	thud = 0.
	kick = 0.
	hud.position = Vector2.ZERO
	enemies.clear()
	caller = null
	target = null
	reset_combat()
	page = ""
	grace = 0.
	hud.selected = -1
	hud.hits.clear()
	start_pos = null
	motion = 0.
	help = false
	full_map = false
	sheet = false
	dialog = ""
	done = ""
	notice = 0
	engaged = false


func enter(d, p, orientation):
	dispose()
	home = false
	depth = d
	state = floors[d]
	tile = p
	facing = orientation
	goal_angle = -facing * PI / 2.
	cells = Cells.new()
	cells.plan = state.plan
	cells.floor_state = state
	add_child(cells)
	cells.cam.position = eye()
	cells.cam.rotation.y = goal_angle
	seen = state.seen
	reveal()
	grace = state.get("escape_time", 0.)
	setup_hazard()
	if state.has("live"):
		for data in state.live:
			spawn(data.kind, data.tile, data.max, 0.)
			var e = enemies.back()
			e.merge(data, true)
			e.ghost = float(e.hp)
			e.sprite.visible = e.hp > 0
	else:
		for i in state.foes.size():
			var spec = state.foes[i]
			spawn(spec[0], spec[1], spec[2], 0.)
			enemies.back().reward = i
	for e in enemies:
		if e.kind == 1:
			caller = e
			bell_light = cells.light_at(e.pos, Cells.AMBER, 1, 2.8)
	cycle()
	tell(TITLES[d] + "   •   " + objective())
	detect()


func depart():
	if won:
		return
	if hp.max() <= 0:
		tell("Rest at the Inn to recover")
		return
	if floors.is_empty() and not build():
		return
	var pos = floors[depth].get("retry", START)
	enter(depth, pos, floors[depth].get("direction", 0))
	save_trip("auto")


func leave(defeat = false):
	if engaged and not defeat:
		return tell("Disengage before leaving")
	state.retry = tile
	state.direction = facing
	stash()
	var result = "Retreated   •   Dungeon progress preserved"
	if won:
		result = "Salt Gaoler defeated   •   Breakwater recovered"
	else:
		for i in 4:
			var c = careers[identity(i)]
			c.stress = mini(100, c.stress + (30 if defeat else 12))
		fatigue = min(100, fatigue + (35 if defeat else 15))
		wear = min(100, wear + (38 if defeat else 7))
		if defeat:
			result = "Party fallen   •   Recover at the Inn"
	day += 1
	report = result
	dispose()
	home = true
	shield = 0.
	if defeat:
		cooldown.fill(0)
		cast_cd.fill(0)
	if hired:
		reserve_energy = 100.
	save_trip("auto")


func rest():
	smoke = 1
	mana.fill(100.)
	cooldown.fill(0)
	cast_cd.fill(0)
	charges = [0, 0, 3, 3]
	venom.fill(0.)
	reserve_cd = 0
	reserve_venom = 0.
	hp = HP.duplicate()
	energy.fill(100.)
	for c in careers:
		c.stress = maxi(0, c.stress - 35)
	reserve_hp = capacity(1 if ranger else 4)
	reserve_energy = 100.
	day += 1
	fatigue = 0
	if not won:
		if floors:
			revision += 1
		floors = []
		state = {}
		depth = 0
	report = "Party rested   •   Health and energy restored"
	save_trip("auto")


func reward(id, coins, points, item = ""):
	var k = "%d/%s" % [depth, id]
	if paid.has(k):
		return false
	paid[k] = true
	gold += coins
	xp += points
	level = 1 + xp / 100
	for i in 4:
		var c = careers[identity(i)]
		var before = c.xp / 100
		c.xp += points
		if c.xp / 100 > before:
			HP[i] += 4
			if hp[i] > 0:
				hp[i] += 4
	if item and item != "Healing draught":
		bag.append(item)
		var power = 3 + abs(hash([world_seed, k])) % 5
		items.append({"name": item, "power": power, "guard": item == "Breakwater"})
		var recipient = equipment.find(-1)
		if recipient >= 0:
			equipment[recipient] = items.size() - 1
	tell(("%s   •   " % item if item else "") + "+%d gold   •   +%d XP" % [coins, points])
	return true


func on_kill(e):
	if e.kind == 3:
		won = true
		cleared = true
		reward("boss", 125, 100, "Breakwater")
		sound(880)
	elif e.reward >= 0:
		reward(str(e.reward), 8, 20)
	wear = min(100, wear + 2)
	fatigue = min(100, fatigue + 2)


func summon_tiles():
	var options = []
	for p in Layout.distances(state.plan, GATE if not state.unlocked else null):
		if p != tile and not occupied(p) and cells.walkable(p) and tile.distance_to(p) <= 3:
			options.append(p)
	options.sort_custom(func(a, b): return tile.distance_to(a) < tile.distance_to(b))
	return options.slice(0, 2)


func remove_mark(p):
	state.marks.erase(p)
	cells.blocked.erase(p)
	cells.fixtures[p].hide()


func objective():
	if won:
		return "X   Extract with Breakwater"
	if depth == 2:
		return "Guard the swing, then attack"
	if state.unlocked:
		return "Find the north stair"
	if depth == 1:
		return "Find the pressure plate"
	return "Unlock the north gate" if state.key else "Find the brass key"


func reveal():
	super()
	for d in Cells.DIR:
		for n in range(1, 4):
			var p = tile + d * n
			if p == GATE and state.marks.get(p) == "door":
				seen[p] = true
			if not cells.walkable(p):
				break


func hint():
	var p = tile + Cells.DIR[facing]
	var kind = state.marks.get(p, "")
	if state.marks.get(tile) == "chest":
		return "F   Open chest"
	if kind == "secret" and not state.secret:
		return "F   Inspect loose masonry"
	if kind == "door":
		return "F   Test the gate"
	if kind == "chest" or kind == "secret":
		return "F   Open chest"
	if tile == DOWN and depth < 2:
		return "F   Descend to floor " + str(depth + 2)
	if tile == START and depth > 0:
		return "F   Return to floor " + str(depth)
	return objective()


func interact():
	if engaged:
		return trigger_hazard()
	if state.marks.get(tile) == "chest":
		return collect(tile)
	if motion > 0:
		return
	var p = tile + Cells.DIR[facing]
	var kind = state.marks.get(p, "")
	if kind == "secret" and not state.secret:
		state.secret = true
		cells.blocked.erase(p)
		cells.fixtures[p].hide()
		var room = cells.anchor(cells.world(p))
		cells.fixtures[p] = room
		cells.block(room, Vector3.UP * .46, Vector3(1.44, .92, .9), 3)
		cells.block(room, Vector3.UP * .62, Vector3(1.5, .07, .94), 5)
		cells.stamp(room, "HIDDEN CACHE", 1.5)
		reveal()
		sound(280)
		tell("A hidden cell!   •   F to search")
	elif kind == "door":
		if state.key:
			unseal()
		else:
			tell(objective())
	elif kind in ["chest", "secret"]:
		collect(p)
	elif (tile == DOWN and depth < 2) or (tile == START and depth > 0):
		if engaged:
			return tell("Finish the fight before changing floors")
		var descending = tile == DOWN
		stash()
		enter(
			depth + 1 if descending else depth - 1,
			START if descending else DOWN,
			0 if descending else 2
		)
		save_trip("auto")
	else:
		tell(hint())


func unseal():
	state.unlocked = true
	remove_mark(GATE)
	reveal()
	tell("The north gate opens")
	sound(164)


func collect(p):
	var kind = state.marks.get(p, "")
	if kind == "key":
		state.key = true
		remove_mark(p)
		tell("Brass key   •   Face the north gate and press F")
		sound(660)
	elif kind == "plate":
		remove_mark(p)
		unseal()
	elif kind in ["chest", "secret"]:
		remove_mark(p)
		var found = reward(
			kind,
			32,
			10,
			["Tideglass", "Copper seal"][depth] if kind == "secret" else "Healing draught"
		)
		if not found:
			tell("Already claimed on this expedition")
		elif kind == "chest":
			potions += 1
		sound(880)


func move(step, turn):
	var old = tile
	super(step, turn)
	if old != tile:
		if not engaged or state.marks.get(tile) in ["key", "plate"]:
			collect(tile)
		if not state.has("steps"):
			state.steps = 0
		state.steps += 1
		if state.steps % 12 == 0:
			fatigue = mini(100, fatigue + 1)


func tick(dt):
	super(dt)
	if done:
		leave(true)
		return
	for i in 4:
		energy[i] = min(energy[i], 100. - fatigue * .4)


func drink():
	if potions < 1:
		return tell("No draughts left")
	var who = -1
	for i in 4:
		if hp[i] > 0 and hp[i] < HP[i] and (who < 0 or HP[i] - hp[i] > HP[who] - hp[who]):
			who = i
	# In combat the active hero spends their action to give the draught.
	var giver = active_hero()
	if engaged and not available(giver):
		return tell("A ready hero must give the draught")
	if who < 0:
		return tell("No wounds to mend")
	potions -= 1
	var before = hp[who]
	hp[who] = min(HP[who], hp[who] + 40)
	sound("heal")
	effect(
		"card",
		{"hero": who, "text": "+%d" % (hp[who] - before), "hue": Color.GREEN_YELLOW, "glow": true},
		1.
	)
	tell("Draught   •   " + HEROES[who])
	if engaged:
		finish(giver, .35)


func roster():
	HEROES[1] = "Ash" if ranger else "Vera"
	for i in 4:
		HP[i] = capacity(identity(i))
	ACT[1] = "Arrow" if ranger else "Slash"
	ACT[5] = "Pierce" if ranger else "Lunge"


func service(cmd):
	match cmd:
		"depart":
			depart()
		"rest":
			if floors and not won:
				dialog = "rest"
			else:
				rest()
		"confirm":
			var action = dialog
			dialog = ""
			if action == "rest":
				rest()
			elif action == "leave":
				leave()
			elif action == "seed" and seed_text:
				var replacement = get_script().new()
				replacement.world_seed = int(seed_text)
				replacement.saving = false
				get_tree().root.add_child(replacement)
				get_tree().current_scene = replacement
				replacement.slot_path = slot_path
				replacement.saving = saving
				replacement.save_trip("auto")
				queue_free()
		"cancel":
			dialog = ""
		"seed":
			seed_text = str(randi_range(10000, 99999))
			dialog = "seed"
		"recruit":
			if not hired:
				hired = true
				report = "Ash joined the reserves   •   Guild Hall to deploy"
			else:
				report = "Ash is already on the roster"
		"swap":
			if not hired:
				return tell("Recruit Ash at the Tavern first")
			ranger = not ranger
			roster()
			var old = hp[1]
			hp[1] = reserve_hp
			reserve_hp = old
			var prev = energy[1]
			energy[1] = reserve_energy
			reserve_energy = prev
			var cd = cooldown[1]
			cooldown[1] = reserve_cd
			reserve_cd = cd
			var poison = venom[1]
			venom[1] = reserve_venom
			reserve_venom = poison
			report = HEROES[1] + " deployed"
		"repair":
			if wear == 0:
				return tell("Gear is fully repaired")
			if gold < wear:
				return tell("Not enough gold")
			gold -= wear
			wear = 0
			report = "Equipment repaired"
		"buy":
			if gold < 10:
				return tell("Draughts cost 10 gold")
			potions += 1
			gold -= 10
			report = "Healing draught purchased"
		"heal":
			if gold < 15:
				return tell("Treatment costs 15 gold")
			if hp == HP and not careers.any(func(c): return c.injury > 0):
				return tell("Party at full health")
			for c in careers:
				c.injury = 0
			roster()
			gold -= 15
			hp = HP.duplicate()
			report = "Party treated   •   Dungeon preserved"
	if home and not dialog and not is_queued_for_deletion():
		save_trip("auto")


func save_trip(slot):
	if not saving:
		return
	if engaged and slot != "auto":
		return tell("Cannot save during combat")
	stash()
	var data = {"version": 3}
	for key in FIELDS + TURN_FIELDS:
		data[key] = get(key)
	var path = slot_path + "." + slot
	var file = FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if not file:
		return tell("Save failed")
	file.store_var(data)
	file.flush()
	var ok = file.get_error() == OK
	file.close()
	if not ok or DirAccess.rename_absolute(path + ".tmp", path) != OK:
		return tell("Save failed")
	if slot != "auto":
		tell("Game saved")


func load_trip(slot):
	var file = FileAccess.open(slot_path + "." + slot, FileAccess.READ)
	if not file:
		return tell("No save in this slot")
	var data = file.get_var(false)
	if (
		not data is Dictionary
		or data.get("version") not in [2, 3]
		or not data.has_all(FIELDS)
		or (data.version == 3 and not data.has_all(TURN_FIELDS))
	):
		return tell("Invalid save")
	dispose()
	for key in FIELDS + TURN_FIELDS:
		if data.has(key):
			set(key, data[key])
	if data.version == 2:
		smoke = 1
		reserve_cd = 0
		reserve_venom = 0.
		cooldown.fill(0)
		cast_cd.fill(0)
		mana = [100., 100., energy[2], energy[3]]
		venom.fill(0.)
		alternate.fill(false)
		charges = [0, 0, 3, 3]
		journal.clear()
		for floor_data in floors:
			for foe in floor_data.get("live", []):
				foe.exposed = 0
	roster()
	cleared = won
	if not home:
		enter(depth, tile, facing)
	tell("Game restored")


func _process(dt):
	if home:
		notice -= dt
	if not home and not dialog and not full_map and not sheet and not page and not help:
		tick(min(dt, .1))
	else:
		hud.position = Vector2.ZERO
	hud.queue_redraw()


func _input(ev):
	if not ev is InputEventKey or not ev.pressed or ev.echo:
		return
	var k = ev.keycode
	if dialog:
		if k == KEY_ESCAPE:
			service("cancel")
		elif k == KEY_ENTER:
			service("confirm")
		elif dialog == "seed":
			if k == KEY_BACKSPACE:
				seed_text = seed_text.left(-1)
			elif k >= KEY_0 and k <= KEY_9 and seed_text.length() < 9:
				seed_text += str(k - KEY_0)
		return
	if sheet:
		if k in [KEY_I, KEY_ESCAPE]:
			sheet = false
		if k >= KEY_1 and k <= KEY_4:
			focused = k - KEY_1
		if k == KEY_ENTER and not engaged:
			cycle_item()
		return
	if page:
		menus(k)
		return
	if k == KEY_I and not full_map and not help:
		sheet = true
		return
	if full_map:
		if k in [KEY_M, KEY_ESCAPE]:
			full_map = false
		return
	if not help and menus(k):
		return
	if k == KEY_F9:
		return load_trip("quick")
	if k == KEY_F5:
		return save_trip("quick")
	if home:
		if k == KEY_ENTER and not won:
			depart()
		return
	if not help:
		if k == KEY_X:
			if engaged:
				return flee()
			if won:
				leave()
			else:
				dialog = "leave"
			return
		if k == KEY_M:
			full_map = true
		if k == KEY_F:
			interact()
		if k == KEY_P:
			drink()
	super(ev)


func attributes(i):
	return stats(identity(i))


func training(i):
	return mini(24, careers[identity(i)].practice / 2)


func zone():
	return TITLES[depth]


func on_retreat_step(p):
	if state.marks.get(p) in ["plate", "key"]:
		collect(p)


func setup_hazard():
	trigger_tile = Vector2i(7, 12 if depth < 2 else 7)
	hazard = cells.anchor(cells.world(trigger_tile))
	if state.get("sprung", false):
		return
	if depth == 1:
		cells.arch(hazard.position)
		for n in range(-4, 5):
			cells.block(hazard, Vector3(n * .34, 3.36, 0), Vector3(.09, 1.5, .1), 4)
	else:
		var iron = cells.materials[4].duplicate()
		iron.albedo_color = Color("653829")
		var ember = cells.materials[5].duplicate()
		ember.emission_energy_multiplier = .64
		for n in range(-2, 3):
			var bar = cells.block(hazard, Vector3(0, .045, n * .35), Vector3(2.2, .06, .13), 4)
			bar.material_override = iron
			for x in [-.94, .94]:
				var mark = cells.block(hazard, Vector3(x, .08, n * .35), Vector3(.13, .02, .09), 5)
				mark.material_override = ember
	cells.light_at(hazard.position + Vector3.UP * .35, Color("ff6a28"), 2., 2.1)


func hazard_ready():
	return (
		not state.get("sprung", false)
		and occupied(trigger_tile)
		and tile + Cells.DIR[facing] == trigger_tile
	)


func trigger_hazard():
	if not choice() or not hazard_ready():
		return tell("Face an occupied trap to trigger it")
	var i = active_hero()
	if not available(i):
		return tell("Finish or cancel the cast first")
	state.sprung = true
	var tween = hazard.create_tween()
	if depth == 1:
		tween.tween_property(hazard, "position:y", -1.9, .14)
		tween.tween_property(hazard, "position:y", 0., .55)
	else:
		tween.tween_property(hazard, "position:y", .85, .11)
		tween.tween_property(hazard, "position:y", -.2, .35)
	blow = "Trap"
	for e in enemies:
		if e.tile == trigger_tile and e.hp > 0:
			damage_enemy(e, 42, i, "Trap")
	finish(i, .45)


func identity(i):
	return 4 if i == 1 and ranger else i


func capacity(id):
	var c = careers[id]
	return BASE_HP[id] + 4 * (c.xp / 100) - c.injury


func fallen(i):
	var c = careers[identity(i)]
	c.injury = mini(30, c.injury + 10)
	HP[i] = capacity(identity(i))
	hp[i] = mini(hp[i], HP[i])


func stats(id):
	var result = STATS[id].duplicate()
	result[PRIMARY[id]] += careers[id].practice / 4
	return result


func attack_bonus(i):
	var id = identity(i)
	var c = careers[id]
	var item = equipment[id]
	var bonus = items[item].power if item >= 0 and not items[item].guard and wear < 100 else 0
	return bonus + c.xp / 100 + (stats(id)[PRIMARY[id]] - 45) / 3 - c.stress / 25


func reduce_damage(i, amount):
	var id = identity(i)
	var item = equipment[id]
	var armor = items[item].power if item >= 0 and items[item].guard and wear < 100 else 0
	return maxi(1, amount - armor - (STATS[id][2] - 35) / 6)


func practice(i, enemy, a):
	var c = careers[identity(i)]
	if a != 7 and a != 4 and enemy and enemy.reward >= 0:
		var key = "skill/%d/%d" % [depth, enemy.reward]
		if paid.get(key, 0) < 10:
			paid[key] = paid.get(key, 0) + 1
			c.practice += 1
	fatigue = mini(100, fatigue + 1)


func cycle_item():
	if items.is_empty():
		return
	var id = identity(focused)
	var next = (equipment[id] + 2) % (items.size() + 1) - 1
	if next >= 0:
		var prev = equipment.find(next)
		if prev >= 0:
			equipment[prev] = -1
	equipment[id] = next
	if home:
		save_trip("auto")
