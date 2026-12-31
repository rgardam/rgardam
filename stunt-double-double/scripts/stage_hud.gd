class_name StageHud extends Control
var g                                                  # the Stage node
const TITLE := preload("res://art/title.png")
const INK := Color("1d1433")
const CREAM := Color("ffeed6")
const YEL := Color("ffd75e")
const PINK := Color("ff4f8b")
const TEAL := Color("2de2d0")

func _process(_dt: float) -> void: queue_redraw()
func _say(y: float, s: String, col := CREAM, k := 1) -> void: PixelFont.write(self, Vector2(size.x / 2, y), s, col, PixelFont.fit(s, k, size.x - 12), true)

## Centred text, broken over lines where the screen is narrow. Returns the next y.
func _wrap(y: float, s: String, col: Color) -> float:
	var line := ""
	for w in s.split(" "):
		if line and PixelFont.width(line + " " + w) > size.x - 14: _say(y, line, col); y += 10; line = w
		else: line = w if line == "" else line + " " + w
	_say(y, line, col)
	return y + 10

func _draw() -> void:
	match g.state:
		g.TITLE: _title()
		g.SLATE: _slate()
		g.PLAY: _play()
		g.PHOTO: _photo()
		g.THE_END: _end()

func _title() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("33224f")); draw_rect(Rect2(0, 0, size.x, size.y / 2), Color("2a1a4f"))
	var k := maxf(size.x / 480.0, size.y / 270.0) if size.x > size.y else size.x / 330.0
	draw_texture_rect(TITLE, Rect2((size - Vector2(480, 270) * k) / 2, Vector2(480, 270) * k), false)
	_say(size.y * 0.05, "STUNT DOUBLE", YEL, 5); _say(size.y * 0.05 + 32, "DOUBLE", PINK, 5)
	var y := size.y - 58
	draw_rect(Rect2(0, y - 6, size.x, 64), Color(INK, 0.88))
	_say(y, "SIX SHOTS. ONE ACTOR. GET EVERY CHET INTO THE FINAL FRAME.", CREAM)
	if g.touch: _say(y + 14, "LEFT THUMB MOVES. BUTTONS ON THE RIGHT. TAP THE FILM TO CHANGE CHET", TEAL)
	else:
		_say(y + 13, "ARROWS / WASD: MOVE   SPACE: JUMP   Q: SWAP CAMERA   1 2 3: CHANGE CHET", TEAL)
		_say(y + 24, "HOLD C: LOOK AROUND   HOLD F: SPEED UP   Z: REWIND   R: RESHOOT", TEAL)
	if fmod(g.view.clock, 1.0) < 0.65: _say(y + 41, "TAP TO START" if g.touch else "PRESS ENTER OR CLICK", YEL)

func _slate() -> void:
	var c := size / 2
	draw_rect(Rect2(c - Vector2(90, 30), Vector2(180, 76)), INK); draw_rect(Rect2(c - Vector2(90, 30), Vector2(180, 76)), CREAM, false, 2.0)
	draw_set_transform(c + Vector2(-90, -32), -clampf((g.timer - 0.5) * 1.4, 0.0, 0.5))
	for i in 9: draw_rect(Rect2(i * 20, -14, 20, 14), CREAM if i % 2 else INK)
	draw_set_transform(Vector2.ZERO)
	_say(c.y - 18, "SHOT %d OF %d" % [g.number + 1, g.stages.size()], TEAL); _say(c.y - 3, g.sim.data.name, YEL, 2)
	var n: int = g.sim.count()
	_say(c.y + 18, "STARRING CHET LAVENDER"); _say(c.y + 30, "" if n == 1 else "AND CHET LAVENDER" if n == 2 else "CHET LAVENDER AND CHET LAVENDER", PINK)

func _play() -> void:
	var s: StageSim = g.sim
	PixelFont.write(self, Vector2(6, 6), "SHOT %d" % (g.number + 1), CREAM, 2)
	var cam := "LOOKING" if g.peek else ("DOLLY CAM" if s.me().side else "CRANE CAM")
	PixelFont.write(self, Vector2(size.x - 6 - PixelFont.width(cam, 2), 6), cam, YEL if g.peek else TEAL, 2)
	var sub := "TIME IS PAUSED" if g.peek else ("JOINS WHAT LINES UP" if s.me().side else "JOINS WHAT TOUCHES")
	PixelFont.write(self, Vector2(size.x - 6 - PixelFont.width(sub), 20), sub, CREAM)
	var home := 0
	for a in s.actors: home += int(s.used[a.idx] and a.air == 0 and s.is_goal(a.cell))
	PixelFont.write(self, Vector2(6, 20), "IN FRAME %d/%d" % [home, s.count()], YEL if home else CREAM)
	if s.data.has("foe") and not s.foe.on_set and not g.rolling():
		var left := ceili(s.foe.away / 60.0)
		if left <= 20: _say(8, "ADJUSTER IN %02d" % left, PINK if left > 5 or fmod(g.view.clock, 0.4) < 0.25 else YEL, 1)
	if g.rolling():
		if fmod(g.view.clock, 0.4) < 0.28: _say(alert_y(), "TAKE IT FROM THE TOP" if s.footage[s.live].is_empty() else "PLAYING THE FOOTAGE", YEL, 2)
	elif g.message_time > 0.0: _say(alert_y(), g.message, PINK, 2)
	var y := size.y - film_height() - 14.0
	var hints: Array = s.data.hint
	var h: String = hints[int(s.me().side or s.swaps > 0) if g.number == 0 else int(s.used.count(true) > 1)]
	if h == "": h = hints[0]
	if g.touch: h = h.replace("Q: ", "CAM: ").replace("2: BRING IN THE SECOND CHET.  1: GO BACK AND CARRY ON AS THE FIRST", "TAP THE FILM STRIPS TO CHANGE CHET AND CARRY ON")
	if size.x > size.y: _say(y, h, CREAM)
	else: _wrap(34, h, CREAM)
	_film()
	if g.touch: _touch()

