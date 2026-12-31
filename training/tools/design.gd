# [-- folder] : the design room: every sign, badge, ground and pattern, names, what clashes, old files; pictures if a folder is given (--fixed-fps 60)
extends SceneTree
var m
var bad := 0
func _init() -> void: go()
func ok(w: String, y: bool) -> void:
	if not y: print("WRONG  ", w)
	bad += int(not y)
func tap(k: String) -> void:
	if not m.menu.hits.has(k): ok("no %s on %s" % [k, m.menu.page], false); return
	m.menu.touch(m.menu.at(k))
func shot(n: String) -> void:
	var a := OS.get_cmdline_user_args(); if a.is_empty(): return
	for i in 100: await process_frame
	RenderingServer.render_loop_enabled = true; for i in 6: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s.jpg" % [a[0], n], 0.92); RenderingServer.render_loop_enabled = false
func go() -> void:
	seed(5); m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; RenderingServer.render_loop_enabled = false; var film := not OS.get_cmdline_user_args().is_empty(); var c: Club = m.club; m.league.file = ""; m.league.stars = 30
	m.menu.tab = "DESIGN"; m.menu.open("club"); await shot("0shirt")
	if not film:
		for d in Kit.DESIGNS: tap("cut " + d); ok("wears " + d, Kit.DESIGNS[c.design.design] == d or m.menu.told != "")
		ok("some must be paid", m.league.stars < 30 and m.league.stars >= 0 and c.cuts.size() > 3)
		for p in ["SHIRT", "PATTERN", "EDGES", "SHORTS", "SOCKS", "NUMBERS"]: tap("part " + p); for w in Kit.WORDS: tap("ink " + w)
		for f in Kit.FONTS: tap("font " + f)
		tap("room EMBLEM"); for s in Emblem.SIGNS: tap("sign " + s)
		for s in Emblem.SHAPES: tap("shape " + s)
		for s in Emblem.FIELDS: tap("field " + s)
		for p in ["GROUND", "SECOND", "SIGN", "RIM"]: tap("part " + p); for w in Kit.WORDS: tap("ink " + w)
		for r in ["SHIRT", "EMBLEM", "NAME"]:
			tap("room " + r); for i in 40: tap("room SURPRISE ME"); ok("sound", Kit.sound(c.design) and Emblem.sound(c.emblem) and Club.tidy(League.YOU) == League.YOU and League.YOU != "")
		for q in [["dust  road!", "DUST ROAD"], ["  a", "A"], ["ÉÉ", ""], ["ABCDEFGHIJKLMNOP", "ABCDEFGHIJKL"]]: ok("name %s" % q[0], Club.tidy(q[0]) == q[1])
		var close := 0
		for i in 20:
			for j in 20: c.design = Kit.START.merged({"shirt": i}, true); c.against = Kit.INKS[j]; var k := c.look(); if Club._off(k.shirt, Kit.INKS[j]) < 0.25: close += 1
		ok("%d shirts look like theirs" % close, close == 0); c.against = Color(0, 0, 0, 0)
		for i in 20:
			for j in 20: var k := Kit.of(Kit.START.merged({"shirt": i, "ink": j}, true), "A", {}); ok("number seen", Club._off(k.ink, k.shirt) > 0.34)
		var seen := {}
		for t in League.TEAMS: for n in t: var e := Emblem.of(n, League.SHIRTS[t.find(n)][0]); ok("emblem of " + n, Emblem.sound(e) and not seen.has(e.sign) and Emblem.CLUBS.has(n) and Kit.CLUBS.has(n)); seen[e.sign] = 1
		ok("bad design", not Kit.sound({"design": 99}) and not Emblem.sound(3)); var f := "user://design_test.cfg"; var o := ConfigFile.new(); o.set_value("club", "kits", ["BLUE", "GREEN", "SKY"]); o.set_value("club", "kit", "GREEN"); o.set_value("club", "squad", Club.START); o.set_value("club", "plays", Club.START); o.save(f)
		var l := League.new(m); l.file = f; l.stars = 1; var n := Club.new(l); ok("an old file: his shirt stays, 10 stars come back", l.stars == 11 and Kit.WORDS[n.design.shirt] == "GREEN"); DirAccess.remove_absolute(f)
		print("DESIGN ", "all right" if bad == 0 else "%d wrong" % bad); quit(); return
	m.menu.studio._turn = 0.3; tap("room EMBLEM"); await shot("1emblem"); League.YOU = "GOLDEN LIONS"; c.emblem = {"shape": 4, "field": 8, "sign": 0, "a": 9, "b": 10, "c": 7, "r": 7}; c.design = {"design": 1, "shirt": 9, "second": 19, "trim": 7, "shorts": 19, "socks": 9, "ink": 16, "font": 1}; m.menu.studio._turn = 3.3; tap("room NAME"); await shot("2name")
	m.menu.studio._turn = 0.2; tap("room SHIRT"); await shot("3shirt"); m.menu.tab = "STORE"; m.menu.open("club"); await shot("4store"); m.menu.tab = "SQUAD"; m.menu.open("club"); await shot("5squad"); m.menu.open("home"); await shot("6home"); m.league.open(); await shot("7league"); m.menu.contest = m.league; m.menu.open("match"); await shot("8match"); m.menu.open("lineups"); m.menu._wait = 99.0; await shot("9lineups")
	quit()
