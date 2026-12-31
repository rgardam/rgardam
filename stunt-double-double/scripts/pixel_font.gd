class_name PixelFont
const CHARS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.,!?:-'/()+"
const ATLAS := preload("res://art/font.png")
const INK := Color("1d1433")

static func width(s: String, k := 1) -> int: return (s.length() * 6 - 1) * k

## Largest size, up to `k`, at which the text fits in `room` pixels.
static func fit(s: String, k: int, room: float) -> int:
	while k > 1 and width(s, k) > room: k -= 1
	return k

static func write(ci: CanvasItem, at: Vector2, s: String, col := Color.WHITE, k := 1, center := false, shadow := true) -> void:
	at = at.floor()
	if center: at.x -= floorf(width(s, k) / 2.0)
	for i in s.length():
		var n := CHARS.find(s[i])
		if n < 0: continue
		var src := Rect2(n * 6, 0, 5, 5)
		if shadow: ci.draw_texture_rect_region(ATLAS, Rect2(at + Vector2(i * 6 + 1, 1) * k, Vector2(5, 5) * k), src, INK)
		ci.draw_texture_rect_region(ATLAS, Rect2(at + Vector2(i * 6, 0) * k, Vector2(5, 5) * k), src, col)
