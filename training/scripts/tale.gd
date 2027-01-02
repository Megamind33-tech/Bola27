class_name Tale extends RefCounted
## What happened in one match, written down while it is played: the goals with who set them up, the shots, the cards. The cards on the screen, the highlights, the studio and the press all read from here, so that they speak of this match and of no other. The entries themselves stand in the Ledger.
const NTH := ["", "GOAL!", "2ND GOAL!", "HAT-TRICK!", "4TH GOAL!", "5TH GOAL!", "6TH GOAL!", "7TH GOAL!", "8TH GOAL!"]
var f: Fives
var goals: Array: ## what is in them: see Ledger
	get: return f.ledger.of("goal")
var shots: Array: ## end: GOAL, SAVED, WIDE
	get: return f.ledger.of("shot")
var cards: Array:
	get: return f.ledger.of("card")
var _mine := {} ## the last shot, not ended yet

func _init(x: Fives) -> void: f = x
func wipe() -> void: _mine = {}
func _who(r: Runner) -> Dictionary: return {"id": f.id_of(r), "name": f.named(r), "face": r.face, "number": r.number}
func shot(r: Runner) -> void:
	var w := _who(r); w.merge({"at": Vector2(f._shot.x * f.of(r).dir, f._shot.z * f.of(r).dir), "far": Fives.flat(f.of(r).goal.position - f._shot).length(), "kmh": roundi(f.fast * 3.6), "end": "WIDE"}); w = f.ledger.add("shot", f.team[r], w); _mine = w; f.main.replay.soon("CLOSE", 10.0 + w.kmh * 0.2, w, 1.4)
func saved(side: int) -> void: ## the goalkeeper of this side has stopped one
	f.ledger.add("save", side, _who(f.sides[side].men[0])); if _mine and _mine.side != side and _mine.end == "WIDE" and f.clock - _mine.clock < 3.5: _mine.end = "SAVED"; f.main.replay.soon("SAVED", 40.0 + _mine.kmh * 0.3, _mine)
## side: who gets the goal. man: whose goal it is, by: who passed to him just before. from: where it came from. See Fives.author.
func goal(side: int, man: Runner, by: Runner, at: Vector3) -> void:
	var own: bool = f.team[man] != side; var g := _who(man); var s: Fives.Five = f.sides[side]
	g.merge({"own": own, "how": f.how if not own else "", "kmh": roundi(f.fast * 3.6), "far": Fives.flat(s.goal.position - at).length(), "at": Vector2(at.x * s.dir, at.z * s.dir), "a": f.sides[0].score + int(side == 0), "b": f.sides[1].score + int(side == 1), "golden": f.golden, "by": _who(by) if by and not own else {}})
	g.nth = 0 if own else 1 + f.ledger.count("goal", g.id); f.ledger.add("goal", side, g)
	if _mine and _mine.side == side and f.clock - _mine.clock < 5.0: _mine.end = "GOAL"
	elif not own: f.ledger.add("shot", side, _who(man).merged({"at": g.at, "far": g.far, "kmh": g.kmh, "end": "GOAL"}))
	_mine = {}
## Goals nobody watched: he was not on the court. n: how many for each side, at: when, from a to b. They are drawn by lot, but each has its man, and he is one who played.
func unseen(n: Array, a: float, b: float, halves: int) -> void:
	var all := []; for i in 2: for k in n[i]: all.append([randf_range(a, b), i])
	all.sort(); for q in all:
		var m: Array = f.ledger.played(q[1]).filter(func(e): return e.seat > 0 and not f.ledger.of("off").any(func(x): return x.id == e.id) and not (q[1] == 0 and f.solo() and e.face == f.contest.face)); if m.is_empty(): m = f.ledger.played(q[1]).slice(0, 1)
		var lot := []; for e in m: for k in [1, 1, 2, 3][e.seat]: lot.append(e)
		var who := _of(lot.pick_random()); var mates := m.filter(func(e): return e.id != who.id); var by: Dictionary = _of(mates.pick_random()) if mates and randf() < 0.6 else {}
		var g := who.merged({"clock": q[0], "half": halves, "own": false, "how": "", "kmh": 0, "far": 0.0, "at": Vector2.ZERO, "a": f.sides[0].score + int(q[1] == 0), "b": f.sides[1].score + int(q[1] == 1), "golden": false, "by": by, "nth": 1 + f.ledger.count("goal", who.id), "unseen": true})
		f.ledger.add("goal", q[1], g); f.stats.shots[q[1]] += 1; f.ledger.add("shot", q[1], who.merged({"clock": q[0], "half": halves, "at": Vector2.ZERO, "far": 0.0, "kmh": 0, "end": "GOAL", "unseen": true}))
