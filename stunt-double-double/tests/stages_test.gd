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

func move(kind: String, target) -> bool: return StageBot.new(sim).move(kind, target)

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
	sim = StageSim.new(stages[2]); clock = 0
	move("crane", [3, 6]); move("dolly", [1, 6]); clock = sim.tick
	pick(1); var crossed := move("dolly", [5, 0]) and move("dolly", [8, 2])
	var until := sim.tick
	pick(0); move("dolly", [3, 5])
	while sim.tick < until + 30: sim.step(b())
	print("%s  leaving a mark too early breaks the other take" % ("ok  " if crossed and sim.actors[1].broken else "FAIL")); fails += int(not (crossed and sim.actors[1].broken))
	# picking him up again carries on from the last frame that made sense
	pick(1); sim.step(b()); var fixed: bool = not sim.me().broken and sim.footage[1].size() == sim.tick
	print("%s  a broken take can be picked up again" % ("ok  " if fixed else "FAIL")); fails += int(not fixed)
	# do only what Dot says, from the start of every stage (without the Adjuster, whom she leaves to you)
	for i in stages.size():
		var d: Dictionary = stages[i].duplicate(); d.erase("foe")
		sim = StageSim.new(d); clock = 0
		var dot := Dot.new(sim, i)
		var n := 0
		while n < 60:
			n += 1
			var m := dot.next_move(dot.places(), sim.live)
			if m.is_empty(): break
			dot.level = 2; dot.update(0.01)
			if m[0] != sim.live: pick(m[0])
			var c: int = m[2] - dot.cells.size()
			if not move(m[1], c if m[1] == "head" else [dot.cells[m[2]].x, dot.cells[m[2]].y]): break
			sim.step(b()); clock = sim.tick
		for k in 40: sim.step(b())
		print("%s  following Dot finishes %s (%d steps)" % ["ok  " if sim.won() else "FAIL", d.name, n - 1]); fails += int(not sim.won())
	print("PASS" if fails == 0 else "%d FAILED" % fails); quit(fails)
