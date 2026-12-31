class_name Sim extends RefCounted
## The whole scene, stepped 60 times a second with no engine physics, so that
## earlier takes replay exactly. The view only reads from this.

enum S { LIVE, HOLD, CONFUSED, DEAD }
const DT := 1.0 / 60.0
const T := 16
const TAKE_TICKS := 75 * 60
const MAX_TAKES := 6
const WALK := 74.0
const LETHAL := 62.0
const GRAVITY := 470.0
const JUMP := 158.0
const CAR_TOP := 11.0
const CLEAR := 8.0                  # feet above this pass over cars
const HEAD := 14.0                  # feet above this pass over laser bolts
const CAR_POINTS := [-8.0, 0.0, 8.0]

class Chet:
	var idx: int
	var pos: Vector2
	var vel := Vector2.ZERO
	var z := 0.0                    # height of his feet
	var vz := 0.0
	var air := 0                    # ticks since he last stood on something
	var side := false               # filmed by the side-on dolly camera
	var ang := 0.0
	var hp := 3
	var car := -1
	var roll := 0
	var roll_wait := 0
	var state: int = S.LIVE
	var walk := 0.0
	var flash := 0
	var frames: Array = []          # what this take recorded
	var ended_dead := false

class Car:
	var pos: Vector2
	var vel := Vector2.ZERO
	var ang := 0.0
	var hp := 100.0
	var driver := -1
	var wreck := false
	var scripted := false           # moved by a recording this tick
	var skid := false

class Buttons:
	var move := Vector2.ZERO
	var use := false
	var roll := false               # jump, on the dolly camera
	var swap := false
	var stick := false              # car turns toward `move` instead of left/right steering

var level := Level.new()
var takes: Array = []               # [{frames, dead}]
var tick := 0
var chets: Array[Chet] = []
var cars: Array[Car] = []
var traffic: Array = []             # [pos, ang, velocity]
var gate_open := [false, false]
var turret_ang := PI
var turret_target := -1
var turret_lock := 0
var turret_wait := 0
var bolts: Array = []               # [pos, vel, life]
var reel_pos := Level.REEL
var reel_z := 0.0
var reel_holder := -1
var won := false
var over := false
var cause := ""
var events: Array = []              # [kind, position], drained by the view


func reset_scene() -> void:
	takes.clear()
	start_take()


func start_take() -> void:
	tick = 0; won = false; over = false; cause = ""
	chets.clear(); cars.clear(); bolts.clear(); events.clear()
	gate_open = [false, false]
	turret_ang = PI; turret_target = -1; turret_lock = 0; turret_wait = 0
	reel_pos = Level.REEL; reel_z = 0.0; reel_holder = -1
	for i in takes.size() + 1:
		var c := Chet.new()
		c.idx = i; c.pos = Level.START
		if i < takes.size(): c.frames = takes[i].frames; c.ended_dead = takes[i].dead
		chets.append(c)
	for s in Level.CARS:
		var k := Car.new()
		k.pos = s[0]; k.ang = s[1]
		cars.append(k)
	_move_traffic()


func player() -> Chet: return chets[-1]


## Ends the take. The recording joins the cast for every later take.
func finish_take(why: String) -> void:
	if over: return
	over = true; cause = why
	takes.append({"frames": player().frames, "dead": player().state == S.DEAD})


func step(b: Buttons) -> void:
	if over: return
	tick += 1
	_move_traffic()
	for k in cars: k.scripted = false; k.skid = false
	for c in chets:
		if c.flash > 0: c.flash -= 1
		if c == player(): _play(c, b)
		else: _replay(c)
		if c.state != S.LIVE and c.car < 0: _fall(c)
	for i in cars.size(): _coast(cars[i])
	for c in chets:
		if c.car >= 0: c.pos = cars[c.car].pos; c.ang = cars[c.car].ang; c.vel = cars[c.car].vel
	_run_over()
	_update_gates()
	_update_turret()
	_update_bolts()
	_update_reel()
	var p := player()
	p.frames.append([p.pos, p.ang, p.car, p.vel, p.roll, p.z, p.side])
	if p.state == S.DEAD: finish_take(cause)
	elif won: over = true
	elif tick >= TAKE_TICKS: finish_take("OUT OF FILM")


# ------------------------------------------------------------------ people

