extends Node2D
enum { TITLE, SLATE, PLAY, CUT, WIN, LOSE }

const SOUNDS := {"zap": "zap", "boom": "boom", "crash": "crash", "roll": "roll", "hurt": "hurt", "door": "door", "reel": "reel", "mark": "mark", "oops": "oops", "win": "win", "swap": "swap", "jump": "jump", "land": "door"}
const LINES := ["ONE CHET WAS NEVER GOING TO COVER IT.", "CRITICS ARE CALLING HIM 'PLURAL'.", "HE GAVE HIS LIFE FOR CINEMA. IT ASKED FOR SECONDS.", "HIS ONLY BACKUP IS A BACKUP OF HIM.", "THERE IS ONE CHET LEFT IN THE BUDGET.", ""]

var sim := Sim.new()
var view: WorldView
var side_view: SideView
var hud := Hud.new()
var flip := 0.0             # 0 = crane, 1 = dolly; in between, the picture folds
var cam := Camera2D.new()
var state: int = TITLE
var timer := 0.0
var shake := 0.0
var touch := DisplayServer.is_touchscreen_available()
var stick_id := -1
var stick_from := Vector2.ZERO
var stick := Vector2.ZERO
var pressed := {}
var held_roll := -1
var players: Array[AudioStreamPlayer] = []
var engine := AudioStreamPlayer.new()
var music := AudioStreamPlayer.new()
var streams := {}

func _ready() -> void:
	sim.reset_scene()
	view = WorldView.new(sim); add_child(view)
	var tint := CanvasModulate.new(); tint.color = Color(0.9, 0.84, 1.0); add_child(tint)
	cam.limit_left = 0; cam.limit_top = 0; cam.limit_right = Level.W * 16; cam.limit_bottom = Level.H * 16
	cam.position = Level.START; add_child(cam)
	var stage := CanvasLayer.new(); stage.layer = 0; add_child(stage)
	side_view = SideView.new(sim, view); side_view.set_anchors_preset(Control.PRESET_FULL_RECT); side_view.mouse_filter = Control.MOUSE_FILTER_IGNORE; stage.add_child(side_view)
	var layer := CanvasLayer.new(); layer.layer = 1; add_child(layer)
	hud.main = self; hud.set_anchors_preset(Control.PRESET_FULL_RECT); hud.mouse_filter = Control.MOUSE_FILTER_IGNORE; layer.add_child(hud)
	var tape := CanvasLayer.new(); tape.layer = 5; add_child(tape)
	var film := ColorRect.new(); film.set_anchors_preset(Control.PRESET_FULL_RECT); film.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new(); mat.shader = preload("res://scripts/tape.gdshader"); film.material = mat; tape.add_child(film)
	for n in SOUNDS: streams[n] = load("res://audio/%s.wav" % SOUNDS[n])
	streams["clap"] = load("res://audio/clap.wav")
	for i in 8:
		var a := AudioStreamPlayer.new(); a.volume_db = -5; add_child(a); players.append(a)
	engine.stream = _looped("engine"); engine.volume_db = -80; add_child(engine)
	music.stream = _looped("music"); music.volume_db = -11; add_child(music)
	get_window().size_changed.connect(_fit); _fit()

func _fit() -> void:
	var w := get_window()
	var tall := w.size.y > w.size.x
	w.content_scale_size = Vector2i(270, 400) if tall else Vector2i(480, 270)

func _looped(n: String) -> AudioStreamWAV:
	var s: AudioStreamWAV = load("res://audio/%s.wav" % n).duplicate()
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_end = int(s.get_length() * s.mix_rate)
	return s

func play(n: String) -> void:
	for a in players:
		if not a.playing: a.stream = streams[n]; a.pitch_scale = randf_range(0.94, 1.06); a.play(); return

func side_shown() -> bool: return flip > 0.5

## Folds the map flat along Chet's lane, then opens it again from the side.
func _show_camera(dt: float) -> void:
	flip = move_toward(flip, 1.0 if sim.player().side and state != TITLE else 0.0, dt * 5.5)
	var k := maxf(0.02, 1.0 - flip * 2.0)
	view.scale.y = k; view.position.y = sim.player().pos.y * (1.0 - k)
	view.visible = not side_shown()
	side_view.visible = side_shown()
	side_view.fold = clampf(flip * 2.0 - 1.0, 0.02, 1.0)

func trailer_line() -> String: return LINES[mini(sim.takes.size() - 1, LINES.size() - 1)]

func touch_buttons() -> Array:
	var s := hud.size
	return [["CAR", s - Vector2(76, 34), 21.0, Color("35b7e8")], ["JUMP" if sim.player().side else "ROLL", s - Vector2(32, 62), 21.0, Color("8f7bff")], ["CAM", s - Vector2(84, 84), 19.0, Color("2fc4b2")], ["CUT", Vector2(s.x - 24, s.y - 122), 16.0, Color("ff4f8b")]]

