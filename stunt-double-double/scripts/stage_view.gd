class_name StageView extends Control
## Draws the set from any camera tilt: 1 is straight down (crane), 0 is straight on (dolly).

const CHET := preload("res://art/chet.png")
const SIDE := preload("res://art/chet_side.png")
const FOE := preload("res://art/adjuster.png")
const SKY := preload("res://art/sky.png")
const INK := Color("1d1433")
const CREAM := Color("ffeed6")
const YEL := Color("ffd75e")
const SETS := [Color("4fa39a"), Color("b8627e"), Color("7d86b8"), Color("d98457"), Color("8f7bd0"), Color("5f9fc4")]
const MARKS := {"A": Color("ff9a3c"), "B": Color("35c4f0"), "C": Color("7edc6a"), "D": Color("ff6fa3"), "E": Color("c79bff"), "F": Color("ffe34d")}
const SUITS := [Color("2fc4b2"), Color("ff6fa3"), Color("ffc94d"), Color("8f7bff")]
const PIT := -30.0                # the studio floor, far below

var sim: StageSim
var tilt := 1.0
var clock := 0.0
var rise := {}                    # 0..1 per set piece, for the eye only
var group := {}                   # colour per connected platform
var flash := 0.0
var dot: Dot
var ghost_at := 0.0
var on_touch := false

func show_stage(s: StageSim) -> void:
	sim = s; rise.clear(); group.clear()
	var n := 0
	for y in s.D:
		for x in s.W:
			if s.char_at(Vector2i(x, y)) == "." or group.has(Vector2i(x, y)): continue
			var todo := [Vector2i(x, y)]
			while todo:
				var c: Vector2i = todo.pop_back()
				if group.has(c): continue
				group[c] = n
				for o in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					if s.char_at(c + o) == s.char_at(c): todo.append(c + o)
			n += 1

func _process(dt: float) -> void:
	clock += dt; flash = maxf(0.0, flash - dt * 1.6)
	ghost_at += dt * 60.0
	if sim:
		for p in sim.data.pieces: rise[p] = move_toward(rise.get(p, 0.0), 1.0 if sim.pieces_up.get(p, false) else 0.0, dt * 6.0)
	queue_redraw()

func _sin() -> float: return sin(tilt * PI / 2)
func _cos() -> float: return cos(tilt * PI / 2)

func at(x: float, y: float, z: float) -> Vector2:
	var mid := Vector2(size.x / 2 - sim.W * 10.0, size.y / 2 - 4.0 - sim.D * 10.0 * _sin() + 46.0 * _cos())
	return mid + Vector2(x, y * _sin() - z * _cos())

func _draw() -> void:
	if sim == null: return
	var sn := _sin()
	var cs := _cos()
	draw_rect(Rect2(Vector2.ZERO, size), Color("2a2145"))
	var horizon := at(0, -90, PIT).y
	if cs > 0.02:
		var k := maxf(1.0, maxf(size.x / 440.0, horizon / 170.0))
		draw_texture_rect(SKY, Rect2(size.x / 2 - 240 * k, horizon - 170 * k, 480 * k, 170 * k), false, Color(1, 1, 1, minf(1.0, cs * 1.6)))
	draw_rect(Rect2(0, horizon, size.x, size.y - horizon), Color("2a2145"))
	for i in range(-14, 34):                       # taped grid on the studio floor
		draw_line(at(i * 40 - 200, -90, PIT), at(i * 40 - 200, 400, PIT), Color("3a2f5c"))
	for i in range(-2, 11): draw_line(Vector2(0, at(0, i * 40, PIT).y), Vector2(size.x, at(0, i * 40, PIT).y), Color("3a2f5c"))
	for y in sim.D: _shadows(y)
	for y in sim.D: _lane(y)
	var cast := sim.actors.duplicate()
	cast.sort_custom(func(a, b): return a.z < b.z if tilt < 0.5 and a.pos.y == b.pos.y else a.pos.y < b.pos.y)
	for a in cast:
		if sim.used[a.idx] and a.idx != sim.live: _chet(a)
	if sim.foe.on_set: _foe()
	if dot and dot.level > 0: _guide()
	_chet(sim.me())
	if dot and dot.level > 0 and dot.key != "": _key(dot.key)
	if flash > 0.0: draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, minf(1.0, flash)))

