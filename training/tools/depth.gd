# -- drill seed seconds : how deep the ball goes into the man who is seen
extends SceneTree
const Worn = preload("res://tools/worn.gd")
var m; var parts := {}; var worst := {}
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1])); m = load("res://main.tscn").instantiate(); m.drill = "pass"; root.add_child(m); await process_frame
	if a[0] == "keep": m._keep(true)
	if a[0] == "high": m._balls(true)
	if a[0] == "duel": m._duel(true)
	m._idle = 99.0
	for r in [m.man, m.mate]: r.wear.modification_processed.connect(see.bind(r))
	for r in [m.man, m.mate]: parts[r] = Worn.of(r, 1)
	for t in int(a[2]) * 60: await process_frame
	for k in worst: print("DEPTH %5.1f cm %-28s %s" % [worst[k][0] * 100, k, worst[k][1]])
	print("DEPTH mean %.2f cm" % [100 * sum[1] / sum[0]]); quit()
var n_ := 0
func see(r) -> void:
	n_ += 1; if n_ % 6 > 1: return
	for b in m.balls:
		if not b.visible or b.global_position.distance_to(r.global_position + Vector3(0, 0.9, 0)) > 1.35: continue
		var ds := {}; var o: Worn = parts[r]; var x := o.bones(); var near := 9.0
		for i in o.many:
			var v: Vector3 = x[o.b[i * o.per]] * o.v[i]; if v.distance_squared_to(b.global_position) < 0.06: near = minf(near, o.at(i, x).distance_to(b.global_position))
		ds.new = maxf(0.11 - near, 0.0); ds.newn = ""
		var key: String = r.mind.act.trim_suffix("_m") + (" held" if b.held else "")
		if ds.get("new", 0.0) > 0.02 and (not worst.has(key) or ds.new > worst[key][0]): worst[key] = [ds.new, "t %.2f" % r.mind.t]
		sum[0] += 1; sum[1] += ds.get("new", 0.0); sum[2] += ds.get("old", 0.0)
var sum := [0, 0.0, 0.0]