func alert_y() -> float: return 34.0 if size.x > size.y else 62.0

func film_height() -> float: return g.sim.count() * 9.0 + 6.0

## An editing desk: one strip of film per Chet, all playing against the same clock.
func _film() -> void:
	var s: StageSim = g.sim
	var top := size.y - film_height()
	var left := 20.0
	var wide := size.x - left - 8.0
	draw_rect(Rect2(0, top, size.x, film_height()), Color(INK, 0.92))
	var longest := 20 * 60
	for f in s.footage: longest = maxi(longest, f.size() + 300)
	longest = mini(maxi(longest, s.tick + 300), StageSim.FILM)
	for i in s.count():
		var y := top + 4 + i * 9
		var col: Color = StageView.SUITS[i]
		if i == s.live: draw_rect(Rect2(3, y - 1, 13, 8), col)
		PixelFont.write(self, Vector2(7, y), str(i + 1), INK if i == s.live else col, 1, false, i != s.live)
		draw_rect(Rect2(left, y + 1, wide, 4), Color(1, 1, 1, 0.07))
		var n := float(s.footage[i].size()) / longest * wide
		draw_rect(Rect2(left, y, n, 6), col if i == s.live else col.darkened(0.2))
		if s.actors[i].broken:
			var bad := float(s.actors[i].safe) / longest * wide
			draw_rect(Rect2(left + bad, y, maxf(2, n - bad), 6), Color("e03a4a"))
		for j in range(4, int(n), 6): draw_rect(Rect2(left + j, y + 2, 2, 2), Color(INK, 0.5))
		if not s.used[i]: PixelFont.write(self, Vector2(left + 3, y), "%s TO BRING IN CHET %d" % ["TAP" if g.touch else "PRESS %d" % (i + 1), i + 1], CREAM)
	draw_rect(Rect2(left + minf(1.0, float(s.tick) / longest) * wide, top + 1, 1, film_height() - 2), Color.WHITE)

func _touch() -> void:
	if g.stick_id >= 0:
		draw_arc(g.stick_from, 26, 0, TAU, 28, Color(CREAM, 0.5), 2.0); draw_circle(g.stick_from + g.stick * 24.0, 10, Color(CREAM, 0.5))
	for b in g.touch_buttons(): draw_circle(b[1], b[2], Color(b[3], 0.55)); draw_arc(b[1], b[2], 0, TAU, 28, CREAM, 1.0); PixelFont.write(self, b[1] - Vector2(0, 2), b[0], Color.WHITE, 1, true)

func _photo() -> void:
	draw_rect(Rect2(6, 6, size.x - 12, size.y - 12), CREAM, false, 8.0)
	var y := size.y - 62.0
	draw_rect(Rect2(10, y, size.x - 20, 52), CREAM)
	var secs := 0
	for f in g.sim.footage: secs = maxi(secs, f.size() / 60)
	PixelFont.write(self, Vector2(size.x / 2, y + 7), "THAT'S THE SHOT!", PINK, 3, true, false)
	PixelFont.write(self, Vector2(size.x / 2, y + 27), "%s. %d SECONDS OF FILM" % [g.sim.data.name, secs], INK, 1, true, false)
	if g.timer <= 0: PixelFont.write(self, Vector2(size.x / 2, y + 39), "TAP FOR THE NEXT SHOT" if g.touch else "ENTER: NEXT SHOT", INK, 1, true, false)

func _end() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("33224f"))
	var k := size.x / 480.0
	draw_texture_rect(TITLE, Rect2((size - Vector2(480, 270) * k) / 2, Vector2(480, 270) * k), false)
	draw_rect(Rect2(0, 12, size.x, 70), Color(INK, 0.88))
	_say(22, "THAT'S A WRAP", YEL, 4); _say(50, "A FILM BY NOBODY. STARRING CHET LAVENDER, REPEATEDLY.", CREAM); _say(64, "TAP TO SHOOT IT ALL AGAIN" if g.touch else "ENTER: SHOOT IT ALL AGAIN", TEAL)
