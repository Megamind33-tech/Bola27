extends RefCounted
## What makes a career of the world in world.gd: starting out as coach, owner, founder or player; your player's selection, growth, scouts and call-ups; national teams from their
## qualifying groups to the finals; and the people with cameras: press, pundits, paparazzi and the awards night, each played as a scene (media.gd) with consequences.
const W := preload("res://scripts/world.gd")
const Fixture := preload("res://scripts/fixture.gd")
const EUROPE := ["Spain", "France", "Germany", "Italy", "England", "Netherlands", "Portugal", "Belgium", "Denmark", "Sweden", "Switzerland", "Austria", "Croatia", "Norway", "Serbia", "Poland", "Türkiye", "Scotland", "Wales", "Czech Republic", "Ireland", "Greece", "Ukraine", "Kosovo", "Bosnia-Herzegovina", "Romania", "Slovakia", "Albania", "Georgia", "Hungary", "Iceland", "Slovenia", "Northern Ireland", "Finland", "Montenegro", "North Macedonia", "Israel", "Lithuania", "Luxembourg", "Latvia", "Armenia", "Estonia", "Bulgaria", "Cyprus", "Belarus", "Moldova", "Azerbaijan", "Kazakhstan"]
const AFRICA := ["Morocco", "Ivory Coast", "Egypt", "Zambia", "Algeria", "South Africa", "Senegal", "Nigeria", "Ghana", "Tanzania", "Mali", "Cameroon", "DR Congo", "Tunisia", "Burkina Faso", "Angola", "Guinea", "The Gambia", "Guinea-Bissau", "Zimbabwe", "Mauritania", "Gabon", "Cape Verde", "Togo", "Equatorial Guinea", "Niger", "Libya", "Benin", "Mozambique", "Central African Republic", "Comoros", "Burundi", "Sierra Leone", "Madagascar", "Uganda", "Kenya", "Ethiopia", "Sudan", "Rwanda", "Namibia", "Botswana", "Malawi", "Congo", "Liberia", "Lesotho", "Eswatini", "Chad", "South Sudan"]
const ELSEWHERE := ["Brazil", "Argentina", "Uruguay", "Colombia", "Ecuador", "Paraguay", "Japan", "United States", "Mexico", "South Korea", "Canada", "Australia", "Iran", "Saudi Arabia", "Chile", "Venezuela", "Jamaica", "Uzbekistan", "Panama", "Costa Rica", "Qatar", "New Zealand", "Peru", "Iraq", "Jordan"]
const FLAGS := {"Spain": ["#c60b1e", "#ffc400"], "France": ["#1c2c6e", "#ffffff"], "Germany": ["#f4f4f4", "#111111"], "Italy": ["#1b62b5", "#ffffff"], "England": ["#f6f6f6", "#1c2b5a"], "Netherlands": ["#f36c21", "#111111"], "Portugal": ["#a8122a", "#0f6b3a"], "Belgium": ["#c8102e", "#111111"], "Brazil": ["#f6d318", "#1b7a3d"], "Argentina": ["#7cb8e4", "#ffffff"], "Morocco": ["#b5121b", "#0a6b3b"], "Egypt": ["#c8102e", "#111111"], "Zambia": ["#0f7a35", "#e8701a"], "Nigeria": ["#0b8043", "#ffffff"], "Ghana": ["#f4f4f4", "#111111"], "Senegal": ["#f4f4f4", "#0b7a3b"], "Cameroon": ["#0b7a4b", "#c8102e"], "Ivory Coast": ["#f0801e", "#ffffff"], "Algeria": ["#f4f4f4", "#0b7a3b"], "Tunisia": ["#c8102e", "#ffffff"], "South Africa": ["#f3c316", "#0b6b3b"], "DR Congo": ["#1f7fd0", "#f0c31f"], "Mali": ["#f3c316", "#0b7a3b"], "Tanzania": ["#1c7fc4", "#f0c31f"], "Japan": ["#1c2f7c", "#ffffff"], "United States": ["#f4f4f4", "#1c2f6c"], "Mexico": ["#0b6b3f", "#c8102e"], "Croatia": ["#d3202e", "#ffffff"], "Uruguay": ["#69b2e2", "#111111"], "Denmark": ["#c8102e", "#ffffff"], "Sweden": ["#f7ca1d", "#1c4f9c"], "Norway": ["#ba1f2e", "#1c2f6c"], "Scotland": ["#1a2b5c", "#ffffff"], "Colombia": ["#f7d51e", "#1c2f7c"]}
const U21 := 1000                  ## added to a nation's number: its Under-21 side
const N0 := 10000                  ## national teams are numbered from here
const HOST := ["World Championship", "European Nations Championship", "African Nations Championship"]

# ---- starting out
static func start(kind: String, name_: String, club: int, more := {}) -> void:
	W.story = load("res://scripts/career.gd"); var you := {kind = "coach" if kind != "player" else "player", name = name_, club = club, trust = 60.0, fame = {"coach": 45.0, "owner": 40.0, "founder": 25.0, "player": 10.0}[kind], licence = more.get("licence", 5 if kind != "founder" else 1), owner = kind in ["owner", "founder"], nation = more.get("nation", "England"), look = more.get("look", 0), path = kind}
	W.begin(you, more.get("seed", 0)); you = W.w.you; _nations_start()
	if kind == "founder": you.club = _found(name_, more)
	if kind == "player": _born(more); return
	W.squad(you.club); W.mine().coach = {name = name_, skill = 66, since = 0}; W._hire_basic(); W._targets(); W.trust(0.0)
	W.news("job", "%s take on %s" % [W.mine().name, name_], "The season starts on %s." % W.date_text(W.weekend(0)), you.club); W.w.media.append({kind = "press", topic = "arrival", day = 0}); W.save()
