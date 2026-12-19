extends Node3D

const ATLAS = preload("res://assets/stone.png")
const SHEET = preload("res://assets/monsters.png")
const SIDE = 3.6
const HEIGHT = 4.6
var blocked = {}
var fixtures = {}
var floor_state = {}
var plan = [
	"#########",
	"###...###",
	"###.#.###",
	"#.......#",
	"#.##.##.#",
	"#.#...#.#",
	"#.......#",
	"###...###",
	"#########"
]
const DIR = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const AMBER = Color(1.0, 0.36, 0.07)
const SEA = Color(0.08, 0.87, 1.0)
var materials = []
var flames = []
var clock = 0.0
var cache
var frames = []
var lamp
var cam = Camera3D.new()


func walkable(p):
	return (
		not blocked.has(p)
		and p.y >= 0
		and p.y < plan.size()
		and p.x >= 0
		and p.x < plan[p.y].length()
		and plan[p.y][p.x] == "."
	)


func world(p):
	return Vector3(p.x * SIDE, 0, p.y * SIDE)


func block(parent, pos, dims, kind = 0):
	var obj = MeshInstance3D.new()
	var mesh = BoxMesh.new()
	mesh.size = dims
	mesh.material = materials[kind]
	obj.mesh = mesh
	parent.add_child(obj)
	obj.position = pos
	return obj


func anchor(pos, angle = 0.0):
	var obj = Node3D.new()
	add_child(obj)
	obj.position = pos
	obj.rotation.y = angle
	return obj


func light_at(pos, col, power, radius, shadows = false):
	var l = OmniLight3D.new()
	add_child(l)
	l.position = pos
	l.light_color = col
	l.light_energy = power
	l.light_specular = .27
	l.omni_range = radius
	l.shadow_enabled = shadows
	l.shadow_bias = .065
	l.omni_attenuation = 1.25
	return l


func torch(pos, angle):
	var a = anchor(pos, angle)
	block(a, Vector3.ZERO, Vector3(.35, .66, .14), 2)
	block(a, Vector3(0, -.15, .25), Vector3(.08, .11, .52), 4)
	block(a, Vector3(0, .05, .45), Vector3(.12, .56, .12), 3)
	for i in 3:
		block(a, Vector3(0, .25 + .08 * i, .45), Vector3(.22 + .05 * i, .06, .22 + .05 * i), 4)
	var l = light_at(a.to_global(Vector3(0, .7, .76)), AMBER, 5, 6.8, flames.size() < 2)
	var sparks = Node3D.new()
	a.add_child(sparks)
	sparks.position = Vector3(0, .42, .45)
	var fire = MeshInstance3D.new()
	fire.mesh = QuadMesh.new()
	fire.mesh.size = Vector2(.51, .84)
	fire.position.y = .36
	var fx = ShaderMaterial.new()
	fx.shader = preload("res://scripts/fire.gdshader")
	fire.material_override = fx
	sparks.add_child(fire)
	flames.append([l, sparks])
	ember(sparks.global_position)


func arch(pos, angle = 0.0):
	var a = anchor(pos, angle)
	for signum in [-1, 1]:
		var x = signum * 1.59
		block(a, Vector3(x, 1.25, 0), Vector3(.42, 2.5, .5))
		for y in [.2, 2.38]:
			block(a, Vector3(x, y, 0), Vector3(.62, .35, .66), 1)
			block(a, Vector3(x, y + .2, 0), Vector3(.58, .06, .6), 4)
		block(a, Vector3(x, 1.45, .26), Vector3(.36, .5, .05), 2)
	for i in 15:
		var t = PI * (i + .5) / 15
		var b = block(
			a,
			Vector3(1.64 * cos(t), 2.58 + 1.64 * sin(t), 0),
			Vector3(.53, .38, .53),
			1 if i != 7 else 2
		)
		b.rotation.z = t


