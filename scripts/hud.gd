extends Control
const ASH = preload("res://assets/ash.png")
const TOWN = preload("res://concepts/hearthwatch.png")
const ART = preload("res://concepts/brine-cells.png")
const GOLD = Color("e7bf79")
const PAPER = Color("fff0ca")
const CYAN = Color("61f4ef")
const DARK = Color("101118f5")
const RED = Color("ef5350")
const DIM = Color("978a79")
const HUES = {
	"axe": Color("ffd98a"),
	"blade": Color("fff0ca"),
	"mace": Color("d9c2ff"),
	"staff": Color("8ff5ee"),
	"thrust": Color("ffb35c"),
	"cleave": Color("ffcf6b"),
	"arrow": Color("fff0ca"),
	"rain": Color("fff0ca"),
	"bolt": Color("61f4ef"),
	"smite": Color("d9c2ff"),
	"frost": Color("b8ecff"),
	"flare": Color("ff8a2a"),
	"trap": Color("ff6a28"),
	"death": Color("ffd9c9")
}
# Melee strokes: start, end and bulge in pixels around the target, then width.
const STROKES = {
	"axe": [Vector2(210, -250), Vector2(-180, 220), 90, 30],
	"blade": [Vector2(-170, -150), Vector2(160, 130), -40, 12],
	"mace": [Vector2(70, -270), Vector2(-20, 70), 40, 40],
	"staff": [Vector2(-240, 40), Vector2(230, -40), -70, 20],
	"thrust": [Vector2(90, 380), Vector2(-10, -40), 0, 16],
	"cleave": [Vector2(40, -400), Vector2(-40, 300), 60, 60]
}
var g
var font = SystemFont.new()
var hits = []
var selected = -1
var tip = ""
var focus_action = -1
var aim_tile
var action_focus = -1


func _ready():
	font.font_names = PackedStringArray(
		["Georgia", "Noto Serif", "DejaVu Serif", "Times New Roman"]
	)
	font.font_weight = 650
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func panel(r, edge = GOLD):
	draw_rect(r.grow(3), Color("100f11"))
	draw_rect(r, DARK)
	draw_rect(r, Color("78523d"), false, 3)
	draw_rect(r.grow(-3), edge, false, 1)
	for x in [r.position.x + 4, r.end.x - 4]:
		for y in [r.position.y + 4, r.end.y - 4]:
			draw_circle(Vector2(x, y), 3, edge)


func label(s, x, y, sz = 18, color = PAPER, center = false):
	var at = Vector2(x, y)
	if center:
		at.x -= font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x * .5
	var edge = Color(.063, .063, .07, color.a)
	draw_string_outline(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 4, edge)
	draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, color)


func button(rect, cmd, desc):
	hits.append([rect, cmd])
	if rect.has_point(get_local_mouse_position()):
		draw_rect(rect, CYAN, false, 2)
		tip = desc


func art(r, uv, mod = Color.WHITE):
	draw_texture_rect_region(ART, r, uv, mod)


func map_box():
	if g.expedition:
		dungeon_map(false)
		return
	var x = size.x - 194
	panel(Rect2(x, 18, 176, 176))
	var ctr = Vector2(x + 88, 106)
	for p in g.seen:
		var offset = Vector2(p - Vector2i(4, 4)) * 21
		draw_rect(Rect2(ctr + offset - Vector2(10, 10), Vector2(20, 20)), Color("b99969"))
	for e in g.enemies:
		if e.hp > 0 and g.seen.has(e.tile) and e.tile.distance_to(g.tile) < 3:
			draw_circle(ctr + Vector2(e.tile - Vector2i(4, 4)) * 21, 6, Color("ae2625"))
	var mid = ctr + Vector2(g.tile - Vector2i(4, 4)) * 21
	var d = Vector2(g.Cells.DIR[g.facing])
	var side = d.rotated(PI / 2)
	draw_colored_polygon(
		[mid + 12 * d, mid - 8 * d + 8 * side, mid - 5 * d, mid - 8 * d - 8 * side], CYAN
	)
	label(["N", "E", "S", "W"][g.facing], x + 88, 43, 16, PAPER, true)


func chip(r, text, cmd, desc, active = true, ink = GOLD, sz = 14):
	var hover = r.has_point(get_local_mouse_position())
	draw_rect(r, Color("304247") if hover and active else Color("211d20"))
	draw_rect(r, ink if active else Color("564b43"), false, 1)
	var mid = r.get_center()
	label(text, mid.x, mid.y + sz * .36, sz, ink if active else DIM, true)
	if active:
		button(r, cmd, desc)
	elif hover:
		tip = desc


# A chip sized to its text. Returns where the next one starts, in either direction.
func strip(x, y, text, cmd, desc, active = true, ink = GOLD, leftward = false):
	var w = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 26
	if leftward:
		x -= w
	chip(Rect2(x, y, w, 30), text, cmd, desc, active, ink)
	return x - 6 if leftward else x + w + 6


func bar_rect():
	var room = size.x - 487.
	var w = minf(1113., room)
	return Rect2(18. + (room - w) * .5, size.y - 168., w, 150.)


func card_rect(slot):
	var corner = size - Vector2(451, 207)
	return Rect2(corner + Vector2(slot % 2 * 219, slot / 2 * 97), Vector2(214, 92))