## A club from nothing takes the last place of the second league: a small ground, a small purse and nineteen men nobody else wanted.
static func _found(name_: String, more: Dictionary) -> int:
	var land: String = more.get("nation", "England"); if not W.LANDS.has(land) and not W.AFRICA.has(land): land = "England"
	var t: Array = W.w.leagues[land].tiers[-1]; var last: int = W._ranked(t)[-1]; var c: Dictionary = W.w.clubs[last]; c.name = more.get("club", name_ + " FC"); c.short = (c.name as String).replace(" ", "").left(3).to_upper(); c.a = more.get("a", "#0f7f86"); c.b = more.get("b", "#f4f5f3"); c.pattern = more.get("pattern", 5); c.shape = more.get("shape", 0); c.ground = {name = (c.name as String).get_slice(" ", 0) + " Park", seats = 5200, seed = randi() % 100000}; c.men = []; c.power = maxf(50.0, float(c.power) - 3.0); W.squad(last); W._settle_in(last); c.cash = 2.5e6; return last

## Your own player: seventeen, raw, and seen by three clubs that need his position.
static func _born(more: Dictionary) -> void:
	var y: Dictionary = W.w.you; var land: String = more.get("nation", "England"); var m := W.person(more.get("pos", "CF"), 58.0, 17, land); m.name = y.name; m.cap = 90 + W.rng.randi() % 5; m.cm = more.get("cm", 180); m.foot = more.get("foot", "Right"); m.look = [int(more.get("look", 0)), float(more.get("tone", 1.0))]; m.yours = true; m.wage = 0; m.fresh = 100.0; m.mood = 70.0; W._names[m.name] = true; y.man = m.name; y.club = -1; W.w.free.append(m)
	var near: Array = range(W.w.clubs.size()).filter(func(i: int) -> bool: var c: Dictionary = W.w.clubs[i]; return absf(float(c.power) - 63.0) < 4.5 and (c.land == land or not (W.LANDS.has(land) or W.AFRICA.has(land))) and c.league != "Lower leagues")
	if near.size() < 3: near = range(W.w.clubs.size()).filter(func(i: int) -> bool: return absf(float(W.w.clubs[i].power) - 63.0) < 3.0)
	W._shuffle(near); y.offers = []
	if m.pos == "GK": # there is one goal to stand in, so he looks for a club that needs him there
		near = near.slice(0, 12); var best := {}
		for i: int in near: W.squad(i); best[i] = (W.w.clubs[i].men as Array).reduce(func(a: float, x: Dictionary) -> float: return maxf(a, float(x.all)) if x.pos == "GK" else a, 0.0)
		near.sort_custom(func(a: int, b: int) -> bool: return best[a] < best[b])
	for i: int in near.slice(0, 3): y.offers.append({club = i, wage = 900 + W.rng.randi() % 9 * 100, years = 2 + W.rng.randi() % 2, fee = 0.0, until = 400})
	W.news("scout", "Scouts watch %s" % m.name, "Three clubs saw him in a youth match on Sunday and want him to sign.", -1, m); W.save()
static func me() -> Dictionary:
	if W.w.you.kind != "player" or not W.w.you.has("man"): return {}
	var f := W.find(W.w.you.man); if not f.is_empty(): return f[1]
	for m: Dictionary in W.w.free: if m.name == W.w.you.man: return m
	return {}
static func sign_for(o: Dictionary) -> void:
	var y: Dictionary = W.w.you; var had: int = y.club; W.move(y.man, o.club, float(o.fee) if had >= 0 else 0.0, float(o.wage), int(o.years)); y.club = o.club; y.offers = []; y.trust = 45.0; W.squad(o.club); me().trusted = earned(); W._number(W.mine()); W._targets(); W.w.media.append({kind = "unveil", man = y.man, day = int(W.w.day)}); if had < 0: W.news("job", "%s signs his first contract" % y.man, "%s a week for %d years at %s." % [W.money(o.wage), o.years, W.mine().name], o.club, me())

# ---- your match, on the pitch
static func ready_match() -> Dictionary:
	var q := W.your_tie(); var n := false
	if q.is_empty(): q = nation_tie(); n = true
	if q.is_empty(): return {ok = false, why = "No match today."}
	var c: Dictionary = q[0]; var t: Dictionary = q[1]; var a := side(int(t.a)); var b := side(int(t.b)); var mine_ := 0 if (int(t.a) == W.you_club() or int(t.a) == W.w.you.get("team", -1)) else 1
	if not n: W.fit(int(t.a)); W.fit(int(t.b))
	var men: Array = [[], []]
	if not n and W.w.you.kind == "coach" and W.mine().has("eleven"): men[mine_] = eleven(W.you_club())
	Fixture.venue = {}; Fixture.kind = "career"; Fixture.home = "res://front.tscn"; Fixture.human = 0; Fixture.must_win = t.get("ko", false); Fixture.set_up(a, b, "", "", men[0], men[1]); if mine_ == 1: Fixture.turn()
	Fixture.agg = [0, 0]
	if t.get("leg", 0) == 2: for x: Dictionary in c.ties: if x.get("leg", 0) == 1 and x.a == t.b and x.b == t.a and x.r == t.r: Fixture.agg = [x.s[1], x.s[0]] if mine_ == 0 else [x.s[0], x.s[1]]; Fixture.must_win = true
	Fixture.night = int(t.d) % 7 != 3 or W.rng.randf() < 0.35 # Saturday afternoons, midweek nights
	if W.date(int(t.d)).weekday not in [0, 6]: Fixture.night = true
	if W.w.you.kind == "player":
		var slot: int = -1
		for i in 11: if Fixture.sides[0].men[i].name == W.w.you.man: slot = i
		if slot < 0 and me().get("pos", "") == "GK" and not n and c.kind != "league" and t.get("r", "") != "Final" and not int(me().get("out", 0)) and float(W.w.you.trust) >= 35.0: # the second goalkeeper has the cup matches
			var us: Array = Fixture.sides[0].men; var at := us.find_custom(func(m: Dictionary) -> bool: return m.name == W.w.you.man); var first: Dictionary = us[0]; us[0] = me(); slot = 0
			if at > 0: us[at] = first
			else: us.append(first)
		if slot < 0:
			var on := _off_the_bench()
			if on < 0: return {ok = false, why = _why_not()}
			slot = on
		Fixture.only = slot
	return {ok = true, why = ""}