func _ready():
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("092434")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("99bde6")
	env.ambient_light_energy = .31
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = .82
	env.ssr_enabled = true
	env.ssao_enabled = true
	env.glow_enabled = true
	env.glow_intensity = .89
	env.glow_bloom = .016
	env.fog_enabled = true
	env.fog_light_color = Color("227589")
	env.fog_density = .011
	cam.environment = env
	cam.fov = 62
	add_child(cam)
	cam.current = true
	lamp = light_at(Vector3.ZERO, Color("b7dbff"), 1.0, 6)
	for row in 9:
		frames.append([])
		for col in 3:
			frames[row].append(portrait(row, col))
	var place = floor_state.get("arena", "")
	if place in ["Fog Buoy", "Stranded Crew"]:
		env.fog_enabled = false
		env.glow_enabled = false
		var scene = Sprite3D.new()
		scene.texture = preload("res://assets/fog_buoy.png") if place == "Fog Buoy" else preload("res://assets/stranded_crew.png")
		scene.position.z = -12.
		scene.pixel_size = 24.6 * tan(deg_to_rad(cam.fov / 2)) / scene.texture.get_height()
		cam.add_child(scene)
		return
	var img = ATLAS.get_image()
	if img.is_compressed():
		img.decompress()
	var w = img.get_width() / 2
	for i in 6:
		var m = StandardMaterial3D.new()
		if i < 4:
			var part = img.get_region(Rect2i(i % 2 * w, i / 2 * w, w, w))
			part.resize(256, 256)
			part.generate_mipmaps()
			m.albedo_texture = ImageTexture.create_from_image(part)
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
			m.roughness = .46 if i == 1 else .76
			if i == 1:
				m.albedo_color = Color("9cacc5")
		elif i == 4:
			m.albedo_color = Color("231c20")
			m.roughness = .26
			m.metallic = .6
		else:
			m.emission_enabled = true
			m.emission = AMBER
			m.emission_energy_multiplier = 3.8
		materials.append(m)
	for y in plan.size():
		for x in plan[y].length():
			var tile = Vector2i(x, y)
			if not walkable(tile):
				continue
			var c = world(tile)
			block(self, c - Vector3.UP * .1, Vector3(SIDE, .2, SIDE), 1)
			block(self, c + Vector3.UP * (HEIGHT + .1), Vector3(SIDE, .2, SIDE))
			for d in DIR:
				if walkable(tile + d):
					continue
				var edge = c + world(d) * .5
				var a = anchor(edge, -DIR.find(d) * PI / 2)
				block(a, Vector3(0, 2.3, -.1), Vector3(SIDE, HEIGHT, .2))
				for h in [.13, 4.36]:
					block(a, Vector3(0, h, .06), Vector3(SIDE, .25, .22), 1)
				if (x * 3 + y) % 5 == 0:
					block(a, Vector3(0, 2, .12), Vector3(1.35, 1.35, .2), 2)
	if floor_state:
		decorate()
	else:
		bell_chamber()


static func portrait(row, col = 0):
	if row >= 4:
		row = [1, 0, 1, 0, 3][row - 4]
	var texture = AtlasTexture.new()
	if row == 3:
		var sheet = preload("res://assets/gaoler.png")
		var frame_width = sheet.get_width() / 3
		texture.atlas = sheet
		texture.region = Rect2(frame_width * col, 0, frame_width, sheet.get_height())
	else:
		var edges = [0, 418, 739, 1024]
		texture.atlas = SHEET
		texture.region = Rect2(col * 512, edges[row], 512, edges[row + 1] - edges[row])
	return texture


