extends SceneTree
## Plays the scene with a bot: godot --headless --path . -s tests/playthrough.gd
var sim := Sim.new()
var fails := 0

func check(what: String, ok: bool) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func go(points: Array, slack := 5.0, dodge := false) -> bool:
	for p in points:
		var q: Vector2 = p * 16
		var guard := 0
		while sim.player().pos.distance_to(q) > slack:
			if sim.over or guard > 900: return false
			guard += 1
			var b := Sim.Buttons.new()
			b.move = (q - sim.player().pos).normalized(); b.stick = true
			b.roll = dodge and sim.player().car < 0 and guard % 45 == 20
			sim.step(b)
	return true

func use() -> void:
	var b := Sim.Buttons.new(); b.use = true; sim.step(b)

func idle(n: int) -> void:
	for i in n: sim.step(Sim.Buttons.new())

func next(why := "CUT") -> void:
	sim.finish_take(why); sim.start_take()

const TO_A := [Vector2(19.5, 31), Vector2(19.8, 27), Vector2(20, 20.5), Vector2(24, 20.5)]
const TO_CRATE := [Vector2(17.5, 26.9), Vector2(10.5, 26.9), Vector2(10.5, 23.5)]

func press(swap := false, jump := false, x := 0.0) -> void:
	var b := Sim.Buttons.new(); b.swap = swap; b.roll = jump; b.move.x = x; sim.step(b)

## Side camera: run right to `to`, jumping when something is in the way or the roof ends.
func hop(to: float) -> bool:
	var guard := 0
	while sim.player().pos.x < to * 16 and guard < 600 and not sim.over:
		guard += 1
		var p := sim.player()
		var ahead := sim.height_at(floori((p.pos.x + 9) / 16), floori(p.pos.y / 16))
		press(false, ahead > p.z + 4 or ahead < p.z - 4, 1.0)
	return sim.player().pos.x >= to * 16

func _init() -> void:
	sim.reset_scene()
	check("orange mark reached", go(TO_A))
	idle(10); check("yard gate opens", sim.gate_open[0])
	var p1 := sim.player().pos
	next()
	check("yard gate starts shut", not sim.gate_open[0])
	check("top-down alone cannot reach the roof", go(TO_CRATE) and not go([Vector2(24.5, 23.5)]) and sim.player().z == 0.0)
	sim.start_take()
	go(TO_CRATE); press(true); check("dolly camera on", sim.player().side)
	check("blue mark reached over the roofs", hop(24.5) and sim.on_mark(sim.player(), 1))
	idle(10); check("exit gate opens", sim.gate_open[1])
	check("take 1 replayed to the same spot", sim.chets[0].pos == p1 and sim.chets[0].state == Sim.S.HOLD)
	check("take 1 holds the yard open", sim.gate_open[0])
	next()
	# decoy: draws the lamp from the north of the yard
	go([Vector2(28.5, 31), Vector2(33, 21.5), Vector2(39, 21.5), Vector2(41.5, 15.5)], 5.0, true)
	while not sim.over and sim.tick < 1500: idle(1)
	check("the lamp gets the decoy", sim.over and sim.cause.begins_with("SAFETY"))
	print("      decoy: ", sim.cause, " at ", sim.tick / 60.0, "s"); sim.start_take()
	# star: park outside, grab the reel behind the decoy's back, drive out
	go([Vector2(20.2, 30.2)], 8.0); use()
	check("in the car", sim.player().car == 0)
	go([Vector2(30, 31.5), Vector2(33, 24)], 14.0)
	while sim.player().car >= 0 and sim.cars[0].vel.length() > 5: sim.step(stop())
	use()
	var got := go([Vector2(36, 21.5), Vector2(39, 21.5), Vector2(41, 28), Vector2(48, 28.5), Vector2(50.5, 25), Vector2(49.5, 21.5)], 5.0, true)
	check("reel picked up", got and sim.reel_holder == sim.player().idx)
	print("      hp ", sim.player().hp, " t ", sim.tick / 60.0)
	go([Vector2(50.5, 25), Vector2(48, 28.5), Vector2(41, 28), Vector2(39, 21.5), Vector2(35.5, 21.5)], 5.0, true)
	go([sim.cars[0].pos / 16 + Vector2(1.2, 0)], 6.0); use()
	go([Vector2(32, 18), Vector2(32, 9), Vector2(32, 1.5)], 14.0)
	check("scene won in 4 takes", sim.won)
	print("      %s, %d tick, hp %d" % [sim.cause, sim.tick, sim.player().hp if sim.player() else 0])
	# a hop over traffic: stand in the lane, jump as each car arrives
	sim.reset_scene(); sim.player().pos = Vector2(45, 38.6) * 16; press(true)
	var jumped := 0
	while not sim.over and sim.tick < 1500:
		var soon := false
		for t in sim.traffic: soon = soon or (absf(t[0].y - sim.player().pos.y) < 9 and t[0].x > sim.player().pos.x and t[0].x - sim.player().pos.x < 34)
		if soon and sim.player().air < 2: jumped += 1
		press(false, soon)
	check("cars can be jumped over", jumped > 0 and not sim.over)
	# continuity: steal the car a past take drove
	sim.reset_scene(); go([Vector2(20.2, 30.2)], 8.0); idle(60); use(); go([Vector2(30, 31.5), Vector2(31, 20)], 14.0); next()
	go([Vector2(20.2, 30.2)], 8.0); use(); go([Vector2(27, 31.5)], 14.0); idle(120)
	check("a robbed clone loses the plot", sim.chets[0].state == Sim.S.CONFUSED)
	# fuzz: random players must never leave the map, and replays must match
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	var inside := true; var same := true; var endings := {}
	for run in 12:
		sim.reset_scene()
		for t in 6:
			var b := Sim.Buttons.new()
			while not sim.over and sim.tick < 2400:
				if sim.tick % 30 == 0: b.move = Vector2.from_angle(rng.randf() * TAU) * float(rng.randf() > .1); b.stick = rng.randf() < .8
				b.use = rng.randf() < .02; b.swap = rng.randf() < .01; b.roll = rng.randf() < .03
				sim.step(b)
				var p := sim.player()
				if sim._blocked(p.pos, p.z) or not Rect2(0, 0, 1024, 704).has_point(p.pos): inside = false
				if t == 1 and not sim.over and sim.tick <= sim.chets[0].frames.size() and sim.chets[0].state == Sim.S.LIVE and sim.chets[0].pos != sim.chets[0].frames[sim.tick - 1][0]: same = false
			if not sim.over: sim.finish_take("CUT")
			endings[sim.cause] = endings.get(sim.cause, 0) + 1
			if not sim.won: sim.start_take()
	check("nobody ends up inside a wall", inside)
	check("replays follow their recordings", same)
	print("      ", endings)
	print("PASS" if fails == 0 else "%d FAILED" % fails)
	quit(fails)

func stop() -> Sim.Buttons:
	var b := Sim.Buttons.new(); b.stick = true; return b
