class_name SideView extends Control
## The dolly camera. It looks north from Chet's lane: x runs across, height runs
## up, and everything behind the lane steps back a little toward the horizon.

const DEPTH := 0.32
const FAR := 13                                  # lanes drawn behind Chet
const CHET := preload("res://art/chet_side.png")
const CARS := preload("res://art/cars_side.png")
const PALM := preload("res://art/palm_side.png")
const TURRET := preload("res://art/turret_side.png")
const SKY := preload("res://art/sky.png")
const FLOOR := {"road": Color("40355c"), "road2": Color("40355c"), "laneh": Color("4c4068"), "lanev": Color("4c4068"), "cross_h": Color("8d7da6"), "pave": Color("7a6796"), "lot": Color("66587c"), "yard": Color("554a78"), "sand": Color("e0a07c"), "shore": Color("e0a07c"), "sea": Color("1f5a80"), "sea2": Color("2a7298")}
const ROOF := {"bank": Color("7d86b8"), "hotel": Color("b8627e"), "diner": Color("4fa39a"), "cinema": Color("d98457"), "trailer": Color("ffeed6")}
const DUSK := Color("6f2a70")
const INK := Color("1d1433")

var sim: Sim
var top: WorldView
var fold := 1.0
var cam_x := 0.0

func _init(s: Sim, t: WorldView) -> void: sim = s; top = t

func _process(_dt: float) -> void: queue_redraw()

func ground_y() -> float: return roundf(size.y * 0.8)

## Screen position of a world point at a height.
func at(p: Vector2, z := 0.0) -> Vector2:
	return Vector2(p.x - cam_x, ground_y() - z - (sim.player().pos.y - p.y) * DEPTH).round()

func _fade(c: Color, behind: float) -> Color: return c.lerp(DUSK, clampf(behind / (FAR * 16.0), 0.0, 1.0) * 0.55)

func _draw() -> void:
	var me := sim.player()
	cam_x = roundf(clampf(top.get_viewport().get_camera_2d().get_screen_center_position().x - size.x / 2, 0, maxf(0, Level.W * 16 - size.x)))
	draw_rect(Rect2(Vector2.ZERO, size), INK)
	var g := ground_y()
	draw_set_transform(Vector2(0, g * (1.0 - fold)), 0.0, Vector2(1, fold))
	_sky(g)
	var lane := floori(me.pos.y / 16)
	var x0 := maxi(0, floori(cam_x / 16))
	var x1 := mini(Level.W - 1, x0 + ceili(size.x / 16) + 1)
	for y in range(maxi(0, lane - FAR), lane + 1):                  # far to near
		var behind := (lane - y) * 16.0
		var base := g - behind * DEPTH
		for x in range(x0, x1 + 1):
			var n := sim.level.tiles[y * Level.W + x]
			var h := sim.height_at(x, y)
			var sx := x * 16 - cam_x
			if n in ["fence_h", "fence_v", "wall", "crate"] or h == Level.GATE_HEIGHT: _block(n, x, y, sx, base, h, behind)
			else: draw_rect(Rect2(sx, base - 16 * DEPTH, 16, 16 * DEPTH + 1), _fade(FLOOR.get(n, Color("66587c")), behind))
		for b in sim.level.buildings:
			if y >= b[1].y and y < b[1].y + b[2].y: _building(b, y, base, behind, y == mini(b[1].y + b[2].y - 1, lane))
		_things(y, lane)
	_dolly_track(g)
	draw_set_transform(Vector2.ZERO)

func _sky(g: float) -> void:
	var horizon := g - FAR * 16 * DEPTH
	var k := maxf(1.0, maxf(size.x / 440.0, horizon / 170.0))
	draw_texture_rect(SKY, Rect2(size.x / 2 - 240 * k - (cam_x / (Level.W * 16.0) - 0.25) * 20.0, horizon - 170 * k, 480 * k, 170 * k), false)
	draw_rect(Rect2(0, horizon, size.x, size.y), Color("33224f"))

func _block(n: String, x: int, y: int, sx: float, base: float, h: float, behind: float) -> void:
	var lit := Color("ffd75e")
	if n == "crate": lit = Color("c98350")
	if n == "wall": lit = Color("8a4a6e")
	for i in 2:
		if Level.GATES[i].has_point(Vector2i(x, y)): lit = WorldView.MARK_COLORS[i]
	h = minf(h, 64.0)
	var c := _fade(lit, behind)
	draw_rect(Rect2(sx, base - h - 16 * DEPTH, 16, 16 * DEPTH + 1), c.lightened(0.25))
	draw_rect(Rect2(sx, base - h, 16, h), c)
	if n == "crate":
		draw_rect(Rect2(sx + 0.5, base - h + 0.5, 15, h - 1), c.darkened(0.45), false, 1.0)
		draw_line(Vector2(sx + 2, base - 2), Vector2(sx + 14, base - h + 2), c.lightened(0.2), 2.0)
	elif h == Level.GATE_HEIGHT:
		for j in 5: draw_rect(Rect2(sx, base - h + j * 8 + 4, 16, 4), _fade(INK, behind))
	else: draw_line(Vector2(sx + 15, base - h), Vector2(sx + 15, base), c.darkened(0.2))