## On the bench: the coach decides once a match whether and when you come on, by how much he trusts you. The hour before is played on paper.
static func _off_the_bench() -> int:
	var y: Dictionary = W.w.you; var us: Dictionary = Fixture.sides[0]; var at: int = us.men.find_custom(func(m: Dictionary) -> bool: return m.name == y.man)
	if at < 0: # a boy the coach likes gets the last seat on the bench
		if int(me().get("out", 0)): return -1
		us.men.append(me()); at = us.men.size() - 1
	if at < 11 or int(us.men[at].get("out", 0)): return -1
	if int(y.get("bench", {}).get("day", -1)) != int(W.w.day): y.bench = {day = int(W.w.day), minute = W.rng.randi_range(55, 76) if W.rng.randf() < clampf(0.62 + (float(y.trust) - 45.0) * 0.012, 0.3, 0.92) * (0.35 if me().pos == "GK" else 1.0) else -1} # a goalkeeper comes on when the first one is hurt
	if int(y.bench.minute) < 0: return -1
	var posts: Array = Fixture.FORMS[us.form]; var slot := 1; var top := -999.0; var me_: Dictionary = us.men[at]
	if me_.pos == "GK": slot = 0
	for k in range(1, 11) if me_.pos != "GK" else []:
		var v := Fixture.suits(me_, posts[k][3]) - 0.4 * Fixture.suits(us.men[k], posts[k][3])
		if v > top: top = v; slot = k
	if not y.bench.has("score"):
		var d: float = (W.power(int(y.club)) - Fixture.sides[1].men.slice(0, 11).reduce(func(a: float, m: Dictionary) -> float: return a + float(m.all), 0.0) / 11.0) + (1.9 if Fixture.host == 0 else -1.9); y.bench.score = [0, 0]; y.bench.goals = []
		for k in 2:
			y.bench.score[k] = W._poisson(1.36 * exp((d if k == 0 else -d) * 0.055) * float(y.bench.minute) / 90.0)
			for j in int(y.bench.score[k]): var x: Dictionary = W._scorer(Fixture.sides[k].men); y.bench.goals.append([k, x.name, "%d'" % W.rng.randi_range(1, int(y.bench.minute) - 1), false, ""])
	var out: Dictionary = us.men[slot]; us.men[slot] = me_; us.men[at] = out; Fixture.from = {minute = y.bench.minute, score = y.bench.score, goals = y.bench.goals, out = out.name, on = me_.name}; return slot
static func _why_not() -> String:
	var m := me()
	return "You are injured: %s. Back around %s." % [m.get("ail", "a knock"), W.date_text(mini(int(m.get("hurt", W.w.day)), 363))] if int(m.get("hurt", -1)) > int(W.w.day) else "You are banned for this match." if int(m.get("ban", 0)) > 0 else "You stay on the bench today." if int(W.w.you.get("bench", {}).get("day", -1)) == int(W.w.day) else "The coach leaves you out today."
static func eleven(i: int) -> Array:
	var c: Dictionary = W.w.clubs[i]; var want: Array = c.get("eleven", []); var posts: Array = Fixture.FORMS[c.plays]; var a: Array = []; var used := {}; var fit: Array = c.men.filter(func(m: Dictionary) -> bool: return not int(m.get("out", 0)))
	for k in 11:
		var got: Dictionary = {}
		for m: Dictionary in fit: if want.size() > k and m.name == want[k] and not used.has(m.name): got = m
		a.append(got); if not got.is_empty(): used[got.name] = true
	for k in 11:
		if not a[k].is_empty(): continue
		var top := -999.0
		for m: Dictionary in fit:
			var v := Fixture.suits(m, posts[k][3]) + float(m.get("trusted", 0.0)) + (float(m.get("fresh", 100.0)) - 100.0) * 0.18
			if not used.has(m.name) and v > top: top = v; a[k] = m
		used[a[k].name] = true
	var rest := fit.filter(func(m: Dictionary) -> bool: return not used.has(m.name)); rest.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.all > y.all); var gk := rest.filter(func(m: Dictionary) -> bool: return m.pos == "GK").slice(0, 1)
	return a + gk + rest.filter(func(m: Dictionary) -> bool: return m.pos != "GK").slice(0, 11)
## A practice match between your first eleven and your reserves, once a week and never the day before a game. It does what training does: legs get tired and men learn.
static func may_practise() -> bool:
	if W.you_club() < 0 or int(W.w.you.get("practised", -99)) > int(W.w.day) - 6 or not me().is_empty() and int(me().get("out", 0)): return false
	var q := W.next_tie(); return not q.is_empty() and int(q[1].d) - int(W.w.day) >= 2 and W.mine().men.size() >= 16
static func ready_practice() -> void:
	var c: Dictionary = W.mine(); W.fit(W.you_club()); var first := eleven(W.you_club()).slice(0, 11) if W.w.you.kind == "coach" and c.has("eleven") else Fixture.pick(c.men, c.plays).slice(0, 11); var rest: Array = c.men.filter(func(m: Dictionary) -> bool: return not m in first and not int(m.get("out", 0)))
	if not rest.any(func(m: Dictionary) -> bool: return m.pos == "GK"): rest.append(W.person("GK", float(c.power) - 12.0, 18, c.land))
	while rest.size() < 11: rest.append(W.person(["CB", "RB", "LB", "CM", "RW", "LW", "CF"][rest.size() % 7], float(c.power) - 12.0, 18, c.land)) # boys from the academy make up the number
	var b := c.duplicate(); b.name = c.name + " Reserves"; b.short = "RES"; b.a = c.b; b.b = c.a; b.men = rest; var ours: bool = me().is_empty() or me() in first
	Fixture.venue = {}; Fixture.kind = "practice"; Fixture.home = "res://front.tscn"; Fixture.human = 0; Fixture.must_win = false; Fixture.night = false
	if ours: Fixture.set_up(c, b, "", "", first)
	else: Fixture.set_up(b, c, "", "", [], first)
	if not me().is_empty():
		for i in 11: if Fixture.sides[0].men[i].name == W.w.you.man: Fixture.only = i
		if Fixture.only < 0: var i := 0 if me().pos == "GK" else 9; Fixture.sides[0].men[i] = me(); Fixture.only = i # he always gets his game
	W.w.you.practised = int(W.w.day)
