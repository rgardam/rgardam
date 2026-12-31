class_name WorldView extends Node2D
## Draws the simulation: ground once, then people, cars, light and debris every frame.

const TILE_NAMES := ["road", "road2", "laneh", "lanev", "pave", "lot", "sand", "sea", "sea2", "wall", "fence_h", "fence_v", "crate", "yard", "cross_h", "shore"]
const TILES := preload("res://art/tiles.png")
const CHET := preload("res://art/chet.png")
const CARS := preload("res://art/cars.png")
const TURRET := preload("res://art/turret.png")
const REEL := preload("res://art/reel.png")
const PALM := preload("res://art/palm.png")
const GLOW := preload("res://art/glow.png")
const BEAM := preload("res://art/beam.png")
const SETS := {"bank": preload("res://art/bank.png"), "hotel": preload("res://art/hotel.png"), "diner": preload("res://art/diner.png"), "cinema": preload("res://art/cinema.png"), "trailer": preload("res://art/trailer.png")}
const NEON := {"bank": Color("ffd75e"), "hotel": Color("2de2d0"), "diner": Color("ff4f8b"), "cinema": Color("ffc890"), "trailer": Color("ff9a3c")}
const MARK_COLORS := [Color("ff9a3c"), Color("35b7e8")]
const SUITS := [Color("2fc4b2"), Color("ff6fa3"), Color("ffc94d"), Color("8f7bff"), Color("7edc6a"), Color("ff7a45")]
const INK := Color("1d1433")

var sim: Sim
var clock := 0.0
var bits: Array = []        # [pos, vel, life, colour, size]
var skids: Array = []
var lights := Node2D.new()
var tops := Node2D.new()
var ground := Node2D.new()

func _init(s: Sim) -> void: sim = s

func _ready() -> void:
	ground.z_index = -1; ground.draw.connect(_draw_ground); add_child(ground)
	var add := CanvasItemMaterial.new(); add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	lights.material = add; lights.draw.connect(_draw_lights); add_child(lights)
	tops.draw.connect(_draw_tops); add_child(tops)

func _process(dt: float) -> void:
	clock += dt
	for b in bits: b[0] += b[1] * dt; b[1] *= exp(-3.0 * dt); b[2] -= dt
	bits = bits.filter(func(b): return b[2] > 0.0)
	for k in sim.cars:
		if k.skid and not sim.over:
			for side in [-5.0, 5.0]: skids.append(k.pos + Vector2(-9, side).rotated(k.ang))
		if k.wreck and randf() < 0.3: bits.append([k.pos, Vector2(randf_range(-8, 8), -22), 1.1, Color("6a5a78"), 3])
	if skids.size() > 500: skids = skids.slice(skids.size() - 500)
	queue_redraw(); lights.queue_redraw(); tops.queue_redraw()

func burst(at: Vector2, n: int, speed: float, cols: Array, life := 0.5) -> void:
	for i in n: bits.append([at, Vector2.from_angle(randf() * TAU) * randf_range(0.2, 1.0) * speed, randf_range(0.4, 1.0) * life, cols.pick_random(), randi_range(1, 3)])

func _draw_ground() -> void:
	for y in Level.H:
		for x in Level.W:
			ground.draw_texture_rect_region(TILES, Rect2(x * 16, y * 16, 16, 16), Rect2(TILE_NAMES.find(sim.level.tiles[y * Level.W + x]) * 16, 0, 16, 16))
	for b in sim.level.buildings:
		var tex: Texture2D = SETS[b[0]]
		ground.draw_rect(Rect2(Vector2(b[1]) * 16 + Vector2(5, 6), tex.get_size()), Color(INK, 0.45))
		ground.draw_texture(tex, Vector2(b[1]) * 16)

func _sprite(tex: Texture2D, src: Rect2, at: Vector2, ang: float, tint := Color.WHITE, k := 1.0) -> void:
	draw_set_transform(at.round(), ang, Vector2(k, k))
	draw_texture_rect_region(tex, Rect2(-src.size / 2, src.size), src, tint)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	for i in 2:                                   # taped marks and their gates
		var m: Vector2 = Level.MARKS[i]
		var col: Color = MARK_COLORS[i]
		var held := sim.mark_held(i)
		draw_rect(Rect2(m - Vector2(12, 12), Vector2(24, 24)), Color(col, 0.55 if held else 0.22))
		draw_rect(Rect2(m - Vector2(12, 12), Vector2(24, 24)), col, false, 1.0)
		draw_line(m - Vector2(7, 7), m + Vector2(7, 7), col, 3.0); draw_line(m + Vector2(-7, 7), m + Vector2(7, -7), col, 3.0)
		var g := Rect2(Vector2(Level.GATES[i].position) * 16, Vector2(Level.GATES[i].size) * 16)
		var tall := g.size.y > g.size.x
		var n := 1.0 if not sim.gate_open[i] else 0.12
		if tall:
			for half in [Rect2(g.position + Vector2(5, 0), Vector2(6, g.size.y / 2 * n)), Rect2(g.position + Vector2(5, g.size.y * (1 - n / 2)), Vector2(6, g.size.y / 2 * n))]:
				draw_rect(half, INK); draw_rect(half.grow_individual(-1, 0, -1, 0), col)
		else:
			for half in [Rect2(g.position + Vector2(0, 5), Vector2(g.size.x / 2 * n, 6)), Rect2(g.position + Vector2(g.size.x * (1 - n / 2), 5), Vector2(g.size.x / 2 * n, 6))]:
				draw_rect(half, INK); draw_rect(half.grow_individual(0, -1, 0, -1), col)
	var e := Level.EXIT
	for i in 6:
		for j in 2: draw_rect(Rect2(e.position + Vector2(i * 16, j * 8 + 4), Vector2(16, 8)), Color("ffeed6") if (i + j) % 2 else INK)
	for s in skids: draw_rect(Rect2(s.round(), Vector2(2, 2)), Color(INK, 0.4))
	for c in sim.chets:
		if c.state == Sim.S.DEAD: _sprite(CHET, Rect2(64, c.idx % 6 * 16, 16, 16), c.pos, c.ang)
	if sim.reel_holder < 0: _sprite(REEL, Rect2(0, 0, 16, 16), sim.reel_pos + Vector2(0, roundf(sin(clock * 4.0) * 1.5)), 0.0)
	for c in sim.chets:
		if c.state != Sim.S.DEAD and c.car < 0: _draw_chet(c)
	for i in sim.cars.size():
		var k := sim.cars[i]
		_car(k.pos, k.ang, 5 if k.wreck else i)
		if k.driver >= 0 and not k.wreck: _sprite(CHET, Rect2(3, sim.chets[k.driver].idx % 6 * 16 + 4, 9, 8), k.pos + Vector2(0, -3).rotated(k.ang), k.ang)
	for i in sim.traffic.size(): _car(sim.traffic[i][0], sim.traffic[i][1], 3 + i % 2)
	_sprite(TURRET, Rect2(0, 0, 24, 24), Level.TURRET, 0.0)
	_sprite(TURRET, Rect2(24, 0, 24, 24), Level.TURRET, sim.turret_ang)
	for b in sim.bolts: draw_line(b[0] - b[1] * 0.03, b[0], Color("ffeed6"), 2.0)
	for b in bits: draw_rect(Rect2(b[0].round(), Vector2(b[4], b[4])), b[3])