static func _of(e: Dictionary) -> Dictionary: return {"id": e.id, "name": e.name, "face": e.face, "number": e.number}
## Is this the same man? By who he is; only somebody who stands in no book is known by his name.
static func same(a: Dictionary, b: Dictionary) -> bool: return a.id == b.id if a.has("id") and b.has("id") else a.name == b.name
func last() -> Dictionary: return goals[-1] if goals else {}
static func title(g: Dictionary) -> String: return "OWN GOAL" if g.own else NTH[mini(g.nth, 8)]
static func at_(clock: float) -> String: return "%d:%02d" % [int(clock) / 60, int(clock) % 60]
## Who scored for this side, in the order of their first goal: ["CHANDA 0:20, 1:05", ...]; an own goal stands with the side that gets it.
func scorers(side: int) -> Array:
	var o := []; var at := {}
	for g in goals:
		if g.side != side: continue
		var k: String = g.id + (" (OG)" if g.own else ""); if at.has(k): o[at[k]][1].append(at_(g.clock))
		else: at[k] = o.size(); o.append([g.name + (" (OG)" if g.own else ""), [at_(g.clock)]])
	return o.map(func(q): return "%s  %s" % [q[0], ", ".join(q[1])])

# --- what there is to say about it
var was := {} ## how things stood before the match
static func stand(c) -> Dictionary:
	var o := {"place": c.place_() if c is Season else 0, "title": c.title() if c else ""}
	if c is Career: o.merge({"stands": c.stands(), "offers": c.offers.map(func(q): return q[0]), "pitch": not c.pitch.is_empty(), "deals": c.deals.size(), "wage": c.wage, "fans": c.fans, "goals": c.now.goals, "marks": c.marks.size(), "week": c.week, "ended": c.ended, "since": c.since, "task": c.asks(), "form": c.form(), "due": c.duty.due})
	return o
func begins() -> void: was = stand(f.contest); was.sore = f.contest is League and f.contest.name_of(f.contest.rival()) in f.contest.sore
func most(side: int) -> Dictionary: ## who scored most for them: the last goal of his, or nothing
	var o := {}
	for g in goals: if g.side == side and not g.own and g.nth >= o.get("nth", 0): o = g
	return o
func maker(side: int) -> Array: ## who set up most: [him, how many]
	var c := {}; var best := []
	for g in goals:
		if g.side == side and g.by: c[g.by.id] = c.get(g.by.id, 0) + 1; if best.is_empty() or c[g.by.id] >= best[1]: best = [g.by, c[g.by.id]]
	return best