func bell_chamber():
	var left = world(Vector2i(3, 5)) + Vector3(.51, 0, -.22)
	column(left)
	torch(left + Vector3(0, 2.01, .39), 0)
	column(world(Vector2i(5, 5)) + Vector3(-.51, 0, -.22))
	hang(world(Vector2i(5, 5)) + Vector3(-1.23, 4.6, -.36))
	hang(world(Vector2i(3, 5)) + Vector3(1.35, 4.6, -.36))
	salt(world(Vector2i(4, 4)) + Vector3(1.35, 0, 0))
	torch(world(Vector2i(5, 5)) + Vector3(-.51, 1.49, .17), 0)
	torch(world(Vector2i(1, 4)) + Vector3(-1.8, 1.4, 0), PI / 2)
	torch(world(Vector2i(7, 3)) + Vector3(0, 1.48, -1.8), 0)
	torch(world(Vector2i(4, 7)) + Vector3(0, 1.5, 1.8), PI)
	for y in [1, 3, 4, 6]:
		light_at(world(Vector2i(4, y)) + Vector3.UP * 2.5, SEA, 1.55 if y != 4 else 4.8, 7)
	for p in [Vector2i(4, 5), Vector2i(4, 4), Vector2i(4, 7)]:
		arch(world(p) - Vector3(0, 0, 1.8))
	for x in [2, 6]:
		for y in [3, 6]:
			arch(world(Vector2i(x, y)), PI / 2)
	for x in [3, 5]:
		var pos = world(Vector2i(x, 5)) - Vector3(0, 0, 1.58)
		for i in 7:
			block(self, pos + Vector3((i - 3) * .46, 2.3, 0), Vector3(.12, 4.6, .12), 4)
		for h in [.53, 2.9, 3.3]:
			block(self, pos + Vector3(0, h, 0), Vector3(3.56, .12, .14), 4)
	cache = anchor(world(Vector2i(4, 3)))
	block(cache, Vector3(0, .42, 0), Vector3(1.45, .84, .85), 3)
	block(cache, Vector3(0, .47, .44), Vector3(.45, .45, .05), 2)
	for x in [-.56, .56]:
		block(cache, Vector3(x, .43, 0), Vector3(.095, .88, .9), 4)
	light_at(cache.position + Vector3.UP * 1.1, AMBER, 2, 3)


func monster(kind, at):
	var s = Sprite3D.new()
	add_child(s)
	s.texture = frames[kind][0]
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.pixel_size = [.00645, .0052, .0045, 3.25 / s.texture.get_height(), .009, .0077, .007, .008, 3.6 / s.texture.get_height()][kind]
	s.position = at + Vector3.UP * s.texture.get_height() * s.pixel_size * .5
	var shadow = MeshInstance3D.new()
	var m = SphereMesh.new()
	m.radius = 1.0
	m.height = .024
	var dark = StandardMaterial3D.new()
	dark.albedo_color = Color(0, 0, 0, .77)
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material = dark
	shadow.mesh = m
	s.add_child(shadow)
	shadow.position.y = .01 - s.position.y
	shadow.scale = Vector3(1.25 if kind == 0 else .7, 1, .56)
	return s


func animate(delta):
	clock += delta
	lamp.position = cam.position
	for pair in flames:
		var t = clock * 12 + pair[0].position.x
		pair[0].light_energy = 5 + .5 * sin(t) + .33 * sin(t * 2.7)
		pair[1].scale.y = 1 + .19 * sin(t * 1.8)
		pair[1].rotation.z = .13 * cos(t)


func salt(pos):
	var crystal = StandardMaterial3D.new()
	crystal.albedo_color = Color("9dc4dc")
	crystal.emission_enabled = true
	crystal.emission = Color("134459")
	crystal.emission_energy_multiplier = .33
	for i in 16:
		var b = MeshInstance3D.new()
		var m = CylinderMesh.new()
		m.radial_segments = 5
		m.top_radius = 0
		m.bottom_radius = randf_range(.04, .17)
		m.height = randf_range(.16, .76)
		m.material = crystal
		b.mesh = m
		add_child(b)
		b.position = pos + Vector3(randf_range(-.42, .42), m.height * .34, randf_range(-.28, .28))
		b.rotation.z = randf_range(-.5, .5)


func column(pos):
	var p = anchor(pos)
	for i in 6:
		block(p, Vector3(0, i * .77 + .385, 0), Vector3(.76, .766, .76), 1)
	for h in [.3, .72, 3.45, 3.8, 4.35]:
		block(p, Vector3(0, h, 0), Vector3(1.04, .24, 1.04), 0)
		block(p, Vector3(0, h + .135, 0), Vector3(1.05, .055, 1.05), 4)
	block(p, Vector3(0, 2.25, .391), Vector3(.69, .75, .06), 2)
	salt(pos + Vector3(0, 0, .53))


func hang(pos):
	var chain = anchor(pos)
	for i in 10:
		var b = MeshInstance3D.new()
		var m = TorusMesh.new()
		m.rings = 10
		m.ring_segments = 6
		m.inner_radius = .056
		m.outer_radius = .103
		m.material = materials[4]
		b.mesh = m
		chain.add_child(b)
		b.rotation = Vector3(PI / 2, i * PI / 2 + .24, 0)
		b.scale.z = 1.55
		b.position.y = -.21 * i


