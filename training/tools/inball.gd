# godot --headless --path . --fixed-fps 60 -s tools/inball.gd -- intro | play seed seconds: how deep a shoe (from heel to toe, 4 cm round) is inside the ball, as it is drawn, by what the man is doing.
extends SceneTree
var m
var worst := {} ## what he does -> [deepest, pictures deeper than 1.5 cm, all pictures with the ball near, when, foot]
var t := 0.0
func shoe(sk: Skeleton3D, z: String) -> Array:
	var g := sk.global_transform; var a: Vector3 = g * sk.get_bone_global_pose(sk.find_bone("Bip01 " + z + " Foot")).origin; var b: Vector3 = g * sk.get_bone_global_pose(sk.find_bone("Bip01 " + z + " Toe0")).origin
	var f := b - a; var long := f.normalized(); var side := long.cross(Vector3.UP); var down := side.cross(long).normalized() * -1.0; if side.length() < 0.2: down = Vector3.ZERO
	var heel := a + down * 0.045 - Vector3(long.x, 0, long.z) * 0.02; return [heel, b + long * 0.055 + Vector3(0, 0.01, 0)]
func seen(r: Runner) -> void:
	var ball: Ball = m.fives.ball; if not ball.visible: return
	var c: Vector3 = ball._mesh.global_position; if r.position.distance_to(Vector3(c.x, 0, c.z)) > 0.9 or c.y > 1.0: return
	for z in ["L", "R"]:
		var s := shoe(r.skel, z); var p := Geometry3D.get_closest_point_to_segment(c, s[0], s[1]); var deep := Ball.R + 0.04 - p.distance_to(c); var k := r.state + (" (keeper)" if r == m.fives.of(r).men[0] else ""); if not worst.has(k): worst[k] = [-1.0, 0, 0, 0.0, ""]
		var w: Array = worst[k]; w[2] += 1; if deep > 0.015: w[1] += 1
		if deep > w[0]: w[0] = deep; w[3] = t; w[4] = z
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1]) if a.size() > 1 else 5); m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.daily.list = []; m.short = a[0] != "intro"; m.where = "roof"; m.land = ""; m.guest = ""; m.rules = "street"; m.menu.contest = null; m.menu.open("match"); m.menu.call("_go"); m.menu.close(); m.show_off = false
	for r in m.fives.men: r.skel.skeleton_updated.connect(seen.bind(r))
	if a[0] == "play": m.fives.by_itself = true
	var long := 22.0 if a[0] == "intro" else float(a[2])
	while t < long: m._idle = 0.0; m._process(1.0 / 60); t += 1.0 / 60; await process_frame; if a[0] == "intro" and not m.entrance.on: break
	var ks: Array = worst.keys(); ks.sort_custom(func(x, y): return worst[x][1] > worst[y][1]); var n := 0; var all := 0
	for k in ks: var w: Array = worst[k]; n += w[1]; all += w[2]; if w[1] > 0: print("%-20s deepest %4.1f cm at %6.2f s %s, %4d of %5d" % [k, w[0] * 100, w[3], w[4], w[1], w[2]])
	print("IN THE BALL: %d of %d (%.1f %%)" % [n, all, 100.0 * n / maxf(all, 1)]); quit()
