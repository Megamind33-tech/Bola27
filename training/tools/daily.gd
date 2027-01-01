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
		"clean": func(): d.over(1, 0, 0.5, "roof", false), "air": func(): d.goal(1, 10, 5, "VOLLEY", 200), "top": func(): d.over(1, 0, 1.5, "roof", false), "back": func(): d.against(); d.over(2, 1, 0.5, "roof", false), "four": func(): for i in 4: d.goal(1, 10, 5, "", 200),
		"late": func(): d.goal(1, 10, 5, "", 290), "power": func(): d.goal(1, 10, 6, "POWER SHOT", 200), "magic": func(): d.goal(1, 10, 6, "THE BANANA", 200), "ten": func(): d.count(0, 10), "fine": func(): d.count(20, 0), "set": func(): for i in 2: d.goal(1, 10, 6, "", 200, true),
		"three": func(): for i in 3: d.goal(i, 10, 6, "", 200), "winning": func(): for i in 2: d.over(1, 0, 0.5, "roof", false), "near": func(): d.goal(1, 10, 3, "", 200), "firstgoal": func(): d.goal(1, 10, 6, "", 200, false, true)}
	for k in Daily.ALL:
		d.today("x" + k); d.list = [k, "", ""]; d.have = {}; d.done = []; d._by = {}; d._behind = false; l.coins = 0
		if k not in ["goals3", "four"]: d.goal(null, 5, 5, "", 200)
		d._mine = 0; d.over(0, 1, 0.9, "beach", true); ok(k + " not by losing", k not in d.done); (how[k] as Callable).call(); ok("%s done, %d stars" % [k, l.coins], k in d.done and l.coins == Daily.ALL[k][3] * 50); (how[k] as Callable).call(); ok(k + " paid once", l.coins == Daily.ALL[k][3] * 50)
	d.old = []; d.list = []; d.best = {"more_pass": 0, "more_won": 0, "more_goals": 0}; d.owes = ""; d.been = {}; d.run = 0; d.today("2027-01-05"); l.coins = 0; d.fresh = []; for k in d.list.duplicate(): (how[k] as Callable).call()
	ok("all three: %d coins, %d told" % [l.coins, d.fresh.size()], d.done.size() == 3 and l.coins == 400 and d.streak == 1 and d.fresh.size() == 4)
	d.day = Daily.date(); l.store(); var e := Daily.new(m); ok("saved and read again", e.list == d.list and e.done.size() == 3); d.today("2027-01-06"); ok("a new day", d.done.is_empty() and d.have.is_empty() and l.coins == 400)
	var w := FileAccess.open(l.file, FileAccess.WRITE); w.store_string("[daily]\nlist=[1,2]\nhave=7\n"); w.close(); var b := Daily.new(m); ok("a broken file", b.list.size() == 3 and b.done.is_empty()); pass
	# his own: a month of matches, and no day like the last ones
	d.old = []; d.list = []; d.words = {}; d.best = {"more_pass": 0, "more_won": 0, "more_goals": 0}; d.owes = ""; d.been = {}; d.run = 0; var dice := RandomNumberGenerator.new(); dice.seed = 9; var own := {}; var twice := 0; var last := []; var broken := 0
	for i in 28:
		d.today("2027-02-%02d" % [i + 1]); for k in d.list: twice += int(k in last); broken += int(d.says(k).contains("{") or d.many(k) < 1)
		last = (last + d.list).slice(-9); for k in d.words: own[k] = d.says(k)
		if i == 20: var then: String = d.day; d.day = Daily.date(); l.store(); var z := Daily.new(m); d.day = then; ok("his own ones read again", z.list == d.list and z.words == d.words and z.best == d.best and z.been == d.been and z.run == d.run)
		d.begin(); for g in dice.randi() % 5: d.goal(1, 12, 6, "", 150)
		d.count(8 + dice.randi() % 20, 4 + dice.randi() % 9); d.over(dice.randi() % 4, dice.randi() % 4, 1.0, ["roof", "roof", "estate"][dice.randi() % 3], false, ["RED CLAY", "THE ORCHARD"][dice.randi() % 2])
	for k in own: print("   ", own[k])
	ok("a month: %d kinds of his own, %d came back within three days" % [own.size(), twice], own.size() >= 5 and twice == 0 and broken == 0); l.file = ""
	# in a real match
	d.day = Daily.date(); d.list = ["goals3", "far", "clean"]; d.have = {}; d.done = []; l.coins = 0; d.fresh = []; m.play_friendly(0.5); f.opening = false; f._drop(); f.ball.put(Vector3(4, 0, 0.8)); f._own(f.sides[0].men[3], false); f._drop(); f.ball.put(Vector3(17, 0, 0.8)); f.ball.vel = Vector3(24, 0, 0); f._kicker = f.sides[0].men[3]; f._shot = Vector3(4, 0, 0.8); f.last = 0
	for t in 60 * 3: m._idle = 0.0; m._process(1.0 / 60.0); if f.phase == "goal": break
	ok("a real goal from far: %s" % [d.have], f.phase == "goal" and d.have.get("goals3", 0) == 1 and "far" in d.done and l.coins == 100)
	for t in 60 * 25: m._idle = 0.0; m._process(1.0 / 60.0); await process_frame; if f.phase == "play": break
	ok("the glass said so", d.fresh.is_empty()); f.opening = false; f.half = 2; f.clock = 299.95; f._drop(); f.ball.put(Vector3(1, 0, 0))
	for t in 60 * 9: m._idle = 0.0; m._process(1.0 / 60.0); if f.phase == "over": break
	ok("full time %d : %d, clean" % [f.sides[0].score, f.sides[1].score], f.phase == "over" and "clean" in d.done and l.coins == 250)
	print("DAILY ", "all right" if bad == 0 else "%d WRONG" % bad); quit()
