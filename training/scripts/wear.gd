class_name Wear extends SkeletonModifier3D
## The master footballer wears the training man's movement. Runs last: when every recording, every step and every reach for the ball is settled on the hidden training
## skeleton, his own bones follow it. His shoulders, boots and hands come where the other man's are, and his own longer legs and shorter back bend to suit.
var man: Skeleton3D ## the master's bones
var _b := [] ## per bone: [old bone or -1, fix, parent, rest turn, rest place, kind]
var _id := {}
var _points := []
var _foot := {}
var _len := {}
var _fingers := {}
var _roll := {} ## how far each twist bone was turned last time, so that it never flips
enum { PLAIN, TWIST_UP, TWIST_LOW, HALF_HIP, HALF }
static var _data := {}

func dress(sk: Skeleton3D, own: Skeleton3D) -> void:
	man = own; if _data.is_empty(): _data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/man/wear.json"))
	for i in man.get_bone_count(): _id[String(man.get_bone_name(i))] = i
	_b.resize(man.get_bone_count())
	for d: Dictionary in _data.bones:
		var i: int = _id[d.name]; var f: Array = d.fix; var n: String = d.name; var r := man.get_bone_rest(i)
		var kind := PLAIN; if n.ends_with("Half"): kind = HALF_HIP if "Hip" in n else HALF
		elif "Twist" in n: kind = TWIST_LOW if "LowerArm" in n else TWIST_UP
		_b[i] = [sk.find_bone(d.old) if d.old != "" else -1, Basis(Vector3(f[0], f[1], f[2]), Vector3(f[3], f[4], f[5]), Vector3(f[6], f[7], f[8])) if f.size() == 9 else Basis.IDENTITY, man.get_bone_parent(i), r.basis.orthonormalized(), r.origin, kind, 0.5 if n.ends_with("2") else 1.0]
	for p: Array in _data.points: _points.append([_id[(_data.bones[int(p[0])] as Dictionary).name], Vector3(p[1], p[2], p[3])])
	for s in ["Left", "Right"]:
		var f: Array = _data.foot[s]; _foot[s] = Vector3(f[0], f[1], f[2])
		_len[s] = [_b[_id[s + "LowerLeg"]][4].length(), _b[_id[s + "Foot"]][4].length(), _b[_id[s + "LowerArm"]][4].length(), _b[_id[s + "Hand"]][4].length(), _b[_id[s + "MiddleProximal"]][4], sk.find_bone(_data.bones.filter(func(q): return q.name == s + "MiddleProximal")[0].old)]
	for s in ["Left", "Right"]: _fingers[s] = _id.keys().filter(func(n: String): return n.begins_with(s) and ("Index" in n or "Middle" in n or "Ring" in n or "Little" in n) and ("Proximal" in n or "Intermediate" in n or "Distal" in n)).map(func(n): return _id[n])
	_order(); _g.resize(_b.size()); _p.resize(_b.size()); _q.resize(_b.size())

var _run := [] ## bones, parents first
var _trunk := []
var _limbs := []
func _order() -> void:
	var todo := [0]; todo.assign(man.get_parentless_bones())
	while not todo.is_empty(): var i: int = todo.pop_front(); _run.append(i); todo.append_array(man.get_bone_children(i))
	for i in _run:
		var n := String(man.get_bone_name(i)); if n in ["Root", "Hips", "Spine", "Chest", "UpperChest", "Neck", "Head", "LeftShoulder", "RightShoulder", "LeftUpperArm", "RightUpperArm", "LeftUpperLeg", "RightUpperLeg"]: _trunk.append(i)
var _g: Array[Basis] = [] ## where his bones point
var _p: PackedVector3Array = []
var _q: Array[Quaternion] = []

static func _bone(y: Vector3, x: Vector3) -> Basis: var e := (x - y * x.dot(y)).normalized(); return Basis(e, y, e.cross(y))

## Two bones and a hinge: the end comes to a place, the joint bends the way it was recorded.
func _reach(up: int, low: int, end: int, to: Vector3, l1: float, l2: float) -> void:
	var u := _g[up].y; var x := u.cross(_g[low].y) + _g[up].x * 0.2; x = (x - u * x.dot(u)).normalized(); var h := _p[up]; var d := to - h; var r := clampf(d.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.9995); d = d.normalized(); var f := d.cross(x).normalized()
	var c := clampf((l1 * l1 + r * r - l2 * l2) / (2.0 * l1 * r), -1.0, 1.0); var knee := h + (d * c + f * sqrt(1.0 - c * c)) * l1; var e := h + d * r; u = (knee - h).normalized(); var l := (e - knee).normalized(); x = u.cross(l) + x * 0.2
	_g[up] = _bone(u, x); _g[low] = _bone(l, x); _p[low] = knee; _p[end] = e