## Runs of the same platform along a lane: [first column, length, character].
func _runs(y: int) -> Array:
	var out: Array = []
	for x in sim.W:
		var ch := sim.char_at(Vector2i(x, y))
		if ch == ".": continue
		if out and out[-1][2] == ch and out[-1][0] + out[-1][1] == x: out[-1][1] += 1
		else: out.append([x, 1, ch])
	return out

func _amount(ch: String) -> float: return rise.get(ch, 0.0) if sim.data.pieces.has(ch) else 1.0

func _shadows(y: int) -> void:
	for r in _runs(y):
		var h := sim.level_of(r[2]) * StageSim.U
		var o := 4.0 + h * 0.16                    # taller sets throw longer shadows, a hint from above
		draw_rect(Rect2(at(r[0] * 20 + o, y * 20 + o, PIT), Vector2(r[1] * 20, 20 * _sin())), Color(INK, 0.45 * _amount(r[2]) * _sin()))

func _lane(y: int) -> void:
	var sn := _sin()
	var cs := _cos()
	for r in _runs(y):
		var ch: String = r[2]
		var z := sim.level_of(ch) * StageSim.U
		var piece: bool = sim.data.pieces.has(ch)
		var up := _amount(ch)
		var col: Color = MARKS[sim.data.pieces[ch].mark] if piece else SETS[group[Vector2i(r[0], y)] % SETS.size()]
		var w: float = r[1] * 20.0
		if up < 1.0:                                # where the set piece will be
			var p := at(r[0] * 20, y * 20, z)
			for i in int(w / 5.0):
				if (i + int(clock * 4.0)) % 2: continue
				draw_rect(Rect2(p + Vector2(i * 5, 0), Vector2(4, 1)), Color(col, 0.75)); draw_rect(Rect2(p + Vector2(i * 5, maxf(20 * sn, 7 * cs) - 1), Vector2(4, 1)), Color(col, 0.75))
			draw_rect(Rect2(p, Vector2(w, maxf(20 * sn, 7 * cs))), Color(col, 0.1))
		if up <= 0.0: continue
		z -= (1.0 - up) * 30.0
		var a := at(r[0] * 20, y * 20, z)
		var front := at(r[0] * 20, y * 20 + 20, z)
		if cs > 0.05:                               # scaffolding down to the floor
			var foot := at(0, y * 20 + 20, PIT).y
			for i in [3.0, w - 5.0]: draw_rect(Rect2(front + Vector2(i, 7 * cs), Vector2(2, maxf(0, foot - front.y - 7 * cs))), Color(INK, 0.55 * cs * up))
		if sn > 0.02:
			draw_rect(Rect2(a, Vector2(w, 20 * sn)), Color(col, up))
			draw_rect(Rect2(a, Vector2(w, 1)), Color(col.lightened(0.35), up))
			for i in range(1, r[1]): draw_rect(Rect2(a + Vector2(i * 20, 0), Vector2(1, 20 * sn)), Color(col.darkened(0.12), up))
		var thick := 2.0 + 5.0 * cs
		draw_rect(Rect2(front, Vector2(w, thick)), Color(col.darkened(0.38), up))
		if cs > 0.6: draw_rect(Rect2(front, Vector2(w, 2)), Color(col.lightened(0.25), up))
		if piece:
			for i in int(w / 10.0): draw_rect(Rect2(front + Vector2(i * 10, 0), Vector2(5, thick)), Color(col, up))
	for x in sim.W:
		if sim.is_goal(Vector2i(x, y)): _goal(x, y)
	for m in sim.data.marks:
		if int(m.at[1]) == y: _mark(m)

func _goal(x: int, y: int) -> void:
	var z := sim.top(Vector2i(x, y))
	var p := at(x * 20, y * 20, z)
	var sn := _sin()
	for i in 4:
		for j in 4: if (i + j) % 2 == 0 and sn > 0.05: draw_rect(Rect2(p + Vector2(i * 5, j * 5 * sn), Vector2(5, 5 * sn)), Color(CREAM, 0.8))
	var q := at(x * 20, y * 20 + 20, z)
	for i in 4: draw_rect(Rect2(q + Vector2(i * 5, 0), Vector2(5, 3)), CREAM if i % 2 else INK)
	if _cos() > 0.05: draw_rect(Rect2(q - Vector2(0, 120 * _cos()), Vector2(20, 120 * _cos())), Color(YEL, 0.13 + 0.03 * sin(clock * 3.0)))

