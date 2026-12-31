extends SceneTree
## Pictures of the stages: xvfb-run godot --path . --fixed-fps 60 -s tests/stage_shots.gd -- <folder> [WxH]
var g
var dir := "."
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	dir = a[0]
	run.call_deferred()
func snap(n: String) -> void:
	RenderingServer.render_loop_enabled = true            # drawing is off in between; needs --fixed-fps 60
	for i in 3: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, n])
	RenderingServer.render_loop_enabled = false
func wait(n: int) -> void:
	for i in n: await physics_frame
func hold(v: Vector2, n: int) -> void: g.stick_id = 9; g.stick = v; await wait(n); g.stick_id = -1; g.stick = Vector2.ZERO
func open(n: int) -> void:
	g.open_stage(n)
	while g.state != g.PLAY: await physics_frame
	await wait(40)
func run() -> void:
	g = load("res://stage.tscn").instantiate(); root.add_child(g); await wait(3)
	await snap("title")
	await open(0); await wait(130); await snap("dot_q")
	g.pressed.swap = true; await wait(40); g.pressed.help = true; await wait(75); await snap("dot_ghost")
	await open(3); g.pressed.help = true; await wait(5); g.pressed.help = true; await wait(40); await snap("dot_two")
	await open(1); await snap("s1_crane")
	g.pressed.swap = true; await wait(11); await snap("s1_tilt"); await wait(30); await snap("s1_dolly")
	await open(2); await hold(Vector2(-1, .6), 70); await snap("s2_crane")
	g.pressed.who = 1; await wait(20); g.pressed.swap = true; await wait(40); await snap("s2_dolly")
	await open(4); await hold(Vector2(-1, -1), 30); await hold(Vector2(1, 0), 20); await snap("s4_crane")
	g.pressed.swap = true; await wait(30); await snap("s4_dolly")
	await open(6); g.view.tilt = .45; g.held[1] = "LOOK"; await wait(20); await snap("s6_look"); g.held.clear()
	g.state = g.PHOTO; g.timer = 0; g.view.tilt = .15; await snap("photo")
	quit()
