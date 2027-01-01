# -- part out : the pages about people and money, touched through as an owner would; pictures in out. part: career, owner, rest
extends SceneTree
var m; var me: Menu; var out := ""; var n := 0; var wrong := 0
func _init() -> void: _go()
func ok(what: bool, say: String) -> void: if not what: wrong += 1; print("WRONG ", say)
func tap(k: String) -> bool:
	if not me.hits.has(k): ok(false, "no key %s on %s: %s" % [k, me.page, me.hits.keys()]); return false
	me.hits[k][1].call(); await process_frame; return true
func shot(k: String) -> void:
	RenderingServer.render_loop_enabled = true; for i in 20: await process_frame
	RenderingServer.render_loop_enabled = false; root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, k], 0.9) # only what is saved is drawn: needs --fixed-fps
	for c in me.find_children("*", "Label", true, false): # words that do not fit
		if c.autowrap_mode == 0 and c.is_visible_in_tree() and c.size.x > 20 and c.get_theme_font("font").get_string_size(c.text.get_slice("\n", 0), 0, -1, c.get_theme_font_size("font_size")).x > c.size.x + 6: print("LONG ", k, " '", c.text.left(50), "' ", c.size.x)
func _go() -> void:
	var a := OS.get_cmdline_user_args(); out = a[1]; DirAccess.make_dir_recursive_absolute(out); m = load("res://main.tscn").instantiate(); root.add_child(m); RenderingServer.render_loop_enabled = false; for i in 3: await process_frame
	me = m.menu; seed(4); m.league.coins = 5200; root.disable_3d = true; await call(a[0]); print("WRONG %d" % wrong if wrong else "all right"); quit()
func career() -> void:
	var u: Career = m.career; u.dice.seed = 3; me.open("home"); await tap("PLAYER CAREER"); ok(me.page == "career" and not u.on, "opens"); await tap("BEGIN"); ok(not u.on, "no name, no career"); me.pages.made.name = "KABWE"; await tap("face 20"); await tap("ATTACK"); await shot("made"); await tap("BEGIN"); ok(u.on and u.place == 3, "made"); await shot("first")
	for i in 7:
		if u.plays_(): var g := 1 + i % 2; u.played({"goals": g, "assists": 1, "shots": 3, "passes": 10, "won": 11, "lost": 8, "fouls": 1}, [0.5, 0.6, 0.4, 0.4, 0.2], g + 1, 1, 1.0, 1.0); u.finish(g + 1, 1)
		else: u.sit_out()
	me.open("career"); await shot("next"); await tap("PLAYER"); await shot("player"); await tap("LIFE"); await tap("week FRIENDS"); await tap("buy home"); ok(u.own_.home == 1, "a home"); await shot("life"); await tap("OFFERS"); await tap("AGENT"); await shot("offers"); await tap("TABLE"); await shot("table"); await tap("PYRAMID"); await shot("pyramid"); await tap("BACK"); await tap("NEXT"); await tap("PLAY"); ok(me.page == "match", "match"); await shot("match")
func owner() -> void:
	var u: Manager = m.manager; u.dice.seed = 5; me.open("home"); await tap("CLUB OWNER"); await shot("found"); await tap("BEGIN"); ok(u.on, "founded"); u.money = 900
	for i in 4: u.lot()
	me.open("manager"); await tap("man %d" % u.plays[2]); await shot("team"); await tap("DETAILS"); await shot("details"); await tap("BACK"); await tap("MARKET"); await tap("buy %d" % u.market[0].face); await shot("market"); await tap("DEAL"); ok(u.all.bought == 1, "bought"); var k: int = u.squad[7].face; await tap("sell %d" % k); await tap("DEAL"); ok(u.all.sold == 1, "sold"); await tap("CLUB"); await tap("BUILD ground"); ok(u.built.ground == 1, "built"); await shot("club"); await tap("TABLE"); await shot("otable"); await tap("PLAY"); await shot("omatch")
	while not u.ended: u.lot()
	me.open("manager"); await shot("oend"); await tap("PLAY"); ok(u.season == 2 and not u.ended, "next season")
func rest() -> void:
	m.league.cabinet_("league1", "STREET LEAGUE", "with THE ORCHARD"); me.open("career"); ok(me.page == "won", "what is won is shown"); await create_timer(1.2).timeout; await shot("won"); await tap("CONTINUE"); ok(me.page == "career", "and goes on"); m.league.cups = []
	var fi: Fit = m.fives.fit; fi.book["club"] = {m.club.plays[2]: {"fresh": 0.5, "out": 2, "why": "INJURED", "cards": 0}, m.club.plays[1]: {"fresh": 0.55, "out": 0, "why": "", "cards": 1}}; me.open("club"); await shot("myteam"); me.open("league"); await shot("league_out"); m.cup.enter(0); me.open("cup"); await shot("cup_out"); fi.book["land ng"] = {Nations.faces("ng")[1]: {"fresh": 0.5, "out": 1, "why": "BANNED", "cards": 0}}; m.world.enter("ng"); me.open("world"); await shot("world_out"); fi.book = {}
	me.open("home"); await shot("home"); await tap("STORE"); for k in ["BOOTS", "BALLS", "SHOT TRAILS", "CELEBRATIONS", "WRISTBANDS", "SHIRTS"]: await tap(k); await shot("store_" + k.to_lower().replace(" ", "_"))
	await tap("BALLS"); var was: int = m.league.coins; await tap("ware ICE"); ok(m.league.coins == was - 400 and m.club.wears("ball") == "ICE", "bought a ball"); m.league.cabinet_("league0", "BACKYARD", "RIVERSIDE"); m.league.cabinet_("cup1", "DISTRICT CUP", "HARBOUR"); m.league.cabinet_("world", "WORLD CUP", "ZAMBIA"); m.league.cabinet_("player", "PLAYER OF THE SEASON", "CITY"); me.open("home"); await tap("TROPHIES"); await shot("trophies"); await tap("BACK"); await tap("MY TEAM"); await shot("squad"); await tap("DETAILS"); await shot("details2"); me.open("player"); await shot("moves"); me.open("names"); await shot("names"); me.open("settings"); await shot("settings"); me.open("daily"); await shot("daily"); me.open("cup"); await shot("cup")