func _draw_chet(c: Sim.Chet) -> void:
	var fr := 0
	var ang := c.ang
	if c.roll > 0: fr = 3; ang += c.roll * 0.5
	elif c.vel.length() > 5.0: fr = [0, 1, 0, 2][int(c.walk / 7.0) % 4]
	var lift := c.z - sim.floor_at(c.pos, c.z)
	draw_circle(c.pos + Vector2(2 + lift * 0.5, 3 + lift * 0.5), 5.0, Color(INK, 0.4))
	if c == sim.player(): draw_arc(c.pos, 11.0, 0, TAU, 20, Color(1, 1, 1, 0.55), 1.0)
	_sprite(CHET, Rect2(fr * 16, c.idx % 6 * 16, 16, 16), c.pos, ang, Color(3, 3, 3) if c.flash > 0 else Color.WHITE)
	if sim.reel_holder == c.idx: _sprite(REEL, Rect2(0, 0, 16, 16), c.pos + Vector2(0, -13), 0.0, Color.WHITE, 0.75)

func _car(at: Vector2, ang: float, row: int) -> void:
	_sprite(CARS, Rect2(0, row * 16, 32, 16), at + Vector2(3, 4), ang, Color(0.1, 0.05, 0.2, 0.45))
	_sprite(CARS, Rect2(0, row * 16, 32, 16), at, ang)

func _glow(at: Vector2, r: float, col: Color) -> void: lights.draw_texture_rect(GLOW, Rect2(at - Vector2(r, r), Vector2(r, r) * 2), false, col)

func _beam(at: Vector2, ang: float, col: Color, k := Vector2.ONE) -> void:
	lights.draw_set_transform(at, ang, k)
	lights.draw_texture(BEAM, Vector2(0, -32), col)
	lights.draw_set_transform(Vector2.ZERO)

func _draw_lights() -> void:
	for b in sim.level.buildings:
		var s: Vector2 = SETS[b[0]].get_size()
		var flick := 0.9 if b[0] != "diner" or fmod(clock, 3.1) > 0.12 else 0.3
		_glow(Vector2(b[1]) * 16 + Vector2(s.x / 2, s.y - 8), 46, Color(NEON[b[0]], 0.33 * flick))
	for i in 2: _glow(Level.MARKS[i], 26 + sin(clock * 3.0) * 3, Color(MARK_COLORS[i], 0.5 if sim.mark_held(i) else 0.25))
	_glow(sim.reel_pos, 24, Color("ffd75e", 0.45))
	for k in sim.cars:
		if k.driver >= 0: _beam(k.pos + Vector2(13, 0).rotated(k.ang), k.ang, Color("ffe9b0", 0.55))
	for t in sim.traffic: _beam(t[0] + Vector2(13, 0).rotated(t[1]), t[1], Color("ffe9b0", 0.4))
	var hot := sim.turret_target >= 0
	_beam(Level.TURRET + Vector2(8, 0).rotated(sim.turret_ang), sim.turret_ang, Color("ff5a4a", 0.9) if hot else Color("fff0b0", 0.6), Vector2(1.45, 1.1))
	for b in sim.bolts: _glow(b[0], 10, Color("ff7a5a", 0.9))

func _draw_tops() -> void:
	for i in sim.level.palms.size():
		var p: Vector2 = sim.level.palms[i] * 16
		tops.draw_set_transform(p + Vector2(5, 7), i * 1.3, Vector2.ONE); tops.draw_texture(PALM, Vector2(-24, -24), Color(INK, 0.3))
		tops.draw_set_transform(p + Vector2(sin(clock + i) * 1.0, 0).round(), i * 1.3, Vector2.ONE); tops.draw_texture(PALM, Vector2(-24, -24))
	tops.draw_set_transform(Vector2.ZERO)
	for c in sim.chets:
		if c == sim.player(): continue
		var tag := "%d" % (c.idx + 1)
		if c.state == Sim.S.CONFUSED: tag = "?"
		PixelFont.write(tops, c.pos + Vector2(0, -16), tag, SUITS[c.idx % 6], 1, true)