func _play(c: Chet, b: Buttons) -> void:
	if c.state != S.LIVE: return
	if b.swap: _swap_camera(c)
	if b.use:
		if c.car >= 0: _leave_car(c)
		else: _enter_nearest(c)
	if c.car >= 0:
		_drive(cars[c.car], b)
		return
	if c.side: return _walk_side(c, b)
	if c.roll_wait > 0: c.roll_wait -= 1
	if c.roll > 0:
		c.roll -= 1
		c.vel *= 0.985
	else:
		c.vel = b.move.limit_length(1.0) * WALK
		if b.move.length() > 0.2: c.ang = b.move.angle()
		if b.roll and c.roll_wait == 0: _start_roll(c, Vector2.from_angle(c.ang) * 175.0)
	_walk(c)


## The game's main trick. The crane camera sees the map but cannot jump; the
## dolly camera sees height but only the lane Chet is standing in.
func _swap_camera(c: Chet) -> void:
	if c.car >= 0: events.append(["oops", c.pos]); return      # cars are crane shots
	c.side = not c.side; c.roll = 0
	if c.side:
		c.pos.y = (floorf(c.pos.y / T) + 0.5) * T
		c.ang = 0.0 if cos(c.ang) >= 0.0 else PI
	events.append(["swap", c.pos])


func _walk_side(c: Chet, b: Buttons) -> void:
	var dir := b.move.x if absf(b.move.x) > 0.25 else 0.0
	c.vel = Vector2(clampf(dir, -1.0, 1.0) * WALK * 1.12, 0)
	if dir != 0.0: c.ang = 0.0 if dir > 0.0 else PI
	if (b.roll or b.move.y < -0.6) and c.air < 6 and c.vz <= 0.0:
		c.vz = JUMP; c.air = 6
		events.append(["jump", c.pos])
	var x := c.pos.x + c.vel.x * DT
	var row := floori(c.pos.y / T)
	if c.vel.x != 0.0:
		var ahead := floori((x + signf(c.vel.x) * 4.5) / T)
		if _solid(ahead, row, c.z): x = c.pos.x; c.vel.x = 0.0
	if c.z < CLEAR and c.vel.x != 0.0:
		for k in cars:
			if k.vel.length() < LETHAL and _touches(Vector2(x, c.pos.y), k.pos, k.ang) and absf(k.pos.x - x) < absf(k.pos.x - c.pos.x): x = c.pos.x; c.vel.x = 0.0
	c.walk += absf(x - c.pos.x)
	c.pos.x = x
	_fall(c)


func _fall(c: Chet) -> void:
	c.vz -= GRAVITY * DT
	c.z += c.vz * DT
	c.air += 1
	var ground := floor_at(c.pos, c.z)
	if c.z <= ground:
		if c.vz < -90.0: events.append(["land", c.pos])
		c.z = ground; c.vz = 0.0; c.air = 0


## Highest thing under someone whose feet are at height z.
func floor_at(p: Vector2, z: float) -> float:
	var top := 0.0
	for o in [Vector2(-3, -3), Vector2(3, -3), Vector2(-3, 3), Vector2(3, 3)]:
		var h := height_at(floori((p.x + o.x) / T), floori((p.y + o.y) / T))
		if h <= z + 4.0: top = maxf(top, h)
	if z >= CLEAR - 1.0:
		for k in cars:
			if _touches(p, k.pos, k.ang): top = maxf(top, CAR_TOP)
		for t in traffic:
			if _touches(p, t[0], t[1]): top = maxf(top, CAR_TOP)
	return top


func _start_roll(c: Chet, v: Vector2) -> void:
	c.vel = v; c.roll = 22; c.roll_wait = 60
	events.append(["roll", c.pos])


func _walk(c: Chet) -> void:
	c.pos += c.vel * DT
	c.walk += c.vel.length() * DT
	c.pos = _push_out(c.pos, 4.5, c.z)[0]
	for k in cars:
		if k.vel.length() > LETHAL or c.z >= CLEAR: continue
		for o in CAR_POINTS:
			var q: Vector2 = k.pos + Vector2.from_angle(k.ang) * o
			var d := c.pos - q
			if d.length() < 10.5 and d.length() > 0.01: c.pos = q + d.normalized() * 10.5
	c.pos = _push_out(c.pos, 4.5, c.z)[0]
	_fall(c)