# The active hero's choices in key order. Keys 1–4 and the bar both read this
# list, so a key always does what its button says.
func slots():
	var i = g.active_hero()
	var list = []
	if i < 0:
		return list
	var e = g.target if g.valid(g.target) else null
	if g.ally_pick:
		var instant = g.ally_pick == "mend"
		for h in 4:
			var why = g.ally_error(h, instant)
			list.append(
				{
					"title": g.HEROES[h],
					"sub": "Fallen" if g.hp[h] <= 0 else "%d / %d HP" % [g.hp[h], g.HP[h]],
					"cmd": ["ally", h],
					"on": why == "",
					"tip": why if why else g.ally_pick.capitalize() + " " + g.HEROES[h],
					"ink": Color.GREEN_YELLOW
				}
			)
		return list
	if g.channel.has(i):
		var held = g.channel[i]
		var aim = "Choose a new target"
		if i == 3:
			aim = "Heal 60  •  " + g.HEROES[held.ally]
		elif i == 1:
			aim = "54 dmg + splash on the marked tile"
		elif g.valid(held.target):
			aim = "%d dmg  •  %s" % [g.cast_estimate(i, held.target), g.NAMES[held.target.kind]]
		list.append(
			{
				"title": "Release " + g.cast_name(i),
				"sub": aim,
				"cmd": ["act", i],
				"on": true,
				"tip": "Complete the cast   •   Space",
				"ink": Color("debaff")
			}
		)
		list.append(
			{
				"title": "Cancel",
				"sub": "No refund  •  Act again",
				"cmd": ["cast", i],
				"on": true,
				"tip": "Cancel without refunding the cost",
				"ink": GOLD
			}
		)
		return list
	# 1: weapon attack.
	var why = g.reach_error(i, g.target)
	var sub = "%d STA" % g.cost(i)
	var note = g.weapon(i) + "   •   " + g.attack_type(i)
	if e and not why:
		sub = "%d dmg%s  •  %s" % [g.estimate(i, e), " ×2" if g.dual(i) else "", sub]
	if g.dual(i):
		note += "   •   Two strikes"
	if g.energy[i] < g.cost(i):
		sub += "  •  Tired"
		note += "   •   Low stamina: reduced accuracy and damage"
	list.append(
		{
			"title": g.weapon(i),
			"sub": sub,
			"cmd": ["act", i],
			"on": why == "",
			"tip": why if why else note,
			"ink": PAPER,
			"a": i
		}
	)
	# 2: class skill.
	var a = i + 4
	var magic = a >= 6
	var unit = "MP" if magic else "STA"
	why = g.reach_error(a, g.target)
	sub = ["Take the party’s hits", "Power strike", "Frost strike", "Heal 35"][i]
	note = ["Intercept attacks until Brom’s next turn", sub, sub, "Heal 35 on a chosen ally"][i]
	if a in [5, 6] and e and not why:
		sub = "%d dmg" % g.estimate(a, e)
	if a == 6 and e and e.wind:
		sub += "  •  Interrupt %d%%" % g.interrupt_odds(i, e)
	sub += "  •  %d %s" % [g.cost(a), unit]
	if g.cooldown[i] > 0:
		why = "Skill recovering"
		sub = "Ready in %d rd" % g.cooldown[i]
	elif (g.mana[i] if magic else g.energy[i]) < g.cost(a):
		why = "Insufficient " + ("mana" if magic else "stamina")
	elif a == 7 and g.wounded() < 0:
		why = "No wounds to mend"
	list.append(
		{
			"title": "Guard" if a == 4 else g.ACT[a],
			"sub": sub,
			"cmd": ["act", a],
			"on": why == "",
			"tip": why if why else note,
			"ink": CYAN,
			"a": a
		}
	)
	# 3: two-turn cast.
	var price = 24 if i < 2 else 28
	var reach = 6 if i == 2 else i
	why = "" if i == 3 else g.reach_error(reach, g.target)
	sub = ["65 dmg", "54 dmg + splash", "86 dmg", "Heal 60"][i]
	var splash = "54 damage + splash   •   Allies in the area lose 5 HP"
	note = ["65 damage", splash, "86 fire damage", ""][i]
	if i in [0, 2] and e and not why:
		sub = "%d dmg" % g.cast_estimate(i, e)
	sub += "  •  2 turns  •  %d %s" % [price, "STA" if i < 2 else "MP"]
	if why:
		why = "Face a target within reach"
	if g.cast_cd[g.identity(i)] > 0:
		why = "Skill recovering"
		sub = "Ready in %d rd" % g.cast_cd[g.identity(i)]
	elif i >= 2 and g.charges[i] <= 0:
		why = "No charges left until the party rests"
	elif (g.energy[i] if i < 2 else g.mana[i]) < price:
		why = "Insufficient " + ("stamina" if i < 2 else "mana")
	list.append(
		{
			"title": g.cast_name(i) + (" ×%d" % g.charges[i] if i >= 2 else ""),
			"sub": sub,
			"cmd": ["cast", i],
			"on": why == "",
			"tip": why if why else "Heal 60 on a chosen ally" if i == 3 else note,
			"ink": Color("debaff"),
			"a": -1 if i == 3 else reach,
			"aim": i == 1
		}
	)
	# 4: defend.
	list.append(
		{
			"title": "Defend",
			"sub": "Brace  •  Recover stamina",
			"cmd": ["def", i],
			"on": true,
			"tip": "Space   Mitigate damage until next turn and recover extra stamina",
			"ink": GOLD
		}
	)
	return list