## What the evening was about, the strongest first: [key, how strong, what is shown with it]. Seen from his side.
func stories() -> Array:
	var a: int = f.sides[0].score; var b: int = f.sides[1].score; var win := a > b; var o := []; var c = f.contest; var t: String = was.get("title", ""); var add := func(k: String, w: float, pic := {}) -> void: o.append([k, w - (14.0 if Told.ago(k) <= 1 else 6.0 if Told.ago(k) <= 3 else 0.0) + randf() * 5.0, pic])
	var low := 0; var high := 0; for g in goals: low = mini(low, g.a - g.b); high = maxi(high, g.a - g.b)
	var s: Dictionary = f.stats; var had: float = s.had[0] / maxf(s.had[0] + s.had[1], 1.0); var end := last(); var total: float = Fives.HALF * 2.0; var facts := {"kind": "stats"}
	if (c is Cup or c is WorldCup) and c.state == "won": add.call("lifted", 97.0, {"kind": "score"})
	elif c is WorldCup and c.state == "in": add.call("got_in", 95.0, {"kind": "score"})
	elif second(c): add.call("lost_final", 97.0, {"kind": "course"})
	if win and not (c is WorldCup and c.state == "won") and f.rival.level > us_(f) + 0.18: add.call("upset", 78.0, {"kind": "versus"})
	if win and a - b >= 2 and low >= 0: add.call("steady", 44.0, facts)
	if not win and a < b: add.call("flat", 42.0, facts)
	if absi(a - b) <= 1: add.call("even", 40.0, facts)
	if win and low < 0: add.call("comeback", 90.0, {"kind": "course"})
	if not win and high > 0: add.call("threw", 80.0, {"kind": "course"})
	if end and end.golden and win: add.call("golden", 96.0, {"kind": "course"} if end.get("unseen", false) else {"kind": "goal", "g": end})
	elif end and end.side == 0 and not end.own and end.clock > total - 20.0 and a - b in [0, 1]: add.call("late", 88.0, {"kind": "course"} if end.get("unseen", false) else {"kind": "goal", "g": end})
	var who := most(0); var m := maker(0)
	if who and who.nth >= 3: add.call("hat", 93.0, {"kind": "man", "g": who, "big": str(who.nth), "what": "GOALS"})
	elif who and who.nth == 2: add.call("two", 62.0, {"kind": "man", "g": who, "big": "2", "what": "GOALS"})
	if m and m[1] >= 2: add.call("maker", 66.0, {"kind": "man", "g": m[0].merged({"side": 0}), "big": str(m[1]), "what": "ASSISTS"})
	if b == 0 and a > 0: add.call("clean", 54.0, facts)
	if s.saves[0] >= 4 and a >= b: add.call("wall", 60.0 + s.saves[0], {"kind": "man", "g": {"name": f.named(f.sides[0].men[0]), "face": f.sides[0].men[0].face, "side": 0}, "big": str(s.saves[0]), "what": "SAVES"})
	if s.saves[1] >= 4 and a <= b: add.call("theirwall", 62.0 + s.saves[1], {"kind": "man", "g": {"name": f.named(f.sides[1].men[0]), "face": f.sides[1].men[0].face, "side": 1}, "big": str(s.saves[1]), "what": "SAVES"})
	for g in goals:
		if g.side == 0 and g.how != "": add.call("trick", 76.0, {"kind": "goal", "g": g}); break
	for g in goals:
		if g.side == 0 and not g.own and g.far > 13.5: add.call("far", 64.0, {"kind": "goal", "g": g}); break
	if goals.any(func(g): return g.own): add.call("own", 50.0, {"kind": "course"})
	if cards.any(func(q): return q.red): add.call("red", 84.0, {"kind": "course"})
	if win and s.shots[0] < s.shots[1]: add.call("lucky", 50.0, {"kind": "shots"})
	if not win and s.shots[0] >= 6 and a <= 1: add.call("waste", 60.0, {"kind": "shots"})
	if win and had > 0.58: add.call("ball", 46.0, facts)
	if win and had < 0.42: add.call("without", 48.0, facts)
	if a + b >= 7: add.call("many", 56.0, {"kind": "shots"})
	if a + b <= 2 and s.won[0] + s.won[1] >= 24: add.call("fight", 46.0, facts)
	if win and goals and goals[0].side == 0 and goals[0].clock < 20.0: add.call("early", 44.0, {"kind": "course"} if goals[0].get("unseen", false) else {"kind": "goal", "g": goals[0]})
	var run := Told.streak(t, "W"); if run >= 3: add.call("run", 58.0 + run * 2.0, {"kind": "form", "title": t})
	if win and run == 1 and str(Told.form.get(t, "")).length() >= 4 and str(Told.form[t]).right(4).left(3).count("W") == 0: add.call("ends_cold", 72.0, {"kind": "form", "title": t})
	if not win and Told.streak(t, "DL") >= 3: add.call("cold", 60.0, {"kind": "form", "title": t})
	if was.get("sore", false) and win: add.call("revenge", 74.0, {"kind": "form", "title": t})
	if c is Season:
		var now: int = c.place_(); var then: int = was.get("place", 0); var tab := {"kind": "table"}
		if now == 1 and c.round_ > 2: add.call("top", 52.0 if then == 1 else 70.0, tab)
		elif now < then: add.call("up", 55.0, tab)
		elif now >= 5 or now > then + 1: add.call("down", 56.0, tab)
	if o.is_empty(): add.call("fight", 10.0, facts)
	o.sort_custom(func(x, y): return x[1] > y[1]); return o
