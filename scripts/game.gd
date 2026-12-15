extends Node3D

const Cells = preload("res://scripts/cells.gd")
const HUD = preload("res://scripts/hud.gd")
var HEROES = ["Brom", "Vera", "Orrin", "Nia"]
const NAMES = ["Crustguard", "Wickling", "Salt Skitter", "Salt Gaoler"]
var HP = [100, 76, 52, 68]
var ACT = ["Axe", "Slash", "Bolt", "Smite", "Intercept", "Lunge", "Frost", "Mend"]
const COST = [8, 6, 4, 3, 18, 18, 15, 16]
const DELAY = [1.4, .96, 1.5, 1.4, 3.5, 2.8, 3.4, 3.0]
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
var cooldown = [0., 0., 0., 0.]
var hurt = [0., 0., 0., 0.]
var queue = {}
var enemies = []
var target
var seen = {}
var engaged = false
var paused = false
var help = false
var done = ""
var calling = 8.0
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


func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and engaged and not done:
		paused = true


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
			"timer": 2.9 + kind * .2,
			"hit": 0.,
			"strike": 0.,
			"step": 1.3,
			"awake": not expedition,
			"exposed": 0.,
			"reward": -1
		}
	)


func tell(s):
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
	var choices = enemies.filter(can_see)
	if choices.size():
		target = choices[(choices.find(target) + 1) % choices.size()]


func occupied(p):
	for e in enemies:
		if e.hp > 0 and e.tile == p:
			return true
	return false


func move(step, turn):
	if motion > 0 or paused:
		return
	start_pos = eye()
	start_angle = goal_angle
	if turn:
		facing = posmod(facing + turn, 4)
		goal_angle -= turn * PI / 2
	else:
		var dest = tile + Cells.DIR[(facing + step) % 4]
		if engaged and (energy[0] < 4 or energy[1] < 4):
			tell("Recover stamina before moving")
			return
		if not cells.walkable(dest) or occupied(dest):
			tell("Passage blocked")
			return
		if engaged:
			for e in enemies:
				if e.hp > 0 and e.tile.distance_to(tile) <= 1 and e.tile.distance_to(dest) > 1:
					strike(e, true)
			for i in [0, 1]:
				energy[i] = max(0, energy[i] - 4)
		tile = dest
		sound(92)
		reveal()
	motion = .23
	if not can_see(target):
		cycle()


func swap(a, b):
	if a == b or paused:
		return
	var i = order[a]
	var j = order[b]
	if engaged:
		if cooldown[i] > 0 or cooldown[j] > 0:
			return tell("Wait for both to be ready")
		for h in [i, j]:
			cooldown[h] = 1.1
			if h < 2:
				energy[h] = max(0, energy[h] - 10)
	order[a] = j
	order[b] = i
	sound(280)


func pause_game():
	paused = not paused
	if not paused:
		var cmds = queue.values()
		queue.clear()
		for cmd in cmds:
			act(cmd[0], cmd[1])


# Reach belongs to the chosen action, including the unarmed fallback.
func attack_type(a):
	if a in [4, 7]:
		return "Support"
	if a in [2, 3, 6]:
		return "Spell"
	if wear >= 100 and a < 2:
		return "Fist"
	if ranger and a in [1, 5]:
		return "Ranged"
	return "Melee"


func reach_error(a, enemy):
	if wear >= 100 and a in [4, 5]:
		return "Gear exhausted • repair at the Blacksmith"
	if attack_type(a) in ["Melee", "Fist"]:
		if order.find(a % 4) > 1:
			return "Rear row • use a ranged attack or move forward"
		if enemy and enemy.tile != tile + Cells.DIR[facing]:
			return "Melee needs an adjacent foe directly ahead"
	return ""


func act(a, enemy = null):
	var i = a % 4
	if done or (cleared and not expedition) or hp[i] <= 0:
		return
	var reason = reach_error(a, enemy)
	if reason:
		return tell(reason)
	if paused:
		queue[i] = [a, enemy]
		return
	if cooldown[i] > 0:
		return tell(HEROES[i] + " is recovering")
	if energy[i] < COST[a]:
		return tell("Need more " + ("stamina" if i < 2 else "mana"))
	if a == 4:
		shield = 4.0
		tell("Brom guards the party")
		sound(280)
	elif a == 7:
		var h = -1
		for j in 4:
			if hp[j] > 0 and hp[j] < HP[j] and (h < 0 or hp[j] * HP[h] < hp[h] * HP[j]):
				h = j
		if h < 0:
			return tell("No wounds to mend")
		hp[h] = min(HP[h], hp[h] + 35)
		tell("Mend  •  " + HEROES[h])
		sound(660)
	else:
		if not can_see(enemy):
			return tell("Turn toward a target")
		var damage = [21, 15, 17, 12, 0, 35, 26, 0][a]
		damage += attack_bonus(i)
		if wear >= 100 and i < 2:
			damage = 4  # Unarmed fallback
		if enemy.kind == 3:
			damage = damage * 2 if enemy.exposed > 0 else ceili(damage * .6)
		enemy.awake = true
		if a == 6 and enemy.kind == 1 and calling > 0:
			calling = -1
			tell("Bell silenced  •  No reinforcements")
		if a == 6:
			enemy.timer += 2.0
		enemy.hp = max(0, enemy.hp - damage)
		enemy.hit = .16
		notes.append([enemy.sprite.position, damage, .7, i, attack_type(a)])
		sound([164, 280, 440, 660][i])
		if enemy.hp == 0:
			enemy.sprite.hide()
			if enemy.kind == 1:
				calling = -1
			cycle()
			if expedition:
				on_kill(enemy)
			elif not enemies.any(func(e): return e.hp > 0):
				cleared = true
				engaged = false
				tell("Chamber secured  •  Find the chest beyond the arch")
				sound(880)
	energy[i] -= COST[a]
	cooldown[i] = DELAY[a]
	if expedition:
		practice(i, enemy, a)
	if not expedition and not cleared:
		engaged = true
	elif expedition:
		engaged = enemies.any(func(e): return e.awake and e.hp > 0)


