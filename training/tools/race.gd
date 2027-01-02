extends SceneTree
## race.gd -- seconds [loose] : the sums that several threads share when a man is made (Men.grown, Men.shape), run for the first time ever by four threads at the same instant, thousands of times. The script engine settles on the first run how an untyped sum is done, and two threads at it together can crash (0.68.0), so their numbers have to be typed. loose: with untyped ones, to see that this finds it
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var code := FileAccess.get_file_as_string("res://scripts/men.gd"); var part := "extends RefCounted\nconst ALONG := Vector3(0.681, -0.732, 0.0)\n"; var on := false
	for l in code.split("\n"):
		if l.begins_with("static func"): on = l.begins_with("static func _g(") or l.begins_with("static func _uneven(") or l.begins_with("static func shape(") or l.begins_with("static func grown(")
		elif not l.begins_with("\t"): on = false
		if on: part += l + "\n"
	if "loose" in a: part = part.replace("PackedFloat64Array", "Array")
	var till := Time.get_ticks_msec() + int(float(a[0]) * 1000.0) if a else 10000; var n := 0; var at := [Vector3(0.1, 1.33, 0.1), Vector3(0.1, 0.68, 0.05), Vector3(0.4, 1.2, 0.0), Vector3(0.05, 1.5, 0.0)]; var nine := PackedFloat64Array(); nine.resize(11); nine.fill(0.004); var f = Array(nine) if "loose" in a else nine
	while Time.get_ticks_msec() < till:
		var s := GDScript.new(); s.source_code = part + "#%d" % n; if s.reload() != OK: print("RACE no script"); quit(1); return
		var go := Time.get_ticks_usec() + 60; var p: Vector3 = at[n % 4]; var h := Vector3(0.03, 1.643, 0.10 if n % 2 else 0.0)
		var job := func(_k: int) -> void:
			while Time.get_ticks_usec() < go: pass
			s.grown(p, f); s.shape(h, f)
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(job, 4, 4, true)); n += 1
	print("RACE %d first runs, none tripped" % n); quit()