static func second(c) -> bool: return c is Cup and c.state == "out" and c.ties.size() == 3 and c.ties[2][0][0] == 0 or c is WorldCup and c.state == "out" and c.ties.size() > 0 and c.ties[-1].size() == 1 and 0 in c.ties[-1][0].slice(0, 2) ## he stood in the final, and it was lost
static func us_(x: Fives) -> float: return x.contest.level(0) if x.contest is Season or x.contest is WorldCup else 1.25 ## how good his own side is
## How it ended, in one key.
func end_() -> String:
	var a: int = f.sides[0].score; var b: int = f.sides[1].score; var c = f.contest
	if c is Cup or c is WorldCup:
		if c.state == "won": return {"world": "end_world", "cont": "end_cont", "champ": "end_champ"}[c.kind] if c is WorldCup else "end_cup"
		if second(c): return "end_second"
		if c is WorldCup and c.road() and c.state in ["in", "out"]: return "end_in" if c.state == "in" else "end_notin"
		if c.state == "out": return "end_out"
		if a >= b and not (c is WorldCup and c.grouped()): return "end_on"
	return "end_big" if a - b >= 3 else "end_close" if a - b == 1 else "end_win" if a > b else ("end_none" if a == 0 else "end_draw") if a == b else "end_lost1" if b - a == 1 else "end_beaten" if b - a >= 4 else "end_lost"
## Before it: what there is to talk about.
static func before(fives: Fives) -> Array:
	var c = fives.contest; var o := []; var add := func(k: String, w: float, pic: Dictionary) -> void: o.append([k, w - (14.0 if Told.ago(k) <= 1 else 6.0 if Told.ago(k) <= 3 else 0.0) + randf() * 5.0, pic])
	var t: String = c.title() if c else ""; var us: float = 1.25; var they: float = fives.rival.level; var vs := {"kind": "versus"}; var form_ := {"kind": "form", "title": t}
	if c is Season or c is WorldCup: us = c.level(0)
	if c is WorldCup or fives.land() != "": add.call("pre_world", 70.0, vs)
	if c is WorldCup:
		if c.stage() == 3: add.call("pre_final_land", 101.0, vs)
		elif c.stage() == 2: add.call("pre_semi", 88.0, vs)
		elif c.stage() == 1: add.call("pre_quarter", 84.0, vs)
		elif c.road(): add.call("pre_qual_end" if c.day() == c.days() - 1 else "pre_qual", 92.0 if c.day() == c.days() - 1 else 78.0, vs)
		elif c.kind == "world": add.call("pre_group", 78.0, vs)
		if c.kind == "cont": add.call("pre_cont", 80.0, vs)
		elif c.kind == "champ": add.call("pre_champ", 90.0, vs)
		if c is Duty and c.caps == 0: add.call("pre_debut", 94.0, {"kind": "man", "g": {"name": c.man.name_, "face": c.man.face, "side": 0}, "big": "1", "what": "HIS FIRST CAP"})
	if they > us + 0.30: add.call("pre_giant", 62.0, vs)
	if c is Cup and c.stage() == 1: add.call("pre_semi", 76.0, vs)
	if Lift.last(c): add.call("pre_final", 99.0, vs)
	elif c is Cup: add.call("pre_cup", 72.0, vs)
	if c is League and c.name_of(c.rival()) in c.sore: add.call("pre_revenge", 82.0, form_)
	if c is Season and c.round_ > 2:
		var at: int = c.place_(); var him: int = c.order().find(c.rival()) + 1; var tab := {"kind": "table"}
		if at <= 2 and him <= 2: add.call("pre_top", 84.0, tab)
		elif at >= 5: add.call("pre_low", 66.0, tab)
	if they > us + 0.12: add.call("pre_under", 50.0, vs)
	elif they < us - 0.12: add.call("pre_fav", 46.0, vs)
	if Told.streak(t, "W") >= 3: add.call("pre_hot", 62.0, form_)
	elif Told.streak(t, "DL") >= 3: add.call("pre_cold", 64.0, form_)
	var kn := Clubs.known(fives.rival); if kn: add.call("way_" + str(fives.rival.habit), 76.0, {"kind": "way"})
	if fives.rival.has("star"): add.call("pre_star", 58.0, {"kind": "man", "g": {"name": str(fives.rival.names[fives.rival.star]), "face": fives.rival.faces[fives.rival.star], "side": 1}, "big": "", "what": Clubs.told(fives.rival)})
	if c is Career:
		var me := {"kind": "man", "g": {"name": c.name_, "face": c.face, "side": 0}, "big": "%.1f" % c.form(), "what": "FORM"}
		if c.stands() == "BENCH": add.call("pre_bench", 78.0, me)
		elif c.form() >= 7.3: add.call("pre_you_good", 72.0, me)
		elif c.form() < 5.9 and c.marks.size() >= 2: add.call("pre_you_bad", 68.0, me)
	o.sort_custom(func(x, y): return x[1] > y[1]); return o
