# --headless -- place seconds out.wav [seed] : a match at true speed with its sound kept, and what was heard when. With --fixed-fps 60 it runs as fast as it can: then only the list counts, not the sound.
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[3]) if a.size() > 3 else 1); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.where = a[0]
	Engine.max_fps = 60; m.play_friendly(1.25); var f: Fives = m.fives; f.by_itself = true; AudioServer.set_bus_mute(0, false); var rec := AudioEffectRecord.new(); rec.format = AudioStreamWAV.FORMAT_16_BITS; AudioServer.add_bus_effect(0, rec); rec.set_recording_active(true)
	var air: Air = m.sounds.air; var n := 0; var t := 0.0; var line := ""; var low := 9.0; var high := 0.0
	while t < float(a[1]):
		await process_frame; m._idle = 99.0; t += root.get_process_delta_time(); low = minf(low, air.heat); high = maxf(high, air.heat)
		if f.phase == "enter" and t > 30.0 and m.entrance.on: m.entrance.leave()
		if t > n * 5.0: n += 1; print("%5.1f %s %s heat %.2f (%.2f..%.2f) %d-%d  loops %s  heard %s" % [t, air._here, f.phase, air.heat, low, high, f.sides[0].score, f.sides[1].score, air._on.keys().filter(func(k): return air._on[k].playing).map(func(k): return "%s %d" % [k, air._on[k].volume_db]), air.heard]); air.heard.clear(); low = 9.0; high = 0.0
	# what the men shouted: how many, whether anything came twice, whether two spoke at once
	var c: Calls = m.sounds.calls; var said := {}; var near := 99.0
	for q in c.heard:
		if said.has(q[4]): near = minf(near, q[0] - said[q[4]])
		said[q[4]] = q[0]
	for q in c.heard: print("  %5.1f  side %d man %d  %-6s %s" % q)
	print("SHOUTS %d in %.0f s, %d different, the same again after %.0f s at the earliest" % [c.heard.size(), t, said.size(), near])
	rec.set_recording_active(false); rec.get_recording().save_to_wav(a[2]); quit()
