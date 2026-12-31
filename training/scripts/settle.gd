extends SkeletonModifier3D
## Joins one recording to the next without a jolt. At the change every joint carries on with the speed it had, and the difference
## from the new recording dies away like a damped spring. The new recording itself is never slowed or mixed with another.
var _off: PackedVector3Array = [] ## last bone's worth at the end: the hips' position
var _vel: PackedVector3Array = []
var _was: Array = [] ## joint rotations shown last frame
var _before: Array = [] ## and the picture before that: how fast they were turning is only worked out when it is needed
var _dt := 0.016
var far := false ## too small to see his fingers
var _all: PackedInt32Array = []
var _few: PackedInt32Array = []
var _was_far := false
var _raw: Array = []
var _pos := Vector3.ZERO
var _pos_speed := Vector3.ZERO
var _raw_pos := Vector3.ZERO
var _stage := 0 ## 1 = the recording has just changed, 2 = one frame later, when its own speed is known
var _rate := 14.0
var _live := false
var low := 0.0 ## how far his arms are kept from going up (a slide)

func change(seconds: float) -> void:
	if _was.is_empty(): return
	_stage = 1; _rate = 3.6 / maxf(seconds, 0.08)

static func _vec(q: Quaternion) -> Vector3:
	if q.w < 0.0: q = -q
	var v := Vector3(q.x, q.y, q.z); var l := v.length(); return v * (2.0 if l < 1e-5 else 2.0 * atan2(l, q.w) / l)

static func _rot(v: Vector3) -> Quaternion:
	var a := v.length(); return Quaternion.IDENTITY if a < 1e-6 else Quaternion(v / a, a)

func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton(); var n := sk.get_bone_count(); if dt <= 0.0: return
	Twist.back(sk); if low > 0.0: Twist.lower(sk, low)
	var root := sk.get_bone_pose_position(0)
	if _was.is_empty():
		_off.resize(n + 1); _vel.resize(n + 1)
		for i in n:
			_was.append(sk.get_bone_pose_rotation(i)); _raw.append(_was[i]); _all.append(i)
			if not "Finger" in sk.get_bone_name(i): _few.append(i)
		_before = _was.duplicate(); _pos = root; _raw_pos = root; _was_far = far; return
	if _was_far != far:
		_was_far = far
		if not far: for i in n: if not _few.has(i): _was[i] = sk.get_bone_pose_rotation(i); _before[i] = _was[i]; _raw[i] = _was[i]; _off[i] = Vector3.ZERO; _vel[i] = Vector3.ZERO
	var list := _few if far else _all; var next := _before # the older of the two is written over
	if not _live and _stage == 0:
		for i in list: next[i] = sk.get_bone_pose_rotation(i)
		_before = _was; _was = next; _dt = dt; _raw_pos = root; _pos_speed = (root - _pos) / dt; _pos = root; return
	var most := 0.0; var fall := exp(-_rate * dt)
	for i in list:
		var q := sk.get_bone_pose_rotation(i); var w: Quaternion = _was[i]
		if _stage == 1: _off[i] = _vec(_rot(_vec(w * _before[i].inverse()) * (minf(dt, 0.034) / maxf(_dt, 0.008))) * w * q.inverse())
		else:
			if _stage == 2: _vel[i] = (_vec(w * _before[i].inverse()) / _dt - _vec(q * _raw[i].inverse()) / dt).limit_length(12.0)
			var o := _off[i]; var v := _vel[i]; var k := v + o * _rate; o = (o + k * dt) * fall; v = (v - k * _rate * dt) * fall; _off[i] = o; _vel[i] = v
		if _stage: _raw[i] = q
		var f := _off[i]; q = _rot(f) * q; sk.set_bone_pose_rotation(i, q); most = maxf(most, f.length() + _vel[i].length() * 0.05); next[i] = q
	_before = _was; _was = next; _dt = dt
	if _stage == 1: _off[n] = _pos + _pos_speed * minf(dt, 0.05) - root
	else:
		if _stage == 2: _vel[n] = _pos_speed - (root - _raw_pos) / dt
		var k := _vel[n] + _off[n] * _rate; _off[n] = (_off[n] + k * dt) * fall; _vel[n] = (_vel[n] - k * _rate * dt) * fall
	_raw_pos = root; root += _off[n]; sk.set_bone_pose_position(0, root)
	_pos_speed = (root - _pos) / dt; _pos = root
	if _stage == 1: _stage = 2; _live = true
	elif _stage == 2: _stage = 0
	elif most < 0.002: _live = false; _off.fill(Vector3.ZERO); _vel.fill(Vector3.ZERO)