## What they want to know of him: the key of the question, and which answers go with it.
func asked(him: Dictionary) -> Array:
	var a: int = f.sides[0].score; var b: int = f.sides[1].score; var mine := goals.filter(func(g): return g.side == 0 and not g.own and same(g, him)); var c = f.contest; var o := []; var add := func(k: String, w: float, ans: String) -> void: o.append([k, w - (22.0 if Told.ago(k) <= 1 else 9.0 if Told.ago(k) <= 3 else 0.0) + randf() * 6.0, ans])
	if (c is Cup or c is WorldCup) and c.state == "won": add.call("q_world" if c is WorldCup and c.kind == "world" else "q_cup", 99.0, "cup")
	elif second(c): add.call("q_second", 98.0, "second")
	elif c is WorldCup and c.road() and c.state == "in": add.call("q_in", 97.0, "land")
	elif c is WorldCup and c.road() and c.state == "out": add.call("q_notin", 96.0, "lost")
	elif (c is Cup or c is WorldCup) and c.state == "out": add.call("q_out", 90.0, "lost")
	if cards.any(func(q): return q.red and same(q, him)): add.call("q_red", 95.0, "red")
	if mine.size() >= 3: add.call("q_hat", 92.0, "star")
	elif mine.size() == 2: add.call("q_goals", 66.0, "star")
	elif mine: add.call("q_goal", 58.0, "star")
	if mine.any(func(g): return g.how != ""): add.call("q_trick", 80.0, "trick")
	if mine and mine[-1] == last() and last().clock > Fives.HALF * 2.0 - 20.0 and a - b == 1: add.call("q_late", 86.0, "star")
	var m := maker(0); if m and same(m[0], him) and m[1] >= 2: add.call("q_maker", 72.0, "win")
	if a > b and goals.any(func(g): return g.a < g.b): add.call("q_comeback", 74.0, "win")
	if f.stats.saves[0] >= 5 and a >= b: add.call("q_wall", 54.0, "win" if a > b else "draw")
	if c is Duty and c.caps == 1: add.call("q_debut", 93.0, "land")
	if c is WorldCup and a >= b: add.call("q_land", 60.0, "land")
	if b == 0 and a >= 2: add.call("q_clean", 56.0, "win")
	if a + b >= 7: add.call("q_many", 56.0, "win" if a > b else "draw" if a == b else "lost")
	if f.stats.won[0] + f.stats.won[1] >= 26: add.call("q_fight", 53.0, "win" if a > b else "draw" if a == b else "lost")
	if c is Career:
		if c.offers: add.call("q_offers", 76.0, "club")
		if c.mark < 5.5: add.call("q_poor", 64.0, "lost")
	if Told.bold == 2 and a > b: add.call("q_bold", 56.0, "star")
	add.call("q_big" if a - b >= 3 else "q_win" if a > b else "q_draw" if a == b else "q_beaten" if b - a >= 3 else "q_lost", 50.0, "win" if a > b else "draw" if a == b else "lost")
	o.sort_custom(func(x, y): return x[1] > y[1]); return o
