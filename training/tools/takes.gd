# -- seconds seed [list] : every ball a man receives in a match. How he takes it, how far his boot is from it, where it goes, how long he stands, and whether he keeps it.
extends SceneTree
func _init() -> void: _go()
static func bone(r: Runner, n: String) -> Vector3: return r.skel.global_transform * r.skel.get_bone_global_pose(r.skel.find_bone("Bip01 " + n)).origin
static func mid(a: Array, q := 0.5) -> float: a.sort(); return snappedf(a[int((a.size() - 1) * q)], 0.01) if a else -1.0
static func near(all: Array) -> Array: var z := all.filter(func(q): return q.off >= 0.0 and q.k == "stride"); return [mid(z.map(func(q): return q.off)), mid(z.map(func(q): return q.off), 0.9), mid(z.map(func(q): return q.gain))]
const HIGH := ["thigh", "chest", "head", "nod", "volley", "bike"]
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1])); var m = load("res://match.tscn").instantiate(); root.add_child(m); m.user = -1; m.idle = 99.0; RenderingServer.render_loop_enabled = false; await process_frame
	var traps := {}; var state := {}; var gap := {}; var speed := 0.0; var live := []; var all := []; var stood := {}; var waits := []; var close := {}
	for r in m.men:
		traps[r] = 0; state[r] = ""; gap[r] = 9.0
		r.wear.modification_processed.connect(func(): var b: Vector3 = m.ball.spot; var l := 9.0; for n in ["L Foot", "R Foot", "L Toe0", "R Toe0"]: l = minf(l, bone(r, n).distance_to(b)); gap[r] = l)
	var before := Vector3.ZERO
	for i in int(float(a[0]) * 60):
		await process_frame
		for r in m.men:
			var t = r.touch; if t.coming and r.pace < 0.4: stood[r] = stood.get(r, 0) + 1
			var k := ""
			if t.traps > traps[r]: k = "stride" if t._stride else "still"
			elif r.state in HIGH and state[r] != r.state: k = r.state
			if k != "": live.append({"r": r, "at": i, "k": k, "in": before.length(), "gap": gap[r], "pace": r.pace, "stood": stood.get(r, 0) / 60.0, "p": m.ball.spot, "go": -1, "far": 0.0, "kept": -1, "kick": -1, "st": "", "opp": m._nearest(r.position, 1 - r.job.side).position.distance_to(r.position), "cut": false, "v": Vector2.ZERO, "from": r.position, "off": -1.0, "left": -1.0, "gain": 0.0, "alone": -1, "want": r.want.length()})
			if not t.coming: stood.erase(r)
			traps[r] = t.traps; state[r] = r.state
		before = m.ball.vel
		for q in live:
			var n: int = i - q.at; var r: Runner = q.r; var s: String = r.state.left(5); if not q.st.ends_with(s + " "): q.st += s + " "
			if n <= 1: q.gap = minf(q.gap, gap[r])
			if n <= 36 and q.kick < 0: q.far = maxf(q.far, Vector2(m.ball.spot.x - r.position.x, m.ball.spot.z - r.position.z).length())
			if r.state == "kick" and q.kick < 0: q.kick = n
			if q.go < 0 and r.pace > 1.5: q.go = n
			if n <= 45 and r.state == "cut" and q.kick < 0: q.cut = true
			if n == 4: q.v = Vector2(m.ball.vel.x, m.ball.vel.z); q.from = r.position
			if n == 45 and q.kick < 0: var d := Vector2(r.position.x - q.from.x, r.position.z - q.from.z); q.off = rad_to_deg(absf(d.angle_to(q.v))); q.left = Vector2(m.ball.spot.x - r.position.x, m.ball.spot.z - r.position.z).length(); q.gain = d.length()
			if n == 90: q.kept = 1 if m.holder and m.holder.job.side == r.job.side else 0; all.append(q)
		live = live.filter(func(q): return i - q.at < 90)
	var kinds := {}
	for q in all: kinds[q.k] = kinds.get(q.k, []) + [q]
	for q in all: if a.size() > 2: print("R seed %s frame %d %s man %d in %.1f gap %.2f pace %.1f stood %.2f far %.2f go %d kick %d opp %.1f kept %d | %s" % [a[1], q.at, q.k, m.men.find(q.r), q.in, q.gap, q.pace, q.stood, q.far, q.go, q.kick, q.opp, q.kept, q.st])
	for k in kinds: var z: Array = kinds[k]; print("TAKES seed %s %s: %d, kept %d | ball in %.1f m/s, boot from the ball %s (9 in 10 %s) m | he stood %s s before | ball gets %s (9 in 10 %s) m from him | moving again after %s (9 in 10 %s) s" % [a[1], k, z.size(), z.filter(func(q): return q.kept == 1).size(), mid(z.map(func(q): return q.in)), mid(z.map(func(q): return q.gap)), mid(z.map(func(q): return q.gap), 0.9), mid(z.map(func(q): return q.stood)), mid(z.map(func(q): return q.far)), mid(z.map(func(q): return q.far), 0.9), mid(z.map(func(q): return (90 if q.go < 0 else q.go) / 60.0)), mid(z.map(func(q): return (90 if q.go < 0 else q.go) / 60.0), 0.9)])
	print("ALL seed %s: %d taken, kept %d, cut round within 0.75 s %d | he runs %s (9 in 10 %s) degrees off the way his touch went, %s m in that time" % ([a[1], all.size(), all.filter(func(q): return q.kept == 1).size(), all.filter(func(q): return q.cut).size()] + near(all))); quit()
