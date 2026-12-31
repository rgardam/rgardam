extends SceneTree
## Takes screenshots of the real game: xvfb-run godot --path . -s tests/shots.gd -- <folder>
var g
var dir := "."
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: dir = a[0]
	run.call_deferred()
## Drawing is off except around a picture, which needs --fixed-fps 60 to keep game time right.
func snap(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, n])
	RenderingServer.render_loop_enabled = false
func tap(k: Key) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.pressed = true; root.push_input(e); Input.parse_input_event(e)
	await physics_frame
	var f := InputEventKey.new(); f.physical_keycode = k; Input.parse_input_event(f)
func walk(points: Array) -> void:
	for p in points:
		var n := 0
		while g.state == g.PLAY and g.sim.player().pos.distance_to(p * 16) > 7 and n < 900:
			n += 1
			g.stick_id = 9; g.stick = (p * 16 - g.sim.player().pos).normalized()
			await physics_frame
	g.stick_id = -1; g.stick = Vector2.ZERO
func until(s: int) -> void:
	while g.state != s: await physics_frame
func run() -> void:
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	await process_frame
	await snap("1_title"); await tap(KEY_ENTER); await snap("2_slate"); await until(g.PLAY)
	await snap("3_start")
	await walk([Vector2(19.5, 31), Vector2(19.8, 27), Vector2(20, 20.5), Vector2(24, 20.5)]); await snap("4_mark")
	await tap(KEY_R); await snap("5_cut"); await until(g.PLAY)
	await walk([Vector2(17.5, 26.9), Vector2(10.5, 26.9), Vector2(10.5, 23.5)])
	g.pressed.swap = true
	for i in 5: await physics_frame
	await snap("a_fold")
	for i in 20: await physics_frame
	await snap("b_side")
	var n := 0
	var gap := false
	while g.sim.player().pos.x < 24.5 * 16 and n < 600:
		n += 1
		var p = g.sim.player()
		var ahead: float = g.sim.height_at(floori((p.pos.x + 9) / 16), floori(p.pos.y / 16))
		g.stick_id = 9; g.stick = Vector2.RIGHT
		if ahead > p.z + 4 or ahead < p.z - 4: g.pressed.roll = true
		if p.pos.x > 19.8 * 16 and not gap: gap = true; await snap("c_gap")
		await physics_frame
	g.stick_id = -1; g.stick = Vector2.ZERO
	await snap("d_roof"); await tap(KEY_R); await until(g.CUT); await until(g.PLAY)
	await walk([Vector2(20.2, 30.2)]); await tap(KEY_E); await walk([Vector2(30, 31.5), Vector2(33, 24)]); await snap("6_drive")
	await tap(KEY_E); await walk([Vector2(35, 21.5), Vector2(39, 21.5), Vector2(39.5, 21.5)]); g.pressed.swap = true
	for i in 14: await physics_frame
	await snap("e_yardside")
	if g.state == g.PLAY: await until(g.CUT)
	await snap("8_dead"); print("cause: ", g.sim.cause)
	quit()
