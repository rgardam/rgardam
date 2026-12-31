class_name StageSim extends RefCounted
## Rules for the puzzle stages. A set is a grid of platforms at different heights.
##   Crane camera: height is not visible, so neighbouring platforms connect whatever their height.
##   Dolly camera: depth is not visible, so platforms that line up connect whatever their lane.
## Every Chet's footage starts at tick 0, and all of it plays at once.

const S := 20.0             # cell size
const U := 16.0             # one level of height
const HEAD := 19.0          # a Chet is a platform this far above his feet
const WALK := 74.0 / 60.0   # the numbers below are mirrored in tools/solve.py
const JUMP := 156.0 / 60.0
const GRAVITY := 480.0 / 3600.0
const COYOTE := 2
const FILM := 90 * 60
const CUTOUT := 18
const FOE_WALK := 42.0 / 60.0
const FOE := 99               # stands in for a head index

class Actor:
	var idx := 0
	var pos := Vector2.ZERO
	var z := 0.0
	var vz := 0.0
	var side := false
	var cell := Vector2i.ZERO       # the platform he stands on, or stands above on someone's head
	var on := -1                    # whose head he is standing on
	var air := 0
	var ang := 0.0
	var walk := 0.0
	var moving := false
	var dx := 0.0                   # how far he moved this tick, to carry whoever is on his head
	var broken := false             # the set no longer matches his footage
	var still := 999                # ticks since he last moved; the Adjuster cannot see him past CUTOUT
	var stomp := false
	var caught := false
	var safe := 0                   # last tick of footage at which he stood on something

## The Adjuster. He has the floor plan, so he walks wherever platforms touch and
## no further, and he only notices Chets who move.
class Foe:
	var on_set := false
	var pos := Vector2.ZERO
	var cell := Vector2i.ZERO
	var next := Vector2i.ZERO
	var z := 0.0
	var ang := PI
	var stun := 0
	var bored := 0                  # ticks since he last saw anyone move
	var away := 0                   # ticks until he climbs back up
	var walk := 0.0
	var moving := false
	var chasing := -1

class Buttons:
	var move := Vector2.ZERO
	var jump := false
	var swap := false

var data: Dictionary
var W := 0
var D := 0
var footage: Array = []             # per Chet, one frame per tick
var used: Array = []                # which Chets have been called to set
var actors: Array[Actor] = []
var live := 0
var tick := 0
var pieces_up := {}
var goal_ticks := 0
var fell := false
var caught := false
var foe := Foe.new()
var events: Array = []
var swaps := 0

static func load_all() -> Array: return JSON.parse_string(FileAccess.get_file_as_string("res://levels/stages.json"))

func _init(d: Dictionary) -> void:
	data = d; D = d.map.size(); W = d.map[0].length()
	for i in int(d.chets): footage.append([]); used.append(i == 0)
	restart(0)

func count() -> int: return footage.size()
func me() -> Actor: return actors[live]
func in_control() -> bool: return tick >= footage[live].size() and not fell

## Rolls every piece of film back to the start. Call step() until in_control().
func restart(who: int) -> void:
	if actors and actors[who].broken:              # his old footage is no use past this point
		footage[who] = footage[who].slice(0, actors[who].safe)
		if actors[who].caught: trim(who, 90)
	live = who; used[who] = true; caught = false
	foe = Foe.new()
	if data.has("foe"): foe.away = maxi(1, int(data.foe.t * 60)); foe.cell = Vector2i(data.foe.at[0], data.foe.at[1])
	tick = 0; goal_ticks = 0; fell = false; events.clear(); pieces_up.clear(); actors.clear()
	for i in count():
		var a := Actor.new()
		a.idx = i; a.cell = Vector2i(data.start[0], data.start[1])
		a.pos = centre(a.cell) + Vector2((i - (count() - 1) / 2.0) * 4.0, 0); a.z = top(a.cell)
		actors.append(a)

func char_at(c: Vector2i) -> String: return data.map[c.y][c.x] if c.x >= 0 and c.y >= 0 and c.x < W and c.y < D else "."
func centre(c: Vector2i) -> Vector2: return (Vector2(c) + Vector2(0.5, 0.5)) * S
func cell_of(p: Vector2) -> Vector2i: return Vector2i((p / S).floor())
func level_of(ch: String) -> int: return int(data.pieces[ch].h) if data.pieces.has(ch) else int(ch)
func top(c: Vector2i) -> float: return level_of(char_at(c)) * U
func present(c: Vector2i) -> bool:
	var ch := char_at(c)
	return ch != "." and (not data.pieces.has(ch) or pieces_up.get(ch, false))

func on_mark(m: Dictionary) -> int:
	var n := 0
	for a in actors:
		if used[a.idx] and a.air == 0 and not a.caught and a.cell == Vector2i(m.at[0], m.at[1]): n += 1
	return n

