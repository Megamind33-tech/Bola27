extends RefCounted
## Size 5 football: gravity, speed-dependent drag, Magnus lift, bounce with spin
## transfer, and rolling on turf. SI units, fixed step, no engine physics, so every
## flight is repeatable. y is up.
const R := 0.1098
const MASS := 0.43
const G := 9.81
const AIR := 1.2
const AREA := PI * R * R
const STEP := 1.0 / 240.0
const RESTITUTION := 0.61      ## 2 m drop returns about 0.72 m, natural turf
const GRIP := 0.45
const ROLL_DECEL := 0.75       ## m/s^2 on cut, watered turf
const REST_Y := R + 0.008      ## sits slightly into the blades

var pos := Vector3(0, REST_Y, 0)
var vel := Vector3.ZERO
var spin := Vector3.ZERO       ## rad/s
var rot := Quaternion.IDENTITY
var rolling := true
var _left := 0.0

func strike(velocity: Vector3, angular: Vector3) -> void:
	vel = velocity; spin = angular; rolling = false; pos.y = maxf(pos.y, REST_Y)

func advance(delta: float) -> void:
	_left += delta
	while _left >= STEP:
		_left -= STEP; step()

static func drag_coefficient(speed: float) -> float:
	return lerpf(0.45, 0.19, smoothstep(9.0, 17.0, speed))

func step() -> void:
	if rolling: _roll()
	else: _fly()
	var w := spin.length()
	if w > 0.001: rot = (Quaternion(spin / w, w * STEP) * rot).normalized()

func _fly() -> void:
	var v := vel.length()
	var acc := Vector3(0, -G, 0)
	if v > 0.01:
		var q := 0.5 * AIR * AREA * v / MASS
		acc -= vel * q * drag_coefficient(v)
		var w := spin.length()
		if w > 0.1:
			var s := w * R / v
			acc += spin.cross(vel).normalized() * (q * v / (2.0 + 1.0 / s))
	vel += acc * STEP; pos += vel * STEP
	spin *= 1.0 - 0.10 * STEP
	if pos.y < REST_Y and vel.y < 0.0:
		pos.y = REST_Y
		_bounce(Vector3.UP, RESTITUTION, GRIP)
		if vel.y < 0.35: vel.y = 0.0; rolling = true

func _bounce(n: Vector3, e: float, mu: float) -> void:
	var vn := vel.dot(n)
	var slip := vel - n * vn + spin.cross(-n * R)
	var jn := -(1.0 + e) * vn
	vel += n * jn
	if slip.length() > 0.0001:
		# Thin shell: stopping the slip completely needs 2/5 of it as a velocity change.
		var dv := -slip.normalized() * minf(mu * jn, slip.length() * 0.4)
		vel += dv
		spin += (-n * R).cross(dv) / (2.0 / 3.0 * R * R)

func _roll() -> void:
	vel.y = 0.0; pos.y = REST_Y
	var v := vel.length()
	var slip := vel + spin.cross(Vector3(0, -R, 0)); slip.y = 0.0
	if slip.length() > 0.05:
		var dv := -slip.normalized() * minf(GRIP * G * STEP, slip.length() * 0.4)
		vel += dv; spin += Vector3(0, -R, 0).cross(dv) / (2.0 / 3.0 * R * R)
	elif v > 0.0:
		vel = vel.move_toward(Vector3.ZERO, ROLL_DECEL * STEP)
		spin = Vector3.UP.cross(vel) / R
	pos += vel * STEP

## Upright plane facing `n` through z = `z`, solid up to `top`.
func collide_wall(z: float, top: float, e: float) -> bool:
	if pos.z - R < z and pos.z > z - 0.6 and vel.z < 0.0 and pos.y < top:
		pos.z = z + R; _bounce(Vector3(0, 0, 1), e, 0.3); rolling = false; return true
	return false

func asleep() -> bool: return rolling and vel.length() < 0.02 and spin.length() < 0.3
