# -- places... : the way into a match, place by place: the studio, then the intro from its first picture, then the kick-off; nothing is ever empty
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var bad := 0; seed(5); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.league.file = ""; m.daily.list = []; m.set_process(false); var f: Fives = m.fives
	for where in OS.get_cmdline_user_args():
		var big: bool = where in Place.VENUES; m.land = "zm" if big else ""; m.guest = "br" if big else ""; if big: m.big = where
		else: m.where = where
		Told.when_.erase("studio_pre"); m.go_home(); m._on_with_it(); m.menu.contest = null; m.menu.open("match"); m.menu.call("_go"); m.menu.close(); var studio := 0.0; var empty := 0.0; var intro := 0.0
		for i in 60 * 120:
			m._idle = 0.0; m._process(1.0 / 60.0); if i % 30 == 0: await process_frame
			if m.show_.on: studio += 1.0 / 60.0
			elif f.phase == "intro" and m.entrance.on: intro += 1.0 / 60.0; empty += 1.0 / 60.0 if f._t < m.entrance._from(0) - 0.001 else 0.0
			elif f.phase != "intro": break
			if intro > 4.0 and f._t < Entrance.CINEMA - 2.0: f._t = Entrance.CINEMA - 2.0 # the middle of it is looked at elsewhere
		var ok: bool = empty < 0.05 and f.phase in ["play", "kickoff"] and intro > 4.0; bad += int(not ok); print("%s %s: studio %.1f s, empty %.1f s, intro %.1f s, then %s" % ["fine  " if ok else "WRONG ", where, studio, empty, intro, f.phase])
	print("START ", "all right" if bad == 0 else "%d WRONG" % bad); quit()
