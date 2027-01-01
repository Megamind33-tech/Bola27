# the owner's names: typed by touch, shown everywhere, kept, taken back; and the show before a match: every picture of it, the end, a touch that skips it
extends SceneTree
var m
var bad := 0
func _init() -> void: go()
func ok(what: String, yes: bool) -> void:
	if not yes: print("WRONG  ", what); bad += 1
func run(n: int) -> void: for i in n: m._idle = 0.0; m._process(1.0 / 60.0)
func touch(p: Vector2) -> void:
	for d in [true, false]: var e := InputEventScreenTouch.new(); e.index = 5; e.position = p; e.pressed = d; m._input(e)
func tap(k: String) -> void:
	if not m.menu.hits.has(k): ok("no %s on %s" % [k, m.menu.page], false); return
	touch(m.menu.at(k)); var s: Rect2 = m.get_viewport().get_visible_rect(); var all: Array = m.menu.hits.keys()
	for a in all.size():
		var r: Rect2 = (m.menu.hits[all[a]][0] as Control).get_global_rect(); ok("%s is outside" % all[a], s.encloses(r))
		for b in range(a + 1, all.size()): ok("%s lies on %s, %s" % [all[a], all[b], m.menu.page], not r.grow(-1).intersects((m.menu.hits[all[b]][0] as Control).get_global_rect()))
func type(t: String) -> void: var e: LineEdit = m.menu.find_child("type", true, false); e.text = t; e.text_changed.emit(t)
func words(n: Node) -> String:
	var o := ""; for c in n.find_children("*", "Label", true, false): o += c.text + " | "
	return o
func go() -> void:
	seed(3); m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = "user://names_test.cfg"; m.daily.list = []; m.land = ""; m.guest = ""; m.short = false; m.go_home(); run(5)
	tap("SETTINGS"); tap("NAMES"); tap("club RED CLAY"); type("kabwe lions!"); tap("name TARIBO"); type("Chisomo 9"); tap("club YOUR MEN"); tap("name JET"); type("Mosi"); tap("club PLAYERS 2"); tap("club PLAYERS 1"); tap("DONE")
	ok("kept: %s" % Names.now, Names.now == {"RED CLAY": "KABWE LIONS", "TARIBO": "CHISOMO 9", "JET": "MOSI"}); ok("words", Names.said("RED CLAY WIN, Taribo scores, JETTY") == "KABWE LIONS WIN, Chisomo 9 scores, JETTY")
	Names.now = {}; Names._make(); m.league.fetch(); ok("read again", Names.now.get("JET", "") == "MOSI"); tap("BACK"); tap("BACK"); tap("PLAY NOW"); var w := words(m.menu); ok("match page: " + w, "KABWE LIONS" in w and not "RED CLAY" in w); tap("KICK OFF"); w = words(m.menu); ok("line-ups: " + w, "CHISOMO 9" in w and "MOSI" in w); tap("PLAY")
	var f: Fives = m.fives; var e: Entrance = m.entrance; ok("it begins", e.on and f.phase == "intro"); var seen := {}; var far := 0.0
	for i in 1400:
		run(1); if not e.on: break
		seen[e._i] = true; if e._plan: for q in e._plan: if absi(e._n - q[0]) <= 1 and not e.shots[e._i][0] == "bike": far = maxf(far, e._fly(q[0]).distance_to(q[1]))
	ok("all the pictures: %s" % [seen.keys()], seen.size() == e.shots.size()); ok("it has ended", not e.on and f.phase == "intro" and m.ball.visible); run(230); ok("they play, everybody in his half", f.phase == "play" and f.men.all(func(r): return r.visible and absf(r.position.x) < 26.0)); for i in 400: if f.waits: run(1)
	ok("the whistle has gone", not f.waits); m.go_home(); m.land = "zm"; m.guest = "br"; tap("PLAY NOW"); tap("GRAND STADIUM"); tap("KICK OFF"); tap("PLAY"); ok("in the stadium, with people", m.place.here == "stadium" and m.place.fans != null and e.on and e.shots[0][0] == "walk"); run(90); touch(Vector2(900, 300)); run(3); ok("skipped", not e.on and f.phase == "play" and m.ball.visible and f.holder == m.man); run(200); m.go_home(); run(3); ok("gone again", m.place.fans == null or not m.place.fans.is_visible_in_tree() or m.show_off)
	tap("SETTINGS"); tap("NAMES"); tap("club RED CLAY"); tap("OLD NAME"); ok("its old name", not Names.now.has("RED CLAY")); m.land = ""; m.guest = ""; DirAccess.remove_absolute("user://names_test.cfg"); m._save(); print("NAMES ", "all right" if bad == 0 else "%d WRONG" % bad); quit()