static func finish_practice() -> void:
	var r: Dictionary = Fixture.result; Fixture.result = {}; if r.is_empty(): return
	var by := {}; for g: Array in r.goals: if not (g.size() > 3 and g[3]): by[g[1]] = int(by.get(g[1], 0)) + 1
	for s: Dictionary in Fixture.sides:
		for m: Dictionary in s.men.slice(0, 11): m.month = int(m.get("month", 0)) + 40; m.fresh = maxf(20.0, float(m.get("fresh", 100.0)) - 9.0); m.xp = float(m.get("xp", 0.0)) + 0.02 * int(by.get(m.name, 0)) * float(m.cap > m.all)
	var top := ""; for n: String in by: if top == "" or by[n] > by[top]: top = n
	var m := me(); var line := "%s %d-%d %s." % [Fixture.sides[0].club.name, r.score[0], r.score[1], Fixture.sides[1].club.name] + (" %s scored %s." % [top, ["", "once", "twice", "three times"][mini(by[top], 3)]] if top != "" else "")
	if not m.is_empty(): W.w.you.trust = clampf(float(W.w.you.trust) + 0.8 + 1.5 * int(by.get(m.name, 0)) + signf(int(r.score[0]) - int(r.score[1])) * 0.6, 0.0, 100.0); m.trusted = earned(); line += " The coach was watching."
	W.news("training", "Practice match at %s" % W.mine().name, line, W.you_club(), m if not m.is_empty() else null); W.save()
## Back from the pitch: what happened goes into the same books as every other match.
static func finish_match() -> void:
	var r: Dictionary = Fixture.result.duplicate(true); Fixture.result = {}; var q := W.your_tie(); var n := false
	if q.is_empty(): q = nation_tie(); n = true
	if q.is_empty() or r.is_empty(): return
	if Fixture.only == 0: r.saves = maxi(int(r.n.target[1]) - int(r.score[1]), 0)
	var men := [Fixture.sides[0].men, Fixture.sides[1].men]
	if Fixture.host == 1: # you were the visitors: turn everything back to home and away
		men.reverse(); (r.score as Array).reverse(); (r.changes as Array).reverse(); (r.pens as Array).reverse(); r.share = 100 - int(r.share)
		for k: String in ["goals", "cards"]: for x: Array in r[k]: x[0] = 1 - int(x[0])
	# whoever finished the match stands in the eleven now; those who started are on the bench list, so put them back
	for s in 2:
		for x: Array in r.changes[s]:
			var i: int = men[s].find_custom(func(m: Dictionary) -> bool: return m.name == x[1]); var j: int = men[s].find_custom(func(m: Dictionary) -> bool: return m.name == x[0])
			if i >= 0 and j >= 0: var z: Dictionary = men[s][i]; men[s][i] = men[s][j]; men[s][j] = z
	W.w.last = {c = q[0].name, r = q[1].r, a = team_name(int(q[1].a)), b = team_name(int(q[1].b)), res = r}
	if n: nation_record(q[0], q[1], r, men)
	else: W.record(q[0], q[1], r, men)
	W.save()

# ---- your player among his team-mates: seen on every day that starts
static func day(t: Dictionary) -> void:
	var y: Dictionary = W.w.you
	if int(W.w.day) in [W.midweek(5) - 2, W.midweek(6) - 2, W.midweek(12) - 2, W.midweek(31) - 2] or int(W.w.day) == 330: call_up()
	if y.kind == "player" and int(y.club) >= 0:
		var m := me(); if m.is_empty(): return
		if t.weekday == 1: _my_week(m)
		if t.day == 1 and W.window() != "": _scouts(m)
		if int(m.until) <= int(W.w.season) + 1 and t.day == 1 and t.month == 2: _renewal(m)
	if W.rng.randf() < 0.004 + float(y.get("fame", 0.0)) * 0.00022 and int(W.w.day) - int(y.get("seen", -99)) > 24: y.seen = int(W.w.day); W.w.media.append({kind = "paparazzi", day = int(W.w.day), place = ["restaurant", "airport", "car"][W.rng.randi() % 3]})
	if W.w.media.size() > 6: W.w.media = W.w.media.slice(-6)
const PLANS := {"Rest": [0.0, 6.0], "Normal": [1.0, 0.0], "Hard": [1.7, -7.0]}
static func earned() -> float: return (float(W.w.you.trust) - 30.0) * 0.15 ## points on your rating when the coach picks: good weeks and good matches win a place
static func _my_week(m: Dictionary) -> void:
	var y: Dictionary = W.w.you; var p: Array = PLANS[y.get("plan", "Normal")]; m.fresh = clampf(float(m.get("fresh", 100.0)) + p[1], 20.0, 100.0)
	m.xp = float(m.get("xp", 0.0)) + float(p[0]) * clampf(float(m.cap) - float(m.all), 0.0, 14.0) * 0.0022 * (1.0 if m.age < 24 else 0.5 if m.age < 29 else 0.15) * (0.0 if int(m.get("hurt", -1)) > int(W.w.day) else 1.0)
	if float(m.fresh) < 45.0 and W.rng.randf() < 0.10 and not m.has("hurt"): W._hurt(int(y.club), m)
	y.trust = clampf(float(y.trust) + float(p[0]) * 0.5 - 0.3, 0.0, 100.0); y.fame = clampf(float(y.fame) + (float(m.all) - 58.0) * 0.012 + float(m.get("g", 0)) * 0.01 - 0.05, 0.0, 100.0); m.trusted = earned()
