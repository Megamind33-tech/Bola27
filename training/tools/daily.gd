# the street challenges: every one can be done, none twice, a new day brings new ones, a broken file does no harm; and a real goal and a real end of a match are counted
extends SceneTree
var bad := 0
func ok(what: String, yes: bool) -> void: print(("fine   " if yes else "WRONG  ") + what); bad += int(not yes)
func _init() -> void: go()
func go() -> void:
	seed(4); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); RenderingServer.render_loop_enabled = false; var l: League = m.league; var d: Daily = m.daily; var f: Fives = m.fives; l.file = "user://daily_check.cfg"; if FileAccess.file_exists(l.file): DirAccess.remove_absolute(l.file)
	var seen := {}
	for i in 200:
		var p := Daily.pick("2027-%02d-%02d" % [i / 28 + 1, i % 28 + 1])
		if p.map(func(k): return Daily.ALL[k][3]) != [1, 2, 3]: bad += 1
		for k in p: seen[k] = 1
	ok("in 200 days every one comes up", seen.size() == Daily.ALL.size()); ok("the same all day", Daily.pick("2027-01-05") == Daily.pick("2027-01-05"))
	var how := {
		"goals3": func(): for i in 3: d.goal(1, 10, 5, "", 200),
		"win": func(): d.over(1, 0, 0.5, "roof", false), "won6": func(): d.count(0, 6), "pass12": func(): d.count(12, 0), "early": func(): d.goal(1, 10, 5, "", 50),
		"far": func(): d.goal(1, 10, 12.5, "", 200), "two": func(): d.over(3, 1, 0.5, "roof", false), "same": func(): d.goal(1, 10, 5, "", 200); d.goal(2, 10, 5, "", 200); d.goal(1, 10, 5, "", 200), "hard": func(): d.goal(1, 22.5, 5, "", 200), "one": func(): d.over(1, 0, 0.5, "roof", true), "beach": func(): d.over(1, 0, 0.5, "beach", false),
		"clean": func(): d.over(1, 0, 0.5, "roof", false), "air": func(): d.goal(1, 10, 5, "VOLLEY", 200), "top": func(): d.over(1, 0, 0.88, "roof", false), "back": func(): d.against(); d.over(2, 1, 0.5, "roof", false), "four": func(): for i in 4: d.goal(1, 10, 5, "", 200)}
	for k in Daily.ALL:
		d.today("x" + k); d.list = [k, "", ""]; d.have = {}; d.done = []; d._by = {}; d._behind = false; l.stars = 0
		d.goal(null, 5, 5, "", 200) if k not in ["goals3", "four"] else null; d.over(0, 1, 0.9, "beach", true); ok(k + " not by losing", k not in d.done); (how[k] as Callable).call(); ok("%s done, %d stars" % [k, l.stars], k in d.done and l.stars == Daily.ALL[k][3]); (how[k] as Callable).call(); ok(k + " paid once", l.stars == Daily.ALL[k][3])
	d.today("2027-01-05"); l.stars = 0; d.fresh = []; for k in d.list.duplicate(): (how[k] as Callable).call()
	ok("all three: 8 stars, %d told" % d.fresh.size(), d.done.size() == 3 and l.stars == 8 and d.streak == 1 and d.fresh.size() == 4)
	var e := Daily.new(m); ok("saved and read again", e.list == Daily.pick(Daily.date()) or e.done.size() == 3); d.today("2027-01-06"); ok("a new day", d.done.is_empty() and d.have.is_empty() and l.stars == 8)
	var w := FileAccess.open(l.file, FileAccess.WRITE); w.store_string("[daily]\nlist=[1,2]\nhave=7\n"); w.close(); var b := Daily.new(m); ok("a broken file", b.list.size() == 3 and b.done.is_empty()); DirAccess.remove_absolute(l.file); l.file = ""
	# in a real match
	d.day = Daily.date(); d.list = ["goals3", "far", "clean"]; d.have = {}; d.done = []; l.stars = 0; d.fresh = []; m.play_friendly(0.5); f.opening = false; f._drop(); f.ball.put(Vector3(4, 0, 0.8)); f._own(f.sides[0].men[3], false); f._drop(); f.ball.put(Vector3(17, 0, 0.8)); f.ball.vel = Vector3(24, 0, 0); f._kicker = f.sides[0].men[3]; f._shot = Vector3(4, 0, 0.8); f.last = 0
	for t in 60 * 3: m._idle = 0.0; m._process(1.0 / 60.0); if f.phase == "goal": break
	ok("a real goal from far: %s" % [d.have], f.phase == "goal" and d.have.get("goals3", 0) == 1 and "far" in d.done and l.stars == 2)
	for t in 60 * 25: m._idle = 0.0; m._process(1.0 / 60.0); await process_frame; if f.phase == "play": break
	ok("the glass said so", d.fresh.is_empty()); f.opening = false; f.half = 2; f.clock = 299.95; f._drop(); f.ball.put(Vector3(1, 0, 0))
	for t in 60 * 9: m._idle = 0.0; m._process(1.0 / 60.0); if f.phase == "over": break
	ok("full time %d : %d, clean" % [f.sides[0].score, f.sides[1].score], f.phase == "over" and "clean" in d.done and l.stars == 5)
	print("DAILY ", "all right" if bad == 0 else "%d WRONG" % bad); quit()