# ------------------------------------------------------------------ input

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_E: pressed.use = true
			KEY_SPACE: pressed.roll = true; pressed.go = true
			KEY_R: pressed.cut = true
			KEY_Q, KEY_TAB: pressed.swap = true
			KEY_ENTER, KEY_KP_ENTER: pressed.go = true; pressed.use = true
			KEY_M: AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
	elif e is InputEventMouseButton and e.pressed: pressed.go = true
	elif e is InputEventScreenTouch:
		touch = true
		if not e.pressed:
			if e.index == stick_id: stick_id = -1; stick = Vector2.ZERO
			if e.index == held_roll: held_roll = -1
			return
		pressed.go = true
		if state != PLAY: return
		for b in touch_buttons():
			if e.position.distance_to(b[1]) < b[2] + 7.0:
				match b[0]:
					"CAR": pressed.use = true
					"ROLL", "JUMP": pressed.roll = true; held_roll = e.index
					"CAM": pressed.swap = true
					"CUT": pressed.cut = true
				return
		if e.position.x < hud.size.x * 0.6 and stick_id < 0: stick_id = e.index; stick_from = e.position; stick = Vector2.ZERO
	elif e is InputEventScreenDrag and e.index == stick_id: stick = ((e.position - stick_from) / 24.0).limit_length(1.0)

func _down(a: Key, b: Key) -> float: return 1.0 if Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) else 0.0

func _buttons() -> Sim.Buttons:
	var b := Sim.Buttons.new()
	b.move = Vector2(_down(KEY_D, KEY_RIGHT) - _down(KEY_A, KEY_LEFT), _down(KEY_S, KEY_DOWN) - _down(KEY_W, KEY_UP))
	if stick_id >= 0: b.move = stick; b.stick = true
	elif touch and b.move == Vector2.ZERO: b.stick = true
	b.use = pressed.has("use"); b.swap = pressed.has("swap")
	b.roll = pressed.has("roll") or (sim.player().car >= 0 and (Input.is_physical_key_pressed(KEY_SPACE) or held_roll >= 0))
	return b

# ------------------------------------------------------------------ flow

func _physics_process(dt: float) -> void:
	timer -= dt
	match state:
		TITLE:
			if pressed.has("go"):
				music.play(); engine.play(); _slate()
		SLATE:
			if timer <= 0.0: state = PLAY
		PLAY:
			if pressed.has("cut") and sim.tick > 20: sim.finish_take("HE NAILED IT, PROBABLY")
			elif not is_equal_approx(flip, 1.0 if sim.player().side else 0.0): return _swapping(dt)      # time waits for the camera
			else: sim.step(_buttons())
			_drain()
			if sim.won: state = WIN; timer = 0.8
			elif sim.over:
				play("clap"); timer = 2.4
				state = CUT if sim.takes.size() < Sim.MAX_TAKES else LOSE
		CUT:
			if timer <= 0.0 or (pressed.has("go") and timer < 1.8): sim.start_take(); _slate()
		WIN, LOSE:
			if timer <= 0.0 and pressed.has("go"): sim.reset_scene(); _slate()
	pressed.clear()
	_show_camera(dt)
	var p := sim.player()
	var aim := p.pos + (p.vel * 0.35 if p.car >= 0 else Vector2.ZERO)
	cam.position = aim if state == SLATE else cam.position.lerp(aim, 1.0 - exp(-7.0 * dt))
	shake = maxf(0.0, shake - dt * 14.0)
	cam.offset = Vector2(randf_range(-shake, shake), randf_range(-shake, shake)).round()
	var loud := -80.0
	if state == PLAY and p.car >= 0: loud = -17.0; engine.pitch_scale = 0.8 + p.vel.length() / 120.0
	engine.volume_db = loud

func _swapping(dt: float) -> void:
	pressed.erase("swap")
	_show_camera(dt)

func _slate() -> void:
	view.skids.clear(); view.bits.clear()
	state = SLATE; timer = 0.8; play("clap")

func _drain() -> void:
	for e in sim.events:
		var near: bool = e[1].distance_to(sim.player().pos) < 330.0
		if SOUNDS.has(e[0]) and near: play(e[0])
		match e[0]:
			"boom": view.burst(e[1], 60, 170, [Color("ffd75e"), Color("ff9a3c"), Color("ff4f8b"), Color("6a5a78")], 1.0); shake = 7.0 if near else shake
			"crash": view.burst(e[1], 10, 90, [Color("ffd75e"), Color("ffeed6")]); shake = maxf(shake, 3.0 if near else 0.0)
			"spark": view.burst(e[1], 5, 60, [Color("ff9a3c"), Color("ffeed6")], 0.3)
			"hurt": view.burst(e[1], 8, 70, [Color("ffeed6"), Color("ffd75e")], 0.4); shake = maxf(shake, 2.0 if near else 0.0)
			"down": view.burst(e[1], 14, 60, [Color("cbb9dc"), Color("ffd75e")], 0.7)     # dust and stars, no gore
			"roll": view.burst(e[1], 5, 30, [Color("cbb9dc")], 0.4)
			"reel": view.burst(e[1], 16, 80, [Color("ffd75e"), Color("ffeed6")], 0.6)
	sim.events.clear()