func step(b: Buttons) -> void:
	tick += 1
	for a in actors:
		if not used[a.idx]: continue
		var x := a.pos.x
		if a.idx == live and tick > footage[live].size(): _play(a, b)
		else: _replay(a)
		a.dx = a.pos.x - x
		a.still = 0 if a.moving or a.air > 0 else a.still + 1
	_raise_pieces()
	if data.has("foe"): _adjuster()
	var home := 0
	for a in actors:
		if used[a.idx] and a.air == 0 and not a.caught and is_goal(a.cell): home += 1
	goal_ticks = goal_ticks + 1 if home == count() else 0

func is_goal(c: Vector2i) -> bool:
	for g in data.goal:
		if c == Vector2i(g[0], g[1]): return true
	return false

func won() -> bool: return goal_ticks > 24

## A set piece stays up while its mark is held, and never drops while someone is on it.
func _raise_pieces() -> void:
	for p in data.pieces:
		var up := false
		for m in data.marks:
			if m.id == data.pieces[p].mark and on_mark(m) >= int(m.need): up = true
		for a in actors:
			if used[a.idx] and a.air == 0 and char_at(a.cell) == p: up = true
		if up != pieces_up.get(p, false): events.append("rise" if up else "drop")
		pieces_up[p] = up

# ---------------------------------------------------------------- the Chet being filmed

func _play(a: Actor, b: Buttons) -> void:
	if a.broken:                                   # pick up from the last frame that still made sense
		footage[live] = footage[live].slice(0, a.safe); a.broken = false; a.caught = false
		while footage[live].size() < tick - 1: footage[live].append(_frame(a))
	if b.swap: _swap(a)
	a.moving = false; a.stomp = false
	if a.side: _dolly(a, b)
	else: _crane(a, b)
	footage[live].append(_frame(a))
	if a.z < -90.0: fell = true

func _frame(a: Actor) -> Array: return [a.pos, a.z, a.side, a.cell, a.on, a.air, a.ang, a.moving, a.stomp]

func _swap(a: Actor) -> void:
	if a.air > COYOTE: events.append("oops"); return
	a.side = not a.side; swaps += 1; events.append("swap")
	a.pos.y = centre(a.cell).y
	if a.side: a.ang = 0.0 if cos(a.ang) > -0.01 else PI
	else:
		a.on = -1; a.z = top(a.cell); a.vz = 0.0; a.air = 0
		a.pos.x = clampf(a.pos.x, a.cell.x * S + 5.0, (a.cell.x + 1) * S - 5.0)

func _crane(a: Actor, b: Buttons) -> void:
	var v := b.move.limit_length(1.0) * WALK
	if v.length() < 0.2: return
	a.ang = v.angle()
	for d in [Vector2(v.x, 0), Vector2(0, v.y)]:
		if _fits(a.pos + d): a.pos += d; a.moving = true; a.walk += d.length()
	a.cell = cell_of(a.pos); a.z = top(a.cell)

func _fits(p: Vector2) -> bool:
	for o in [Vector2(-4, -4), Vector2(4, -4), Vector2(-4, 4), Vector2(4, 4)]:
		if not present(cell_of(p + o)): return false
	return true

func _dolly(a: Actor, b: Buttons) -> void:
	if a.on >= 0 and a.air == 0: a.pos.x += actors[a.on].dx
	if absf(b.move.x) > 0.25:
		a.pos.x = clampf(a.pos.x + signf(b.move.x) * WALK, -14.0, W * S + 14.0)
		a.ang = 0.0 if b.move.x > 0.0 else PI
		a.moving = true; a.walk += WALK
	if b.jump and a.air <= COYOTE and a.vz <= 0.0: a.vz = JUMP; a.air = COYOTE + 1; events.append("jump")
	var from := a.z
	a.vz -= GRAVITY; a.z += a.vz; a.air += 1
	if a.vz > 0.0: return
	var s := _support(a, from)
	if s.is_empty() or a.z > s[0]: return
	if s[2] == FOE:
		_stun(); a.stomp = true; a.z = s[0]; a.vz = JUMP * 0.9; a.air = COYOTE + 1
		return
	if a.vz < -1.3: events.append("land")
	a.z = s[0]; a.cell = s[1]; a.on = s[2]; a.vz = 0.0; a.air = 0
	a.pos.y = centre(a.cell).y

## Highest thing at or below `from` anywhere along the camera's line of sight: [height, cell, head].
## Of several lanes at that height, he takes the one nearest his own.
func _support(a: Actor, from: float) -> Array:
	var best: Array = []
	for o in [0.0, -3.0, 3.0]:
		var x := floori((a.pos.x + o) / S)
		var pick: Array = []
		for y in D:
			var c := Vector2i(x, y)
			if not present(c) or top(c) > from + 0.5: continue
			if pick.is_empty() or top(c) > pick[0] or (top(c) == pick[0] and absi(y - a.cell.y) <= absi(pick[1].y - a.cell.y)): pick = [top(c), c, -1]
		if not pick.is_empty() and (best.is_empty() or pick[0] > best[0]): best = pick
	for j in actors:
		if j == a or not used[j.idx] or j.air > 0 or absf(j.pos.x - a.pos.x) > 8.0 or _rests_on(j, a.idx): continue
		if j.z + HEAD <= from + 0.5 and (best.is_empty() or j.z + HEAD > best[0]): best = [j.z + HEAD, j.cell, j.idx]
	if foe.on_set and absf(foe.pos.x - a.pos.x) < 11.0 and foe.z + HEAD <= from + 0.5 and (best.is_empty() or foe.z + HEAD > best[0]): best = [foe.z + HEAD, a.cell, FOE]
	return best

