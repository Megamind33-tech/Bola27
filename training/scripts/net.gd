class_name Net extends RefCounted
## The cords of a goal. They hang between iron and ground; where a ball presses they go with it, the pull runs on through the meshes, and when it has dropped they swing back.
## Seen from outside it is one sheet of 23 by 11 knots: roof (rows 0 to 3, over the back only), then left side, back, right side. How far every knot is from where it hangs goes to the picture as a small texture.
## It only follows the ball: what the net does to the ball is worked out in Goal, in the ball's own ticks.
const W := 23
const H := 11
const SIDE := 4 ## columns 0 to 4 the left side, 4 to 18 the back, 18 to 22 the right one
const PULL := 820.0 ## from knot to knot: a wave runs about 29 knots, 7 m, a second
const HOLD := 26.0 ## back to where it hangs
const DRAG := 4.2
var at := PackedVector3Array()
var vel := PackedVector3Array()
var free := PackedInt32Array()
var image: Image
var texture: ImageTexture
var awake := 0.0
var _rest := 0.0

func _init() -> void:
	at.resize(W * H); vel.resize(W * H)
	for y in range(1, H - 1):
		for x in range(1, W - 1):
			if y < 3 and (x <= SIDE or x >= W - 1 - SIDE) or y == 3 and (x <= SIDE or x >= W - 1 - SIDE): continue # the iron holds the edges
			free.append(y * W + x)
	image = Image.create_empty(W, H, false, Image.FORMAT_RGBAH); texture = ImageTexture.create_from_image(image)

## Where on the sheet a place on one of its parts is: u along it, v down it, 0 to 1.
static func knot(part: int, u: float, v: float) -> Vector2:
	match part:
		0: return Vector2(u * SIDE, 3.0 + 7.0 * v) # left, from the post backwards
		1: return Vector2(SIDE + 14.0 * u, 3.0 + 7.0 * v)
		2: return Vector2(W - 1 - u * SIDE, 3.0 + 7.0 * v)
	return Vector2(SIDE + 14.0 * u, 3.0 * v)

## presses: [place on the sheet, how far it is pushed there and which way]. Returns whether anything still moves.
func tick(dt: float, presses: Array) -> bool:
	if not presses.is_empty(): awake = 3.5
	if awake <= 0.0: return false
	awake -= dt; _rest += minf(dt, 0.05)
	while _rest >= 1.0 / 60.0:
		_rest -= 1.0 / 60.0; _step(1.0 / 60.0)
		for p: Array in presses: _press(p[0], p[1])
	if awake <= 0.0: at.fill(Vector3.ZERO); vel.fill(Vector3.ZERO)
	for y in H: for x in W: var p := at[y * W + x]; image.set_pixel(x, y, Color(p.x, p.y, p.z))
	texture.update(image); return true

func _step(dt: float) -> void:
	var slow := 1.0 - DRAG * dt
	for i in free:
		var p := at[i]; vel[i] = (vel[i] + ((at[i - 1] + at[i + 1] + at[i - W] + at[i + W] - p * 4.0) * PULL * 0.25 - p * HOLD) * dt) * slow
	for i in free: at[i] += vel[i] * dt

func _press(k: Vector2, by: Vector3) -> void:
	var deep := by.length(); if deep < 0.002: return
	var n := by / deep; var x0 := floori(k.x); var y0 := floori(k.y)
	for y in range(y0 - 1, y0 + 3):
		for x in range(x0 - 1, x0 + 3):
			if x < 0 or y < 0 or x >= W or y >= H: continue
			var i := y * W + x; if not free.has(i): continue
			var need := deep * clampf(1.06 - 0.2 * k.distance_to(Vector2(x, y)), 0.0, 1.0); var has := at[i].dot(n)
			if has < need: at[i] += n * (need - has); var v := vel[i].dot(n); if v < 0.0: vel[i] -= n * v