func _replay(c: Chet) -> void:
	if c.state != S.LIVE: return
	if tick > c.frames.size():
		if c.ended_dead: _kill(c, "")
		else: c.state = S.HOLD; c.vel = Vector2.ZERO
		return
	var f: Array = c.frames[tick - 1]
	if _gate_shut_at(f[0]) and f[5] < Level.GATE_HEIGHT: return _lose_the_plot(c)
	if f[2] != c.car:
		if c.car >= 0:
			cars[c.car].driver = -1; c.car = -1
			events.append(["door", c.pos])
		if f[2] >= 0:
			var k := cars[f[2]]
			if k.wreck or k.driver >= 0 or k.pos.distance_to(f[0]) > 32.0: return _lose_the_plot(c)
			k.driver = c.idx; c.car = f[2]
			events.append(["door", c.pos])
	if c.car >= 0:
		var k := cars[c.car]
		k.skid = absf(f[3].dot(Vector2.from_angle(f[1]).orthogonal())) > 38.0
		k.pos = f[0]; k.ang = f[1]; k.vel = f[3]; k.scripted = true
	else:
		if f[4] > 0 and c.roll == 0: events.append(["roll", f[0]])
		c.walk += f[3].length() * DT
	c.pos = f[0]; c.ang = f[1]; c.vel = f[3]; c.roll = f[4]; c.z = f[5]; c.side = f[6]


## The world no longer matches what this take remembers, so he stops and stares.
func _lose_the_plot(c: Chet) -> void:
	if c.car >= 0: cars[c.car].driver = -1; c.car = -1
	c.state = S.CONFUSED; c.vel = Vector2.ZERO; c.roll = 0
	events.append(["oops", c.pos])


func _kill(c: Chet, why: String) -> void:
	if c.state == S.DEAD: return
	if c.car >= 0: cars[c.car].driver = -1; c.car = -1
	c.state = S.DEAD; c.vel = Vector2.ZERO; c.roll = 0
	events.append(["down", c.pos])
	if c == player(): cause = why


func _hurt(c: Chet, why: String) -> void:
	c.hp -= 1; c.flash = 8
	events.append(["hurt", c.pos])
	if c.hp <= 0: _kill(c, why)


func _enter_nearest(c: Chet) -> void:
	if c.z > HEAD: return
	var best := -1
	var near := 30.0
	for i in cars.size():
		var k := cars[i]
		if k.wreck or k.vel.length() > 50.0: continue
		if k.driver >= 0 and chets[k.driver].state == S.LIVE: continue
		if k.pos.distance_to(c.pos) < near: near = k.pos.distance_to(c.pos); best = i
	if best < 0: return
	if cars[best].driver >= 0:                 # turf out a Chet who has finished his take
		var o := chets[cars[best].driver]
		o.car = -1
		o.pos = _push_out(cars[best].pos + Vector2.from_angle(cars[best].ang).orthogonal() * 14.0, 4.5)[0]
	cars[best].driver = c.idx; c.car = best; c.roll = 0; c.z = 0.0; c.vz = 0.0
	if c.side: c.side = false; events.append(["swap", c.pos])
	events.append(["door", c.pos])


func _leave_car(c: Chet) -> void:
	var k := cars[c.car]
	var side := Vector2.from_angle(k.ang).orthogonal()
	var spot := k.pos - side * 14.0
	if _blocked(spot): spot = k.pos + side * 14.0
	if _blocked(spot): spot = k.pos - Vector2.from_angle(k.ang) * 19.0
	c.pos = _push_out(spot, 4.5)[0]
	k.driver = -1; c.car = -1
	events.append(["door", c.pos])
	if k.vel.length() > 70.0: _start_roll(c, k.vel.limit_length(150.0))   # bail out, like a professional


# ------------------------------------------------------------------ cars

