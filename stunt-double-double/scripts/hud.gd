class_name Hud extends Control
var main

const TITLE := preload("res://art/title.png")
const CHET := preload("res://art/chet.png")
const YEL := Color("ffd75e")
const CREAM := Color("ffeed6")
const PINK := Color("ff4f8b")
const TEAL := Color("2de2d0")
const INK := Color("1d1433")

func _process(_dt: float) -> void: queue_redraw()

func _say(y: float, s: String, col := CREAM, k := 1) -> void:
	PixelFont.write(self, Vector2(size.x / 2, y), s, col, PixelFont.fit(s, k, size.x - 12), true)

func _card(h: float) -> Rect2:
	var r := Rect2(0, size.y / 2 - h / 2, size.x, h)
	draw_rect(r, Color(INK, 0.88)); draw_rect(Rect2(r.position, Vector2(size.x, 2)), PINK); draw_rect(Rect2(0, r.end.y - 2, size.x, 2), TEAL)
	return r

func _draw() -> void:
	match main.state:
		main.TITLE: _title()
		main.SLATE: _status(); _slate()
		main.PLAY: _status(); _objective(); _touch()
		main.CUT: _status(); _cut()
		main.WIN: _win()
		main.LOSE: _lose()

func _title() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("33224f")); draw_rect(Rect2(0, 0, size.x, size.y / 2), Color("2a1a4f"))
	var k := maxf(size.x / 480.0, size.y / 270.0) if size.x > size.y else size.x / 330.0
	draw_texture_rect(TITLE, Rect2((size - Vector2(480, 270) * k) / 2, Vector2(480, 270) * k), false)
	_say(size.y * 0.05, "STUNT DOUBLE", YEL, 5); _say(size.y * 0.05 + 32, "DOUBLE", PINK, 5)
	var y := size.y - 58
	draw_rect(Rect2(0, y - 6, size.x, 64), Color(INK, 0.85))
	_say(y, "HE DOES ALL HIS OWN STUNTS. ALL OF HIM DOES.", CREAM)
	if main.touch: _say(y + 14, "LEFT THUMB MOVES. BUTTONS ON THE RIGHT", TEAL)
	else:
		_say(y + 14, "ARROWS / WASD: MOVE AND DRIVE   E: CAR   Q: SWAP CAMERA", TEAL)
		_say(y + 25, "SPACE: ROLL, JUMP OR HANDBRAKE   R: CALL CUT", TEAL)
	if fmod(main.view.clock, 1.0) < 0.65: _say(y + 41, "TAP TO START" if main.touch else "PRESS ENTER OR CLICK", YEL)

func _status() -> void:
	var s: Sim = main.sim
	var p := s.player()
	PixelFont.write(self, Vector2(6, 6), "TAKE %d" % (p.idx + 1), CREAM, 2)
	for i in Sim.MAX_TAKES:                         # Chets left in the budget
		var spent := i < p.idx
		draw_texture_rect_region(CHET, Rect2(6 + i * 14, 20, 16, 16), Rect2(64 if spent else 0, i * 16, 16, 16), Color(1, 1, 1, 0.35) if spent else Color.WHITE)
	for i in 3: draw_rect(Rect2(7 + i * 11, 40, 9, 4), PINK if i < p.hp else Color(INK, 0.7))
	if p.car >= 0:
		draw_rect(Rect2(44, 40, 42, 4), Color(INK, 0.7)); draw_rect(Rect2(44, 40, 42 * maxf(s.cars[p.car].hp, 0) / 100.0, 4), TEAL)
	var left := ceili((Sim.TAKE_TICKS - s.tick) / 60.0)
	var film := "FILM %02d" % left
	PixelFont.write(self, Vector2(size.x - 6 - PixelFont.width(film, 2), 6), film, PINK if left <= 10 else CREAM, 2)
	var shot := "DOLLY CAM" if p.side else "CRANE CAM"
	PixelFont.write(self, Vector2(size.x - 6 - PixelFont.width(shot), 21), shot, TEAL)
	if main.state == main.PLAY and s.tick % 60 < 36: draw_circle(Vector2(size.x - 14 - PixelFont.width(film, 2), 11), 3.0, PINK)

