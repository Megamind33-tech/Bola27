# slow.gd -- seed secs [tell] : matches in which the game leads both sides. Every pass along the ground: does the man it is meant for come to meet it? How fast it is when he has it, how long it is on its way, how far he came, who gets it, and how often it rolls slower than 3 m/s with him more than 1.5 m away and not running.
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var tell := a.size() > 2; var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.show_.wants = 0; RenderingServer.render_loop_enabled = false; m.play_friendly(1.25); var f: Fives = m.fives; f.by_itself = true; while m.show_.on: m.show_._stop()
	f.kickoff(1); var to: Runner = null; var was: Runner = null; var t := 0.0; var idle := 0.0; var from := Vector2.ZERO; var at := Vector2.ZERO; var v0 := 0.0
	var road := []; var n := 0; var got := 0; var theirs := 0; var mates := 0; var nobody := 0; var waits := 0; var idles := 0.0; var secs := 0.0; var came := 0.0; var ends := 0.0
	for i in int(float(a[1]) * 60):
		m._idle = 99.0; m._process(1.0 / 60); if i % 4 == 0: await process_frame
		if f.phase != "play": to = null; was = f.holder; f.clock = minf(f.clock, 60.0); continue
		f.clock = minf(f.clock, 100.0); var b := Fives.flat(f.ball.spot); var v := Fives.flat(f.ball.vel).length()
		var new: bool = f.holder != null and f.holder != was and was != null and f.team[f.holder] == f.team[was] and not f.has(f.holder) and f.holder.touch.coming and not f.holder.touch.high
		if new: to = f.holder; t = 0.0; idle = 0.0; from = b; at = Fives.flat(to.position); v0 = v; n += 1; road = []
		if to:
			t += 1.0 / 60; var far := Fives.flat(to.position).distance_to(b); var slow: bool = v < 3.0 and far > 1.5 and to.mind.pace < 2.0
			if slow: idle += 1.0 / 60
			if int(t * 60) % 20 == 0: road.append("%.1f:ball %.1f gap %.1f pace %.1f %s want %.1f %s%s" % [t, v, far, to.mind.pace, to.state, to.mind.want.length(), "C" if to.touch.coming else "-", "H" if f.holder == to else "h" if f.holder else "0"])
			var end := ""
			if f.holder and f.has(f.holder): end = "got" if f.holder == to else "mate" if f.team[f.holder] == f.team[to] else "theirs"
			elif t > 4.0: end = "nobody"
			if end != "":
				got += int(end == "got"); mates += int(end == "mate"); theirs += int(end == "theirs"); nobody += int(end == "nobody"); secs += t; waits += int(idle > 0.3); idles += idle; came += at.distance_to(Fives.flat(to.position)); ends += v
				if tell and (idle > 0.3 or end != "got"): print("  %-6s %4.1f m, struck %4.1f m/s, %3.1f s, waited %3.1f s" % [end, from.distance_to(at), v0, t, idle], road if idle > 0.3 or end == "nobody" else "")
				to = null
		was = f.holder
	print("SLOW passes %d got %d mate %d theirs %d nobody %d, stood and waited for it %d (%.1f s in all), mean %.2f s on the way, %.1f m/s at his boot" % [n, got, mates, theirs, nobody, waits, idles, secs / maxf(n, 1), ends / maxf(n, 1)]); quit()