static func _scouts(m: Dictionary) -> void:
	var y: Dictionary = W.w.you; var r := W.rate(m); if int(m.get("app", 0)) < 5: return
	var seen := float(m.all) + (r - 6.6) * 3.0 + (3.0 if m.age < 22 else 0.0); var a: Array = []
	for i in W.w.clubs.size(): var c: Dictionary = W.w.clubs[i]; if i != int(y.club) and not c.men.is_empty() and float(c.power) > float(W.mine().power) + 1.0 and float(c.power) < seen + 2.0 and c.league != "Lower leagues" and float(c.cash) > W.ask(m, int(y.club)): a.append(i)
	W._shuffle(a); y.offers = []
	for i: int in a.slice(0, 1 + int(W.rng.randf() < 0.4)): y.offers.append({club = i, wage = snappedf(maxf(float(W.wage_for(m)) * 1.2, float(m.wage) * 1.15), 100.0), years = 4, fee = W.ask(m, int(y.club)), until = int(W.w.day) + 28}); W.news("offer", "%s want %s" % [W.w.clubs[i].name, m.name], "Their scouts were at his last three matches. They would pay %s." % W.money(W.ask(m, int(y.club))), i, m)
static func _renewal(m: Dictionary) -> void: var y: Dictionary = W.w.you; y.offers = y.get("offers", []) + [{club = int(y.club), wage = snappedf(maxf(float(W.wage_for(m)) * 1.1, float(m.wage) * 1.1), 100.0), years = 3, fee = 0.0, until = 400, renew = true}]; W.news("contract", "%s offer a new contract" % W.mine().name, "The one you have ends in June.", int(y.club), m)

# ---- the people with cameras
static func eve(c: Dictionary, t: Dictionary) -> void:
	var other := int(t.b if int(t.a) == W.you_club() else t.a); var big: bool = c.kind != "league" and t.get("r", "") in ["Final", "Semi-final", "Quarter-final"] or absf(W.power(other) - W.power(W.you_club())) < 3.0 and float(W.mine().power) > 60.0 and W.rng.randf() < 0.16
	if big or W.rng.randf() < 0.06: W.w.media.append({kind = "press", topic = "before", day = int(W.w.day), other = W.w.clubs[other].name, comp = c.name, round = t.r})
static func match_news(c: Dictionary, t: Dictionary, r: Dictionary) -> void:
	var s := 0 if int(t.a) == W.you_club() else 1; var f: int = t.s[s]; var g: int = t.s[1 - s]; var a: Dictionary = W.w.clubs[t.a]; var b: Dictionary = W.w.clubs[t.b]; var word := "beat" if f > g else "lose to" if f < g else "draw with"; var best := ""
	for x: Array in r.goals: if int(x[0]) == s and best == "": best = "%s scored" % x[1]
	W.news("match", "%s %s %s %d-%d" % [[a, b][s].name, word, [b, a][s].name, maxi(f, g), mini(f, g)], "%s, %s. %s" % [c.name, t.r, best + "." if best != "" else "Neither keeper was beaten." if f + g == 0 else ""], W.you_club()); var y: Dictionary = W.w.you; var run: String = W.mine().get("form", "")
	if y.kind == "player": _my_match(r, f, g)
	if t.r == "Final" or absi(f - g) >= 4 or run.ends_with("LLL") or run.ends_with("WWWWW") or W.rng.randf() < 0.12: W.w.media.append({kind = "press", topic = "won" if f > g else "lost" if f < g else "drew", day = int(W.w.day), other = [b, a][s].name, score = "%d-%d" % [f, g], run = run})
	if t.r == "Final" or W.rng.randf() < 0.14: W.w.media.append({kind = "pundits", day = int(W.w.day), a = a.name, b = b.name, score = "%d-%d" % [t.s[0], t.s[1]], goals = r.goals.map(func(x: Array) -> Array: return [x[1], x[2]]).slice(0, 4), won = f > g, lost = f < g})
static func _my_match(r: Dictionary, f: int, g: int) -> void:
	var m := me(); var y: Dictionary = W.w.you; if m.is_empty() or not m.has("last"): return
	var got: int = r.goals.filter(func(x: Array) -> bool: return x[1] == m.name).size(); y.trust = clampf(float(y.trust) + (float(m.last) - 6.25) * 4.0 + got * 2.0, 0.0, 100.0); y.fame = clampf(float(y.fame) + got * 0.8 + (float(m.last) - 6.8) * 0.4, 0.0, 100.0); m.trusted = earned()
	if m.pos == "GK" and int(r.get("saves", 0)) >= 5: W.news("match", "%s keeps them out" % m.name, "%d saves, and %s." % [int(r.saves), "nothing past him" if g == 0 else "beaten once" if g == 1 else "beaten %d times" % g], int(y.club), m)
	if got >= 3: W.news("match", "%s takes the match ball home" % m.name, "%d goals in one afternoon." % got, int(y.club), m)