func _mark(m: Dictionary) -> void:
	var c := Vector2i(m.at[0], m.at[1])
	var col: Color = MARKS[m.id]
	var n := sim.on_mark(m)
	var held := n >= int(m.need)
	var z := sim.top(c)
	var sn := _sin()
	var p := at(c.x * 20 + 2, c.y * 20 + 2, z)
	if sn > 0.05:
		draw_rect(Rect2(p, Vector2(16, 16 * sn)), INK); draw_rect(Rect2(p + Vector2(1, 1), Vector2(14, 16 * sn - 2)), col if held else col.darkened(0.35))
		draw_line(p + Vector2(4, 4 * sn), p + Vector2(12, 12 * sn), CREAM, 2.0); draw_line(p + Vector2(12, 4 * sn), p + Vector2(4, 12 * sn), CREAM, 2.0)
	var q := at(c.x * 20 + 2, c.y * 20 + 20, z)
	draw_rect(Rect2(q - Vector2(0, 1.0 if held else 3.0) * _cos(), Vector2(16, 3 * _cos())), col)
	if _cos() > 0.05: draw_rect(Rect2(q - Vector2(0, 26 * _cos()), Vector2(16, 26 * _cos())), Color(col, 0.38 if held else 0.16))
	if int(m.need) > 1: PixelFont.write(self, at(c.x * 20 + 10, c.y * 20 + 7, z) - Vector2(0, 32 * _cos()), "%d/%d" % [n, m.need], CREAM, 1, true)

func _guide() -> void:
	var beat := 0.5 + 0.5 * sin(clock * 6.0)
	if dot.spot.x >= 0:
		var c := sim.centre(dot.spot)
		var o := at(c.x, c.y, sim.top(dot.spot))
		var h := maxf(20.0 * _sin(), 4.0)
		draw_rect(Rect2(o - Vector2(10, h / 2), Vector2(20, h)).grow(1.0 + beat * 2.0), Color(YEL, 0.35 + 0.3 * beat)); draw_rect(Rect2(o - Vector2(10, h / 2), Vector2(20, h)).grow(1.0 + beat * 2.0), YEL, false, 1.0)
		var tip := o - Vector2(0, h / 2 + 8 + beat * 4)
		draw_colored_polygon([tip + Vector2(-5, -7), tip + Vector2(5, -7), tip], YEL)
	elif dot.spot_head >= 0:
		var a := sim.actors[dot.spot_head]
		draw_arc(at(a.pos.x, a.pos.y, a.z + StageSim.HEAD), 7 + beat * 3, 0, TAU, 20, YEL, 2.0)
	if dot.ghost.is_empty(): return
	var n := int(ghost_at) % (dot.ghost.size() + 45)
	var f: Array = dot.ghost[mini(n, dot.ghost.size() - 1)]
	var feet := at(f[0].x, f[0].y, f[1])
	var tint := Color(0.6, 1.0, 1.0, 0.65)
	var step := [0, 1, 0, 2][int(ghost_at / 6.0) % 4] as int
	if tilt > 0.7:
		draw_set_transform(feet.round(), f[6]); draw_texture_rect_region(CHET, Rect2(-8, -8, 16, 16), Rect2((step if f[7] else 0) * 16, 0, 16, 16), tint); draw_set_transform(Vector2.ZERO)
	else:
		var r := Rect2((feet - Vector2(12, 24)).round(), Vector2(24, 24))
		if cos(f[6]) < -0.01: r.size.x = -24
		draw_texture_rect_region(SIDE, r, Rect2((3 if f[5] > StageSim.COYOTE else step if f[7] else 0) * 24, 0, 24, 24), tint)
		if f[5] > 0 and f[5] < 22: _cap(feet - Vector2(0, 38), "JUMP" if on_touch else "SPACE")