func _objective() -> void:
	var o: Array = main.sim.objective()
	var y := 52.0 if size.x < 400 else 8.0
	var w := PixelFont.width(o[0]) + 12
	draw_rect(Rect2(size.x / 2 - w / 2.0, y - 4, w, 13), Color(INK, 0.8)); _say(y, o[0], YEL)
	var me: Vector2 = main.sim.player().pos
	var d: Vector2 = o[1] - me
	var here: Vector2 = main.view.get_global_transform_with_canvas() * me
	if main.side_shown():
		here = main.side_view.at(me, main.sim.player().z + 10.0)
		d.y *= SideView.DEPTH
		if o[1] == Level.MARKS[1]: d.y -= Level.MARK_Z[1] - main.sim.player().z
	if d.length() > 34.0:
		var u := d.normalized()
		var tip := here + u * 32.0
		draw_colored_polygon([tip + u * 8, tip + u.orthogonal() * 5, tip - u.orthogonal() * 5], INK)
		draw_colored_polygon([tip + u * 6, tip + u.orthogonal() * 3, tip - u.orthogonal() * 3], YEL)
	if main.sim.tick < 420 and main.sim.player().idx == 0 and not main.touch: _say(size.y - 14, "R: CALL CUT. THE NEXT CHET JOINS THE LAST ONE'S TAKE", CREAM)

func _touch() -> void:
	if not main.touch: return
	if main.stick_id >= 0:
		draw_arc(main.stick_from, 26, 0, TAU, 28, Color(CREAM, 0.5), 2.0); draw_circle(main.stick_from + main.stick * 24.0, 10, Color(CREAM, 0.55))
	for b in main.touch_buttons():
		draw_circle(b[1], b[2], Color(b[3], 0.55)); draw_arc(b[1], b[2], 0, TAU, 28, CREAM, 1.0); PixelFont.write(self, b[1] - Vector2(0, 2), b[0], Color.WHITE, 1, true)

func _slate() -> void:
	var c := size / 2
	var lift: float = maxf(0.0, main.timer - 0.35) * 1.4
	draw_rect(Rect2(c - Vector2(72, 26), Vector2(144, 74)), INK); draw_rect(Rect2(c - Vector2(72, 26), Vector2(144, 74)), CREAM, false, 2.0)
	draw_set_transform(c + Vector2(-72, -28), -minf(lift, 0.5))
	for i in 8: draw_rect(Rect2(i * 18, -14, 18, 14), CREAM if i % 2 else INK)
	draw_set_transform(Vector2.ZERO)
	_say(c.y - 14, "STUNT DOUBLE DOUBLE", TEAL); _say(c.y, "SCENE 1  TAKE %d" % (main.sim.player().idx + 1), YEL, 1); _say(c.y + 14, "THE GETAWAY", CREAM); _say(c.y + 30, "STARRING CHET LAVENDER" if main.sim.player().idx == 0 else "ALSO STARRING CHET LAVENDER", PINK)

func _cut() -> void:
	var r := _card(84)
	_say(r.position.y + 12, "CUT!", PINK, 4)
	_say(r.position.y + 40, main.sim.cause, YEL, 2)
	_say(r.position.y + 62, main.trailer_line(), CREAM)

func _win() -> void:
	var r := _card(116)
	var n: int = main.sim.player().idx + 1
	_say(r.position.y + 12, "THAT'S A WRAP", YEL, 4)
	_say(r.position.y + 42, "SHOT IN %d TAKE%s, %d SECONDS" % [n, "" if n == 1 else "S", main.sim.tick / 60], CREAM, 2)
	_say(r.position.y + 62, "THE PRODUCERS WEEP WITH JOY" if n <= 3 else ("ON BUDGET, SOMEHOW" if n == 4 else "OVER BUDGET. WORTH EVERY CHET"), TEAL)
	_say(r.position.y + 78, "NEXT SCENE: THE EXPLODING MARINA (COMING SOON)", PINK)
	if main.timer <= 0: _say(r.position.y + 98, "TAP TO SHOOT IT AGAIN" if main.touch else "ENTER: SHOOT IT AGAIN", CREAM)

func _lose() -> void:
	var r := _card(92)
	_say(r.position.y + 12, "OUT OF CHETS", PINK, 4)
	_say(r.position.y + 40, main.sim.cause, YEL, 1)
	_say(r.position.y + 54, "THE STUDIO IS GROWING SOME MORE", CREAM)
	if main.timer <= 0: _say(r.position.y + 72, "TAP FOR A NEW BATCH" if main.touch else "ENTER: NEW BATCH", TEAL)
