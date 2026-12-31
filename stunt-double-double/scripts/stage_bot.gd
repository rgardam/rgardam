class_name StageBot extends RefCounted
## Performs one move of a solution with ordinary button presses. Dot's demonstrations and the tests share it.
var sim: StageSim

func _init(s: StageSim) -> void: sim = s

static func press(move := Vector2.ZERO, jump := false, swap := false) -> StageSim.Buttons:
	var x := StageSim.Buttons.new(); x.move = move; x.jump = jump; x.swap = swap; return x

## kind is "crane" or "dolly" with a cell, or "head" with a Chet's number.
func move(kind: String, target) -> bool:
	var a := sim.me()
	if a.side != (kind != "crane"): sim.step(press(Vector2.ZERO, false, true))
	var n := 0
	if kind == "crane":
		var goal := sim.centre(Vector2i(target[0], target[1]))
		while a.pos.distance_to(goal) > 3.0 and n < 200: n += 1; sim.step(press((goal - a.pos).normalized()))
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
		sim.step(press(ahead, hop))
	return there.call()

func _foe_ahead(a: StageSim.Actor, d: float) -> bool:
	var gap := (sim.foe.pos.x - a.pos.x) * signf(d)
	return sim.foe.on_set and sim.foe.stun == 0 and gap > 0.0 and gap < 44.0 and absf(sim.foe.z - a.z) < 4.0
