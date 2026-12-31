class_name Level extends RefCounted
## Scene 1, "The Getaway". Everything is measured in 16-pixel tiles.

const T := 16
const W := 64
const H := 44

const HEIGHTS := {"crate": 16, "fence_h": 40, "fence_v": 40}
var tiles: PackedStringArray = []      # tile name per cell
var height: PackedByteArray = []       # pixels tall; 0 is open ground, 99 cannot be climbed
var buildings: Array = []              # [texture name, tile position]
var palms: Array = []

const START := Vector2(16.5, 31.0) * T
const CARS := [[Vector2(21, 31.5) * T, 0.0], [Vector2(30.5, 14) * T, PI / 2], [Vector2(41, 32) * T, PI]]
## Marks (pressure pads) and the gate each one holds open.
const MARKS := [Vector2(24, 20.5) * T, Vector2(24.5, 23.5) * T]
const MARK_Z := [0.0, 32.0]            # the blue one is on the cinema roof
const CLIMB := Vector2(10.5, 23.5) * T  # where the rooftop run starts
const GATE_HEIGHT := 40.0
const GATES := [Rect2i(37, 20, 1, 3), Rect2i(29, 3, 6, 1)]
const TURRET := Vector2(44.5, 21.5) * T
const REEL := Vector2(49.5, 21.5) * T
const EXIT := Rect2(29 * T, 0, 6 * T, 2.4 * T)
## Stunt traffic: loop corners, direction, cars on the loop, speed.
const LOOPS := [[Rect2(88, 88, 848, 528), 1, 4, 92.0], [Rect2(136, 136, 752, 432), -1, 3, 78.0]]


func _init() -> void:
	tiles.resize(W * H)
	height.resize(W * H)
	_fill(0, 0, W, H, "wall", true)
	for y in H:
		for x in W:
			if x < 3 or y > 40: _put(x, y, "sea" if (x + y) % 3 else "sea2", true)
	for y in range(4, 41): _put(3, y, "shore", false)
	_road(4, 4, 56, 36)
	_block(10, 10, 19, 24)
	_block(35, 10, 19, 24)
	_fill(29, 0, 6, 4, "road", false)
	for x in range(29, 35): _put(x, 9, "cross_h", false); _put(x, 34, "cross_h", false)
	for x in range(11, 28, 2): _put(x, 6, "laneh", false); _put(x, 37, "laneh", false)
	for x in range(37, 54, 2): _put(x, 6, "laneh", false); _put(x, 37, "laneh", false)
	for y in range(11, 33, 2): _put(6, y, "lanev", false); _put(57, y, "lanev", false); _put(31, y, "lanev", false)
	# Left block: painted sets with alleys between them, and Chet's trailer lot.
	_fill(11, 11, 17, 22, "lot", false)
	_set_piece("bank", 12, 12, 7, 6)
	_set_piece("hotel", 21, 12, 6, 7)
	_set_piece("diner", 12, 20, 7, 6)
	_set_piece("cinema", 21, 22, 6, 6)
	_set_piece("trailer", 11, 28, 5, 2)
	# Right block: the vault yard.
	_fill(36, 11, 17, 22, "lot", false)
	_fill(37, 13, 16, 18, "yard", false)
	for x in range(37, 53): _put(x, 13, "fence_h", true); _put(x, 30, "fence_h", true)
	for y in range(13, 31): _put(37, y, "fence_v", true); _put(52, y, "fence_v", true)
	for g in GATES[0].size.y: _put(37, GATES[0].position.y + g, "yard", false)
	for c in [[40, 18], [40, 19], [41, 24], [41, 25], [42, 25], [44, 17], [45, 17], [44, 26], [47, 19], [47, 24], [47, 25], [49, 17], [49, 26]]:
		_put(c[0], c[1], "crate", true)
	_put(11, 23, "crate", true)            # first step up to the roofs
	height[21 * W + 44] = 20
	palms = [Vector2(10.5, 10.5), Vector2(19.9, 10.6), Vector2(28.5, 10.5), Vector2(28.5, 29.5), Vector2(10.5, 27), Vector2(28.4, 33.4), Vector2(35.5, 10.5), Vector2(44, 11), Vector2(53.5, 10.5), Vector2(35.6, 33.4), Vector2(53.5, 28), Vector2(3.6, 12), Vector2(3.5, 21), Vector2(3.6, 33), Vector2(20, 26.6)]


func _put(x: int, y: int, n: String, s: bool) -> void:
	tiles[y * W + x] = n
	height[y * W + x] = HEIGHTS.get(n, 99) if s else 0

func _fill(x: int, y: int, w: int, h: int, n: String, s: bool) -> void:
	for j in range(y, y + h):
		for i in range(x, x + w): _put(i, j, n, s)

func _road(x: int, y: int, w: int, h: int) -> void:
	_fill(x, y, w, h, "road", false)
	for j in range(y, y + h):
		for i in range(x, x + w):
			if (i * 7 + j * 13) % 11 == 0: _put(i, j, "road2", false)

func _block(x: int, y: int, w: int, h: int) -> void:
	_fill(x, y, w, h, "pave", false)

func _set_piece(n: String, x: int, y: int, w: int, h: int) -> void:
	for j in range(y, y + h):
		for i in range(x, x + w): height[j * W + i] = 20 if n == "trailer" else 32
	buildings.append([n, Vector2i(x, y), Vector2i(w, h)])