func _rests_on(j: Actor, who: int) -> bool:
	var n := 0
	while j.on >= 0 and n < 6:
		if j.on == who: return true
		j = actors[j.on]; n += 1
	return false

# ---------------------------------------------------------------- everyone else

func _replay(a: Actor) -> void:
	a.moving = false
	if a.broken or tick > footage[a.idx].size(): return
	var f: Array = footage[a.idx][tick - 1]
	var ok := true
	if f[5] == 0:
		if f[4] < 0: ok = present(f[3])
		else:
			var j := actors[f[4]]
			ok = used[j.idx] and j.air == 0 and absf(j.pos.x - f[0].x) < 14.0 and absf(j.z + HEAD - f[1]) < 5.0
	if f[8]:                                       # he bounced off a hat that has to be there
		if foe.on_set and absf(foe.pos.x - f[0].x) < 16.0 and absf(foe.z + HEAD - f[1]) < 8.0: _stun()
		else: ok = false
	if not ok:
		a.broken = true; events.append("oops")
		if a.safe > 0: _put(a, footage[a.idx][a.safe - 1])
		a.moving = false
		return
	if f[2] != a.side: events.append("tick")
	a.walk += WALK if f[7] else 0.0
	_put(a, f)
	if a.air == 0: a.safe = tick

func _put(a: Actor, f: Array) -> void:
	a.pos = f[0]; a.z = f[1]; a.side = f[2]; a.cell = f[3]; a.on = f[4]; a.air = f[5]; a.ang = f[6]; a.moving = f[7]; a.vz = 0.0

# ---------------------------------------------------------------- the Adjuster

func _stun() -> void: foe.stun = 200; events.append("bonk")

func _adjuster() -> void:
	foe.moving = false; foe.chasing = -1
	if not foe.on_set:
		foe.away -= 1
		if foe.away > 0: return
		foe.on_set = true; foe.cell = Vector2i(data.foe.at[0], data.foe.at[1]); foe.next = foe.cell
		foe.pos = centre(foe.cell); foe.z = top(foe.cell); foe.stun = 40; foe.bored = 0
		events.append("foe")
		return
	if not present(foe.cell):                      # someone dropped the set from under him
		foe.on_set = false; foe.away = 360; events.append("bonk")
		return
	if foe.stun > 0: foe.stun -= 1; return
	if foe.pos.distance_to(centre(foe.next)) < 1.0 or not present(foe.next): foe.next = _foe_step()
	var to := centre(foe.next) - foe.pos
	if to.length() > 0.8 and present(foe.next):
		foe.ang = to.angle(); foe.pos += to.normalized() * FOE_WALK; foe.walk += FOE_WALK; foe.moving = true
		if present(cell_of(foe.pos)): foe.cell = cell_of(foe.pos); foe.z = top(foe.cell)
	for a in actors:
		if not used[a.idx] or a.broken or a.still > CUTOUT: continue
		var hit := absf(a.pos.x - foe.pos.x) < 9.0 and absf(a.z - foe.z) < 13.0 if a.side else a.pos.distance_to(foe.pos) < 11.0
		if not hit: continue
		events.append("oops")
		if a.idx == live and tick >= footage[live].size(): caught = true
		else: a.broken = true; a.caught = true; a.safe = tick; a.moving = false; a.air = 0; a.vz = 0.0

## One cell along the floor plan toward the nearest Chet he can hear, or home to his post.
func _foe_step() -> Vector2i:
	var from := {foe.cell: foe.cell}
	var todo: Array = [foe.cell]
	var goal := foe.cell
	var post := Vector2i(data.foe.at[0], data.foe.at[1])
	foe.bored += 20
	while todo:
		var c: Vector2i = todo.pop_front()
		var seen := false
		for a in actors:
			if used[a.idx] and not a.broken and a.still <= CUTOUT and a.cell == c: seen = true; foe.chasing = a.idx
		if seen: goal = c; foe.bored = 0; break
		if c == post and foe.bored > 1800: goal = c
		for o in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			if present(c + o) and not from.has(c + o): from[c + o] = c; todo.append(c + o)
	while from[goal] != foe.cell and goal != foe.cell: goal = from[goal]
	return goal

## Cuts the end off a Chet's footage, back to a moment when he stood on something.
func trim(who: int, ticks: int) -> void:
	var f: Array = footage[who]
	var n := maxi(0, f.size() - ticks)
	while n > 0 and f[n - 1][5] != 0: n -= 1
	footage[who] = f.slice(0, n)
