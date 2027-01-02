# [-- folder] : everything that can be said has its words and its voice: every key that the studio, the press and the scenes ask for in every cup, every round, won, lost and drawn; every new scene is played. Pictures if a folder is given (not headless).
extends "res://tools/world.gd"
var used := {}
func has_(k: String, where: String) -> void: used[k] = true; if not Show.lines().lines.has(k): ok("no words for %s (%s)" % [k, where], false)
func all_(f: Fives, where: String) -> void:
	for q in Tale.before(f): has_(q[0], where)
func after_(f: Fives, where: String) -> void:
	has_(f.tale.end_(), where)
	for q in f.tale.stories(): has_(q[0], where)
	for q in f.tale.asked(f.tale._who(f.sides[0].men[3])):
		has_(q[0], where); for i in 3: has_("a_%s%d" % [q[2], i], where)
func go() -> void:
	seed(4); m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.short = true; RenderingServer.render_loop_enabled = false; var l: League = m.league; l.file = ""; Told.open_(""); m.daily.list = []; var f: Fives = m.fives; var mute := 0; var all := Show.lines().lines as Dictionary; var said := 0
	var every := []
	for k in all: for v in all[k]: for q in v: every.append([k, q])
	for e in every:
		var k: String = e[0]; var q: Array = e[1]
		said += 1; if "{" in q[1]: continue
		if not ResourceLoader.exists("res://assets/say/%s%s.ogg" % [str(q[0]).to_lower(), str(q[1]).md5_text().left(9)]): mute += 1; print("  no voice: ", k, " ", q)
	ok("%d situations, %d sentences, %d without a voice" % [all.size(), said, mute], mute == 0)
	var u: WorldCup = m.world; u.dice.seed = 3; u.enter("zm", "wq"); m.play_contest(u)
	for kind in WorldCup.KINDS:
		for lose in [-1, 0, 1, 2, 3]:
			u.leave(); u.enter("zm", kind); var n := 0
			while u.state == "on" and n < 12:
				var at := u.stage(); f.contest = u; f.rival = u.foe(); all_(f, "%s %s" % [kind, u.when_()]); f.tale.begins(); var a := 3; var b: int = [0, 1, 2][n % 3]
				if at == lose or lose == 0 and u.road(): a = 0; b = 2 + n % 3
				f.sides[0].score = a; f.sides[1].score = b; f.stats.won = [20, 12]; u.finish(a, b); after_(f, "%s %s" % [kind, u.state]); n += 1
	var c: Cup = m.cup; c.won = [1, 1, 1, 1]
	for lose in [-1, 0, 1, 2]:
		c.leave(); c.enter(1)
		while c.state == "on": var at := c.stage(); f.contest = c; f.rival = c.foe(); f.tale.begins(); all_(f, "cup"); f.sides[0].score = 0 if at == lose else 2; f.sides[1].score = 1; c.finish(f.sides[0].score, 1); after_(f, "cup " + c.state)
	f.stop(); for k in ["pre_qual", "pre_qual_end", "pre_group", "pre_quarter", "pre_semi", "pre_final_land", "pre_cont", "pre_champ", "end_world", "end_cont", "end_champ", "end_in", "end_notin", "end_second", "end_cup", "lifted", "got_in", "lost_final", "upset", "q_world", "q_in", "q_notin", "q_second", "q_land"]: if not used.has(k): ok("never said: " + k, false)
	var h: Show = m.show_; var p: Career = m.career; p.begin("CHANDA", 4, 3); var scenes := ["call", "call_again", "call_cup", "dropped", "cap10", "world_home", "final_talk", "chat_coach", "chat_agent", "chat_doctor", "chat_boss", "chat_scout", "win5", "derby_lost"]; var been := 0
	for k in scenes: h._begin([h._life.bind(k, {"land": "zm"}, p)], func(): been += 0); ok("%s: %d sentences in the %s, by %s" % [k, h.beats.size(), h._room, h._whom.values()[1]], h.on and h.beats.size() == 3 and h._room != ""); h.tick(0.4); await process_frame; await shot(k); h._stop()
	Told.open_(""); p.duty.choose("zm"); p.can = p.can.map(func(v): return v + 14.0); var li := []; var weeks := 0
	while not p.duty.due and weeks < 5: var w := Tale.stand(p); p.finish(2, 0); weeks += 1; li = Tale.life(p, w, null)
	ok("the country calls after %d rounds, and the coach comes himself: %s" % [weeks, li], p.duty.due and li.size() > 0 and li[0][0] == "call")
	var air: Air = m.sounds.air; var luck := [air._big, air._here]; air._big = true; air._here = "stadium"; var told := []
	for q in [["CHANDA", false, ["_8", "_9"]], ["CHANDA", true, ["_10"]], ["NOBODY KNOWS HIM", false, ["_11"]], ["NOBODY KNOWS HIM", true, ["_13"]]]: air.booked(0, q[0], q[1]); told.append(air._pa_line[0] in q[2] and air._pa_line.size() == (2 if q[0] == "CHANDA" else 1) and air._pa_line.all(func(k): return not Spoken.at("D", k).is_empty()))
	air._pa_line = []; air._big = luck[0]; air._here = luck[1]; ok("the announcer names who is booked, and only the side if he cannot say the name: %s" % [told], told.all(func(v): return v))
	print("WORDS ", "all right" if bad == 0 else "%d WRONG" % bad); quit()