func _building(b: Array, y: int, base: float, behind: float, face: bool) -> void:
	var tex: Texture2D = WorldView.SETS[b[0]]
	var w := tex.get_size().x
	var sx: float = b[1].x * 16 - cam_x
	var h := 20.0 if b[0] == "trailer" else 32.0
	draw_rect(Rect2(sx, base - h - 16 * DEPTH, w, 16 * DEPTH + 1), _fade(ROOF[b[0]], behind))
	if not face: return
	var tint := Color.WHITE.lerp(DUSK.lightened(0.35), clampf(behind / 208.0, 0, 1) * 0.6)
	if b[0] == "trailer": draw_texture_rect_region(tex, Rect2(sx, base - h, w, h), Rect2(0, 2, w, 28), tint)
	else:
		draw_rect(Rect2(sx, base - h, w, 7), _fade(ROOF[b[0]].darkened(0.35), behind))
		draw_texture_rect_region(tex, Rect2(sx, base - 26, w, 26), Rect2(0, tex.get_size().y - 26, w, 26), tint)
	if behind == 0.0: draw_line(Vector2(sx, base - h), Vector2(sx + w, base - h), Color("ffeed6"), 1.0)

func _things(y: int, lane: int) -> void:
	var here := func(p: Vector2) -> bool: return floori(p.y / 16) == y or (y == lane and floori(p.y / 16) == lane + 1 and p.y - sim.player().pos.y < 12.0)
	for i in sim.level.palms.size():
		var p: Vector2 = sim.level.palms[i] * 16
		if floori(p.y / 16) == y: draw_texture(PALM, at(p) - Vector2(26, 63), _fade(Color.WHITE, (lane - y) * 16.0))
	for i in 2:
		var m: Vector2 = Level.MARKS[i]
		if not here.call(m): continue
		var col: Color = WorldView.MARK_COLORS[i]
		var o := at(m, Level.MARK_Z[i])
		draw_rect(Rect2(o - Vector2(12, 40), Vector2(24, 40)), Color(col, 0.35 if sim.mark_held(i) else 0.16))
		draw_rect(Rect2(o - Vector2(12, 2), Vector2(24, 4)), col)
	for c in sim.chets:
		if c.state == Sim.S.DEAD and here.call(c.pos): _chet(c)
	for i in sim.cars.size():
		var k := sim.cars[i]
		if here.call(k.pos): _car(k.pos, k.ang, 5 if k.wreck else i, k.driver)
	for i in sim.traffic.size():
		if here.call(sim.traffic[i][0]): _car(sim.traffic[i][0], sim.traffic[i][1], 3 + i % 2, -1)
	if here.call(Level.TURRET): _sprite(TURRET, Rect2(0, 0, 24, 24), at(Level.TURRET) - Vector2(0, 12), cos(sim.turret_ang) < 0)
	if sim.reel_holder < 0 and here.call(sim.reel_pos):
		var o := at(sim.reel_pos, sim.reel_z + 9 + sin(top.clock * 4.0) * 2)
		draw_circle(o, 13, Color("ffd75e", 0.25)); draw_texture(WorldView.REEL, o - Vector2(8, 8))
	for c in sim.chets:
		if c.state != Sim.S.DEAD and c.car < 0 and here.call(c.pos): _chet(c)
	for b in sim.bolts:
		if here.call(b[0]): draw_line(at(b[0] - b[1] * 0.04, 9), at(b[0], 9), Color("ffeed6"), 2.0); draw_circle(at(b[0], 9), 4, Color("ff7a5a", 0.5))
	for p in top.bits:
		if here.call(p[0]): draw_rect(Rect2(at(p[0], sim.player().z + 6 + p[2] * 10), Vector2(p[4], p[4])), p[3])

func _sprite(tex: Texture2D, src: Rect2, mid: Vector2, flipped: bool, tint := Color.WHITE) -> void:
	var r := Rect2(mid - src.size / 2, src.size)
	if flipped: r.size.x = -r.size.x
	draw_texture_rect_region(tex, r, src, tint)

func _chet(c: Sim.Chet) -> void:
	var fr := 0
	if c.state == Sim.S.DEAD: fr = 4
	elif (c.air > 3 and c.side) or c.roll > 0: fr = 3
	elif c.vel.length() > 5.0: fr = 1 + int(c.walk / 9.0) % 2
	var o := at(c.pos, c.z)
	draw_rect(Rect2(at(c.pos, sim.floor_at(c.pos, c.z)) - Vector2(6, 1), Vector2(12, 2)), Color(INK, 0.5))
	_sprite(CHET, Rect2(fr * 24, c.idx % 6 * 24, 24, 24), o - Vector2(0, 12), cos(c.ang) < -0.01, Color(3, 3, 3) if c.flash > 0 else Color.WHITE)
	if sim.reel_holder == c.idx: draw_texture(WorldView.REEL, o - Vector2(8, 40))
	elif c != sim.player(): PixelFont.write(self, o - Vector2(2, 32), "?" if c.state == Sim.S.CONFUSED else str(c.idx + 1), WorldView.SUITS[c.idx % 6])

func _car(p: Vector2, ang: float, row: int, driver: int) -> void:
	var o := at(p)
	var w := roundf(lerpf(16, 32, absf(cos(ang))))            # nose-on cars look narrow
	if driver >= 0 and row != 5: _sprite(CHET, Rect2(0, sim.chets[driver].idx % 6 * 24, 24, 12), o - Vector2(0, 14), cos(ang) < 0)
	draw_texture_rect_region(CARS, Rect2(o.x - w / 2, o.y - 15, w if cos(ang) >= 0 else -w, 16), Rect2(0, row * 16, 32, 16))

func _dolly_track(g: float) -> void:
	draw_rect(Rect2(0, g + 2, size.x, size.y - g + 200), Color("241a3d"))
	draw_rect(Rect2(0, g + 1, size.x, 2), Color("ffeed6", 0.35))
	for i in range(-1, int(size.x / 18) + 2): draw_rect(Rect2(i * 18 - fposmod(cam_x, 18), g + 15, 9, 8), Color("5a3547"))
	draw_rect(Rect2(0, g + 14, size.x, 2), Color("cbb9dc")); draw_rect(Rect2(0, g + 22, size.x, 2), Color("8d7da6"))