static func _flat(q: Quaternion) -> float: return wrapf(2.0 * atan2(q.y, q.w), -PI, PI)

## Up to a point the twist is all taken up along the limb; past it the shoulder or the hip gives as well, so that no sleeve is wrung.
static func _soft(a: float, most: float) -> float: return most * tanh(a / most) if absf(a) > most * 0.5 else a * (tanh(0.5) / 0.5)

func _along(q: Quaternion, i: int) -> float: # its roll about its own length
	var a := 2.0 * atan2(q.y, q.w); if _roll.has(i): a = _roll[i] + wrapf(a - _roll[i], -PI, PI)
	if absf(a) > PI * 1.1: a = wrapf(a, -PI, PI) # no limb is ever wrung right round
	_roll[i] = a; return a

const TURN := 1.75
const SPIN := 16.0
var _wrist := {}
var _lain := {}
var _bent := {}

func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton(); if man == null: return
	var t := man.global_transform.affine_inverse() * sk.global_transform; var up := (man.global_transform.basis.inverse() * Vector3.UP).normalized(); var tb := t.basis.orthonormalized()
	for i: int in _run: # every bone points as his does
		var b: Array = _b[i]; if b[0] >= 0: _g[i] = tb * sk.get_bone_global_pose(b[0]).basis.orthonormalized() * (b[1] as Basis)
		elif b[2] < 0: _g[i] = b[3]
	# the trunk hangs from his shoulders
	var la: int = _id.LeftUpperArm; var ra: int = _id.RightUpperArm; var hips: int = _id.Hips
	for i: int in _trunk: var b: Array = _b[i]; _p[i] = Vector3.ZERO if i == hips or b[2] < 0 else _p[b[2]] + _g[b[2]] * (b[4] as Vector3)
	var shift := (t * sk.get_bone_global_pose(_b[la][0]).origin + t * sk.get_bone_global_pose(_b[ra][0]).origin) * 0.5 - (_p[la] + _p[ra]) * 0.5
	if (man.global_transform * shift).y < 0.75: # down on the grass, his own body holds him up
		var low := 0.0; for q: Array in _points: low = minf(low, (man.global_transform * (_p[q[0]] + shift + _g[q[0]] * (q[1] as Vector3))).y)
		shift -= up * low
	for i: int in _trunk: if _b[i][2] >= 0: _p[i] += shift
	var more := Vector3.ZERO
	for n in 3: # bent low, his shorter back must not lift his boots: his hips follow his feet
		for s: String in ["Left", "Right"]:
			var f: int = _id[s + "Foot"]; var old := sk.get_bone_global_pose(_b[f][0]); var to := t * old.origin + tb * old.basis.orthonormalized() * (_foot[s] as Vector3); var d := to - _p[_id[s + "UpperLeg"]] - more; var far: float = d.length() - (_len[s][0] + _len[s][1]) * 0.997; if far > 0.0: more += d.normalized() * far
	if more != Vector3.ZERO: for i: int in _trunk: if _b[i][2] >= 0: _p[i] += more
	for s: String in ["Left", "Right"]:
		var f: int = _id[s + "Foot"]; var old := sk.get_bone_global_pose(_b[f][0]); var n: Array = _len[s]
		_reach(_id[s + "UpperLeg"], _id[s + "LowerLeg"], f, t * old.origin + tb * old.basis.orthonormalized() * (_foot[s] as Vector3), n[0], n[1])
		var h: int = _id[s + "Hand"]; var ua: int = _id[s + "UpperArm"]; var fa: int = _id[s + "LowerArm"]; var palm: Vector3 = t * sk.get_bone_global_pose(n[5]).origin; palm += up * maxf(0.0, 0.024 - (man.global_transform * palm).y); _reach(ua, fa, h, palm - _g[h] * (n[4] as Vector3), n[2], n[3])
		var straight: Basis = _g[fa] * (_b[h][3] as Basis); var q := (straight.transposed() * _g[h]).get_rotation_quaternion(); var is_ := wrapf(2.0 * atan2(q.y, q.w), -PI, PI); var can := clampf(is_, -TURN, TURN) # a forearm turns only so far, and takes its time
		if _wrist.has(s): can = move_toward(_wrist[s], can, SPIN * maxf(dt, 0.004))
		_wrist[s] = can
		if absf(can - is_) > 0.001: _g[h] = Basis(straight.y.normalized(), can - is_) * _g[h]; _reach(ua, fa, h, palm - _g[h] * (n[4] as Vector3), n[2], n[3])
		var high := man.global_transform.origin.y; var lift := man.global_basis.get_scale().y # near the grass his elbow stays out of it and his fingers lie on it
		var line := (_p[h] - _p[ua]).normalized(); var under := 0.05 - high - _p[fa].dot(up) * lift
		if under > 0.0:
			var foot := _p[ua] + line * (_p[fa] - _p[ua]).dot(line); var out := _p[fa] - foot; var best := (up - line * up.dot(line)).normalized() * out.length(); var gain := (best - out).dot(up)
			if gain > 0.001: out = out.slerp(best, clampf(under / gain, 0.0, 1.0)) if out.angle_to(best) < 3.1 else out
			var was := _g[fa]; var elbow := foot + out; _g[ua] = Basis(Quaternion(_g[ua].y.normalized(), (elbow - _p[ua]).normalized())) * _g[ua]; _g[fa] = Basis(Quaternion(was.y.normalized(), (_p[h] - elbow).normalized())) * was; _p[fa] = elbow
		var above := high + palm.dot(up) * lift
		if above < 0.1 or _lain.has(s):
			var late := false; var steep := clampf((above - 0.008) / 0.085, 0.0, 1.0); var ahead := _g[h].y.normalized(); ahead -= up * ahead.dot(up)
			for i: int in _fingers[s]:
				var y := _g[i].y.normalized(); var down := -y.dot(up)
				if down > steep and ahead.length() >= 0.05: # he uncurls it along his palm just as far as the grass asks
					var on := ahead.normalized(); var side := y - on * y.dot(on)
					if side.length() > 0.01:
						side = side.normalized(); var dip := asin(clampf(steep / maxf(-side.dot(up), 0.001), 0.0, 1.0)); if y.angle_to(on) > dip: _g[i] = Basis(Quaternion(y, on * cos(dip) + side * sin(dip))) * _g[i]
				var rel := (_g[h].transposed() * _g[i]).get_rotation_quaternion()
				if _bent.has(i): # fingers do not flick
					var was_: Quaternion = _bent[i]; var far := was_.angle_to(rel); var may := 14.0 * maxf(dt, 0.004); if far > may: rel = was_.slerp(rel, may / far); _g[i] = _g[h] * Basis(rel); late = true
				_bent[i] = rel
			if above < 0.1 or late: _lain[s] = true
			else:
				_lain.erase(s)
				for i: int in _fingers[s]: _bent.erase(i)
	for i: int in _run: # and now bone by bone, with the skin's helpers between them
		var b: Array = _b[i]; var par: int = b[2]; if par < 0: continue
		var from := _g[par] * (b[3] as Basis); var q := Quaternion.IDENTITY
		if b[0] >= 0: q = (from.transposed() * _g[i]).get_rotation_quaternion()
		elif b[5] == HALF_HIP or b[5] == HALF:
			q = _q[par]; if q.w < 0.0: q = -q
			if b[5] == HALF_HIP: q = q * Quaternion(Vector3.UP, -2.0 * atan2(q.y, q.w))
			if q.w < 0.0: q = -q
			q = Quaternion.IDENTITY.slerp(q.inverse(), 0.5); _g[i] = from * Basis(q)
		elif b[5] == TWIST_LOW: var h: int = _id[String(man.get_bone_name(par)).replace("LowerArm", "Hand")]; q = Quaternion(Vector3.UP, _flat(((_g[par] * (_b[h][3] as Basis)).transposed() * _g[h]).get_rotation_quaternion()) * float(b[6])); _g[i] = from * Basis(q)
		elif b[5] == TWIST_UP: q = Quaternion(Vector3.UP, -_soft(_along(_q[par], i), 1.25 if par != la and par != ra else 1.6) * float(b[6])); _g[i] = from * Basis(q)
		else: _g[i] = from
		_q[i] = q; man.set_bone_pose_rotation(i, (b[3] as Basis).get_rotation_quaternion() * q)
	var root: int = _b[hips][2]; man.set_bone_pose_position(hips, _p[hips] if root < 0 else _g[root].transposed() * _p[hips])
	did.emit()
signal did