func _drive(k: Car, b: Buttons) -> void:
	var gas := -b.move.y
	var steer := b.move.x
	if b.stick:
		gas = 0.0; steer = 0.0
		if b.move.length() > 0.25:
			var diff := wrapf(b.move.angle() - k.ang, -PI, PI)
			gas = b.move.length() * (1.0 if absf(diff) < 1.2 else 0.45)
			steer = clampf(diff * 2.5, -1.0, 1.0)
		elif k.vel.length() > 8.0: gas = -0.6 * signf(k.vel.dot(Vector2.from_angle(k.ang)))
	var fwd := Vector2.from_angle(k.ang)
	var sp := k.vel.dot(fwd)
	var lat := k.vel - fwd * sp
	if gas > 0.0: sp += (170.0 if sp >= 0.0 else 300.0) * gas * DT
	else: sp += (280.0 if sp > 0.0 else 110.0) * gas * DT
	if gas == 0.0: sp *= exp(-0.9 * DT)
	sp = clampf(sp, -70.0, 195.0)
	if b.roll: sp *= exp(-0.8 * DT)
	k.ang = wrapf(k.ang + steer * (4.4 if b.roll else 3.1) * clampf(sp / 75.0, -1.0, 1.0) * DT, -PI, PI)
	lat *= exp(-(1.6 if b.roll else 6.5) * DT)
	k.vel = fwd * sp + lat
	k.skid = lat.length() > 38.0


func _coast(k: Car) -> void:
	if k.scripted: return
	var human := k.driver >= 0 and chets[k.driver] == player()
	if not human: k.vel *= exp(-(6.0 if k.wreck else 1.5) * DT)
	if k.vel.length() < 1.0: k.vel = Vector2.ZERO
	k.pos += k.vel * DT
	for pass_no in 2:
		for o in CAR_POINTS:
			var at: Vector2 = k.pos + Vector2.from_angle(k.ang) * o
			var hit := _push_out(at, 6.5)
			if hit[0] != at: k.pos += hit[0] - at; _bump(k, hit[1], Vector2.ZERO)
	for j in cars:
		if j != k: _hit_body(k, j.pos, j.ang, j.vel)
	for t in traffic: _hit_body(k, t[0], t[1], t[2])


func _hit_body(k: Car, pos: Vector2, ang: float, vel: Vector2) -> void:
	if k.pos.distance_to(pos) > 34.0: return
	for a in CAR_POINTS:
		for b in CAR_POINTS:
			var d: Vector2 = (k.pos + Vector2.from_angle(k.ang) * a) - (pos + Vector2.from_angle(ang) * b)
			if d.length() < 13.0 and d.length() > 0.01:
				k.pos += d.normalized() * (13.0 - d.length())
				_bump(k, d.normalized(), vel)


func _bump(k: Car, n: Vector2, other: Vector2) -> void:
	var into := -(k.vel - other).dot(n)
	if into <= 0.0: return
	k.vel += n * into * 1.3
	if into > 75.0:
		events.append(["crash", k.pos])
		_dent(k, (into - 55.0) * 0.32, "CRASHED. LOOKED GREAT")


func _dent(k: Car, amount: float, why: String) -> void:
	if k.wreck: return
	k.hp -= amount
	if k.hp > 0.0: return
	k.wreck = true
	events.append(["boom", k.pos])
	if k.driver >= 0: _kill(chets[k.driver], why)
	for c in chets:
		if c.state != S.DEAD and c.car < 0 and c.z < 24.0 and c.pos.distance_to(k.pos) < 34.0: _kill(c, "STOOD TOO CLOSE TO A STUNT")


func _move_traffic() -> void:
	traffic.clear()
	for l in Level.LOOPS:
		var r: Rect2 = l[0]
		var around := 2.0 * (r.size.x + r.size.y)
		for i in l[2]:
			var s := fposmod(l[1] * (tick * DT * l[3] + i * around / l[2] + 330.0), around)
			var a := _on_loop(r, s - 9.0)
			var b := _on_loop(r, s + 9.0)
			var dir: Vector2 = (b - a).normalized() * l[1]
			traffic.append([(a + b) / 2.0, dir.angle(), dir * l[3]])


func _on_loop(r: Rect2, s: float) -> Vector2:
	s = fposmod(s, 2.0 * (r.size.x + r.size.y))
	if s < r.size.x: return r.position + Vector2(s, 0)
	s -= r.size.x
	if s < r.size.y: return r.position + Vector2(r.size.x, s)
	s -= r.size.y
	if s < r.size.x: return r.end - Vector2(s, 0)
	return r.position + Vector2(0, r.size.y - (s - r.size.x))


