extends Control
const ASH = preload("res://assets/ash.png")
const TOWN = preload("res://concepts/hearthwatch.png")
const ART = preload("res://concepts/brine-cells.png")
const GOLD = Color("e7bf79")
const PAPER = Color("fff0ca")
const CYAN = Color("61f4ef")
const DARK = Color("101118f5")
const RED = Color("ef5350")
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
	draw_string_outline(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 4, Color("101012"))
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


func chip(r, text, cmd, desc, active = true, ink = GOLD):
	var hover = r.has_point(get_local_mouse_position())
	draw_rect(r, Color("304247") if hover and active else Color("211d20"))
	draw_rect(r, ink if active else Color("564b43"), false, 1)
	label(
		text, r.get_center().x, r.get_center().y + 5, 14, ink if active else Color("978a79"), true
	)
	if active:
		button(r, cmd, desc)
	elif hover:
		tip = desc


func command_bar(base):
	var p = base - Vector2(0, 84)
	panel(Rect2(p, Vector2(533, 80)), RED if g.enemy_side else GOLD)
	var side = "ENEMY TURN"
	if g.active_hero() >= 0:
		side = g.HEROES[g.active_hero()].to_upper() + "’S TURN"
	label(
		"ROUND %d    /    %s" % [g.round_no, side],
		p.x + 14,
		p.y + 25,
		16,
		RED if g.enemy_side else CYAN
	)
	var dirs = []
	for e in g.enemies.filter(g.adjacent):
		var dir = posmod(g.Cells.DIR.find(e.tile - g.tile) - g.facing, 4)
		var title = ["Front", "Right", "Rear", "Left"][dir]
		if not dirs.has(title):
			dirs.append(title)
	label("  ·  ".join(dirs), p.x + 351, p.y + 25, 14, GOLD, true)
	chip(
		Rect2(p + Vector2(476, 8), Vector2(45, 23)),
		"%d×" % g.speed,
		["speed"],
		"V   Enemy animation speed"
	)
	var x = p.x + 12
	for v in [[-1, "Left", 67], [2, "180°", 62], [1, "Right", 67]]:
		chip(
			Rect2(x, p.y + 36, v[2], 33),
			v[1],
			["turn", v[0]],
			"Turn the party   •   Uses the active hero’s action",
			g.has_turn()
		)
		x += v[2] + 5
	var odds = g.odds()
	chip(
		Rect2(x, p.y + 36, 123, 33),
		"Flee %d%%" % odds if odds else "Trapped",
		["flee"],
		"X   Attempt escape   •   Uses the active hero’s action" if odds else "No open retreat route",
		g.has_turn() and odds > 0
	)
	chip(
		Rect2(x + 129, p.y + 36, 168, 33),
		"End Turn",
		["end"],
		"Space   Active hero defends, or completes a pending cast",
		g.choice(),
		CYAN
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


func party():
	var base = size - Vector2(554, 313)
	if g.engaged:
		command_bar(base)
	for slot in 4:
		var i = g.order[slot]
		var p = base + Vector2(slot % 2 * 269, slot / 2 * 148)
		var uv = Vector2(1146 + i % 2 * 258, 625 + i / 2 * 150)
		var r = Rect2(p, Vector2(264, 143))
		var ready = g.available(i)
		var casting = g.channel.has(i)
		var color = Color("c9a4ff") if casting else (CYAN if ready else GOLD)
		panel(r, color if not g.engaged or casting or ready else Color("795d49"))
		if ready or selected == slot:
			draw_rect(r.grow(-2), PAPER if selected == slot else CYAN, false, 2)
		var portrait = Rect2(p + Vector2(8, 9), Vector2(76, 84))
		var tint = Color.WHITE if g.hp[i] else Color(.35, .35, .35)
		if i == 1 and g.ranger:
			draw_texture_rect(ASH, portrait, false, tint)
		else:
			art(portrait, Rect2(uv, Vector2(104, 118)), tint)
		button(
			portrait,
			["slot", slot],
			"Select two portraits to swap   •   In combat, the active hero swaps with a partner"
		)
		label(g.HEROES[i], p.x + 92, p.y + 25, 18, PAPER)
		label(str(i + 1), p.x + 244, p.y + 24, 14, GOLD, true)
		var state = g.attack_type(i)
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
		elif g.spent.has(i):
			state = "Spent"
		label(state, p.x + 198, p.y + 24, 13, color, true)
		for j in 3 if i >= 2 else 2:
			var bp = p + Vector2(92, 32 + j * 19)
			var n = [g.hp[i], g.energy[i], g.mana[i]][j]
			var total = [g.HP[i], g.max_energy(), 100][j]
			draw_rect(Rect2(bp, Vector2(163, 15)), Color("382629"))
			draw_rect(
				Rect2(bp, Vector2(163. * clampf(n / float(total), 0., 1.), 15)),
				[Color("ba3439"), Color("548434"), Color("2960ad")][j]
			)
			label(
				["HP", "STA", "MP"][j] + "    %d / %d" % [n, total],
				bp.x + 81,
				bp.y + 12,
				12,
				PAPER,
				true
			)
		if g.venom[i] > 0:
			label("Venom", p.x + 46, p.y + 25, 14, Color.GREEN_YELLOW, true)
		var set_name = "Set II" if g.alternate[g.identity(i)] else "Set I"
		chip(
			Rect2(p + Vector2(9, 99), Vector2(57, 34)),
			set_name,
			["set", i],
			(
				"Switch to "
				+ g.WEAPONS[g.identity(i)][int(not g.alternate[g.identity(i)])]
				+ "   •   Free once per turn"
			),
			(
				g.hp[i] > 0
				and (not g.engaged or (g.ready_for(i) and not g.switched.has(i) and not casting))
			)
		)
		if casting:
			chip(
				Rect2(p + Vector2(70, 99), Vector2(111, 34)),
				"Complete",
				["act", i],
				"Complete " + g.cast_name(i) + (" on " + g.HEROES[g.channel[i].ally] if i == 3 else ""),
				g.ready_for(i),
				color
			)
			chip(
				Rect2(p + Vector2(185, 99), Vector2(70, 34)),
				"Cancel",
				["cast", i],
				"Cancel without refunding the cost",
				g.ready_for(i)
			)
		else:
			for j in 2:
				var a = i + 4 * j
				var box = Rect2(p + Vector2(70 + 70 * j, 99), Vector2(66, 34))
				var reason = g.reach_error(a, g.target)
				var cd = int(g.cooldown[i]) if j else 0
				var title = g.ACT[a] if j else g.weapon(i)
				if a == 4:
					title = "Guard"
				if cd:
					title = "%d rd" % cd
				var desc = reason if reason else action_tip(a)
				chip(
					box,
					title,
					["act", a],
					desc,
					ready and not cd and not reason,
					CYAN if j else PAPER
				)
				if box.has_point(get_local_mouse_position()) and ready:
					focus_action = a
			chip(
				Rect2(p + Vector2(210, 99), Vector2(45, 34)),
				"Def",
				["def", i],
				"Defend  •  Mitigate damage until next turn and recover extra stamina",
				ready
			)
			var delay = g.cast_cd[g.identity(i)]
			if i >= 2:
				var cast_box = Rect2(p + Vector2(10, 67), Vector2(72, 23))
				chip(
					cast_box,
					"%d rd" % delay if delay else g.cast_name(i) + " " + str(g.charges[i]),
					["cast", i],
					"2 turns   •   28 MP   •   " + ("86 fire damage" if i == 2 else "Heal 60 on a chosen ally"),
					ready and g.charges[i] > 0 and delay <= 0,
					Color("debaff")
				)
			else:
				chip(
					Rect2(p + Vector2(92, 71), Vector2(78, 20)),
					"Study",
					["study", i],
					"Identify a resistance or vulnerability • 1 action",
					ready
				)
				chip(
					Rect2(p + Vector2(175, 71), Vector2(80, 20)),
					"%d rd" % delay if delay else g.cast_name(i),
					["cast", i],
					(
						"2 turns   •   24 stamina   •   "
						+ (
							"65 damage"
							if i == 0
							else "54 damage + splash   •   Allies in area lose 5 HP"
						)
					),
					ready and delay <= 0
				)
				if (
					ready
					and Rect2(p + Vector2(175, 71), Vector2(80, 20)).has_point(
						get_local_mouse_position()
					)
				):
					focus_action = i
					if i == 1 and g.valid(g.target):
						aim_tile = g.target.tile
		if g.channel.has(3) and g.channel[3].ally == i:
			draw_rect(Rect2(p + Vector2(90, 30), Vector2(167, 19)), Color("debaff"), false, 2)
		if g.ally_pick and g.ally_error(i, g.ally_pick == "mend") == "":
			draw_rect(r.grow(-1), Color.GREEN_YELLOW, false, 3)
			button(
				r,
				["ally", i],
				"%s %s   •   %d / %d HP" % [g.ally_pick.capitalize(), g.HEROES[i], g.hp[i], g.HP[i]]
			)
		if g.hurt[i] > 0:
			draw_rect(r, RED, false, 4)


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
		draw_rect(Rect2(r.position, Vector2(162. * e.hp / e.max, 12)), Color("d32c28"))
		draw_rect(r.grow(1), CYAN if active else GOLD, false, 2)
		var state = "Preparing…" if e.wind else ("Exposed" if e.exposed else "")
		if state:
			label(state, ctr.x, y - 8, 17, CYAN if e.exposed else GOLD, true)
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
	for n in g.notes:
		if g.cells.cam.is_position_behind(n[0]):
			continue
		var p = screen(n[0])
		var t = 1. - n[2] / .7
		var hue = [GOLD, Color.ORANGE, CYAN, Color.LAVENDER][n[3]]
		hue.a = maxf(0, 1 - t * 2)
		if n[4] in ["Spell", "Ranged"] and t < .28:
			var origin = Vector2(size.x * (.32 if n[3] == 2 else .66), size.y * .92)
			draw_line(origin.lerp(p, .25 + t * 2.6), p, hue, 3, true)
		for j in 13:
			var ray = Vector2.from_angle(j * TAU / 13 + n[3])
			draw_line(p + ray * (12 + t * 160), p + ray * (24 + t * 170), hue, 3.)
		label(
			str(n[1]),
			p.x + 40 * n[3] - 60,
			p.y - 100 + n[2] * 130,
			32,
			GOLD if n[3] < 2 else CYAN,
			true
		)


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
		draw_rect(Rect2(Vector2.ZERO, size), Color(.9, .05, .01, g.flash))
	enemies()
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
		label("Volley   /   All allies at risk", size.x - 290, size.y - 410, 16, RED, true)
	var mid = size.x * .5
	var text = "WASD   Move      Q / E   Turn      H   Guide"
	if g.expedition:
		text = g.hint()
	if g.engaged:
		text = "Enemy turn   •   %s" % g.entry_name(g.current)
		if g.active_hero() >= 0:
			text = "%s’s turn   •   Choose an action   •   Tab to target" % g.HEROES[g.active_hero()]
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
	var at = (size.x - 545) * .5
	label(text, at, size.y - 38, 18, PAPER, true)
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
				"WASD   Step and strafe      Q / E   Turn      Tab   Cycle target",
				"Select a foe. On a hero card, click left for attack or right for skill.",
				"1–4   Attack     Shift + 1–4   Guard, %s, Frost, Mend" % g.ACT[5],
				"Space   End turn     •     Unused actions defend or finish casting",
				"Click two portraits to swap     •     R   Turn around",
				"Set I / II   Switch weapon   •   V  Enemy speed   •   B  Bestiary",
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
			"end":
				g.end_turn()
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
			"def":
				g.defend(cmd[1])
			"study":
				g.study(cmd[1])
			"cast":
				g.start_cast(cmd[1])
			"act":
				g.act(cmd[1], g.target)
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


func action_tip(a):
	var i = a % 4
	if a < 4:
		var text = "%s   •   %s   •   %d STA" % [g.weapon(i), g.attack_type(a), g.cost(a)]
		if g.dual(i):
			text += "   •   Two strikes"
		if g.energy[i] < g.cost(a):
			text += "   •   Low stamina: reduced accuracy and damage"
		return text
	var text = [
		"Intercept attacks until Brom’s next turn",
		"Power strike",
		"Frost strike",
		"Heal 35 on a chosen ally"
	][i]
	if a == 6 and g.target and g.target.wind:
		text += "    Interrupt %d%%" % g.interrupt_odds(i, g.target)
	return text + "   •   %d " % g.cost(a) + ("MP" if i >= 2 else "STA")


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
