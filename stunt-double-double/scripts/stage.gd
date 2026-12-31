extends Node2D
## Runs the puzzle stages: input, camera swaps, going back to a Chet, and the group shot.
enum { TITLE, SLATE, PLAY, PHOTO, THE_END }

var stages := StageSim.load_all()
var number := 0
var sim: StageSim
var dot: Dot
var view := StageView.new()
var hud := StageHud.new()
var state: int = TITLE
var timer := 0.0
var peek := false
var message := ""
var message_time := 0.0
var roll_speed := 1
var touch := DisplayServer.is_touchscreen_available()
var stick_id := -1
var stick_from := Vector2.ZERO
var stick := Vector2.ZERO
var held := {}                       # touch index -> button name
var pressed := {}
var speakers: Array[AudioStreamPlayer] = []
var sounds := {}
var music := AudioStreamPlayer.new()

func _ready() -> void:
	sim = StageSim.new(stages[0]); dot = Dot.new(sim, 0)
	var back := CanvasLayer.new(); add_child(back); back.add_child(view)
	var front := CanvasLayer.new(); front.layer = 2; add_child(front); front.add_child(hud)
	var tape := CanvasLayer.new(); tape.layer = 5; add_child(tape)
	var film := ColorRect.new(); tape.add_child(film)
	var mat := ShaderMaterial.new(); mat.shader = preload("res://scripts/tape.gdshader"); film.material = mat
	for c in [view, hud, film]: c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.g = self; view.show_stage(sim)
	for n in {"swap": "swap", "jump": "jump", "land": "door", "oops": "oops", "rise": "mark", "drop": "door", "bonk": "crash", "foe": "zap", "win": "win", "clap": "clap", "photo": "crash", "roll": "roll"}: sounds[n] = load("res://audio/%s.wav" % {"bonk": "crash", "foe": "zap", "land": "door", "rise": "mark", "drop": "door", "photo": "crash"}.get(n, n))
	for i in 6:
		var a := AudioStreamPlayer.new(); a.volume_db = -7; add_child(a); speakers.append(a)
	var s: AudioStreamWAV = load("res://audio/music.wav").duplicate()
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_end = int(s.get_length() * s.mix_rate)
	music.stream = s; music.volume_db = -14; add_child(music)
	var save := ConfigFile.new()
	if save.load("user://progress.cfg") == OK: number = clampi(save.get_value("film", "shot", 0), 0, stages.size() - 1)
	get_window().size_changed.connect(_fit); _fit()

func _fit() -> void:
	var w := get_window()
	w.content_scale_size = Vector2i(376, 480) if w.size.y > w.size.x else Vector2i(480, 270)

func play(n: String) -> void:
	if not sounds.has(n): return
	for a in speakers:
		if not a.playing: a.stream = sounds[n]; a.play(); return

func say(s: String, t := 1.6) -> void: message = s; message_time = t
func rolling() -> bool: return not sim.in_control() and not sim.fell and not sim.caught

func open_stage(n: int) -> void:
	number = n; sim = StageSim.new(stages[n]); dot = Dot.new(sim, n); view.dot = dot; view.show_stage(sim); view.tilt = 0.45
	state = SLATE; timer = 1.7; play("clap")
	var save := ConfigFile.new(); save.set_value("film", "shot", n); save.save("user://progress.cfg")

## Puts someone in front of the camera: everyone's footage runs, and he carries on where his ends.
func call_to_set(who: int) -> void:
	sim.restart(who)
	roll_speed = maxi(6, ceili(sim.footage[who].size() / 45.0))
	play("roll")

# ---------------------------------------------------------------- input

func touch_buttons() -> Array:
	var s := hud.size - Vector2(0, hud.film_height())
	return [["CAM", s - Vector2(76, 28), 21.0, Color("2fc4b2")], ["JUMP", s - Vector2(30, 48), 21.0, Color("8f7bff")], ["LOOK", s - Vector2(82, 74), 15.0, Color("35b7e8")], ["FAST", s - Vector2(24, 92), 15.0, Color("ff9a3c")], ["BACK", s - Vector2(60, 108), 15.0, Color("ff4f8b")]]

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_SPACE: pressed.jump = true; pressed.go = true
			KEY_ENTER, KEY_KP_ENTER: pressed.go = true
			KEY_Q, KEY_TAB: pressed.swap = true
			KEY_1, KEY_2, KEY_3, KEY_4: pressed.who = e.physical_keycode - KEY_1
			KEY_R: pressed.again = true
			KEY_Z, KEY_BACKSPACE: pressed.back = true
			KEY_H: pressed.help = true
			KEY_N: pressed.skip = 1
			KEY_P: pressed.skip = -1
			KEY_G: pressed.getaway = true
			KEY_M: AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
	elif e is InputEventMouseButton and e.pressed: pressed.go = true
	elif e is InputEventScreenTouch:
		touch = true
		if not e.pressed:
			held.erase(e.index)
			if e.index == stick_id: stick_id = -1; stick = Vector2.ZERO
			return
		pressed.go = true
		if state != PLAY: return
		if hud.help_button().grow(8).has_point(e.position): pressed.help = true; return
		var strip: float = hud.size.y - hud.film_height()
		if e.position.y > strip: pressed.who = clampi(int((e.position.y - strip - 3) / 9.0), 0, sim.count() - 1); return
		for b in touch_buttons():
			if e.position.distance_to(b[1]) < b[2] + 5.0:
				held[e.index] = b[0]
				match b[0]:
					"CAM": pressed.swap = true
					"JUMP": pressed.jump = true
					"BACK": pressed.back = true
				return
		if e.position.x < hud.size.x * 0.6 and stick_id < 0: stick_id = e.index; stick_from = e.position; stick = Vector2.ZERO
	elif e is InputEventScreenDrag and e.index == stick_id: stick = ((e.position - stick_from) / 24.0).limit_length(1.0)