func ember(pos):
	var node = CPUParticles3D.new()
	add_child(node)
	node.position = pos
	node.amount = 24
	node.lifetime = 1.35
	node.gravity = Vector3(0, .85, 0)
	node.direction = Vector3.UP
	node.initial_velocity_min = .25
	node.initial_velocity_max = .8
	node.spread = 32
	var m = BoxMesh.new()
	m.size = Vector3(.022, .045, .022)
	m.material = materials[5]
	node.mesh = m


# Bronze bells over the approach swing before the Diver's front-row sweep.
var tide_bells = []


func tide_bell(pos):
	var pivot = anchor(pos)
	tide_bells.append(pivot)
	var bronze = StandardMaterial3D.new()
	bronze.albedo_color = Color("cb884c")
	bronze.metallic = .58
	bronze.roughness = .34
	var y = 0.
	for section in [[.1, .1, .3], [.18, .46, .22], [.46, .52, .66], [.52, .75, .32], [.77, .77, .09], [.12, .12, .25]]:
		var part = MeshInstance3D.new()
		var mesh = CylinderMesh.new()
		mesh.top_radius = section[0]
		mesh.bottom_radius = section[1]
		mesh.height = section[2]
		mesh.radial_segments = 16
		mesh.material = bronze
		part.mesh = mesh
		pivot.add_child(part)
		part.position.y = -y - section[2] * .5
		y += section[2]
	light_at(pos + Vector3.DOWN * 2.2, AMBER, 3., 4.)


func bell_warning(wind):
	for bell in tide_bells:
		bell.rotation.z = .5 * sin(clock * 5.) if wind else .035 * sin(clock * 1.3)


