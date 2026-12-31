extends SkeletonModifier3D
## His whole body is solid to his own hands: chest, hips, neck, head, both legs and the other arm. A hand or forearm that a recording, or the
## blend between two, would put inside slides over the outside instead, and the elbow gives. In centimetres, like the skeleton; the sizes are those of the body's own skin.
var on := true
var ahead := Vector3(0, 0, 1) ## his front, in the skeleton's own directions
## height above the hips, half width, how far it reaches ahead and back
const RINGS := [[-6.0, 18.0, 14.5, 12.8, "Pelvis"], [0.0, 17.9, 15.5, 12.4, "Pelvis"], [8.0, 16.9, 14.9, 10.9, "Pelvis"], [20.0, 16.0, 14.7, 9.7, "Spine"], [30.0, 16.4, 14.4, 9.7, "Spine1"], [40.0, 17.6, 14.3, 11.4, "Spine1"], [48.0, 19.7, 13.9, 12.1, "Spine2"], [54.0, 21.0, 10.6, 11.2, "Spine2"], [60.0, 18.0, 7.2, 9.7, "Spine2"], [64.0, 9.5, 8.5, 8.4, "Neck"], [70.0, 7.5, 13.2, 6.8, "Head"], [77.0, 9.5, 14.8, 9.0, "Head"], [84.0, 9.2, 12.6, 9.9, "Head"], [92.0, 6.0, 8.0, 7.0, "Head"]]
const THIGH := [11.0, 12.2, 10.0, 10.2, 9.4, 6.6] ## evenly along each bone
const CALF := [6.6, 7.4, 7.2, 6.0, 5.2, 4.6]
const FOOT := [5.0, 5.0, 5.0, 5.0, 4.6, 4.4]
const UPPER := [7.6, 8.4, 8.0, 7.2, 6.2, 5.2]
const FORE := [5.2, 5.8, 4.6, 3.8, 3.6, 3.4]
const PALM := [3.4, 3.6, 3.8, 3.8, 3.4, 3.0]
const ALONG := [[0.35, 4.4], [0.7, 3.5], [1.0, 3.0]] ## the forearm: how far along, how thick there
const TIPS := [["Finger2", 2.2], ["Finger02", 1.4], ["Finger12", 1.4], ["Finger22", 1.4], ["Finger42", 1.4]]
const SKIN := 3.6 ## he begins to give this far off, so that he is out of the way in time
var _ids := {}
var _rest := []
var _f: Vector3
var _x: Vector3
var _u: Vector3
var _was := [Vector3.ZERO, Vector3.ZERO] ## how far each hand is moved now, seen from the chest
var _bent := [Vector3.ZERO, Vector3.ZERO] ## and each elbow, round the line from shoulder to hand
var _c := PackedVector3Array() ## the middle of each ring
var _view := [] ## and which way it lies

func _id(n: String) -> int:
	if not _ids.has(n): _ids[n] = get_skeleton().find_bone("Bip01 " + n)
	return _ids[n]

func _process_modification_with_delta(dt: float) -> void:
	if not on: return
	var sk := get_skeleton()
	if _rest.is_empty():
		_f = ahead.normalized(); var hips := sk.get_bone_global_rest(_id("Pelvis")).origin; _x = (sk.get_bone_global_rest(_id("L UpperArm")).origin - sk.get_bone_global_rest(_id("R UpperArm")).origin).normalized(); _u = _x.cross(_f).normalized()
		if _u.dot(sk.get_bone_global_rest(_id("Neck")).origin - hips) < 0.0: _u = -_u
		for r in RINGS: var inv := sk.get_bone_global_rest(_id(r[4])).affine_inverse(); _rest.append([_id(r[4]), inv * (hips + _u * r[0]), inv.basis.orthonormalized()])
		_c.resize(RINGS.size()); _view.resize(RINGS.size())
	for i in RINGS.size(): var g := sk.get_bone_global_pose(_rest[i][0]); _c[i] = g * _rest[i][1]; _view[i] = g.basis.orthonormalized() * _rest[i][2]
	var legs := []
	for s in ["L ", "R "]:
		var h := sk.get_bone_global_pose(_id(s + "Thigh")).origin; var k := sk.get_bone_global_pose(_id(s + "Calf")).origin; var a := sk.get_bone_global_pose(_id(s + "Foot")).origin; legs.append([h, k, THIGH, false]); legs.append([k, a, CALF, false]); legs.append([a, sk.get_bone_global_pose(_id(s + "Toe0")).origin, FOOT, false])
	for i in 2: _arm(sk, i, legs, dt)