func strike(e, reaction = false):
	var d = e.tile - tile
	var dir = posmod(Cells.DIR.find(d) - facing, 4)
	var slots = [[0, 1], [1, 3], [2, 3], [0, 2]][dir]
	var choices = []
	for s in slots:
		if hp[order[s]] > 0:
			choices.append(order[s])
	if choices.is_empty():
		choices = order.filter(func(i): return hp[i] > 0)
	if choices.is_empty():
		return
	var h = choices.pick_random()
	var damage = [17, 9, 8, 38][e.kind] + (4 if dir else 0)
	if reaction:
		damage = ceili(damage * .65)
	if shield > 0 and hp[0] > 0:
		h = 0
		damage = ceili(damage * .32)
	damage = reduce_damage(h, damage)
	hp[h] = max(0, hp[h] - damage)
	if hp[h] == 0:
		fallen(h)
	hurt[h] = .35
	flash = .2
	e.strike = .31
	sound(92)
	if reaction:
		tell("Opportunity attack  •  " + HEROES[h])
	elif dir:
		tell(["", "Attack from right", "Attack from behind", "Attack from left"][dir])
	if hp.max() == 0:
		done = "Party fallen"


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
				e.tile = first[n]
				e.pos.x = e.tile.x * Cells.SIDE
				e.pos.z = e.tile.y * Cells.SIDE
				return
			frontier.append(n)


func tick(dt):
	time += dt
	motion = max(0, motion - dt)
	if start_pos != null:
		var u = smoothstep(0., 1., 1. - motion / .23)
		cells.cam.position = start_pos.lerp(eye(), u) + Vector3.UP * sin(u * PI) * .045
		cells.cam.rotation.y = lerpf(start_angle, goal_angle, u)
	cells.animate(dt)
	notice -= dt
	shield -= dt
	flash -= dt
	for n in notes:
		n[2] -= dt
	while notes.size() and notes[0][2] <= 0:
		notes.pop_front()
	for i in 4:
		cooldown[i] = max(0, cooldown[i] - dt)
		hurt[i] -= dt
		if i < 2 or not engaged:
			energy[i] = min(100., energy[i] + dt * 7)
	if engaged and calling > 0 and caller and caller.awake:
		var before = ceil(calling)
		calling -= dt
		if ceil(calling) != before:
			sound(880)
		if calling <= 0:
			for p in summon_tiles():
				if tile == p or occupied(p):
					var side = 1 if p.x == 2 else 7
					for y in [6, 5, 4, 3]:
						p = Vector2i(side, y)
						if tile != p and not occupied(p):
							break
				spawn(2, p, 34, 0.)
				enemies.back().awake = true
			tell("The bell rings  •  Skitters approach!")
	for e in enemies:
		if e.hp <= 0:
			continue
		e.hit -= dt
		e.strike -= dt
		e.exposed -= dt
		if (
			expedition
			and not e.awake
			and (e.tile.distance_to(tile) <= 1 or (e.kind == 3 and can_see(e)))
		):
			e.awake = true
			engaged = true
		if engaged and e.awake:
			if tile.distance_to(e.tile) > 1:
				e.step -= dt
				if e.step <= 0:
					pursue(e)
					e.step = 1.25
			else:
				e.step = 1.1
				e.timer -= dt
				if e.timer <= 0:
					strike(e)
					e.timer = [3.2, 3.7, 2.65, 5.][e.kind]
					if e.kind == 3:
						e.exposed = 2.4
						tell("Guard broken   •   Strike now!")
		var pose = (
			2
			if e.strike > 0 or e.exposed > 0
			else (
				1
				if (
					e.timer < (1.6 if e.kind == 3 else .7)
					or (e.kind == 1 and calling > 0 and e.awake and engaged)
				)
				else 0
			)
		)
		e.sprite.texture = cells.frames[e.kind][pose]
		e.sprite.modulate = Color(2, .45, .4) if e.hit > 0 else Color.WHITE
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
	if not can_see(target):
		cycle()
	if caller:
		bell_light.visible = caller.hp > 0
		bell_light.position = caller.sprite.position + Vector3(-.65, .25, 0)
		bell_light.light_energy = 2. + sin(time * 12) if engaged and calling > 0 else .6
	if expedition:
		return
	if cleared and not loot and tile.distance_to(Vector2i(4, 3)) <= 1:
		loot = true
		cells.cache.hide()
		sound(880)
		tell("Breakwater  •  Rare shield recovered")


func _process(delta):
	if not paused and not help and not done:
		tick(min(delta, .1))
	hud.queue_redraw()


func _input(event):
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var k = event.keycode
	if k == KEY_H or k == KEY_F1 or k == KEY_ESCAPE:
		help = not help
		return
	if help:
		return
	if not expedition and k == KEY_R and done:
		get_tree().reload_current_scene()
		return
	if done:
		return
	if k == KEY_SPACE:
		pause_game()
	if k == KEY_TAB:
		cycle()
	if k == KEY_BACKSPACE:
		queue.clear()
	if not expedition and k == KEY_X and cleared:
		paused = false
		done = "Extracted"
	if k == KEY_Q:
		move(0, -1)
	if k == KEY_E:
		move(0, 1)
	for i in 4:
		if k == [KEY_W, KEY_D, KEY_S, KEY_A][i]:
			move(i, 0)
		if k == KEY_1 + i:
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
