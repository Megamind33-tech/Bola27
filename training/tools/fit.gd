# -- drill seconds seed : in play, what of the man who is seen is under the grass, and whether his arms' twist ever jumps
extends SceneTree
const Worn = preload("res://tools/worn.gd")
var worst := {}; var was := {}; var men := []; var body := {}; var n := 0
func note(k: String, v: float, what: String) -> void:
	if not worst.has(k): worst[k] = [v, what, 0, 0.0]
	if v > worst[k][0]: worst[k][0] = v; worst[k][1] = what
	worst[k][2] += 1; worst[k][3] += v
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[2])); var m = load("res://main.tscn").instantiate(); m.drill = "pass" if a[0] == "keep" else a[0]; root.add_child(m); await process_frame
	if a[0] == "keep": m._keep(true)
	m._idle = 99.0; men = [m.man]; if m.mate: men.append(m.mate)
	for r in men: body[r] = Worn.of(r, 1); r.wear.modification_processed.connect(measure.bind(r))
	for t in int(float(a[1]) * 60): await process_frame
	for k in worst: print("%-6s %-18s worst %6.1f at %-40s  mean %.2f" % [a[0], k, worst[k][0], worst[k][1], worst[k][3] / worst[k][2]])
	quit()
func measure(r) -> void:
	n += 1; var sk: Skeleton3D = r.skel; var act: String = r.mind.act + "@%.2f" % r.mind.t; var now := []; var o: Worn = body[r]
	if n % 14 < men.size():
		var low := 0.0; var at := 0; var q := o.all(o.bones()); for i in q.size(): if q[i].y < low: low = q[i].y; at = i
		note("in grass cm", -100.0 * low, act + " (his point %.2f across, %.2f up)" % [o.v[at].x, o.v[at].y])
	for s in ["L ", "R "]: for b in ["ForeTwist", "UpTwist", "Hand", "UpperArm"]: now.append(sk.get_bone_pose_rotation(sk.find_bone("Bip01 " + s + b)))
	if was.has(r): for i in [0, 1, 4, 5]: var d := rad_to_deg((now[i] as Quaternion).angle_to(was[r][i])); var with := rad_to_deg((now[i + 2] as Quaternion).angle_to(was[r][i + 2])); note("extra jump deg", maxf(0.0, d - with), act + " " + str(i))
	was[r] = now