## Questions and what the answers do: [question, [[answer, board, team mood, fame], ...]]
static func questions(e: Dictionary) -> Array:
	var y: Dictionary = W.w.you; var mine_: String = W.mine().name if int(y.club) >= 0 else ""; var pl: bool = y.kind == "player"; var o: String = e.get("other", "them")
	match e.get("topic", ""):
		"arrival": return [["What can the supporters of %s expect?" % mine_, [["Hard work, every day.", 2, 2, 0], ["We will win things.", -1, 4, 3], ["Judge me in May.", 1, 0, 1]]], ["The board want you in the top %d. Is that realistic?" % int(y.get("want", 10)), [["Yes. The players are good enough.", 3, 3, 0], ["It will be difficult.", -2, 1, 0], ["I want more than that.", 2, -1, 3]]]]
		"before": return [["%s tomorrow, in the %s. How do you see it?" % [o, e.get("comp", "league")], [["We respect them. We do not fear them.", 1, 3, 0], ["They are favourites.", -1, 2, 0], ["We should beat them.", 0, -1, 3]]], ["Are you happy with the squad you have?" if not pl else "Do you expect to start?", [["Very.", 2, 3, 0], ["We are short in places.", -3, -1, 1], ["I will say that inside, not here.", 1, 1, 0]] if not pl else [["That is for the coach.", 3, 1, 0], ["I have earned it.", -2, -1, 3], ["I am ready either way.", 2, 2, 0]]]]
		"won": return [["%s against %s. What pleased you most?" % [e.score, o], [["The whole team.", 1, 4, 0], ["We took our chances.", 1, 1, 0], ["I expected it.", 0, -2, 3]]]]
		"drew": return [["%s. A point won or two lost?" % e.score, [["A point won.", -1, 2, 0], ["Two lost.", 2, -2, 1], ["Ask me in May.", 0, 0, 1]]]]
		"lost": return [["%s against %s. What went wrong?" % [e.score, o], [["That is my responsibility.", 1, 4, 0], ["The players know they must do better.", 1, -4, 1], ["The referee had a bad day.", -3, 2, 3]]]] + ([["That is three defeats in a row. Do you fear for your job?" if not pl else "Three defeats in a row. What is the mood like?", [["No. We will turn it round.", 2, 2, 1], ["That is not my decision.", -1, 0, 0], ["Next question.", -2, 0, 2]]]] if (e.get("run", "") as String).ends_with("LLL") else [])
	return [["Is it true that you are looking at other clubs?", [["I am happy here.", 3, 2, 0], ["No comment.", -2, -1, 2], ["Everybody wants to play higher.", -4, -2, 4]]]]
static func said(a: Array) -> void:
	W.trust(float(a[1])); W.w.you.fame = clampf(float(W.w.you.get("fame", 0.0)) + float(a[3]) * 0.5, 0.0, 100.0)
	if int(W.w.you.club) >= 0: for m: Dictionary in W.mine().men: m.mood = clampf(float(m.get("mood", 60.0)) + float(a[2]), 0.0, 100.0)

# ---- national teams
static func names() -> Array: return EUROPE + AFRICA + ELSEWHERE
static func side(i: int) -> Dictionary:
	if i < N0: W.squad(i); return W.w.clubs[i]
	return nation(i)
static func land_of(i: int) -> String: return names()[(i - N0) % U21]
static func young(i: int) -> bool: return i >= N0 + U21
static func team_name(i: int) -> String: return W.w.clubs[i].name if i < N0 else land_of(i) + (" U21" if young(i) else "")
static func nation(i: int) -> Dictionary:
	var n: String = land_of(i); var q: Dictionary = W.w.nations.get(i, {}); if q.is_empty(): call_up(); q = W.w.nations[i]
	var f: Array = FLAGS.get(n, [W.INKS[absi(hash(n)) % 11], W.INKS[absi(hash(n + "b")) % 11]]); var men: Array = []
	for m: String in q.call: var g := W.find(m); if not g.is_empty() and int(g[1].get("hurt", -1)) <= int(W.w.day): men.append(g[1])
	while men.size() < 20 or not men.any(func(m: Dictionary) -> bool: return m.pos == "GK"): var p := W.person(W.POSTS[men.size() % 24] if men.any(func(m: Dictionary) -> bool: return m.pos == "GK") else "GK", float(q.power) - 2.0 + W.rng.randf_range(-3, 3), (18 + W.rng.randi() % 4) if young(i) else 21 + W.rng.randi() % 10, n); p.fresh = 100.0; men.append(p)
	for m: Dictionary in men: m.out = 0
	var c := {name = team_name(i), short = n.replace(" ", "").left(3).to_upper(), league = "National teams", a = f[0], b = f[1] if f[1] != f[0] else "#f4f5f3", pattern = 5, shape = absi(hash(n)) % 4, plays = ["4-3-3", "4-2-3-1", "4-4-2"][absi(hash(n)) % 3], ground = {name = "%s National Stadium" % n, seats = 62000, seed = absi(hash(n)) % 99999}, men = men, land = n, power = q.power}
	var seen := {} # a national squad wears 1 to 23
	for m: Dictionary in men: m.nat = 0
	return c
static func _nations_start() -> void:
	W.w.nations = {}; for i in names().size(): W.w.nations[N0 + i] = {power = 60.0, call = []}
	call_up(true); qualifying(); W._index()
static func call_up(quiet := false) -> void:
	var by := {}; for c: Dictionary in W.w.clubs: for m: Dictionary in c.men: if int(m.get("hurt", -1)) <= int(W.w.day): by[m.nation] = by.get(m.nation, []) + [m]
	var all := names()
	for k in all.size():
		var n: String = all[k]; var a: Array = by.get(n, []); var worth := func(m: Dictionary) -> float: return float(m.all) + (W.rate(m) - 6.7) * 2.0 * minf(1.0, float(m.get("app", 0)) / 8.0)
		a.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return worth.call(x) > worth.call(y)); var got := {0: 0, 1: 0, 2: 0, 3: 0}; var call: Array = []; var sum := 0.0; var cnt := 0
		for m: Dictionary in a: var l: int = Fixture.LINE[m.pos]; if got[l] < [3, 8, 7, 5][l]: got[l] += 1; call.append(m.name); if cnt < 14: sum += float(m.all); cnt += 1
		var base := 58.0 + float(absi(hash(n)) % 70) / 10.0; var p := (sum + base * (14 - cnt)) / 14.0; W.w.nations[N0 + k] = {power = p, call = call, coach = W.w.nations.get(N0 + k, {}).get("coach", "")}
		if not quiet and W.w.you.kind == "player" and me().get("nation", "") == n:
			var was: bool = W.w.you.get("capped", false); var now: bool = W.w.you.man in call; W.w.you.team = N0 + k if now else -1
			if now: W.w.you.capped = true; W.news("nation", "%s call up %s" % [n, W.w.you.man], "His first call. He joins the squad on Monday." if not was else "He joins the squad on Monday.", -1, me()); if not was: W.w.media.append({kind = "unveil", man = W.w.you.man, nation = n, day = int(W.w.day)})
	if W.w.you.kind == "player": _youths(by, quiet)