func decorate():
	var depth = floor_state.level
	var beacon = floor_state.get("beacon", false)
	var place = floor_state.get("arena", "")
	if place:
		var hue = {"Pump House": Color("59f4bd"), "Glass Kiln": Color("ff5820"),
			"Salt Vault": Color("a4cfff"), "The Tide Bell": Color("26d2ff")}[place]
		materials[5].emission = hue
		for y in [4, 7, 10, 12]:
			light_at(world(Vector2i(7, y)) + Vector3.UP * 2.5, hue, 5, 9)
		for side in [-1, 1]:
			for y in range(2, 13):
				var at = world(Vector2i(7, y)) + Vector3(side * 1.56, 0, 0)
				match place:
					"Pump House":
						for h in [.32, 3.8]:
							block(self, at + Vector3.UP * h, Vector3(.25, .25, SIDE), 4)
					"Glass Kiln":
						block(self, at, Vector3(.22, .1, SIDE), 5)
					"Salt Vault":
						if y % 2 == 0:
							salt(at)
					"The Tide Bell":
						if y in [4, 7, 10]:
							tide_bell(at + Vector3.UP * 4.6)
		if place == "The Tide Bell":
			var water = StandardMaterial3D.new()
			water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			water.albedo_color = Color(.02, .34, .44, .46)
			water.roughness = .12
			block(self, world(Vector2i(7, 7)) + Vector3.UP * .06, Vector3(14 * SIDE, .02, 14 * SIDE), 1).material_override = water
	var designed = floor_state.get("boss", depth == 2 and not floor_state.has("start"))
	if not designed:
		var pos = world(floor_state.get("start", Vector2i(7, 13)) + Vector2i.UP)
		arch(pos)
		for x in [-1.6, 1.6]:
			torch(pos + Vector3(x, 1.64, .23), 0)
			salt(pos + Vector3(x, 0, .26))
			hang(pos + Vector3(x * .77, 4.6, -.15))
	for y in plan.size():
		for x in plan[y].length():
			var p = Vector2i(x, y)
			if not walkable(p):
				continue
			var pos = world(p)
			if (x + 2 * y) % 7 == 0:
				light_at(pos + Vector3.UP * 2.8, AMBER if beacon else SEA, 2.5, 8)
			if (x * 3 + y) % 8 == 0 or (y == 11 and x == 7):
				for i in 4:
					if not walkable(p + DIR[i]):
						torch(pos + world(DIR[i]) * .5 + Vector3.UP * 1.5, -i * PI / 2)
						break
			if (x + 2 * y) % 11 == 3 and not walkable(p + Vector2i.LEFT):
				salt(pos + Vector3(-1.35, 0, .5))
			if (
				not walkable(p + Vector2i.LEFT)
				and not walkable(p + Vector2i.RIGHT)
				and walkable(p + Vector2i.UP)
				and y % 3 == 0
			):
				arch(pos)
	if designed and not place:
		for x in [6, 8]:
			for y in [3, 5]:
				var c = world(Vector2i(x, y))
				for side in [-1, 1]:
					hang(c + Vector3(side * 1.95, 4.6, 1.75))
				torch(c + Vector3(0, 1.6, 1.8), 0)
		light_at(world(Vector2i(7, 5)) + Vector3.UP * 3, AMBER, 6, 8)
		arch(world(Vector2i(7, 7)))
		block(self, world(Vector2i(7, 1)) + Vector3(0, 2, -1.64), Vector3(3, 3, .2), 2)
	for p in floor_state.marks:
		var kind = floor_state.marks[p]
		var a = anchor(world(p))
		fixtures[p] = a
		if kind == "secret":
			if not floor_state.secret:
				blocked[p] = true
				var signum = 1 if p.x == 0 else -1
				block(a, Vector3(signum * 1.75, 2.3, 0), Vector3(.1, 4.6, 3.6))
				block(a, Vector3(signum * 1.83, 1.48, 0), Vector3(.08, .32, .32), 2)
				continue
			kind = "chest"
		match kind:
			"up", "down":
				a.rotation.y = PI if kind == "up" else 0.
				var ascending = (kind == "up") != beacon
				for i in 8:
					var h = .08 + .14 * (i if ascending else 7 - i)
					block(a, Vector3(0, h / 2, -.4 - i * .18), Vector3(2.6, h, .18), 1)
				block(a, Vector3(0, 2.3, -1.7), Vector3(2, 1.95, .12), 2)
				stamp(a, "ASCEND" if ascending else "DESCEND", 2.12)
			"key":
				block(a, Vector3(0, .5, 0), Vector3(.75, 1, .75), 1)
				block(a, Vector3(0, 1.35, 0), Vector3(.085, .64, .09), 5)
				block(a, Vector3(.1, 1.1, 0), Vector3(.2, .1, .1), 5)
				var ring = MeshInstance3D.new()
				var m = TorusMesh.new()
				m.inner_radius = .11
				m.outer_radius = .19
				m.material = materials[5]
				ring.mesh = m
				a.add_child(ring)
				ring.rotation.x = PI / 2
				ring.position.y = 1.8
				stamp(a, "BRASS KEY", 2.4)
			"plate":
				block(a, Vector3.UP * .05, Vector3(2.3, .1, 2.3), 2)
				stamp(a, "PRESSURE PLATE", .8)
			"chest":
				block(a, Vector3.UP * .46, Vector3(1.44, .92, .9), 3)
				for x in [-.56, .56]:
					block(a, Vector3(x, .47, 0), Vector3(.09, .95, .94), 4)
				block(a, Vector3.UP * .62, Vector3(1.5, .07, .94), 5)
				stamp(a, "TREASURE", 1.45)
			"door":
				blocked[p] = true
				block(a, Vector3(0, 2.28, 1.6), Vector3(3.6, 4.56, .28), 3)
				block(a, Vector3(0, 1.6, 1.76), Vector3(1.2, 1.2, .05), 2)
				for y in [.3, 2.8, 3.95]:
					block(a, Vector3(0, y, 1.78), Vector3(3.6, .16, .09), 4)
				stamp(a, "SHUTTER" if beacon else ("KEY REQUIRED" if depth == 0 else "SEALED"), 2.5, 1.84)
		a.add_child(_glow(AMBER if kind in ["chest", "key", "door"] else SEA))


func _glow(col):
	var light = OmniLight3D.new()
	light.light_color = col
	light.light_energy = 2.8
	light.omni_range = 4
	light.position = Vector3(0, 1.8, .9)
	return light


func stamp(a, caption, h, z = 0.):
	var text = Label3D.new()
	a.add_child(text)
	text.text = caption
	text.position = Vector3(0, h, z)
	text.font_size = 46
	text.pixel_size = .005
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text.modulate = Color("ffe5a1")