func _run_over() -> void:
	for c in chets:
		if c.state == S.DEAD or c.car >= 0 or c.roll > 0 or c.z >= CLEAR: continue
		for t in traffic:
			if _touches(c.pos, t[0], t[1]): _kill(c, "HIT BY AN EXTRA"); events.append(["crash", c.pos]); break
		for k in cars:
			if c.state == S.DEAD or k.vel.length() < LETHAL or not _touches(c.pos, k.pos, k.ang): continue
			_kill(c, "RUN OVER BY HIMSELF, TAKE %d" % (k.driver + 1) if k.driver >= 0 else "HIT BY HIS OWN CAR")
			events.append(["crash", c.pos])


func _touches(p: Vector2, pos: Vector2, ang: float) -> bool:
	for o in CAR_POINTS:
		if p.distance_to(pos + Vector2.from_angle(ang) * o) < 9.0: return true
	return false


# ------------------------------------------------------------------ set and props

func mark_held(i: int) -> bool:
	for c in chets:
		if c.car < 0 and on_mark(c, i): return true
	for k in cars:
		if Level.MARK_Z[i] == 0.0 and k.pos.distance_to(Level.MARKS[i]) < 18.0: return true
	return false

func on_mark(c: Chet, i: int) -> bool: return c.pos.distance_to(Level.MARKS[i]) < 13.0 and absf(c.z - Level.MARK_Z[i]) < 6.0


func _update_gates() -> void:
	for i in 2:
		var want := mark_held(i)
		if not want and gate_open[i]:                    # never shut a gate on someone
			var area := Rect2(Level.GATES[i].position * T, Level.GATES[i].size * T).grow(7.0)
			for c in chets: want = want or area.has_point(c.pos)
			for k in cars: want = want or area.grow(8.0).has_point(k.pos)
		if want != gate_open[i]:
			gate_open[i] = want
			events.append(["mark", Level.MARKS[i]])


func _update_turret() -> void:
	var best := -1
	var near := 150.0
	for c in chets:
		var d := c.pos.distance_to(Level.TURRET)
		if c.state != S.DEAD and d < near and c.z < HEAD and _sees(c.pos): near = d; best = c.idx
	if best != turret_target: turret_target = best; turret_lock = 0
	if turret_wait > 0: turret_wait -= 1
	if best < 0:
		turret_ang = wrapf(turret_ang + 0.7 * DT, -PI, PI)
		return
	var c := chets[best]
	var aim := (c.pos + c.vel * (near / 235.0) * 0.8 - Level.TURRET).angle()
	turret_ang = rotate_toward(turret_ang, aim, 4.2 * DT)
	if absf(wrapf(aim - turret_ang, -PI, PI)) > 0.15: return
	turret_lock += 1
	if turret_lock > 28 and turret_wait == 0:
		turret_wait = 24
		var dir := Vector2.from_angle(turret_ang)
		bolts.append([Level.TURRET + dir * 13.0, dir * 235.0, 60])
		events.append(["zap", Level.TURRET])


func _sees(p: Vector2) -> bool:
	var from := Level.TURRET
	var n := int(from.distance_to(p) / 4.0)
	for i in range(3, n):
		if _blocked(from.lerp(p, float(i) / n), CLEAR): return false
	return true


func _update_bolts() -> void:
	var keep: Array = []
	for b in bolts:
		b[0] += b[1] * DT; b[2] -= 1
		var gone: bool = b[2] <= 0
		if not gone and _blocked(b[0], CLEAR) and b[0].distance_to(Level.TURRET) > 12.0: gone = true; events.append(["spark", b[0]])
		for c in chets:
			if gone or c.state == S.DEAD or c.car >= 0 or c.roll > 0 or c.z >= HEAD or c.pos.distance_to(b[0]) > 6.5: continue
			_hurt(c, "SAFETY LAMP: 1. SAFETY: 0"); gone = true
		for k in cars:
			if gone or not _touches(b[0], k.pos, k.ang): continue
			events.append(["spark", b[0]]); _dent(k, 14.0, "THE CAR WAS A RENTAL"); gone = true
		if not gone: keep.append(b)
	bolts = keep


func _update_reel() -> void:
	if reel_holder >= 0:
		if chets[reel_holder].state == S.LIVE: reel_pos = chets[reel_holder].pos; reel_z = chets[reel_holder].z
		else: reel_holder = -1
	if reel_holder < 0:
		reel_z = maxf(floor_at(reel_pos, reel_z), reel_z - 2.0)
		for c in chets:
			if c.state == S.LIVE and c.car < 0 and absf(c.z - reel_z) < HEAD and c.pos.distance_to(reel_pos) < 11.0:
				reel_holder = c.idx; events.append(["reel", reel_pos]); break
	var p := player()
	if reel_holder == p.idx and p.car >= 0 and Level.EXIT.has_point(p.pos): won = true; events.append(["win", p.pos])