func _down(a: Key, b: Key) -> float: return 1.0 if Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) else 0.0

func _buttons() -> StageSim.Buttons:
	var b := StageSim.Buttons.new()
	b.move = Vector2(_down(KEY_D, KEY_RIGHT) - _down(KEY_A, KEY_LEFT), _down(KEY_S, KEY_DOWN) - _down(KEY_W, KEY_UP))
	if stick_id >= 0: b.move = stick
	b.jump = pressed.has("jump") or (sim.me().side and pressed.has("up"))
	b.swap = pressed.has("swap")
	return b

# ---------------------------------------------------------------- flow

func _physics_process(dt: float) -> void:
	timer -= dt; message_time -= dt
	var keep := false
	match state:
		TITLE:
			if pressed.has("getaway"): get_tree().change_scene_to_file("res://main.tscn"); return
			if pressed.has("go"): music.play(); open_stage(number)
		SLATE:
			if timer <= 0.0 or (pressed.has("go") and timer < 1.2): state = PLAY
		PLAY: keep = _play(dt)
		PHOTO:
			view.tilt = move_toward(view.tilt, 0.12, dt)
			if timer <= 0.0 and pressed.has("go"):
				if number + 1 < stages.size(): open_stage(number + 1)
				else: state = THE_END; timer = 0.6; number = 0
		THE_END:
			if timer <= 0.0 and pressed.has("go"): open_stage(0)
	if not keep: pressed.clear()

## Returns true if a jump pressed now should wait for the camera to settle.
func _play(dt: float) -> bool:
	if pressed.has("skip"): open_stage(posmod(number + pressed.skip, stages.size())); return false
	view.on_touch = touch
	if pressed.has("help"): dot.ask(); view.ghost_at = 0.0; play("rise")
	peek = Input.is_physical_key_pressed(KEY_C) or held.values().has("LOOK")
	var goal := 0.45 if peek else (0.0 if sim.me().side else 1.0)
	view.tilt = move_toward(view.tilt, goal, dt * 3.4)
	if pressed.has("who") and pressed.who < sim.count():
		if pressed.who == sim.live and sim.in_control(): say("HE IS ALREADY ON CAMERA")
		else: call_to_set(pressed.who)
	elif pressed.has("again"): sim.footage[sim.live] = []; call_to_set(sim.live); return false
	elif pressed.has("back"): sim.trim(sim.live, maxi(0, sim.footage[sim.live].size() - sim.tick) + 90); call_to_set(sim.live); return false
	if rolling():
		for i in roll_speed:
			if sim.in_control(): break
			sim.step(StageSim.Buttons.new())
		sim.events.clear()
		return false
	if peek: return false
	if absf(view.tilt - goal) > 0.01: pressed.erase("swap"); return pressed.has("jump")
	if sim.tick >= StageSim.FILM: say("OUT OF FILM. Z TO REWIND, R TO RESHOOT", 0.2); return false
	if pressed.has("jump") and not sim.me().side: say("JUMPING ONLY WORKS IN THE SIDE VIEW")
	var had := dot.level
	dot.update(dt)
	if dot.level > had: view.ghost_at = 0.0; play("rise")
	sim.step(_buttons())
	if _down(KEY_F, KEY_F) > 0.0 or held.values().has("FAST"):
		for i in 3:
			if sim.tick < StageSim.FILM and not sim.fell and not sim.caught and sim.me().air == 0: sim.step(StageSim.Buttons.new())
	for e in sim.events:
		play(e)
		if e == "foe": say("THE ADJUSTER IS ON SET")
		if e == "oops" and not sim.caught: say("HIS SET MOVED. PICK HIM AGAIN TO CARRY ON" if sim.actors.any(func(a): return a.broken) else "LAND FIRST, THEN SWAP")
	sim.events.clear()
	if sim.caught:
		sim.trim(sim.live, 90); call_to_set(sim.live); say("CAUGHT! NOT COVERED BY THE POLICY")
	elif sim.fell:
		sim.trim(sim.live, 12); call_to_set(sim.live); play("oops"); say("CUT! FROM BEFORE THE FALL")
	elif sim.won(): state = PHOTO; timer = 0.9; view.flash = 1.4; play("win"); play("photo")
	return false
