extends Control
const ASH = preload("res://assets/ash.png")
const TOWN = preload("res://concepts/hearthwatch.png")
const ART = preload("res://concepts/brine-cells.png")
const GOLD = Color("e7bf79")
const PAPER = Color("fff0ca")
const CYAN = Color("61f4ef")
const DARK = Color("101118f5")
const RED = Color("ef5350")
const VERBS = [
	"Axe • 21 melee",
	"Slash • 15 melee",
	"Bolt • 17 magic",
	"Smite • 12 magic",
	"Intercept • Guard allies for 4s",
	"Lunge • 35 melee",
	"Frost • Interrupt the bell + slow",
	"Mend • Heal lowest ally for 35"
]
var g
var font = SystemFont.new()
var hits = []
var selected = -1
var tip = ""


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


func party():
	var base = size - Vector2(490, 260)
	for slot in 4:
		var i = g.order[slot]
		var pos = base + Vector2(slot % 2 * 236, slot / 2 * 121)
		var uv = Vector2(1146 + i % 2 * 258, 625 + i / 2 * 150)
		var r = Rect2(pos, Vector2(233, 118))
		panel(r, CYAN if selected == slot else GOLD)
		var portrait = Rect2(pos + Vector2(7, 8), Vector2(94, 102))
		art(
			portrait, Rect2(uv, Vector2(104, 118)), Color.WHITE if g.hp[i] else Color(.35, .35, .35)
		)
		if i == 1 and g.ranger:
			draw_texture_rect(
				ASH, portrait, false, Color.WHITE if g.hp[i] else Color(.35, .35, .35)
			)
		button(portrait, ["slot", slot], "Select two portraits to swap positions")
		label(g.HEROES[i], pos.x + 109, pos.y + 27, 17)
		label(
			g.attack_type(i),
			pos.x + 183,
			pos.y + 26,
			12,
			CYAN if g.attack_type(i) in ["Ranged", "Spell"] else GOLD,
			true
		)
		label(str(i + 1), pos.x + 220, pos.y + 27, 15, GOLD)
		for j in 2:
			var bp = pos + Vector2(108, 34 + 17 * j)
			var n = g.hp[i] if j == 0 else int(g.energy[i])
			var total = g.HP[i] if j == 0 else 100
			var col = RED if j == 0 else (Color("72cf53") if i < 2 else Color("4da8ff"))
			draw_rect(Rect2(bp, Vector2(114, 13)), Color("302522"))
			draw_rect(Rect2(bp, Vector2(114. * n / total, 13)), col)
			label(str(n) + " / " + str(total), bp.x + 57, bp.y + 12, 12, PAPER, true)
		for j in 2:
			var a = i + 4 * j
			var rect = Rect2(pos + Vector2(109 + 59 * j, 70), Vector2(52, 40))
			var icon = (
				Rect2(uv + Vector2(192, 1), Vector2(54, 54))
				if not j
				else Rect2(500 + [3, 1, 0, 4][i] * 82, 836, 79, 79)
			)
			art(rect, icon)
			var reason = g.reach_error(a, g.target)
			if reason:
				draw_rect(rect, Color(0, 0, 0, .7))
				label("—", rect.get_center().x, rect.position.y + 26, 18, GOLD, true)
			elif g.cooldown[i] > 0:
				draw_rect(rect, Color(0, 0, 0, .66))
				label(
					"%.1f" % g.cooldown[i],
					rect.get_center().x,
					rect.position.y + 26,
					16,
					PAPER,
					true
				)
			if g.queue.has(i) and g.queue[i][0] == a:
				draw_rect(rect, CYAN, false, 3)
			button(
				rect,
				["act", a],
				(
					(reason if reason else action_tip(a))
					+ "   •   "
					+ ("Shift + " if j else "")
					+ str(i + 1)
				)
			)
		if g.hurt[i] > 0:
			draw_rect(r, RED, false, 5)
		if g.hp[i] <= 0:
			label("Fallen", pos.x + 54, pos.y + 70, 19, RED, true)
		if i == 0 and g.shield > 0:
			draw_rect(portrait, CYAN, false, 3)


func screen(pos):
	return g.cells.cam.unproject_position(pos) * size / get_viewport_rect().size