## Under-21 sides of your part of the world: the way into the national team. A man who is with the seniors is not picked here.
static func _youths(by: Dictionary, quiet: bool) -> void:
	var home: String = me().get("nation", W.w.you.get("nation", "")); var part: Array = EUROPE if home in EUROPE else AFRICA if home in AFRICA else []; var all := names()
	for n: String in part:
		var k := all.find(n); var top: Array = W.w.nations[N0 + k].call; var a: Array = (by.get(n, []) as Array).filter(func(m: Dictionary) -> bool: return int(m.age) <= 21 and not m.name in top)
		var worth := func(m: Dictionary) -> float: return float(m.all) + (W.rate(m) - 6.7) * 2.0 * minf(1.0, float(m.get("app", 0)) / 8.0) + minf(3.0, float(m.get("app", 0)) * 0.15) # boys who play every week are seen
		a.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return worth.call(x) > worth.call(y)); var got := [0, 0, 0, 0]; var call: Array = []; var sum := 0.0; var cnt := 0
		for m: Dictionary in a: var l: int = Fixture.LINE[m.pos]; if got[l] < [3, 8, 7, 5][l]: got[l] += 1; call.append(m.name); if cnt < 14: sum += float(m.all); cnt += 1
		W.w.nations[N0 + U21 + k] = {power = (sum + (float(W.w.nations[N0 + k].power) - 9.0) * (14 - cnt)) / 14.0, call = call, coach = ""}
		if quiet or n != home or W.w.you.man in top or not W.w.you.man in call: continue
		W.w.you.team = N0 + U21 + k; var first: bool = not W.w.you.get("capped21", false); W.w.you.capped21 = true
		W.news("nation", "%s Under-21 call up %s" % [n, W.w.you.man], "His first call for the young side. The seniors' coach goes to these matches too." if first else "He joins the young side on Monday.", -1, me())
		if first: W.w.media.append({kind = "unveil", man = W.w.you.man, nation = n + " Under-21", day = int(W.w.day)})
## In even years the World Championship (48 teams) or the European one (24), in odd years Africa's (24). The season before it is spent qualifying: groups of four, home and away.
static func summer() -> int: return int(W.w.season) + 1
static func finals_of(y: int) -> String: return HOST[0] if y % 4 == 2 else HOST[1] if y % 4 == 0 else HOST[2]
static func _rank_n(a: Array) -> Array: var b := a.duplicate(); b.sort_custom(func(x: int, y: int) -> bool: return W.w.nations[x].power > W.w.nations[y].power); return b
static func qualifying() -> void:
	var ids := func(l: Array) -> Array: return l.map(func(n: String) -> int: return N0 + names().find(n))
	for z: Array in [["European qualifying", ids.call(EUROPE)], ["African qualifying", ids.call(AFRICA)]]:
		var c := W._comp(z[0], "world", "", z[1], {tie = ["gd", "gf", "h2h"], stage = "Groups", tier = 0, q = true, groups = []}); var d := [W.midweek(5), W.weekend(6), W.midweek(6), W.weekend(7) + 1, W.midweek(12), W.weekend(13)]
		_draw_groups(c, _rank_n(z[1]), 12, d, true)
		if W.w.you.kind != "player" or not W.w.you.get("nation", "") in names() or not N0 + names().find(W.w.you.nation) in z[1] or int(me().get("age", 17)) > 21: continue
		var u: Array = (z[1] as Array).map(func(i: int) -> int: return i + U21); for i: int in u: if not W.w.nations.has(i): W.w.nations[i] = {power = 55.0, call = []}
		var b := W._comp(z[0] + " Under-21", "world", "", u, {tie = ["gd", "gf", "h2h"], stage = "Groups", tier = 0, q = true, u21 = true, groups = []}); _draw_groups(b, _rank_n(u), 12, d, true)
static func _draw_groups(c: Dictionary, p: Array, n: int, days: Array, home: bool) -> void:
	var g: Array = []; for k in n: g.append([])
	for row in p.size() / n: var pot := p.slice(row * n, row * n + n); W._shuffle(pot); for k in n: g[k].append(pot[k])
	c.groups = g; c.stage = "Groups"; c.table = {}; var r := [[0, 3, 1, 2], [2, 0, 3, 1], [0, 1, 2, 3]]
	for k in n:
		for i: int in g[k]: c.table[i] = [0, 0, 0, 0, 0, 0, 0, 0]
		for d in days.size(): for e in 2: var x: int = g[k][r[d % 3][e * 2]]; var y: int = g[k][r[d % 3][e * 2 + 1]]; W._tie(c, days[d] + (k % 3 if not home else 0), x if d < 3 else y, y if d < 3 else x, "Group match %d" % (d + 1), {} if home else {n = true})
static func world_round(c: Dictionary, through: Array) -> void:
	if c.get("q", false) and c.get("u21", false): c.won = 0; _young_finals(c); return
	if c.get("q", false):
		c.won = 0; if W.w.comps.any(func(x: Dictionary) -> bool: return x.get("q", false) and not x.get("u21", false) and int(x.won) < 0): return
		_finals(); return
	if c.stage == "Groups":
		var a: Array = []; var b: Array = []; var third: Array = []
		for g: Array in c.groups: var q := W.ranking(c, g); a.append(q[0]); b.append(q[1]); third.append(q[2])
		third.sort_custom(func(x: int, y: int) -> bool: var u: Array = c.table[x]; var v: Array = c.table[y]; return u[6] * 1000 + (u[4] - u[5]) * 20 + u[4] > v[6] * 1000 + (v[4] - v[5]) * 20 + v[4])
		through = a + b + third.slice(0, 8 if c.groups.size() == 12 else 4 if c.groups.size() == 6 else 0); c.step = 0; var low := through.slice(through.size() / 2); low.reverse(); var hi := through.slice(0, through.size() / 2); through = []
		for i in hi.size(): through += [hi[i], low[i]]
	var n := through.size()
	if n < 2: return
	var r := W._round_name(n); c.stage = r; c.step = int(c.get("step", 0)) + 1; var on: int = maxi(int(W.w.day) + 3, 344); var last := 363
	for k in range(0, n, 2): W._tie(c, mini(on + (k / 2) % (3 if n >= 16 else 2), last - (1 if n > 2 else 0)), through[k], through[k + 1], r, {n = true, ko = true})
