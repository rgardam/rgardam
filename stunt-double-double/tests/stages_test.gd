extends SceneTree
## Plays every stage from the solver's answers: godot --headless --path . -s tests/stages_test.gd
var sim: StageSim
var clock := 0                 # everyone waits until the move before his is finished
var fails := 0

func b(move := Vector2.ZERO, jump := false, swap := false) -> StageSim.Buttons:
	var x := StageSim.Buttons.new(); x.move = move; x.jump = jump; x.swap = swap; return x

func pick(who: int) -> void:
	sim.restart(who)
	while not sim.in_control(): sim.step(b())
	while sim.tick < clock: sim.step(b())

func move(kind: String, target) -> bool:
	var a := sim.me()
	if a.side != (kind != "crane"): sim.step(b(Vector2.ZERO, false, true))
	var n := 0
	if kind == "crane":
		var goal := sim.centre(Vector2i(target[0], target[1]))
		while a.pos.distance_to(goal) > 3.0 and n < 200: n += 1; sim.step(b((goal - a.pos).normalized()))
		return a.cell == Vector2i(target[0], target[1])
	var who := int(target) if kind == "head" else -1
	var there := func() -> bool: return a.air == 0 and (a.on == who if who >= 0 else a.on < 0 and a.cell == Vector2i(target[0], target[1]))
	while n < 260 and not sim.fell and not sim.caught:
		n += 1
		var x: float = sim.actors[who].pos.x if who >= 0 else sim.centre(Vector2i(target[0], target[1])).x
		var d := x - a.pos.x
		if there.call() and absf(d) < 5.0: return true
		var level: float = sim.actors[who].z + StageSim.HEAD if who >= 0 else sim.top(Vector2i(target[0], target[1]))
		var ahead := Vector2(signf(d), 0) if absf(d) > 1.5 else Vector2.ZERO
		# jump at the last moment before the edge, or straight up when the target is overhead
		var probe := StageSim.Actor.new(); probe.idx = a.idx; probe.cell = a.cell; probe.pos = a.pos + ahead * StageSim.WALK; probe.on = a.on
		var under := sim._support(probe, a.z)
		var edge: bool = under.is_empty() or under[0] < a.z - 1.0
		var hop: bool = a.air == 0 and ((edge and level > a.z - 40.0) or (level > a.z + 1.0 and absf(d) < 26.0) or _foe_ahead(a, d))
		sim.step(b(ahead, hop))
	return there.call()

func _foe_ahead(a: StageSim.Actor, d: float) -> bool:
	var gap := (sim.foe.pos.x - a.pos.x) * signf(d)
	return sim.foe.on_set and sim.foe.stun == 0 and gap > 0.0 and gap < 44.0 and absf(sim.foe.z - a.z) < 4.0

## CARDBOARD by hand: 2 dances in the corner to draw the Adjuster while 1 slips past to the mark.
func cardboard() -> String:
	pick(1); move("crane", [0, 1])
	while sim.foe.pos.distance_to(sim.me().pos) > 34.0 and sim.tick < 900: sim.step(b(Vector2(1 if (sim.tick / 12) % 2 else -1, 0)))
	var drawn := sim.tick
	for i in 40: sim.step(b())
	if sim.caught: return "decoy caught"
	pick(0)
	while sim.tick < drawn - 30: sim.step(b())
	if not (move("crane", [0, 5]) and move("crane", [5, 5])) or sim.caught: return "runner caught at %s" % sim.me().cell
	clock = sim.tick + 60
	pick(1)
	if not (move("dolly", [5, 1]) and move("dolly", [7, 0]) and move("dolly", [8, 0]) and move("dolly", [10, 0]) and move("dolly", [11, 0])): return "decoy could not leave: %s caught %s foe %s" % [sim.me().cell, sim.caught, sim.foe.cell]
	clock = sim.tick; pick(0)
	if not (move("dolly", [7, 6]) and move("dolly", [8, 6]) and move("dolly", [10, 0]) and move("dolly", [11, 0]) and move("dolly", [13, 6]) and move("dolly", [15, 6])): return "runner could not leave: %s caught %s" % [sim.me().cell, sim.caught]
	clock = sim.tick; pick(1)
	return "" if move("dolly", [13, 6]) else "decoy not home"

func _init() -> void:
	var stages := StageSim.load_all()
	var answers: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/solutions.json"))
	for i in stages.size():
		sim = StageSim.new(stages[i]); clock = 0
		var who := 0
		var bad := ""
		if stages[i].name == "CARDBOARD": bad = cardboard(); answers[i] = []
		for s in answers[i]:
			if int(s[0]) != who: who = int(s[0]); pick(who)
			if sim.caught or not move(s[1], s[2]): bad = "stuck at %s: cell %s z %.0f t %.0f caught %s" % [str(s), str(sim.me().cell), sim.me().z, sim.tick / 60.0, sim.caught]; break
			sim.step(b()); clock = sim.tick
		for k in 40: sim.step(b())
		var broken := sim.actors.filter(func(a): return a.broken).size()
		var ok := bad == "" and sim.won() and broken == 0
		fails += int(not ok)
		print("%s  %s (%.0fs of film, %d lost the plot) %s" % ["ok  " if ok else "FAIL", stages[i].name, sim.tick / 60.0, broken, bad])
	# leaving a mark early must break the footage that relied on it, and only then
	sim = StageSim.new(stages[1]); clock = 0
	move("crane", [3, 6]); move("dolly", [1, 6]); clock = sim.tick
	pick(1); var crossed := move("dolly", [5, 0]) and move("dolly", [8, 2])
	var until := sim.tick
	pick(0); move("dolly", [3, 5])
	while sim.tick < until + 30: sim.step(b())
	print("%s  leaving a mark too early breaks the other take" % ("ok  " if crossed and sim.actors[1].broken else "FAIL")); fails += int(not (crossed and sim.actors[1].broken))
	# picking him up again carries on from the last frame that made sense
	pick(1); sim.step(b()); var fixed: bool = not sim.me().broken and sim.footage[1].size() == sim.tick
	print("%s  a broken take can be picked up again" % ("ok  " if fixed else "FAIL")); fails += int(not fixed)
	print("PASS" if fails == 0 else "%d FAILED" % fails); quit(fails)
