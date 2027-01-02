class_name Flesh
extends RefCounted
## A ball does not go through a man. It comes off whatever part of him it hits, the way that part turns it, and much of its speed stays in him.
## [from, to, thickness in metres, how much of its speed it keeps going straight back]; the last ones are his arms
const PARTS := [["Pelvis", "Neck", 0.145, 0.3], ["L UpperArm", "R UpperArm", 0.09, 0.3], ["Neck", "Head", 0.1, 0.45], ["L Thigh", "L Calf", 0.09, 0.35], ["R Thigh", "R Calf", 0.09, 0.35], ["L Calf", "L Foot", 0.058, 0.45], ["R Calf", "R Foot", 0.058, 0.45], ["L Foot", "L Toe0", 0.05, 0.45], ["R Foot", "R Toe0", 0.05, 0.45],
	["L UpperArm", "L Forearm", 0.05, 0.3], ["R UpperArm", "R Forearm", 0.05, 0.3], ["L Forearm", "L Hand", 0.042, 0.3], ["R Forearm", "R Hand", 0.042, 0.3]]
const ARMS := 9
const HANDS := [11, 12]
static var _ids := {}

static func _at(sk: Skeleton3D, n: String) -> Vector3:
	if not _ids.has(n): _ids[n] = sk.find_bone("Bip01 " + n)
	return sk.global_transform * sk.get_bone_global_pose(_ids[n]).origin

## The first part of him the ball meets on its way in this tick: [how far along its way, where the ball is then, which way it is turned off, part], or nothing.
static func meets(r: Runner, b: Ball, arms: bool) -> Array:
	var a := b._was; var z := b.spot; var way := z - a; var far := way.length(); var c := r.position + Vector3(0, 0.9, 0)
	if far < 0.001 or Geometry3D.get_closest_point_to_segment(c, a, z).distance_to(c) > 2.4: return []
	var sk: Skeleton3D = r.grab.get_skeleton(); var first := []
	for i in (PARTS.size() if arms else ARMS):
		var p: Array = PARTS[i]; var u := _at(sk, p[0]); var v := _at(sk, p[1]); if i == 2: v += (v - u).normalized() * 0.1
		var near := Geometry3D.get_closest_points_between_segments(a, z, u, v); var room: float = p[2] + Ball.R; var d := near[0].distance_to(near[1]); if d >= room: continue
		var s := clampf((near[0] - a).length() / far - sqrt(room * room - d * d) / far, 0.0, 1.0); var at := a + way * s; var off := at - Geometry3D.get_closest_point_to_segment(at, u, v)
		if off.length() < 0.001 or off.dot(way) >= 0.0: continue # it is on its way out already
		if first.is_empty() or s < first[0]: first = [s, at, off.normalized(), i]
	return first

static func stop(r: Runner, b: Ball, arms: bool) -> bool:
	if b.held or not b.visible: return false
	var m := meets(r, b, arms); if m.is_empty(): return false
	var v := Vector3(b.vel.x, b._hop, b.vel.z); var n: Vector3 = m[2]; var into := v.dot(n); if into > -0.5: return false
	if b.heard.size() < 8: b.heard.append(["glove" if r.guards and int(m[3]) in HANDS else "body", -into])
	var along := v - n * into; v = along * 0.72 - n * into * float(PARTS[m[3]][3]); b.vel = Vector3(v.x, 0, v.z); b._hop = v.y; b.curl = 0.0; b.skid = b.vel.length() * 0.5; b.spot = m[1] + n * 0.004; b.spot.y = maxf(b.spot.y, Ball.R); b._was = b.spot; return true

## He moved into it, or it came off one leg on to the other: it lies against him, not in him.
static func clear(r: Runner, b: Ball) -> void:
	if b.held or b.spot.distance_to(r.position + Vector3(0, 0.6, 0)) > 1.9: return
	var sk: Skeleton3D = r.grab.get_skeleton(); var left := 0.08 # pushed out that far in a tick at most, all his parts together; the rest in the next one
	for i in ARMS:
		var p: Array = PARTS[i]; var off := b.spot - Geometry3D.get_closest_point_to_segment(b.spot, _at(sk, p[0]), _at(sk, p[1])); var in_ := float(p[2]) + Ball.R - off.length()
		if in_ <= 0.0 or off.length() < 0.001: continue
		var n := off.normalized(); var out := minf(in_, left); left -= out; b.spot += n * out; b.spot.y = maxf(b.spot.y, Ball.R); var v := Vector3(b.vel.x, b._hop, b.vel.z); var into := v.dot(n)
		if into < 0.0: v -= n * into; b.vel = Vector3(v.x, 0, v.z); b._hop = v.y