func enemies():
	for e in g.enemies:
		if not g.can_see(e) or g.cells.cam.is_position_behind(e.sprite.position):
			continue
		var ctr = screen(e.sprite.position)
		var half = ctr.y - screen(e.sprite.position + Vector3.UP * e.sprite.position.y).y
		var y = clamp(ctr.y - half - 23, 86, size.y - 310)
		var active = e == g.target
		var r = Rect2(ctr.x - 81, y, 162, 12)
		draw_rect(r.grow(3), Color.BLACK)
		draw_rect(r, Color("471b1d"))
		draw_rect(Rect2(r.position, Vector2(162. * e.hp / e.max, 12)), Color("d32c28"))
		draw_rect(r.grow(1), CYAN if active else GOLD, false, 2)
		label(g.NAMES[e.kind], ctr.x, y - 7, 18, CYAN if active else PAPER, true)
		if e.kind == 3:
			var status = (
				"EXPOSED   x2"
				if e.exposed > 0
				else ("HAMMER   •   GUARD!" if e.timer < 1.6 else "Armored")
			)
			label(status, ctr.x, y - 33, 18, CYAN if e.exposed > 0 else GOLD, true)
		if e.kind == 1 and e.awake and g.calling > 0 and g.engaged:
			label("Calling  %.1f" % g.calling, ctr.x, y - 33, 22, GOLD, true)
		var hitbox = Rect2(ctr.x - half, y - 28, 2 * half, 2 * half + 40)
		hits.append([hitbox, ["target", e]])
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
		label("M   Map   I   Party   X   Leave", 20, 173, 16)
	else:
		art(Rect2(16, 16, 340, 56), Rect2(9, 8, 360, 60))
	map_box()
	party()
	var mid = size.x * .5
	var b = Rect2(17, size.y - 79, 60, 60)
	art(b, Rect2(10, 850, 72, 72))
	button(b, ["pause"], "Space • Tactical pause")
	label("WASD  Move     Q / E  Turn     H  Help", 94, size.y - 53, 16)
	label("Tab  Target     1–4  Attack     Shift  Skill", 94, size.y - 26, 16, GOLD)
	var text = ""
	if not g.engaged:
		text = "Select a foe  •  Click a weapon to attack"
	if g.engaged and g.calling > 0:
		text = "Cast Frost on the Wickling to silence the bell"
	if g.cleared:
		text = (
			"X   Return home"
			+ ("   •   Breakwater acquired" if g.loot else "   •   Search beyond the arch")
		)
	if g.expedition:
		text = g.hint()
		if g.engaged:
			text = "Tab   •   Target a foe"
		if g.engaged and g.caller and g.caller.awake and g.calling > 0:
			text = "Cast Frost on the Wickling to silence the bell"
	if g.notice > 0:
		text = g.message
	if tip:
		text = tip
	if text:
		label(text, mid, size.y - 36, 20, PAPER, true)
	if g.paused:
		panel(Rect2(mid - 227, 19, 454, 66), CYAN)
		label("Tactical pause", mid, 49, 25, CYAN, true)
		label("Queue actions  •  Space to resume", mid, 72, 15, PAPER, true)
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
				"Space   Pause and queue one action per hero",
				"Backspace   Clear orders      Select two portraits to swap",
				"Silence the Wickling with Frost or face the Skitters.",
				"F   Use stairs, locks, loose walls   •   M   Map   •   P   Potion",
				"X   Retreat or extract   •   F5   Save   •   F9   Load",
				"H or Esc   Close this guide"
			]
		)

	if g.expedition:
		if g.full_map:
			dungeon_map(true)
		if g.dialog:
			confirm_box()


func _gui_input(event):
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
				g.target = cmd[1]
			"pause":
				g.pause_game()
			"act":
				g.act(cmd[1], g.target)
			"slot":
				if selected < 0:
					selected = cmd[1]
				else:
					g.swap(selected, cmd[1])
					selected = -1
		return


func action_tip(a):
	if g.attack_type(a) == "Fist":
		return "Unarmed • 4 melee"
	if g.attack_type(a) == "Spell":
		return "Ranged spell • " + VERBS[a]
	if g.ranger and a % 4 == 1:
		return "Arrow • 15 ranged" if a == 1 else "Pierce • 35 ranged"
	return VERBS[a]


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
				(
					"Combat escape also risks injury."
					if g.engaged
					else "Return without resting to resume here."
				)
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