func big(r, n, slot, open):
	var on = slot.on and open
	var lit = g.pressed == n and g.busy()
	var hover = r.has_point(get_local_mouse_position())
	var ink = slot.ink if on or lit else Color("564b43")
	var fill = Color("17161c")
	if lit:
		fill = Color("5a4a2c")
	elif on:
		fill = Color("34444a") if hover else Color("262329")
	draw_rect(r, fill)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), ink * Color(1, 1, 1, .55))
	draw_rect(r, ink, false, 2 if on or lit else 1)
	var key = Rect2(r.position + Vector2(9, 9), Vector2(24, 24))
	draw_rect(key, ink)
	var digit = str(n + 1)
	var dx = font.get_string_size(digit, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x * .5
	draw_string(
		font,
		key.get_center() + Vector2(-dx, 6),
		digit,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		17,
		Color("15141a")
	)
	label(slot.title, r.position.x + 43, r.position.y + 28, 21, PAPER if on or lit else DIM)
	label(slot.sub, r.position.x + 11, r.position.y + 53, 14, ink if on or lit else Color("7d7468"))
	if on:
		button(r, ["press", n], slot.tip)
		if hover:
			focus_action = slot.get("a", -1)
			if slot.get("aim", false) and g.valid(g.target):
				aim_tile = g.target.tile
	elif hover:
		tip = slot.tip


# One bar for whoever's turn it is: four large actions, then party-wide moves.
func action_bar():
	var r = bar_rect()
	var p = r.position
	var i = g.active_hero()
	var foe = i < 0
	var fresh = clampf(1. - g.turn_clock / .2, 0., 1.)
	panel(r, RED if foe else CYAN.lerp(Color.WHITE, fresh))
	var title = "ENEMY TURN" if foe else g.HEROES[i].to_upper() + "’S TURN"
	label(title, p.x + 16, p.y + 27, 19, RED if foe else CYAN)
	var w = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	label("Round %d" % g.round_no, p.x + 36 + w, p.y + 26, 14, GOLD)
	var dirs = []
	for e in g.enemies.filter(g.adjacent):
		var dir = posmod(g.Cells.DIR.find(e.tile - g.tile) - g.facing, 4)
		var side = ["Front", "Right", "Rear", "Left"][dir]
		if not dirs.has(side):
			dirs.append(side)
	var threat = "Threat   " + "  ·  ".join(dirs)
	w = font.get_string_size(threat, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	label(threat, r.end.x - 74 - w, p.y + 26, 14, GOLD if dirs.size() < 2 else RED)
	chip(
		Rect2(r.end.x - 58, p.y + 8, 46, 23), "%d×" % g.speed, ["speed"], "V   Enemy animation speed"
	)
	if foe:
		label(g.entry_name(g.current) + " is acting", r.get_center().x, p.y + 88, 24, RED, true)
		return
	# While an action plays out, keep showing the bar it was chosen from.
	var list = g.held if g.busy() and g.held else slots()
	var open = g.choice()
	var bw = (r.size.x - 48) / 4.
	for n in list.size():
		big(Rect2(p.x + 12 + n * (bw + 8), p.y + 38 + 8 * fresh, bw, 64), n, list[n], open)
	var y = p.y + 110
	if g.ally_pick:
		strip(p.x + 12, y, "Esc   Cancel", ["unpick"], "Choose a different action")
		return
	var id = g.identity(i)
	var other = g.WEAPONS[id][int(not g.alternate[id])]
	var x = strip(
		p.x + 12,
		y,
		"5   Switch to " + other,
		["set", i],
		"Switch weapon set   •   Free once per turn",
		open and not g.switched.has(i) and not g.channel.has(i)
	)
	if i < 2 and not g.channel.has(i):
		strip(
			x,
			y,
			"Study",
			["study", i],
			"Identify a resistance or vulnerability   •   Uses the action",
			open and g.valid(g.target)
		)
	var odds = g.odds()
	x = strip(
		r.end.x - 12,
		y,
		"X   Flee %d%%" % odds if odds else "Trapped",
		["flee"],
		"Attempt escape   •   Uses the active hero’s action" if odds else "No open retreat route",
		open and odds > 0,
		GOLD,
		true
	)
	for v in [[1, "E   Turn right"], [2, "R   About-face"], [-1, "Q   Turn left"]]:
		x = strip(
			x,
			y,
			v[1],
			["turn", v[0]],
			"Turn the party   •   Uses the active hero’s action",
			open,
			GOLD,
			true
		)


# Initiative strip for the current round. Acted entries dim; the active one glows.
func turn_order():
	var shown = []
	for n in g.queue.size():
		var entry = g.queue[n]
		var down = g.hp[entry.hero] <= 0 if entry.has("hero") else entry.foe.hp <= 0
		if not down:
			shown.append([n, entry])
	var widths = []
	var total = -6.
	for item in shown:
		var w = font.get_string_size(g.entry_name(item[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 22
		widths.append(w)
		total += w + 6
	var x = (size.x - total) * .5
	for k in shown.size():
		var n = shown[k][0]
		var entry = shown[k][1]
		var r = Rect2(x, 60, widths[k], 26)
		var hero = entry.has("hero")
		var ink = CYAN if hero else RED
		var now = g.current and is_same(g.current, entry)
		var skipped = g.skips(entry)
		var past = n < g.turn_at or skipped
		draw_rect(r.grow(2), Color("100f11"))
		draw_rect(r, Color("3a3020") if now else DARK)
		var edge = PAPER if now else ink * Color(1, 1, 1, .45 if past else .9)
		draw_rect(r, edge, false, 2 if now else 1)
		label(
			g.entry_name(entry),
			r.get_center().x,
			r.position.y + 18,
			14,
			PAPER if now else (Color("7d7468") if past else ink),
			true
		)
		var desc = "Initiative %d" % int(entry.init)
		if skipped:
			desc += "   •   Surprised, skips round 1"
		elif past:
			desc += "   •   Acted this round"
		if hero:
			button(r, ["noop"], desc)
		else:
			desc = g.NAMES[entry.foe.kind] + "   •   " + desc + "   •   Click to target"
			button(r, ["target", entry.foe], desc)
		x += widths[k] + 6


# Status cards in formation: front row on top, rear row below.
func party():
	if g.engaged:
		action_bar()
	for slot in 4:
		var i = g.order[slot]
		var r = card_rect(slot)
		var wince = clampf(g.hurt[i] / .35, 0., 1.)
		if wince > 0:
			r.position += Vector2(sin(g.pulse * 90.), cos(g.pulse * 70.)) * 5. * wince
		var active = g.active_hero() == i
		var casting = g.channel.has(i)
		var color = Color("c9a4ff") if casting else (CYAN if active else GOLD)
		# The hero whose turn it is steps forward: the card rises, a soft halo
		# breathes behind it and the others fall back.
		var arrive = smoothstep(0., 1., g.turn_clock / .16) if active else 0.
		if active:
			r.position.y -= 5. * arrive
			var breath = .5 + .5 * sin(g.pulse * 3.)
			for ring in 4:
				var halo = Color(CYAN, (.2 - ring * .045) * (.7 + .3 * breath) * arrive)
				draw_rect(r.grow(3 + ring * 3), halo, false, 3)
		var p = r.position
		panel(r, color if not g.engaged or casting or active else Color("795d49"))
		if active:
			draw_rect(r.grow(-4), Color(CYAN, .07))
			# A flash on arrival, then a steady frame.
			var flare = clampf(1. - g.turn_clock / .3, 0., 1.)
			draw_rect(r.grow(-2), CYAN.lerp(Color.WHITE, flare), false, 2)
		if selected == slot:
			draw_rect(r.grow(-2), PAPER, false, 2)
		var portrait = Rect2(p + Vector2(7, 8), Vector2(66, 76))
		var tint = Color.WHITE if g.hp[i] else Color(.35, .35, .35)
		if i == 1 and g.ranger:
			draw_texture_rect(ASH, portrait, false, tint)
		else:
			var uv = Vector2(1146 + i % 2 * 258, 625 + i / 2 * 150)
			art(portrait, Rect2(uv, Vector2(104, 118)), tint)
		if wince > 0:
			draw_rect(portrait, Color(1, .1, .05, .5 * wince))
		button(
			portrait,
			["slot", slot],
			"Select two portraits to swap   •   In combat, the active hero swaps with a partner"
		)
		if active:
			# A lit name plate marks the turn even at a glance.
			var plate = font.get_string_size(g.HEROES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
			draw_rect(Rect2(p.x + 76, p.y + 8, plate + 9, 21), Color(CYAN, .9 * arrive))
			draw_string(
				font,
				Vector2(p.x + 80, p.y + 24),
				g.HEROES[i],
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				17,
				Color("15141a")
			)
		else:
			label(g.HEROES[i], p.x + 80, p.y + 24, 17, PAPER)
		var state = ""
		if g.hp[i] <= 0:
			state = "Fallen"
		elif g.engaged and g.round_no == 1 and g.surprise < 0:
			state = "Surprised"
		elif casting:
			state = "Casting"
		elif g.guarding.has(i):
			state = "Defend"
		elif i == 0 and g.shield:
			state = "Guard"
		if state:
			draw_rect(Rect2(p + Vector2(7, 66), Vector2(66, 18)), Color(.06, .06, .08, .86))
			label(state, p.x + 40, p.y + 80, 12, color, true)
		if g.venom[i] > 0:
			label("Venom", p.x + 40, p.y + 24, 12, Color.GREEN_YELLOW, true)
		var id = g.identity(i)
		chip(
			Rect2(p + Vector2(141, 9), Vector2(66, 19)),
			g.weapon(i),
			["set", i],
			(
				"%s   •   %s   •   Click to switch to %s"
				% [g.weapon(i), g.attack_type(i), g.WEAPONS[id][int(not g.alternate[id])]]
			),
			(
				g.hp[i] > 0
				and (not g.engaged or (g.ready_for(i) and not g.switched.has(i) and not casting))
			),
			GOLD,
			12
		)
		for j in 3 if i >= 2 else 2:
			var bp = p + Vector2(80, 33 + j * 17)
			var n = [g.hp[i], g.energy[i], g.mana[i]][j]
			var total = float([g.HP[i], g.max_energy(), 100][j])
			draw_rect(Rect2(bp, Vector2(127, 14)), Color("382629"))
			if j == 0:
				# The pale trail shows what the last hit took.
				draw_rect(
					Rect2(bp, Vector2(127. * clampf(g.ghost[i] / total, 0., 1.), 14)), Color("f2e3c4")
				)
			draw_rect(
				Rect2(bp, Vector2(127. * clampf(n / total, 0., 1.), 14)),
				[Color("ba3439"), Color("548434"), Color("2960ad")][j]
			)
			label(
				["HP", "STA", "MP"][j] + "   %d / %d" % [n, total], bp.x + 63, bp.y + 11, 11, PAPER, true
			)
		if g.channel.has(3) and g.channel[3].ally == i:
			draw_rect(Rect2(p + Vector2(78, 31), Vector2(131, 18)), Color("debaff"), false, 2)
		if g.ally_pick and g.ally_error(i, g.ally_pick == "mend") == "":
			draw_rect(r.grow(-1), Color.GREEN_YELLOW, false, 3)
			button(
				r,
				["ally", i],
				"%s %s   •   %d / %d HP" % [g.ally_pick.capitalize(), g.HEROES[i], g.hp[i], g.HP[i]]
			)
		if g.active_hero() >= 0 and not active and not g.ally_pick:
			draw_rect(r.grow(2), Color(.03, .03, .05, .36))
		if wince > 0:
			draw_rect(r, RED, false, 4)
		for f in g.fx:
			if f.kind == "card" and f.hero == i:
				var u = f.t / f.len
				var hue = f.hue
				hue.a = clampf((1. - u) / .3, 0., 1.)
				if f.get("glow", false):
					draw_rect(r.grow(2), Color(hue, hue.a * .8), false, 4)
				var sz = (17 if f.get("small", false) else 26) * (1. + .7 * maxf(0., 1. - f.t / .12))
				label(f.text, p.x + 144, p.y + 30 - 46 * (1. - pow(1. - u, 3.)), int(sz), hue, true)


func screen(pos):
	return g.cells.cam.unproject_position(pos) * size / get_viewport_rect().size


func enemies():
	for e in g.enemies:
		if not g.can_see(e) or g.cells.cam.is_position_behind(e.sprite.position):
			continue
		var ctr = screen(e.sprite.position)
		var half = ctr.y - screen(e.sprite.position + Vector3.UP * e.sprite.position.y).y
		var y = clamp(ctr.y - half - 23, 100, size.y - 310)
		var active = e == g.target
		var r = Rect2(ctr.x - 81, y, 162, 12)
		draw_rect(r.grow(3), Color.BLACK)
		draw_rect(r, Color("471b1d"))
		draw_rect(Rect2(r.position, Vector2(162. * e.ghost / e.max, 12)), Color("f2e3c4"))
		draw_rect(Rect2(r.position, Vector2(162. * e.hp / e.max, 12)), Color("d32c28"))
		draw_rect(r.grow(1), CYAN if active else GOLD, false, 2)
		var state = "Preparing…" if e.wind else ("Exposed" if e.exposed else "")
		if state:
			var beat = int(17 + 2 * sin(g.pulse * 9.)) if e.wind else 17
			label(state, ctr.x, y - 8, beat, CYAN if e.exposed else GOLD, true)
		if e == g.acting:
			draw_rect(r.grow(5), PAPER, false, 2)
		if action_focus >= 0 and not g.reach_error(action_focus, e) and action_focus not in [4, 7]:
			draw_rect(r.grow(6), Color.GREEN_YELLOW, false, 2)
		var hitbox = Rect2(ctr.x - half * .76, y - 28, 1.52 * half, 2 * half + 40)
		hits.append([hitbox, ["target", e]])
		if hitbox.has_point(get_local_mouse_position()):
			var info = g.journal.get(e.kind, {})
			var traits = "  •  ".join(info.get("traits", []))
			tip = (
				"%s    Lv %d    %d / %d HP   %s   %s"
				% [g.NAMES[e.kind], e.kind + 1, e.hp, e.max, state, traits]
			)


# Swings, impacts and floating numbers over the dungeon view.
func effects():
	var k = size.y / 900.
	for f in g.fx:
		if f.kind == "card" or g.cells.cam.is_position_behind(f.pos):
			continue
		var p = screen(f.pos)
		var u = f.t / f.len
		match f.kind:
			"swing":
				swing(f, p, k)
			"burst":
				burst(f, p, u, k)
			"num":
				number(f, p, u, k)


# A tapered brush stroke along a curve. It grows from its tail to its head,
# then the tail catches up as it fades.
func stroke(a, b, bulge, width, hue, head, fade):
	var mid = (a + b) * .5 + (b - a).orthogonal().normalized() * bulge
	var from = int(20 * fade)
	var to = int(20 * head)
	for n in range(from, to):
		var f0 = n / 20.
		var f1 = (n + 1) / 20.
		var p0 = a.lerp(mid, f0).lerp(mid.lerp(b, f0), f0)
		var p1 = a.lerp(mid, f1).lerp(mid.lerp(b, f1), f1)
		var w = width * pow(sin(PI * (f0 + f1) * .5), .7)
		draw_line(p0, p1, Color(hue, .85 * (1. - fade)), w, true)
		draw_line(p0, p1, Color(1, 1, 1, 1. - fade), maxf(1., w * .34), true)


func swing(f, p, k):
	var head = clampf(f.t / maxf(.01, f.w), 0., 1.)
	var fade = clampf((f.t - f.w) / .24, 0., 1.)
	var hue = HUES[f.look]
	if STROKES.has(f.look):
		var spec = STROKES[f.look]
		var mirror = Vector2(-1 if f.flip else 1, 1)
		stroke(
			p + spec[0] * mirror * k,
			p + spec[1] * mirror * k,
			spec[2] * mirror.x * k,
			spec[3] * k,
			hue,
			pow(head, 1.6),
			fade
		)
		return
	if fade > 0 or f.look == "trap":
		return
	var reach = head * head
	if f.look == "smite":
		var top = p - Vector2(0, 640 * k)
		draw_line(top, top.lerp(p, reach), Color(hue, .8), 16 * k, true)
		draw_line(top, top.lerp(p, reach), Color.WHITE, 5 * k, true)
		return
	if f.look == "rain":
		for n in 6:
			var end = p + Vector2(n * 54 - 135, n % 2 * 46 - 20) * k
			var start = end + Vector2(-220, -640) * k
			var at = start.lerp(end, clampf(reach * 1.3 - n * .05, 0., 1.))
			draw_line(at - (end - start).normalized() * 70 * k, at, hue, 3 * k, true)
		return
	var origin = Vector2(size.x * (.38 if f.hero % 2 == 0 else .52), size.y - 190)
	var at = origin.lerp(p, reach)
	var back = (origin - p).normalized()
	if f.look == "arrow":
		draw_line(at + back * 150 * k, at, Color(hue, .35), 2 * k, true)
		draw_line(at + back * 62 * k, at, hue, 4 * k, true)
		return
	var radius = (12 + (26 * head if f.look == "flare" else 0.)) * k
	draw_line(origin.lerp(p, maxf(0., reach - .3)), at, Color(hue, .45), radius * .8, true)
	draw_circle(at, radius * 2., Color(hue, .28))
	draw_circle(at, radius, hue)
	draw_circle(at, radius * .5, Color.WHITE)
	if f.look == "frost":
		for n in 4:
			var spike = Vector2.from_angle(n * TAU / 4 + g.pulse * 9.) * radius * 2.2
			draw_line(at - spike, at + spike, Color(hue, .8), 2 * k, true)


func burst(f, p, u, k):
	var power = f.power
	var hue = HUES[f.look]
	var out = 1. - pow(1. - u, 3.)
	var big = f.look in ["cleave", "flare", "trap", "death"]
	if u < .3:
		var glow = 1. - u / .3
		var radius = (36 + 90 * u / .3) * power * k * (1.5 if big else 1.)
		draw_circle(p, radius, Color(1, 1, 1, .45 * glow))
	draw_arc(p, (26 + 190 * out) * power * k, 0, TAU, 48, Color(hue, 1. - u), 1. + 6. * (1. - u), true)
	if f.crit or big:
		draw_arc(p, (40 + 300 * out) * power * k, 0, TAU, 48, Color(1, 1, 1, .7 * (1. - u)), 2., true)
	var count = int(9 + 7 * power) + (8 if f.crit else 0)
	for n in count:
		# The golden angle spreads sparks evenly without a random source.
		var ray = Vector2.from_angle(n * 2.39996 + f.pos.x)
		var far = (30 + (120 + n % 5 * 26) * out) * power * k
		var tip_at = p + ray * far
		if f.look == "death":
			tip_at.y += 190 * u * u * k
		if f.look in ["frost", "death"]:
			# A raw triangle: shards shrink to nothing, which a polygon cannot.
			var side = ray.orthogonal() * 7 * k * (1. - u)
			var ink = Color(hue, 1. - u)
			draw_primitive(
				[tip_at + ray * 22 * k * (1. - u), tip_at + side, tip_at - side],
				[ink, ink, ink],
				PackedVector2Array()
			)
		else:
			draw_line(tip_at, tip_at + ray * 30 * k * (1. - u), Color(hue, 1. - u), 3 * k, true)
	if f.crit:
		for n in 4:
			var ray = Vector2.from_angle(n * PI * .5 + PI * .25)
			draw_line(
				p + ray * 30 * k,
				p + ray * (60 + 240 * out) * k,
				Color(1, .95, .6, 1. - u),
				5 * k * (1. - u),
				true
			)


func number(f, p, u, k):
	var power = f.get("power", .5)
	var crit = f.get("crit", false)
	var plain = not f.has("hero")
	var sz = (22. if plain else 30. + 20. * minf(power, 1.6)) * (1.3 if crit else 1.) * k
	sz *= 1. + .9 * maxf(0., 1. - f.t / .13)
	var hue = PAPER if plain else (GOLD if f.hero < 2 else CYAN)
	if crit:
		hue = Color("fff3a8")
	hue.a = clampf((1. - u) / .3, 0., 1.)
	var at = p + Vector2(f.side * 76, -70 - 150 * (1. - pow(1. - u, 3.))) * k
	if crit:
		label("CRITICAL", at.x, at.y - sz * .95, int(17 * k), hue, true)
	label(f.text + ("!" if crit else ""), at.x, at.y, int(sz), hue, true)
	var mark = f.get("mark", "")
	if mark:
		var ink = Color.GREEN_YELLOW if mark in ["Weak", "Exposed"] else Color("a9b6c9")
		ink.a = hue.a
		label(mark, at.x, at.y + 22 * k, int(16 * k), ink, true)


# Red closes in from the screen edges when the party is hurt.
func vignette(strength):
	var c = Color(.85, .04, .02, minf(.75, strength * 1.6))
	var z = Color(c, 0.)
	var d = size.y * .26
	var w = size.x
	var h = size.y
	for quad in [
		[Vector2.ZERO, Vector2(w, 0), Vector2(w, d), Vector2(0, d)],
		[Vector2(0, h), Vector2(w, h), Vector2(w, h - d), Vector2(0, h - d)],
		[Vector2.ZERO, Vector2(0, h), Vector2(d, h), Vector2(d, 0)],
		[Vector2(w, 0), Vector2(w, h), Vector2(w - d, h), Vector2(w - d, 0)]
	]:
		draw_polygon(quad, [c, c, z, z])


func overlay(title, rows):
	var w = 780
	var h = 148 + rows.size() * 41
	var p = (size - Vector2(w, h)) * .5
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, .62))
	panel(Rect2(p, Vector2(w, h)))
	label(title, size.x * .5, p.y + 60, 34, GOLD, true)
	for i in rows.size():
		label(rows[i], size.x * .5, p.y + 116 + i * 41, 20, PAPER, true)


func _draw():
	hits.clear()
	tip = ""
	aim_tile = null
	if g.page:
		book()
		return
	if g.expedition and g.sheet:
		draw_sheet()
		return
	if g.expedition and g.home:
		settlement()
		if g.dialog:
			confirm_box()
		return
	if g.flash > 0:
		vignette(g.flash)
	enemies()
	effects()
	if g.expedition:
		panel(Rect2(16, 16, 343, 72))
		label("Brine Cells   /   F%d" % (g.depth + 1), 36, 47, 23)
		label(g.TITLES[g.depth], 36, 72, 16, GOLD)
		label("Lv %d   •   %d XP   •   %d gold" % [g.level, g.xp, g.gold], 20, 119)
		label("P   Draughts × %d" % g.potions, 20, 146, 17, CYAN)
		button(
			Rect2(18, 125, 181, 28),
			["drink"],
			"Heal most wounded hero for 40   •   In combat uses the active hero’s action"
		)
		label("M   Map     I   Party     B   Bestiary", 20, 173, 16)
		label("L   Log     H   Help     X   " + ("Flee" if g.engaged else "Leave"), 20, 199, 16)
		if g.engaged and g.smoke:
			chip(
				Rect2(20, 220, 208, 36),
				"Smoke   •   Flee 100%",
				["smoke"],
				"One escape per rest   •   Requires an open path",
				g.has_turn() and g.odds() > 0
			)
		if g.engaged and g.hazard_ready():
			chip(
				Rect2(20, 265, 230, 40),
				"F   " + ("Slam gate" if g.depth == 1 else "Spring floor trap"),
				["hazard"],
				"The active hero operates it   •   Uses their action",
				g.choice()
			)
	else:
		art(Rect2(16, 16, 340, 56), Rect2(9, 8, 360, 60))
	party()
	if g.channel.has(1):
		aim_tile = g.channel[1].tile
	map_box()
	if aim_tile != null and g.tile in g.blast_area(aim_tile):
		label("Volley   /   All allies at risk", size.x - 234, size.y - 222, 16, RED, true)
	var mid = size.x * .5
	var text = "WASD   Move      Q / E   Turn      H   Guide"
	if g.expedition:
		text = g.hint()
	if g.engaged:
		text = "Enemy turn   •   %s" % g.entry_name(g.current)
		if g.active_hero() >= 0:
			text = "Keys 1–4 choose an action   •   Tab or click to target"
		turn_order()
		if g.round_no == 1:
			label(g.opener, mid, 48, 18, GOLD, true)
	if g.grace > 0:
		text = "Safe retreat   •   %.1f s" % g.grace
	elif g.notice > 0:
		text = g.message
	if tip and not g.enemy_side:
		text = tip
	if g.retarget >= 0:
		text = "Choose another target and complete, or cancel"
	if g.ally_pick and not tip:
		text = "%s   •   Click an ally or press 1–4   •   Esc cancels" % g.ally_pick.capitalize()
	var at = (size.x - 451) * .5
	label(text, at, size.y - (184 if g.engaged else 38), 18, PAPER, true)
	action_focus = focus_action
	focus_action = -1
	if g.done:
		overlay(
			g.done,
			[
				"Brine Cells   •   The bell encounter",
				"Breakwater recovered" if g.loot else "No treasure recovered",
				"R   Play again"
			]
		)
	if g.help:
		overlay(
			"Brine Cells",
			[
				"WASD   Step and strafe      Q / E   Turn      R   Turn around",
				"In combat the bar shows the active hero’s actions. Keys match its buttons.",
				"1   Attack     2   Skill     3   Cast     4 or Space   Defend     5   Switch weapon",
				"Holding a cast: 1 or Space releases, 2 cancels     •     Heals: 1–4 picks the ally",
				"Tab or click   Choose a target     •     Click two portraits to swap places",
				"Click a weapon name to switch sets   •   V  Enemy speed   •   B  Bestiary",
				"F   Use stairs, locks, loose walls   •   M   Map   •   P   Potion",
				"X   Disengage in combat or leave outside combat   •   F5   Save   •   F9   Load",
				"H or Esc   Close this guide"
			]
		)

	if g.expedition:
		if g.full_map:
			dungeon_map(true)
		if g.dialog:
			confirm_box()


func _gui_input(event):
	if g.page:
		return
	if (
		g.expedition
		and g.full_map
		and event is InputEventMouseButton
		and event.pressed
		and event.button_index == MOUSE_BUTTON_LEFT
	):
		var p = Vector2i(((event.position - size * .5) / 39.).round()) + Vector2i(7, 7)
		if g.seen.has(p):
			if g.state.pins.has(p):
				g.state.pins.erase(p)
			else:
				g.state.pins.append(p)
		return
	if (
		g.help
		or (g.expedition and (g.full_map or g.sheet))
		or g.done
		or not event is InputEventMouseButton
		or event.button_index != MOUSE_BUTTON_LEFT
		or not event.pressed
	):
		return
	for idx in range(hits.size() - 1, -1, -1):
		if not hits[idx][0].has_point(event.position):
			continue
		var cmd = hits[idx][1]
		if g.expedition and (g.dialog or g.home) and cmd[0] != "town":
			return
		match cmd[0]:
			"town":
				g.service(cmd[1])
			"target":
				g.select_target(cmd[1])
			"turn":
				g.move(0, cmd[1])
			"speed":
				g.speed = 1 if g.speed == 3 else g.speed + 1
			"press":
				g.press(cmd[1])
			"unpick":
				g.ally_pick = ""
			"flee":
				g.flee()
			"smoke":
				g.flee(true)
			"set":
				g.switch_set(cmd[1])
			"hazard":
				g.interact()
			"drink":
				g.drink()
			"study":
				g.study(cmd[1])
			"ally":
				g.pick_ally(cmd[1])
			"slot":
				if g.ally_pick:
					g.pick_ally(g.order[cmd[1]])
				elif selected < 0:
					selected = cmd[1]
				else:
					g.swap(selected, cmd[1])
					selected = -1
		return


func book():
	if g.page == "Battle log":
		var lines = g.history.slice(-12)
		lines.append("L   Close")
		overlay(g.page, lines)
		return
	var i = g.entry
	var data = g.journal.get(i, {})
	var c = size * .5
	draw_rect(Rect2(Vector2.ZERO, size), Color("09090cef"))
	panel(Rect2(c - Vector2(470, 270), Vector2(940, 540)))
	label("BESTIARY     /     %02d" % [i + 1], c.x, c.y - 218, 20, GOLD, true)
	if data:
		label(g.NAMES[i], c.x, c.y - 147, 34, PAPER, true)
		var image = g.Cells.portrait(i)
		if image:
			var dims = image.get_size()
			dims *= minf(270. / dims.x, 290. / dims.y)
			draw_texture_rect(image, Rect2(c + Vector2(-280, 24) - dims * .5, dims), false)
		var rows = ["Level %d     •     HP %d     •     Kills %d" % [i + 1, data.max, data.kills]]
		for pair in [
			["Habitat", "zones"], ["Abilities", "skills"], ["Traits", "traits"], ["Loot", "drops"]
		]:
			var list = data[pair[1]]
			rows.append(pair[0] + "    /    " + (", ".join(list) if list else "Unknown"))
		for j in rows.size():
			label(rows[j], c.x - 104, c.y - 84 + j * 46, 16, PAPER if j else CYAN)
		label(g.LORE[i] if data.kills else "Lore unknown", c.x - 104, c.y + 158, 17, GOLD)
	else:
		label("Undiscovered", c.x, c.y, 29, PAPER, true)
	label("← / →    Browse          B    Close", c.x, c.y + 228, 18, CYAN, true)


func town_button(r, title, cmd, desc = "", color = GOLD):
	panel(r, color)
	label(title, r.get_center().x, r.get_center().y + 7, 19, PAPER, true)
	button(r, ["town", cmd], desc)


func settlement():
	var frame = Vector2(1600, 900)
	var z = minf(size.x / frame.x, size.y / frame.y)
	var offset = (size - frame * z) * .5
	draw_rect(Rect2(Vector2.ZERO, size), DARK)
	draw_set_transform(offset, 0, Vector2(z, z))
	draw_texture_rect(TOWN, Rect2(Vector2.ZERO, frame), false)
	panel(Rect2(8, 8, 435, 60))
	label("Hearthwatch", 27, 48, 30)
	label("Day " + str(g.day), 336, 46, 21, GOLD)
	panel(Rect2(1158, 8, 436, 60))
	label(
		"Seed %d     •     %d gold     •     %d draughts" % [g.world_seed, g.gold, g.potions],
		1376,
		46,
		18,
		PAPER,
		true
	)
	var buildings = [
		[Rect2(145, 113, 577, 296), "swap", "Guild Hall   •   Swap Vera and Ash"],
		[Rect2(940, 166, 399, 344), "rest", "Inn   •   Free rest resets an unfinished dungeon"],
		[Rect2(102, 477, 460, 265), "recruit", "Tavern   •   Recruit Ash, a Ranger, for free"],
		[Rect2(1074, 535, 469, 206), "repair", "Blacksmith   •   Repair gear for %d gold" % g.wear]
	]
	for b in buildings:
		button(b[0], ["town", b[1]], b[2])
	town_button(Rect2(520, 15, 263, 45), "General Store   •   10g", "buy", "Buy a healing draught")
	town_button(
		Rect2(798, 15, 251, 45),
		"Infirmary   •   15g",
		"heal",
		"Restore the active party without resting"
	)
	panel(Rect2(524, 548, 552, 181))
	label(
		"BRINE CELLS     /     " + ("COMPLETE" if g.won else "FLOOR " + str(g.depth + 1)),
		800,
		581,
		19,
		CYAN,
		true
	)
	for i in 4:
		var pos = Vector2(544 + i * 130, 596)
		var uv = Vector2(1146 + i % 2 * 258, 625 + i / 2 * 150)
		art(
			Rect2(pos, Vector2(53, 60)),
			Rect2(uv, Vector2(104, 118)),
			Color(.6, 1, .83) if i == 1 and g.ranger else Color.WHITE
		)
		if i == 1 and g.ranger:
			draw_texture_rect(ASH, Rect2(pos, Vector2(53, 60)), false)
		label(g.HEROES[i], pos.x + 61, pos.y + 21, 16)
		label(
			str(g.hp[i]) + "/" + str(g.HP[i]), pos.x + 61, pos.y + 47, 15, CYAN if g.hp[i] else RED
		)
	label(
		(
			"Party Lv %d    •    %d XP    •    Fatigue %d%%    •    Gear %d%%"
			% [g.level, g.xp, g.fatigue, 100 - g.wear]
		),
		800,
		686,
		16,
		GOLD,
		true
	)
	var reserve = "Visit the Tavern to hire a reserve"
	if g.hired:
		reserve = (
			"Reserve   •   "
			+ ("Vera" if g.ranger else "Ash")
			+ "   /   "
			+ str(g.reserve_hp)
			+ " HP"
		)
	label(reserve, 800, 713, 16, PAPER, true)
	panel(Rect2(5, 793, 1590, 103))
	town_button(Rect2(22, 815, 194, 60), "New seed", "seed", "Start a new expedition")
	label(tip if tip else (g.message if g.notice > 0 else g.report), 764, 838, 20, PAPER, true)
	label(
		(
			"I   Party    /    F5   Save    /    F9   Load        •        "
			+ ("No relics yet" if not g.bag else ", ".join(g.bag))
		),
		764,
		872,
		16,
		GOLD,
		true
	)
	if g.won:
		town_button(Rect2(1288, 815, 278, 60), "New expedition", "seed")
	else:
		town_button(
			Rect2(1288, 815, 278, 60),
			"Return to dungeon" if g.floors else "Enter Brine Cells",
			"depart",
			"Enter   •   Depart with the active party",
			CYAN
		)
	draw_set_transform(Vector2.ZERO)
	# The settlement is authored against a fixed aspect ratio.
	for h in hits:
		h[0] = Rect2(offset + h[0].position * z, h[0].size * z)


func confirm_box():
	hits.clear()
	var lines = []
	match g.dialog:
		"leave":
			lines = [
				"Retreat to Hearthwatch?",
				"Keep loot and dungeon progress. Gain fatigue and gear wear.",
				"Return without resting to resume here."
			]
		"rest":
			lines = [
				"Rest at the Inn?",
				"Restore everyone. Regenerate both floors and reset enemies.",
				"Collected loot stays yours. Claimed rewards stay spent."
			]
		"seed":
			lines = [
				"Start a new expedition?",
				"Replace current progress. Type a seed or keep this one.",
				"Seed    " + g.seed_text + "▏"
			]
	overlay(lines[0], [lines[1], lines[2], "", ""])
	town_button(
		Rect2(size * .5 + Vector2(-230, 55), Vector2(210, 52)), "Cancel   •   Esc", "cancel"
	)
	town_button(
		Rect2(size * .5 + Vector2(20, 55), Vector2(210, 52)),
		"Confirm   •   Enter",
		"confirm",
		"",
		CYAN
	)


func dungeon_map(big):
	var scale_px = 39 if big else 13
	var c = size * .5 if big else Vector2(size.x - 126, 139)
	var span = scale_px * 15
	if big:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, .76))
		panel(Rect2(c - Vector2(450, 392), Vector2(900, 784)))
		label("F%d   /   " % (g.depth + 1) + g.TITLES[g.depth], c.x, c.y - 339, 28, GOLD, true)
		label(
			"▲ Up    ▼ Down    ◆ Treasure    K Key    P Plate    × Gate    • Enemy",
			c.x,
			c.y + 329,
			18,
			PAPER,
			true
		)
		label("Click a tile to mark it    /    M   Close map", c.x, c.y + 368, 18, CYAN, true)
	else:
		panel(Rect2(c - Vector2.ONE * (span / 2. + 9), Vector2.ONE * (span + 18)))
	var center = Vector2i(7, 7)
	var symbols = {
		"key": "K", "plate": "P", "door": "×", "up": "▲", "down": "▼", "chest": "◆", "secret": "◆"
	}
	for p in g.seen:
		var pt = c + Vector2(p - center) * scale_px
		draw_rect(
			Rect2(pt - Vector2.ONE * (scale_px * .5), Vector2.ONE * (scale_px - 1)), Color("79604b")
		)
		if g.state.pins.has(p):
			draw_rect(
				Rect2(pt - Vector2.ONE * scale_px * .48, Vector2.ONE * (scale_px - 1)),
				CYAN,
				false,
				2
			)
		var mark = g.state.marks.get(p, "")
		if mark and (mark != "secret" or g.state.secret):
			label(symbols[mark], pt.x, pt.y + (7 if big else 5), 22 if big else 13, GOLD, true)
	if aim_tile != null:
		for p in g.blast_area(aim_tile):
			var point = c + Vector2(p - center) * scale_px
			draw_rect(
				Rect2(point - Vector2.ONE * scale_px * .5, Vector2.ONE * scale_px),
				Color(1, .45, .1, .85)
			)
	for e in g.enemies:
		if e.hp > 0 and g.seen.has(e.tile) and e.tile.distance_to(g.tile) < 4:
			draw_circle(c + Vector2(e.tile - center) * scale_px, scale_px * .33, RED)
	var pt = c + Vector2(g.tile - center) * scale_px
	var d = Vector2(g.Cells.DIR[g.facing]) * scale_px * .57
	var side = d.rotated(PI / 2) * .7
	draw_colored_polygon([pt + d, pt - d + side, pt - d * .45, pt - d - side], CYAN)


func draw_sheet():
	var c = size * .5
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, .82))
	panel(Rect2(c - Vector2(527, 345), Vector2(1054, 690)))
	label("Expedition roster", c.x, c.y - 285, 32, GOLD, true)
	label(
		(
			"Party fatigue %d%%    •    Gear %d%%    •    %d draughts    •    %d gold"
			% [g.fatigue, 100 - g.wear, g.potions, g.gold]
		),
		c.x,
		c.y - 238,
		19,
		PAPER,
		true
	)
	for i in 4:
		var id = g.identity(i)
		var career = g.careers[id]
		var y = c.y - 196 + i * 78
		var idx = g.equipment[id]
		var st = g.stats(id)
		var r = Rect2(c.x - 490, y, 980, 69)
		panel(r, CYAN if i == g.focused else Color("855939"))
		label(
			(
				"%d   %s    /    %s    •    Lv %d    •    %d XP"
				% [i + 1, g.HEROES[i], g.CLASSES[id], 1 + career.xp / 100, career.xp]
			),
			c.x - 470,
			y + 26,
			19
		)
		label(
			(
				"Practice %d     Stress %d     Injury %d"
				% [career.practice, career.stress, career.injury]
			),
			c.x - 470,
			y + 52,
			16,
			GOLD
		)
		label("STR %d  DEX %d  CON %d  INT %d  WIS %d  CHA %d  LCK %d" % st, c.x - 38, y + 25, 15)
		label(item_name(idx), c.x - 38, y + 53, 17, CYAN)
	label(
		"Relics   /   " + ("None collected" if g.items.is_empty() else "      ".join(g.bag)),
		c.x,
		c.y + 163,
		20,
		GOLD,
		true
	)
	label(
		(
			"1–4   Select adventurer     •     "
			+ ("Equipment locked in combat" if g.engaged else "Enter   Cycle relics or unequip")
		),
		c.x,
		c.y + 233,
		19,
		PAPER,
		true
	)
	label("I   Close", c.x, c.y + 299, 19, CYAN, true)


func item_name(idx):
	if idx < 0:
		return "No relic"
	var item = g.items[idx]
	return "%s   +%d %s" % [item.name, item.power, "armor" if item.guard else "damage"]