static func _finals() -> void:
	var y := summer(); var name_ := finals_of(y); var g := {}
	for c: Dictionary in W.w.comps:
		if not c.get("q", false) or c.get("u21", false): continue
		var one: Array = []; var two: Array = []
		for q: Array in c.groups: var o := W.ranking(c, q); one.append(o[0]); two.append(o[1])
		two.sort_custom(func(x: int, z: int) -> bool: return c.table[x][6] * 100 + c.table[x][4] - c.table[x][5] > c.table[z][6] * 100 + c.table[z][4] - c.table[z][5]); g[c.name] = [one, two]
	var e: Array = g["European qualifying"]; var a: Array = g["African qualifying"]; var field: Array = []
	if name_ == HOST[0]: field = e[0] + e[1].slice(0, 4) + a[0].slice(0, 10) + ELSEWHERE.slice(0, 22).map(func(n: String) -> int: return N0 + names().find(n))
	elif name_ == HOST[1]: field = e[0] + e[1]
	else: field = a[0] + a[1]
	var c := W._comp("%s %d" % [name_, y], "world", "", field, {tie = ["h2h", "h2hgd", "gd", "gf"] if name_ != HOST[0] else ["gd", "gf", "h2h"], stage = "Groups", tier = 0, groups = []}); _draw_groups(c, _rank_n(field), field.size() / 4, [334, 337, 340], false)
	for t: Dictionary in c.ties: W._book(c, t)
	W.news("nation", "The groups for the %s are drawn" % name_, "%d teams play from June." % field.size())
## Sixteen young sides: the twelve group winners and the four best seconds.
static func _young_finals(q: Dictionary) -> void:
	var one: Array = []; var two: Array = []
	for g: Array in q.groups: var o := W.ranking(q, g); one.append(o[0]); two.append(o[1])
	two.sort_custom(func(x: int, z: int) -> bool: return q.table[x][6] * 100 + q.table[x][4] - q.table[x][5] > q.table[z][6] * 100 + q.table[z][4] - q.table[z][5]); var field := one + two.slice(0, 4)
	var c := W._comp("%s Under-21 Championship %d" % ["European" if land_of(field[0]) in EUROPE else "African", summer()], "world", "", field, {tie = ["h2h", "h2hgd", "gd", "gf"], stage = "Groups", tier = 0, u21 = true, groups = []}); _draw_groups(c, _rank_n(field), 4, [334, 337, 340], false)
	for t: Dictionary in c.ties: W._book(c, t)
static func nation_tie() -> Array:
	var i: int = W.w.you.get("team", -1); if i < 0: return []
	for q: Array in W.cal.get(int(W.w.day), []): if q[0].kind == "world" and q[1].s.is_empty() and (int(q[1].a) == i or int(q[1].b) == i): return q
	return []
static func nation_match(c: Dictionary, t: Dictionary) -> void:
	var d: float = float(W.w.nations[int(t.a)].power) - float(W.w.nations[int(t.b)].power) + (1.8 if not t.get("n", false) else 0.0) + W.rng.randfn(0.0, 1.5); var g := [W._poisson(1.3 * exp(d * 0.06)), W._poisson(1.3 * exp(-d * 0.06))]; var r := {score = g, goals = [], cards = [], changes = [[], []]}
	if t.get("ko", false) and g[0] == g[1]: g[0] += W._poisson(0.4); g[1] += W._poisson(0.4); r.et = true; if g[0] == g[1]: r.pens = W._shoot_out(d)
	nation_record(c, t, r, [])
static func nation_record(c: Dictionary, t: Dictionary, r: Dictionary, men: Array) -> void:
	t.s = [int(r.score[0]), int(r.score[1])]; if r.has("pens") and not (r.pens as Array).is_empty(): t.p = r.pens
	if r.get("et", false): t.et = true
	if c.table.has(int(t.a)) and not t.has("ko"):
		for s in 2: var q: Array = c.table[int([t.a, t.b][s])]; var f: int = t.s[s]; var g: int = t.s[1 - s]; q[0] += 1; q[1 if f > g else 2 if f == g else 3] += 1; q[4] += f; q[5] += g; q[7] += f * s; q[6] += 3 if f > g else 1 if f == g else 0
	for s in 2:
		if men.is_empty(): # caps for the men who were called, so careers show them
			for n: String in W.w.nations[int([t.a, t.b][s])].call.slice(0, 13): var x := W.find(n); if not x.is_empty(): var cap := "caps21" if young(int(t.a)) else "caps"; x[1][cap] = int(x[1].get(cap, 0)) + 1; x[1].fresh = maxf(30.0, float(x[1].get("fresh", 100.0)) - 14.0)
		else: for m: Dictionary in men[s].slice(0, 11): var cap := "caps21" if young(int(t.a)) else "caps"; m[cap] = int(m.get(cap, 0)) + 1; m.cg = int(m.get("cg", 0)) + r.goals.filter(func(x: Array) -> bool: return x[1] == m.name).size(); m.fresh = maxf(30.0, float(m.get("fresh", 100.0)) - 18.0)
	if t.r == "Final": c.won = W.winner(c, t); W.w.honours.append([summer(), c.name, team_name(c.won)]); W.news("trophy", "%s win the %s" % [team_name(c.won), c.name], "The streets at home are full."); if c.won == W.w.you.get("team", -1): W.w.media.append({kind = "trophy", title = c.name, nation = team_name(c.won), day = int(W.w.day)})