func _arm(sk: Skeleton3D, i: int, legs: Array, dt: float) -> void:
	var s: String = ["L ", "R "][i]; var o: String = ["R ", "L "][i]
	var up := sk.get_bone_global_pose(_id(s + "UpperArm")); var fore := sk.get_bone_global_pose(_id(s + "Forearm")); var hand := sk.get_bone_global_pose(_id(s + "Hand"))
	var a := up.origin; var b := fore.origin; var h := hand.origin; var l1 := a.distance_to(b); var l2 := b.distance_to(h)
	var oa := sk.get_bone_global_pose(_id(o + "UpperArm")).origin; var ob := sk.get_bone_global_pose(_id(o + "Forearm")).origin; var oh := sk.get_bone_global_pose(_id(o + "Hand")).origin
	var near := []; var mid := h.lerp(b, 0.25)
	for q: Array in legs + [[oa, ob, UPPER, true], [ob, oh, FORE, true], [oh, sk.get_bone_global_pose(_id(o + "Finger21")).origin, PALM, true]]: # only what he could reach now
		if Geometry3D.get_closest_point_to_segment(mid, q[0], q[1]).distance_to(mid) < 38.0: near.append(q)
	var tips := []
	for t in TIPS: tips.append([sk.get_bone_global_pose(_id(s + t[0])).origin - h, t[1]])
	var h2 := h; var b2 := b; var goal := h; var view: Basis = _view[6]; var front := view * _f; var mine := view * _x * (1.0 if i == 0 else -1.0)
	for turn in 8:
		var most := 0.0; var push := Vector3.ZERO # the deepest counts most, but none takes over from another in a jump
		for q in ALONG:
			var v := _out(b2.lerp(h2, q[0]), q[1], near, mine, front); v /= maxf(q[0], 0.5); var w := v.length_squared() * v.length(); most += w; push += v * w
		for q in tips:
			var v := _out(h2 + q[0], q[1], near, mine, front)
			var w := v.length_squared() * v.length(); most += w; push += v * w
		if most < 0.01: break
		goal += push / most; h2 = _reach(a, goal, l1 + l2, a.distance_to(h)); b2 = _elbow(a, b, h, h2, l1, l2)
	var need: Vector3 = view.inverse() * (h2 - h); need *= need.length() / (need.length() + 3.0); var was: Vector3 = _was[i]
	var now := was.lerp(need, 1.0 - exp(-(55.0 if need.length() > was.length() else 10.0) * dt)); _was[i] = now # out of the way quickly, back gently
	h2 = h; b2 = b
	if now.length() >= 0.03: h2 = a + (h + view * now - a).limit_length(maxf((l1 + l2) * 0.99, a.distance_to(h))); b2 = _elbow(a, b, h, h2, l1, l2)
	var b3 := b2 # the elbow and the sleeve stay out of the trunk as well: the hand is where it is, the elbow goes round
	for turn in 5:
		var v := _out(b3, 1.6, [], mine, front) + _out(a.lerp(b3, 0.6), 2.0, [], mine, front); if v.length() < 0.15: break
		b3 = _round(a, h2, b3 + v, l1, l2)
	var bend: Vector3 = view.inverse() * (b3 - b2); was = _bent[i]; bend = was.lerp(bend, 1.0 - exp(-(40.0 if bend.length() > was.length() else 9.0) * dt)); _bent[i] = bend
	if now.length() < 0.03 and bend.length() < 0.05: return
	if bend.length() >= 0.05: b2 = _round(a, h2, b2 + view * bend, l1, l2)
	up.basis = Basis(Quaternion((b - a).normalized(), (b2 - a).normalized())) * up.basis; fore.basis = Basis(Quaternion((h - b).normalized(), (h2 - b2).normalized())) * fore.basis; fore.origin = b2; hand.origin = h2
	sk.set_bone_global_pose(_id(s + "UpperArm"), up); sk.set_bone_global_pose(_id(s + "Forearm"), fore); sk.set_bone_global_pose(_id(s + "Hand"), hand)

