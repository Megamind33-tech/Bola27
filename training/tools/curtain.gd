# from KICK OFF to the first picture of a match, as on a phone: nothing runs and nothing is heard before everything is there, the clock of the show starts at its beginning, the title is gone when the ball rolls, and a slow phone (10 pictures a second) gets the same. -- place
extends SceneTree
var m
var bad := 0
func _init() -> void: go()
func ok(what: String, yes: bool) -> void: print(("fine   " if yes else "WRONG  ") + what); bad += int(not yes)
func drums() -> bool: var d: AudioStreamPlayer = m.sounds._voices.get("drums"); return d != null and d.playing
func go() -> void:
	seed(4); m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; RenderingServer.render_loop_enabled = false; m.show_off = true; m.show_.wants = 2
	var f: Fives = m.fives; var c: Curtain = m.curtain; c.always = true; var a := OS.get_cmdline_user_args(); m.where = a[0] if a else "estate"
	for how in [[false, 60.0], [true, 60.0], [true, 10.0]]:
		m.go_home(); m.short = not how[0]; m.show_.wants = 2 if how[0] else 0; m.menu.contest = null; m.menu.open("match"); m.menu.open("lineups"); m.menu._go(); ok("the curtain is down at once, and nothing is made yet", c.visible and not f.on); m.menu._go(); ok("asked twice: still one", c.on)
		var n := 0; var loud := false; var drum := false; var t := Time.get_ticks_msec()
		while c.on and n < 400:
			m._process(1.0 / how[1]); n += 1; loud = loud or c.on and not AudioServer.is_bus_mute(0); drum = drum or c.on and drums(); await process_frame
		ok("ready after %d frames, %d ms here" % [n, Time.get_ticks_msec() - t], n < 400 and f.on and not m.menu.visible); ok("silent until then", not loud and not drum); ok("and heard after it", not AudioServer.is_bus_mute(0))
		if m.show_.on: ok("first the studio, without the drums of the show", not drums()); m.show_._stop()
		ok("the court is drawn again", not root.disable_3d)
		if how[0]: ok("the show begins at its beginning, with its drums", m.entrance.on and f._t <= m.entrance._from(0) + 0.3 and drums())
		else: ok("the camera flies in", not m.entrance.on and f._t < Entrance.CINEMA + 0.3)
		var over := false; var stays := false
		for i in int(50 * how[1]):
			m._process(1.0 / how[1]); m.tv._process(1.0 / how[1]); m.entrance._process(1.0 / how[1]); if i % 30 == 0: await process_frame
			if f.phase == "play": over = true; stays = m.tv.title.visible or m.entrance.on or m.tv.busy() and m.tv._t < Tv.LONG * Tv.HID; break
		ok("the ball rolls, and no graphic lies over it (%d pictures a second)" % how[1], over and not stays)
	m.go_home(); m.menu.open("match"); m.menu.open("lineups"); for i in 90: m.menu._process(1.0 / 60)
	ok("the ground is there while he reads the line-ups, and no match yet", m.place.here == m.where and not f.on and not f.yard.visible); m._start(0); ok("a drill has its own field", m.place.here == "field" and not m.show_off)
	m.menu.contest = null; m.go_home(); m.menu.open("match"); m.menu.open("lineups"); m.menu._go(); m.go_home(); ok("left behind the curtain: home, and it is gone", not c.visible and m.menu.page == "home")
	print("CURTAIN all right" if bad == 0 else "CURTAIN %d WRONG" % bad); quit(int(bad > 0))
