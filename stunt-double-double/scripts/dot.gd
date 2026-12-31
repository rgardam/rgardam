class_name Dot extends RefCounted
## Dot, the script supervisor. She knows the shortest way to finish from any position
## (levels/hints.json, made by tools/solve.py) and steps in when nothing has improved for a while.
## Level 1: says what to do and marks the spot. Level 2: a ghost shows the move.

static var all_tables: Array = []

var sim: StageSim
var table: Dictionary
var cells: Array[Vector2i] = []
var level := 0
var waiting := 0.0                # seconds without getting closer
var best := 9999
var patience := 22.0
var line := ""
var key := ""                     # the button to press now, shown over Chet
var spot := Vector2i(-1, -1)      # where to go
var spot_head := -1               # or whose head
var ghost: Array = []
var ghost_for := ""
var cheer := 0.0

func _init(s: StageSim, number: int) -> void:
	if all_tables.is_empty(): all_tables = JSON.parse_string(FileAccess.get_file_as_string("res://levels/hints.json"))
	sim = s; table = all_tables[number]
	for y in s.D:
		for x in s.W:
			if s.char_at(Vector2i(x, y)) != ".": cells.append(Vector2i(x, y))
	patience = [1.5, 7.0][number] if number < 2 else 22.0

func ask() -> void:
	level = mini(level + 1, 2); waiting = 0.0; ghost_for = ""

## Where everyone ends up: the live Chet now, the rest at the end of their footage.
func places() -> Array:
	var out: Array = []
	for a in sim.actors:
		var cell := a.cell
		var on := a.on
		if a.idx != sim.live and not a.broken and not sim.footage[a.idx].is_empty(): cell = sim.footage[a.idx][-1][3]; on = sim.footage[a.idx][-1][4]
		out.append(cells.size() + on if on >= 0 and on < sim.count() else cells.find(cell))
	return out

func index(p: Array) -> int:
	var i := 0
	for c in p: i = i * (cells.size() + sim.count()) + int(c)
	return i

## The next move as [who, kind, target], preferring the Chet already on camera. Empty if there is no way on.
func next_move(p: Array, who: int) -> Array:
	var i := index(p)
	if int(table.left[i]) <= 0: return []
	for k in sim.count():
		var w := (who + k) % sim.count()
		var code := int(table.go[i * sim.count() + w])
		if code >= 0: return [w, ["crane", "dolly", "head"][code / 1000], code % 1000]
	return []

func update(dt: float) -> void:
	cheer = maxf(0.0, cheer - dt)
	var me := sim.me()
	if me.air > 0: return
	for a in sim.actors:
		if a.broken:
			waiting += dt; _wake()
			_tell("CHET %d LOST HIS PLACE. PRESS %d TO CARRY ON AS HIM" % [a.idx + 1, a.idx + 1], str(a.idx + 1)); return
	var p := places()
	if p.has(-1): return
	var left := int(table.left[index(p)])
	if left >= 0 and left < best:
		if level > 0 and best < 9999 and left > 0: cheer = 1.2
		best = left; waiting = 0.0
		if level == 2: level = 1                     # one demonstration at a time
	waiting += dt
	_wake()
	if left == 0: _tell("HOLD THAT POSE!", ""); return
	var m := next_move(p, sim.live)
	if m.is_empty():
		_tell("THERE IS NO WAY ON FROM HERE. PRESS Z TO REWIND, OR R TO RESHOOT", "Z"); return
	if m[0] != sim.live:
		_tell(("BRING IN CHET %d: PRESS %d" if not sim.used[m[0]] else "CHET %d GOES NEXT: PRESS %d") % [m[0] + 1, m[0] + 1], str(m[0] + 1)); return
	var steps := [m]
	while m[1] == "crane" and steps.size() < 12:        # a walk across the map is one instruction
		p[m[0]] = m[2]
		var n := next_move(p, m[0])
		if n.is_empty() or n[0] != m[0] or n[1] != "crane": break
		m = n; steps.append(m)
	var side: bool = m[1] != "crane"
	if side != me.side:
		_tell("PRESS Q FOR THE SIDE VIEW. IT IGNORES DEPTH, SO WHAT LINES UP CONNECTS" if side else "PRESS Q FOR THE TOP VIEW. IT IGNORES HEIGHT, SO WHAT TOUCHES CONNECTS", "Q")
		_point(m); return
	if m[1] != "head" and not sim.present(cells[m[2]]): _tell("WAIT FOR THE GLOWING PIECE TO COME UP, THEN GO", "")
	elif m[1] == "head": _tell("JUMP UP ONTO CHET %d'S HEAD: SPACE" % (m[2] - cells.size() + 1), "SPACE")
	elif not side: _tell("WALK TO THE GLOWING SPOT. IT TOUCHES, SO YOU CAN STEP ACROSS", "")
	else:
		var c := cells[m[2]]
		var walk := c.x != me.cell.x and sim.top(c) == me.z
		for x in range(mini(c.x, me.cell.x), maxi(c.x, me.cell.x)): walk = walk and _floor_in(x, me.z)
		_tell("WALK TO THE GLOWING SPOT. IT LINES UP, SO THERE IS NO GAP" if walk else "JUMP TO THE GLOWING SPOT: RUN, THEN PRESS SPACE AT THE EDGE" if c.x != me.cell.x else "JUMP STRAIGHT UP: SPACE", "" if walk else "SPACE")
	_point(m)
	var want := "%s %s" % [index(places()), m]
	if level >= 2 and ghost_for != want: ghost_for = want; _demonstrate(steps)

func _floor_in(x: int, z: float) -> bool:
	for y in sim.D:
		if sim.present(Vector2i(x, y)) and sim.top(Vector2i(x, y)) == z: return true
	return false

func _wake() -> void:
	if level < 2 and waiting > (patience if level == 0 else 12.0): level += 1; waiting = 0.0; ghost_for = ""

func _tell(s: String, k: String) -> void: line = s; key = k; spot = Vector2i(-1, -1); spot_head = -1; if level < 2 or k == "Q": ghost = []
func _point(m: Array) -> void:
	if m[1] == "head": spot_head = m[2] - cells.size()
	else: spot = cells[m[2]]

## Films the move on a copy of the set and hands the frames to the view.
func _demonstrate(steps: Array) -> void:
	var copy := StageSim.new(sim.data)
	for i in sim.count(): copy.footage[i] = sim.footage[i].duplicate(); copy.used[i] = sim.used[i]
	copy.restart(sim.live)
	var last := 0
	for f in copy.footage: last = maxi(last, f.size())
	while copy.tick < last or not copy.in_control(): copy.step(StageBot.press())
	var from: int = copy.footage[copy.live].size()
	var bot := StageBot.new(copy)
	for m in steps: bot.move(m[1], m[2] - cells.size() if m[1] == "head" else [cells[m[2]].x, cells[m[2]].y])
	ghost = copy.footage[copy.live].slice(from)
