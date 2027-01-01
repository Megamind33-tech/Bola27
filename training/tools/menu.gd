# every page by touch: each place starts a match there, PAUSE stops the ball, the stick stays put, the phone's own back key, what was chosen is kept, no key is outside the glass or under another
extends SceneTree
var m
var bad := 0
func _init() -> void: go()
func ok(what: String, yes: bool) -> void:
	if not yes: print("WRONG  ", what)
	bad += int(not yes)
func touch(i: int, p: Vector2, down: bool) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = down; m._input(e)
func tap(k: String) -> void:
	if not m.menu.hits.has(k): ok("no %s on %s" % [k, m.menu.page], false); return
	var p: Vector2 = m.menu.at(k); touch(5, p, true); touch(5, p, false); fits()
func run_(s: float) -> void: m.menu._process(s)
func run(n: int) -> void: for i in n: m._process(1.0 / 60.0)
func fits() -> void:
	var s: Rect2 = m.get_viewport().get_visible_rect(); var all: Array = m.menu.hits.keys()
	for a in all.size():
		var r: Rect2 = (m.menu.hits[all[a]][0] as Control).get_global_rect(); ok("%s is outside, page %s" % [all[a], m.menu.page], s.encloses(r))
		for b in range(a + 1, all.size()): ok("%s lies on %s, page %s" % [all[a], all[b], m.menu.page], not r.grow(-1).intersects((m.menu.hits[all[b]][0] as Control).get_global_rect()))
func go() -> void:
	seed(3); m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.short = true; m.go_home(); run(60); fits(); ok("the first page, nothing drawn behind it", m.menu.page == "home" and m.show_off and root.disable_3d)
	for k in ["TRAINING", "MY PLAYER", "SETTINGS", "STREET CHALLENGES", "PLAY NOW", "CLUB", "LEAGUE"]: tap(k); ok(k + " opens", m.menu.page != "home"); tap("BACK"); ok(k + " and back", m.menu.page == "home")
	tap("CLUB"); m.league.stars = 99
	for k in ["MARKET", "SCOUT", "STORE", "SQUAD", "MARKET"]: tap(k)
	for k in 6: tap("BUY"); ok("bought %d: %s" % [k, m.menu.told], m.club.squad.size() == mini(5 + k, Club.MOST)); if m.club.squad.size() == 8: break
	tap("SQUAD")
	for k in m.club.squad.duplicate(): tap("man %d" % k); if m.menu.hits.has("PLAY HIM"): tap("PLAY HIM")
	for k in m.club.squad.duplicate(): tap("man %d" % k); if m.menu.hits.has("SELL"): tap("SELL")
	ok("four are left", m.club.squad.size() == 4 and m.club.plays.all(func(k): return k in m.club.squad)); tap("STORE"); tap("DESIGN"); tap("cut HALVES"); tap("part SHIRT"); tap("ink SKY"); tap("font STENCIL"); tap("room EMBLEM"); tap("sign GORILLA"); tap("shape ROUND"); tap("field RAYS"); tap("part RIM"); tap("ink SILVER"); tap("room SURPRISE ME"); tap("room NAME"); tap("room SHIRT"); tap("STORE"); tap("boots MINT"); ok("dressed", m.club.has_cut(m.club.design.design) and m.club.boot == "MINT"); tap("SCOUT"); tap("SEND"); ok("sent", m.club.away); tap("BACK")
	tap("SETTINGS"); tap("CLOSE"); ok("close camera", m.eye == 7); tap("SIDE"); tap("SHOW"); run(40); tap("HIDE"); tap("SOUND OFF"); tap("SOUND ON"); ok("sound", not m.quiet); tap("BACK"); tap("MY PLAYER"); tap("move bike") if m.menu.hits.has("move bike") else null; tap("90"); ok("skill", m._gift == 2); tap("75"); tap("BACK")
	for w in Place.COURTS:
		tap("PLAY NOW"); tap(Place.LIST[w].name); tap("ONE PLAYER" if w == "beach" else "WHOLE TEAM"); tap("TOP"); tap("KICK OFF"); tap("PLAY") if w != "beach" else run_(5.0); run(30); ok("a match at " + w, m.fives.on and m.place.here == w and not m.menu.visible and m.fives.led() and m.fives.one == (w == "beach") and m.fives.level > 0.9)
		for i in 500: if m.fives.waits: run(1)
		var p: Vector2 = m.hud.stick.position; var x0: Vector3 = m.man.position; touch(0, p + Vector2(80, 0), true); var d := InputEventScreenDrag.new(); d.index = 0
		for i in 30: d.position = p + Vector2(200, sin(i * 0.4) * 20.0); m._input(d); run(1)
		ok("the stick has moved", m.hud.stick.position == p and m.hud.stick.push.length() <= 1.001); ok("he runs right", m.man.position.x > x0.x + 0.2); d.position = p + Vector2(-80, 0); m._input(d); ok("and at once left", m.man.want.x < -0.5); touch(0, d.position, false)
		touch(4, m.hud.pause.get_global_rect().get_center(), true); touch(4, Vector2.ZERO, false); ok("paused", m.menu.page == "pause"); fits(); var c: float = m.fives.clock; var at: Vector3 = m.ball.spot; run(30); ok("nothing moves", m.fives.clock == c and m.ball.spot == at); tap("MY PLAYER"); tap("BACK"); ok("back to the pause", m.menu.page == "pause"); tap("RESUME"); run(30); ok("on it goes", m.fives._t > 0.0 and not m.menu.visible)
		m._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST); ok("the phone's back key", m.menu.page == "pause"); tap("START AGAIN"); run(5); ok("again", m.fives.clock < 0.2 and m.fives.level > 0.9); m.pause(); tap("QUIT"); run(10); ok("home", m.menu.page == "home" and m.show_off)
	tap("TRAINING"); tap("GOALKEEPER"); run(30); ok("a drill", m.keeping and not m.fives.on and m.place.here == "field" and m.pitch.floor_.visible); m.pause(); fits(); tap("WARM UP"); run(20); ok("warm-up", m.warm.on); m.pause(); tap("QUIT"); run(5); ok("home from the warm-up", m.show_off and not m.warm.on)
	m.go_home(); tap("PLAY NOW"); tap("KICK OFF"); tap("PLAY"); run(230) # a friendly ends: he is asked what next
	for q in ["PLAY AGAIN", "CHANGE TEAMS", "MAIN MENU"]:
		m.fives.phase = "play"; m.fives.opening = false; m.fives.half = 2; m.fives.clock = 299.95; m.fives.sides[0].score = 2; m.fives.sides[1].score = 1; m.ball.put(Vector3(1, 0.11, 0)); run(420); ok("the end asks", m.menu.page == "ended" and m.fives.phase == "over" and m.hud.sums.visible and m.hud.visible); fits(); run(600); ok("and waits", m.menu.page == "ended" and m.fives.sides[0].score == 2); tap(q)
		if q == "PLAY AGAIN": run(30); ok("again", m.fives.on and not m.menu.visible and m.fives.sides[0].score == 0 and m.fives.half == 1)
		elif q == "CHANGE TEAMS": ok("other teams", m.menu.page == "match"); tap("KICK OFF"); tap("PLAY"); run(230)
		else: ok("home", m.menu.page == "home" and not m.fives.on)
	print("MENU ", "all right" if bad == 0 else "%d WRONG" % bad); quit()