## A nearly straight arm would have to fold a lot to come in a little: it swings round the shoulder first, and folds gently.
func _reach(a: Vector3, h: Vector3, full: float, was: float) -> Vector3:
	var d := h - a; var l := d.length(); var less := maxf(was - l, 0.0); var free := clampf((full - was) * 0.4, 0.0, 6.0); return a + d / l * minf(l + less * 6.0 / (less + 6.0) * (1.0 - free / 6.0), maxf(full * 0.99, was))

## Where the elbow goes when the hand moves from h to t: it keeps to the side it was on.
func _elbow(a: Vector3, b: Vector3, h: Vector3, t: Vector3, l1: float, l2: float) -> Vector3:
	var was := (h - a).normalized(); var d := t - a; var l := clampf(d.length(), absf(l1 - l2) + 0.5, l1 + l2 - 0.05); d = d.normalized()
	var view: Basis = _view[6]; var side := (b - a) - (b - a).dot(was) * was - view * _f * 0.6 * minf(h.distance_to(t) * 0.2, 1.0); side -= side.dot(d) * d; side = side.normalized()
	var x := (l1 * l1 - l2 * l2 + l * l) / (2.0 * l); return a + d * x + side * sqrt(maxf(l1 * l1 - x * x, 0.0))

## The nearest place to p where an elbow between a and t can be.
func _round(a: Vector3, t: Vector3, p: Vector3, l1: float, l2: float) -> Vector3:
	var d := t - a; var l := clampf(d.length(), absf(l1 - l2) + 0.5, l1 + l2 - 0.05); d = d.normalized(); var side := p - a; side = (side - side.dot(d) * d).normalized()
	var x := (l1 * l1 - l2 * l2 + l * l) / (2.0 * l); return a + d * x + side * sqrt(maxf(l1 * l1 - x * x, 0.0))

## What takes a point this thick out of whatever it is deepest in. mine: towards his own side, where that hand belongs. The way out never flips
## from one side of a leg to the other as an arm swings past it: a hand goes round a leg on its own side, and round the other arm in front.
func _out(p: Vector3, thick: float, near: Array, mine: Vector3, front: Vector3) -> Vector3:
	var most := 0.0; var push := Vector3.ZERO; var t := thick + SKIN
	for n in near.size():
		var q: Array = near[n]; var ab: Vector3 = q[1] - q[0]; var k := clampf((p - q[0]).dot(ab) / ab.length_squared(), 0.0, 1.0); var d: Vector3 = p - (q[0] + ab * k); var i := mini(int(k * 5.0), 4); var r: float = lerpf(q[2][i], q[2][i + 1], k * 5.0 - i) + t
		if d.length() >= r: continue
		var o: Vector3 = front if q[3] else mine; o -= o.dot(ab) / ab.length_squared() * ab; var way := (d + o.normalized() * r * 0.75).normalized(); var x := d.dot(way); var l := sqrt(maxf(x * x + r * r - d.length_squared(), 0.0)) - x
		var w := l * l * l; most += w; push += way * l * w
	var best := 1e9; var at := 0; var part := 0.0
	for i in _c.size() - 1:
		var ab := _c[i + 1] - _c[i]; var k := (p - _c[i]).dot(ab) / ab.length_squared(); if (k < 0.0 and i == 0) or (k > 1.0 and i == _c.size() - 2): continue
		k = clampf(k, 0.0, 1.0); var l := p.distance_squared_to(_c[i] + ab * k); if l < best: best = l; at = i; part = k
	if best > 900.0: return push / maxf(most, 1e-6)
	var v: Basis = _view[at]; var d := p - _c[at].lerp(_c[at + 1], part); var ax := v * _x; var af := v * _f; var m: Array = RINGS[at]; var n: Array = RINGS[at + 1]; var f := d.dot(af); var j := 2 if f > 0.0 else 3
	var size := Vector2(lerpf(m[1], n[1], part) + t, lerpf(m[j], n[j], part) + t); var e := Vector2(d.dot(ax), f) / size; if e.length_squared() >= 1.0: return push / maxf(most, 1e-6)
	var high := smoothstep(3.0, 6.0, at + part) # at the hips to his own side, at the chest ahead
	var way := (e + Vector2(0.4 * signf(mine.dot(ax)) * (1.0 - high), 0.4 * high)).normalized(); var x := e.dot(way); way *= (sqrt(maxf(x * x + 1.0 - e.length_squared(), 0.0)) - x); way *= size
	var w := way.length_squared() * way.length(); return (push + (ax * way.x + af * way.y) * w) / maxf(most + w, 1e-6)