## What has happened in the life of this player since then, the weightiest first: [key, words to put in]. One scene at most follows a match.
static func life(c: Career, w: Dictionary, t: Tale) -> Array:
	var o := []; var add := func(k: String, x: float, words := {}) -> void: o.append([k, x + randf() * 4.0, words])
	var s := c.stands(); var new: Array = c.offers.filter(func(q): return q[0] not in w.offers); var n := 1; var e: Dictionary = c.main.fives.fit.of("me", c.face); n = clampi(int(e.out), 1, 4)
	if c.ended and not w.ended and c.place_() == 1: add.call("champ", 120.0)
	var d := c.duty
	if d.due and not w.get("due", false): # the country has called
		if d.caps == 0 and not Told.when_.has("call"): add.call("call", 106.0, {"land": d.me})
		elif d.played.is_empty() and not d.road(): add.call("call_cup", 104.0 if Told.ago("call_cup") > 2 else 0.0, {"land": d.me})
		else: add.call("call_again", 90.0 if Told.ago("call_again") > 5 else 0.0, {"land": d.me})
	elif w.get("due", false) and not d.due and d.state == "on": add.call("dropped", 90.0 if Told.ago("dropped") > 4 else 0.0, {"land": d.me})
	if s == "INJURED" and w.stands != "INJURED": add.call("hurt", 110.0, {"n": n})
	elif s == "BANNED" and w.stands != "BANNED": add.call("ban", 108.0)
	elif w.stands == "INJURED" and s != "INJURED": add.call("healed", 80.0)
	if new:
		var q: Array = new[-1]; var tier := Pyramid.tier(c.world, q[0]); add.call("offer_up" if tier > c.division else "offer_down" if s in ["BENCH", "OUT"] and tier < c.division else "offer_same", 100.0, {"tier": Pyramid.TIERS[tier], "from": q[0]}); if c.offers.size() >= 2: add.call("agent_two", 101.0 if Told.ago("agent_two") > 6 else 60.0)
	if c.pitch and not w.pitch: add.call("firm", 88.0, {"firm": c.pitch[0]})
	elif c.deals.size() < w.deals and c.mark < 5.5: add.call("firm_gone", 86.0)
	if s != w.stands and s in ["START", "BENCH", "OUT"] and w.stands in ["START", "BENCH", "OUT"]: add.call({"START": "coach_first", "BENCH": "coach_bench", "OUT": "coach_out"}[s], 92.0)
	if c.wage > w.wage: add.call("pay", 84.0)
	for q in [[10000, "fans2"], [1000, "fans1"]]: if c.fans >= q[0] and w.fans < q[0]: add.call(q[1], 70.0); break
	if t == null: return _sorted(o)
	var g: int = c.now.goals - w.goals
	if g > 0 and w.goals == 0 and w.since <= 3: add.call("first", 78.0)
	elif w.goals < 10 and c.now.goals >= 10: add.call("goals10", 82.0)
	if c.mark >= 7.4 and new.is_empty():
		if Told.ago("scout_goals") <= 4 and Told.ago("scout_goals") > 1 or Told.ago("scout_passes") <= 4 and Told.ago("scout_passes") > 1: add.call("scout_keeps", 62.0 if Told.ago("scout_keeps") > 8 else 0.0)
		elif g >= 2: add.call("scout_goals", 60.0 if Told.ago("scout_goals") > 5 else 0.0)
		elif t.maker(0) and t.maker(0)[0].face == c.face: add.call("scout_passes", 58.0 if Told.ago("scout_passes") > 5 else 0.0)
		elif c.parts.get("DEFENCE", 0.0) >= 7.0: add.call("scout_work", 56.0 if Told.ago("scout_work") > 5 else 0.0)
	if w.week == "NIGHT" and c.mark < 6.2: add.call("night", 74.0)
	if c.team < 5.7 and Told.ago("coach_selfish") > 5: add.call("coach_selfish", 54.0)
	elif c.team >= 7.1 and Told.ago("coach_team") > 8: add.call("coach_team", 44.0)
	if c.form() >= 7.5 and c.marks.size() >= 3 and Told.ago("form") > 8: add.call("form", 48.0)
	elif c.form() < 5.7 and c.marks.size() >= 3 and Told.ago("slump") > 6: add.call("slump", 52.0)
	var row := Told.streak(c.title(), "W"); if row >= 5 and Told.ago("win5") > 8: add.call("win5", 58.0)
	if w.get("sore", false) and t.f.sides[0].score < t.f.sides[1].score and Told.ago("derby_lost") > 8: add.call("derby_lost", 50.0)
	var chats := ["chat_coach", "chat_agent", "chat_doctor", "chat_boss", "chat_scout"].filter(func(k): return Told.ago(k) > 7); if chats and randf() < 0.5: add.call(chats.pick_random(), 31.0) # nothing else has happened: somebody has a word with him
	if c.said.begins_with("The coach got") and Told.ago("coach_task") > 6: add.call("coach_task", 36.0)
	return _sorted(o)
## The same beside a match for his country.
static func land(d: Duty) -> Array:
	var o := []; var words := {"land": d.me}
	if d.state == "won": o.append(["world_home", 90.0, words])
	elif d.caps == 10: o.append(["cap10", 80.0, words])
	return o
static func _sorted(o: Array) -> Array: o = o.filter(func(q): return q[1] > 30.0); o.sort_custom(func(x, y): return x[1] > y[1]); return o