func _cap(mid: Vector2, s: String) -> void:
	var w := PixelFont.width(s) + 8
	var r := Rect2((mid - Vector2(w / 2.0, 6)).round(), Vector2(w, 13))
	draw_rect(r.grow(1), INK); draw_rect(r, CREAM); draw_rect(Rect2(r.position + Vector2(0, 11), Vector2(w, 2)), Color("cbb9dc"))
	PixelFont.write(self, r.position + Vector2(4, 3), s, INK, 1, false, false)

func _key(s: String) -> void:
	var a := sim.me()
	if on_touch: s = {"Q": "CAM", "SPACE": "JUMP", "Z": "BACK"}.get(s, "FILM " + s)
	_cap(at(a.pos.x, a.pos.y, a.z) - Vector2(0, (30 if tilt > 0.7 else 46) + 2 * sin(clock * 6.0)), s)

func _foe() -> void:
	var f := sim.foe
	var feet := at(f.pos.x, f.pos.y, f.z)
	if tilt > 0.7:
		draw_circle(feet + Vector2(1, 2), 7, Color(INK, 0.4))
		draw_set_transform(feet.round(), f.ang + (sin(clock * 9.0) * 0.6 if f.stun > 0 else 0.0))
		draw_texture_rect_region(FOE, Rect2(-8, -8, 16, 16), Rect2(0, 24, 16, 16)); draw_set_transform(Vector2.ZERO)
	else:
		var fr := 3 if f.stun > 0 else (1 + int(f.walk / 8.0) % 2 if f.moving else 0)
		var r := Rect2((feet - Vector2(12, 24)).round(), Vector2(24, 24))
		if cos(f.ang) < -0.01: r.size.x = -24
		draw_rect(Rect2(feet - Vector2(7, 1), Vector2(14, 2)), Color(INK, 0.4)); draw_texture_rect_region(FOE, r, Rect2(fr * 24, 0, 24, 24))
	var over := feet - Vector2(0, 20 if tilt > 0.7 else 36)
	if f.stun > 0: PixelFont.write(self, over, "ZZZ", YEL, 1, true)
	elif f.moving and f.bored == 0: PixelFont.write(self, over - Vector2(0, 3), "!", Color("ff3b4e"), 2, true)

func _chet(a: StageSim.Actor) -> void:
	var here := a.idx == sim.live
	var row := a.idx % 6
	var feet := at(a.pos.x, a.pos.y, a.z)
	var tint := Color(0.55, 0.5, 0.6) if a.broken else Color.WHITE
	var head := feet
	if tilt > 0.7:
		var fr: int = [0, 1, 0, 2][int(a.walk / 7.0) % 4] if a.moving else 0
		draw_circle(feet + Vector2(1, 2), 6, Color(INK, 0.4))
		if here: draw_arc(feet, 11, 0, TAU, 22, Color(1, 1, 1, 0.7), 1.0)
		draw_set_transform(feet.round(), a.ang)
		draw_texture_rect_region(CHET, Rect2(-8, -8, 16, 16), Rect2(fr * 16, row * 16, 16, 16), tint)
		draw_set_transform(Vector2.ZERO)
		head = feet - Vector2(0, 17)
	else:
		var fr := 3 if a.air > StageSim.COYOTE else (1 + int(a.walk / 9.0) % 2 if a.moving else 0)
		var r := Rect2((feet - Vector2(12, 24)).round(), Vector2(24, 24))
		if cos(a.ang) < -0.01: r.size.x = -24
		draw_rect(Rect2(feet - Vector2(6, 1), Vector2(12, 2)), Color(INK, 0.4))
		draw_texture_rect_region(SIDE, r, Rect2(fr * 24, row * 24, 24, 24), tint)
		head = feet - Vector2(0, 33)
	if here:
		var y := head.y + sin(clock * 5.0) * 1.5
		draw_colored_polygon([Vector2(head.x - 4, y), Vector2(head.x + 4, y), Vector2(head.x, y + 5)], SUITS[a.idx % 4])
	else: PixelFont.write(self, head - Vector2(2, 0), "?" if a.broken else str(a.idx + 1), CREAM if a.broken else SUITS[a.idx % 4])