## What to do next: [text, world position to point at].
func objective() -> Array:
	var p := player()
	if reel_holder == p.idx:
		if not covered(1): return _roof_run(p)
		if p.car < 0: return ["GET A CAR", _nearest_car(p.pos)]
		return ["DRIVE OUT THE NORTH GATE!", Level.EXIT.get_center()]
	if p.car < 0 and (on_mark(p, 0) or on_mark(p, 1)):
		return ["CALL CUT! THIS CHET STAYS ON HIS MARK", p.pos]
	if not covered(0) and not _yard(p.pos): return ["STAND ON THE ORANGE MARK", Level.MARKS[0]]
	if not covered(1) and p.idx == 1 and not _yard(p.pos): return _roof_run(p)
	return ["GRAB THE LAST REEL", reel_pos]

## True if the mark is held now, or an earlier take is on his way to it.
func covered(i: int) -> bool:
	if mark_held(i): return true
	for c in chets:
		if c == player() or c.state != S.LIVE or c.frames.is_empty(): continue
		var f: Array = c.frames[-1]
		if f[2] < 0 and f[0].distance_to(Level.MARKS[i]) < 13.0 and absf(f[5] - Level.MARK_Z[i]) < 6.0: return true
	return false

func _roof_run(p: Chet) -> Array:
	var in_lane := absf(p.pos.y - Level.CLIMB.y) < 8.0 and p.pos.x < Level.MARKS[1].x + 40.0
	if p.z > 12.0 or (in_lane and p.side): return ["CROSS THE ROOFS TO THE BLUE MARK", Level.MARKS[1]]
	if in_lane and p.pos.x < Level.CLIMB.x + 12.0: return ["SWAP TO THE DOLLY CAM AND JUMP", p.pos]
	return ["BLUE MARK IS UP ON THE ROOF. GO TO THE CRATE", Level.CLIMB]

func _yard(p: Vector2) -> bool: return Rect2(37 * T, 13 * T, 16 * T, 18 * T).has_point(p)

func _nearest_car(p: Vector2) -> Vector2:
	var best := p
	var near := INF
	for k in cars:
		if not k.wreck and k.pos.distance_to(p) < near: near = k.pos.distance_to(p); best = k.pos
	return best


# ------------------------------------------------------------------ collision

func _gate_shut_at(p: Vector2) -> bool:
	for i in 2:
		if not gate_open[i] and Level.GATES[i].has_point(Vector2i((p / T).floor())): return true
	return false

func height_at(x: int, y: int) -> float:
	if x < 0 or y < 0 or x >= Level.W or y >= Level.H: return 99.0
	for i in 2:
		if not gate_open[i] and Level.GATES[i].has_point(Vector2i(x, y)): return Level.GATE_HEIGHT
	return level.height[y * Level.W + x]

func _solid(x: int, y: int, z := 0.0) -> bool: return height_at(x, y) > z + 4.0

func _blocked(p: Vector2, z := 0.0) -> bool: return _solid(floori(p.x / T), floori(p.y / T), z)

## Moves a circle out of solid tiles. Returns [position, last surface normal].
func _push_out(p: Vector2, r: float, z := 0.0) -> Array:
	var n := Vector2.ZERO
	for y in range(floori((p.y - r) / T), floori((p.y + r) / T) + 1):
		for x in range(floori((p.x - r) / T), floori((p.x + r) / T) + 1):
			if not _solid(x, y, z): continue
			var near := Vector2(clampf(p.x, x * T, (x + 1) * T), clampf(p.y, y * T, (y + 1) * T))
			var d := p - near
			if d == Vector2.ZERO:                        # centre is inside: leave by the closest side
				var c := Vector2(x + 0.5, y + 0.5) * T
				var o := p - c
				n = Vector2(signf(o.x) if o.x != 0.0 else 1.0, 0) if absf(o.x) > absf(o.y) else Vector2(0, signf(o.y) if o.y != 0.0 else 1.0)
				p += n * (T / 2.0 + r - absf(o.dot(n)))
			elif d.length() < r:
				n = d.normalized(); p = near + n * r
	return [p, n]
