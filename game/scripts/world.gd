extends RefCounted
## The football world of a career: leagues with their real shape and tie-breaks, domestic, European, African and world cups, windows and contracts, money, staff, form,
## injuries and bans, growth by playing and training only, and the news that comes of it. One day at a time; your own match is played on the pitch (see fixture.gd) or simulated.
const Fixture := preload("res://scripts/fixture.gd")
const FILE := "user://career.sav"
const FIRST := "2026-07-08" ## a Wednesday; every season is 52 weeks, or 53 when the calendar has slipped
static var w := {}
static var rng := RandomNumberGenerator.new()
static var cal := {}           ## day of the season -> [[competition, tie], ...]
static var _names := {}
static var _byname := {}       ## a man's name -> [club, man]

## League rules: how many go down and up, and what settles a tie on points.
const LANDS := {
	"England": {top = "English League", low = "English Second League", n = 20, m = 24, down = 3, playoff = "up", tie = ["gd", "gf", "h2h"], cup = "English Cup", field = 64, two = [], weeks = 38, europe = 5, lang = "en"},
	"Spain": {top = "Spanish League", low = "Spanish Second League", n = 20, m = 22, down = 3, playoff = "up", tie = ["h2h", "h2hgd", "gd", "gf"], cup = "Spanish Cup", field = 32, two = [2], weeks = 38, europe = 5, lang = "es"},
	"Italy": {top = "Italian League", low = "Italian Second League", n = 20, m = 20, down = 3, playoff = "up", tie = ["h2h", "h2hgd", "gd", "gf"], cup = "Italian Cup", field = 32, two = [2], weeks = 38, europe = 4, lang = "it"},
	"Germany": {top = "German League", low = "German Second League", n = 18, m = 18, down = 2, playoff = "both", tie = ["gd", "gf", "h2h"], cup = "German Cup", field = 64, two = [], weeks = 34, europe = 4, lang = "de"},
	"France": {top = "French League", low = "French Second League", n = 18, m = 18, down = 2, playoff = "both", tie = ["gd", "h2h", "h2hgd", "gf"], cup = "French Cup", field = 64, two = [], weeks = 34, europe = 4, lang = "fr"}}
const AFRICA := {"Egypt": "ar", "Morocco": "ar", "Algeria": "ar", "Tunisia": "ar", "South Africa": "ng", "DR Congo": "wa", "Tanzania": "ng", "Zambia": "ng", "Ivory Coast": "wa", "Nigeria": "ng"}
## Champions of the smaller leagues: they come into Europe with a strength and are given a squad when they need one.
const OTHERS := [["Portugal", 77], ["Portugal", 75], ["Netherlands", 76], ["Netherlands", 73], ["Belgium", 72], ["Türkiye", 75], ["Scotland", 70], ["Austria", 69], ["Greece", 71], ["Czech Republic", 70], ["Switzerland", 68], ["Denmark", 69], ["Norway", 69], ["Croatia", 67], ["Serbia", 68], ["Poland", 67], ["Ukraine", 69], ["Sweden", 66],
	["Portugal", 72], ["Portugal", 70], ["Netherlands", 71], ["Netherlands", 70], ["Belgium", 70], ["Belgium", 69], ["Türkiye", 72], ["Türkiye", 70], ["Scotland", 68], ["Austria", 67], ["Greece", 69], ["Greece", 68], ["Czech Republic", 68], ["Switzerland", 66], ["Denmark", 66], ["Norway", 65], ["Croatia", 65], ["Serbia", 65], ["Poland", 65], ["Romania", 66], ["Hungary", 67], ["Sweden", 65]]
const TOWNS := {"en": ["Wren Hallow Marsh Copper Raven Briar Elder Thorn Harrow Silver Winter Fen Moor Alder Cinder Holly", "ford wick ley mere dale worth stead combe", "%s Town|%s Rovers|%s Albion|%s Athletic|%s Wanderers|%s Borough"], "es": ["Mon Val Alca Torre Peña Ribe Fuen Cala Guad Sala", "bravo dorada llana mora verde rosa nares luz", "CD %s|UD %s|Deportivo %s|Atlético %s|Real %s"], "it": ["Monte Castel Val Porto Ponte Rocca Villa Borgo", "chiaro nero lungo verde fiore rosso vento", "%s Calcio|US %s|AC %s|Virtus %s"],
	"de": ["Alten Neuen Stein Grün Falken Linden Mühl Rosen Winter Eichen", "bach berg feld burg hausen tal see", "SV %s|TSV %s|Eintracht %s|VfB %s|SpVgg %s"], "fr": ["Mont Beau Clair Roche Val Haute Belle Saint-", "mont vigne lac fort pierre rive bois mer", "FC %s|AS %s|Stade %s|Olympique %s|US %s"], "ar": ["Bab Wadi Ras Kasr Oued Aïn Borj Sidi", " Nour Zahra Amal Hilal Salam Nakhla Bahr Shams", "%s SC|Étoile %s|Union %s|%s Athletic"], "ng": ["Umo Kasa Lusa Mwan Kili Bo Zim Mzu Olo Aku", "nda beri kwe zi tala rumi wezi dela", "%s Stars|%s United|%s City|%s Rangers|%s Buffaloes"], "wa": ["Bama Kolo Tiéba Sika Lomé Zan Mako Bou", "ko dougou kro ssou mba ni", "AS %s|FC %s|Lions de %s|Racing %s"], "xx": ["Var Dol Kras Lind Oster Hav Bel Nov Tor Sten", "grad borg vik haven mark sund ova stad", "%s FC|SK %s|%s 04|Dynamo %s|Sporting %s"]}
const INKS := ["#c8202e", "#1e4fa8", "#128048", "#f0c31f", "#17181b", "#6cb4e4", "#e86f1c", "#6a2a8c", "#7a1430", "#f4f5f3", "#0f7f86"]
const WEEKENDS := 41
const AWAY_WEEKS := [6, 7, 13, 32]   ## national teams play
const POSTS := ["GK", "GK", "RB", "RB", "CB", "CB", "CB", "CB", "LB", "LB", "DM", "DM", "CM", "CM", "CM", "AM", "AM", "RW", "RW", "LW", "LW", "CF", "CF", "CF"]
static func weekend(i: int) -> int: return 38 + 7 * i ## Saturdays from mid-August
static func midweek(i: int) -> int: return 42 + 7 * i

# ---- a new world
static func begin(you: Dictionary, seed_ := 0) -> void:
	rng.seed = seed_ if seed_ else int(Time.get_unix_time_from_system()); _names = {}; Fixture.clubs = []; var given: Array = (load("res://data/clubs.json") as JSON).data.clubs.duplicate(true)
	w = {v = 1, season = 2026, day = 0, start = int(Time.get_unix_time_from_datetime_string(FIRST) / 86400), clubs = [], leagues = {}, comps = [], news = [], you = you, free = [], nations = {}, honours = [], records = {}, offers = [], log = [], media = [], europe = [], second = [], africa = []}
	for c: Dictionary in given: _add(c)
	for land: String in LANDS:
		var l: Dictionary = LANDS[land]; var top := range(w.clubs.size()).filter(func(i: int) -> bool: return w.clubs[i].league == l.top); var low: Array = []
		for i in int(l.m): low.append(_invent(land, l.lang, 71.5 - 10.0 * i / float(l.m) + rng.randf_range(-1.0, 1.0)))
		w.leagues[land] = {tiers = [top, low]}
	for land: String in AFRICA:
		var top := range(w.clubs.size()).filter(func(i: int) -> bool: return w.clubs[i].land == land and w.clubs[i].league == "African Clubs"); var best := 0.0
		for i: int in top: best = maxf(best, power(i)); w.clubs[i].league = land + " League"
		while top.size() < 16: top.append(_invent(land, AFRICA[land], best - 3.0 - 0.75 * top.size() + rng.randf_range(-1.0, 1.0)))
		w.leagues[land] = {tiers = [top]}
	for o: Array in OTHERS: w.second.append(_invent(o[0], "xx", float(o[1])))
	for i in w.clubs.size(): _settle_in(i)
	_first_places(); _new_season()
static func _add(c: Dictionary) -> int:
	c.id = w.clubs.size(); w.clubs.append(c)
	for m: Dictionary in c.get("men", []): _enrol(m)
	return c.id
static func _enrol(m: Dictionary) -> void:
	var f := (m.name as String).get_slice(" ", 0); var l := Fixture.surname(m.name)
	for k: String in [m.nation, "any"]:
		if not _names.has(k): _names[k] = [[], []]
		_names[k][0].append(f); _names[k][1].append(l)
	_names[m.name] = true
static func _invent(land: String, lang: String, power_: float) -> int:
	var t: Array = TOWNS[lang]; var n := ""; var taken: Array = w.clubs.map(func(c: Dictionary) -> String: return c.name)
	while n == "" or n in taken: n = String(_one((t[2] as String).split("|"))) % (String(_one((t[0] as String).split(" "))) + (" " if lang == "ar" else "") + String(_one((t[1] as String).strip_edges().split(" "))))
	n = n.replace("  ", " "); var a: String = _one(INKS); var b: String = _one(INKS)
	while b == a: b = _one(INKS)
	var short := ""
	for q in (n.get_slice(" ", 1) if n.get_slice(" ", 0) in ["FC", "AS", "US", "SV", "CD", "UD", "AC", "SK", "TSV", "VfB", "SpVgg", "Union", "Étoile", "Stade", "Olympique", "Real", "Deportivo", "Atlético", "Eintracht", "Virtus", "Dynamo", "Sporting", "Racing", "Lions"] else n).to_upper().replace("-", "").replace(" ", ""): if short.length() < 3 and (short == "" or not q in "AEIOUÉ"): short += q
	return _add({name = n, short = short, league = LANDS[land].low if LANDS.has(land) else land + " League", a = a, b = b, pattern = rng.randi() % 7, shape = rng.randi() % 4, plays = _one(["4-3-3", "4-2-3-1", "4-4-2", "3-5-2"]), land = land, ground = {name = _one(["%s Park", "%s Arena", "Stadium of %s"]) % n.get_slice(" ", 0 if n.get_slice(" ", 0).length() > 4 else 1), seats = int(maxf(4000.0, (power_ - 50.0) * 1200.0 + rng.randf_range(-3000, 6000))), seed = rng.randi() % 1000000}, men = [], power = power_})
static func _one(a: Variant) -> Variant: return a[rng.randi() % a.size()]
static func club(i: int) -> Dictionary: return w.clubs[i]
static func mine() -> Dictionary: return w.clubs[w.you.club]
static func money(v: float) -> String: return "%s%s" % ["-" if v < 0 else "", "%.1f M" % (absf(v) / 1e6) if absf(v) >= 1e6 else "%d K" % int(absf(v) / 1e3) if absf(v) >= 1e4 else str(int(absf(v)))]

## A full squad for a club that only had a strength: ages, posts and names of its country.
static func squad(i: int) -> Array:
	var c: Dictionary = w.clubs[i]
	if c.men.is_empty():
		for k in POSTS.size(): c.men.append(person(POSTS[k], c.power + 3.0 - 1.1 * float(POSTS.slice(0, k).count(POSTS[k])) * 3.0 + rng.randf_range(-2.5, 2.5), int(clampf(rng.randfn(25.5, 4.0), 17, 35)), c.land if rng.randf() < 0.7 else ""))
		_number(c)
		for m: Dictionary in c.men: _byname[m.name] = [i, m]
	return c.men
static func _number(c: Dictionary) -> void:
	var got := {}
	for m: Dictionary in c.men:
		if int(m.get("num", 0)) == 0 or got.has(int(m.num)): m.num = 0
		else: got[int(m.num)] = true
	for m: Dictionary in c.men:
		if int(m.num) == 0:
			for n: int in ({"GK": [1, 12, 13, 31], "RB": [2, 22, 20], "LB": [3, 23, 21], "CB": [4, 5, 15, 6, 25], "DM": [6, 16, 28], "CM": [8, 14, 18, 26], "AM": [10, 20, 27], "RW": [7, 17, 19], "LW": [11, 21, 29], "CF": [9, 19, 18, 30]}.get(m.pos, []) as Array) + range(12, 99): if not got.has(n): m.num = n; got[n] = true; break
static func person(pos: String, level: float, age: int, nation := "") -> Dictionary:
	if nation == "": nation = _one(["Brazil", "Argentina", "France", "Nigeria", "Senegal", "Portugal", "Croatia", "Serbia", "Ghana", "Morocco", "Netherlands", "Japan", "Colombia", "Ivory Coast", "Mali", "Denmark"])
	var pool: Array = _names.get(nation, []) if _names.has(nation) and _names[nation] is Array and _names[nation][0].size() > 14 else _names["any"]; var n := ""; var tries := 0
	if not _names.has(nation) or pool == _names["any"]:
		for k: String in {"Tanzania": ["Nigeria"], "Zambia": ["Nigeria"], "South Africa": ["Nigeria"], "DR Congo": ["Senegal"], "Ivory Coast": ["Senegal"], "Tunisia": ["Morocco"], "Algeria": ["Morocco"], "Egypt": ["Morocco"]}.get(nation, []): if _names.has(k) and _names[k][0].size() > 14: pool = _names[k]
	while n == "" or _names.has(n):
		n = _one(pool[0]) + " " + _one(pool[1]); tries += 1
		if tries > 60: n += " " + ["Jr", "II", "Filho", "Neto"][rng.randi() % 4]
	_names[n] = true; level = clampf(level, 40.0, 92.0); var cap := level + maxf(0.0, (25.0 - age) * 1.5) + (rng.randf_range(-2.0, 9.0) if age < 22 else 0.0); var gk := pos == "GK"
	var up := {"GK": [], "CB": ["Tackling", "Marking", "Heading", "Strength"], "RB": ["Top speed", "Stamina", "Tackling", "Crossing"], "LB": ["Top speed", "Stamina", "Tackling", "Crossing"], "DM": ["Tackling", "Marking", "Short pass", "Stamina"], "CM": ["Short pass", "Long pass", "Ball control", "Stamina"], "AM": ["Short pass", "Ball control", "Dribbling", "Long shots"], "RM": ["Crossing", "Stamina"], "LM": ["Crossing", "Stamina"], "RW": ["Top speed", "Acceleration", "Dribbling", "Crossing"], "LW": ["Top speed", "Acceleration", "Dribbling", "Crossing"], "CF": ["Finishing", "Shot power", "Heading", "Ball control"]}[pos] as Array
	var low := {"CB": ["Finishing", "Long shots", "Dribbling", "Crossing"], "CF": ["Tackling", "Marking", "Long pass"], "RW": ["Tackling", "Marking", "Heading"], "LW": ["Tackling", "Marking", "Heading"], "AM": ["Tackling", "Marking", "Heading"]}.get(pos, ["Finishing", "Heading"]) as Array; var can := {}
	for k: String in ["Acceleration", "Top speed", "Reflexes" if gk else "Finishing", "Shot power", "Handling" if gk else "Long shots", "Short pass", "Long pass", "Reach" if gk else "Crossing", "Dribbling", "Ball control", "Agility", "Rushing out" if gk else "Tackling", "Positioning" if gk else "Marking", "Heading", "Strength", "Stamina"]:
		var v := level + rng.randfn(0.0, 4.0) + (4.0 if k in up else -16.0 if k in low else -3.0)
		if gk: v = level + rng.randfn(0.0, 3.0) if k in ["Reflexes", "Handling", "Reach", "Rushing out", "Positioning", "Strength"] else level - 24.0 + rng.randfn(0.0, 5.0)
		can[k] = clampi(roundi(v), 15, 97)
	var skin: int = {"Nigeria": 1, "Senegal": 1, "Ghana": 1, "Mali": 1, "Ivory Coast": 1, "Zambia": 1, "Tanzania": 1, "South Africa": 1, "DR Congo": 1, "Cameroon": 1, "Morocco": 2, "Algeria": 2, "Tunisia": 2, "Egypt": 2, "Japan": 3, "South Korea": 3}.get(nation, 0); var look := [_one([[12, 1], [14, 1], [15, 1], [18, 1], [22, 1], [4, 0], [16, 0], [4, 0]]), _one([[6, 0], [18, 0], [2, 0], [0, 0], [10, 0], [12, 1]]), _one([[7, 0], [19, 0]])] as Array
	var q: Array = look[skin - 1] if skin else [_one([0, 2, 3, 6, 8, 9, 10, 11, 12, 14, 15, 18, 20, 21, 22]), 0]
	var m := {name = n, pos = pos, age = age, cm = roundi(rng.randfn({"GK": 189.0, "CB": 187.0, "CF": 183.0, "RW": 176.0, "LW": 176.0}.get(pos, 180.0), 5.0)), foot = "Left" if rng.randf() < (0.8 if pos in ["LB", "LW", "LM"] else 0.18) else "Right", nation = nation, all = roundi(level), cap = roundi(clampf(cap, level, 95.0)), value = 0.0, games = 0, goals = 0, assists = 0, can = can, six = {}, look = [q[0], snappedf(rng.randf_range(0.36, 0.58) if q[1] else rng.randf_range(0.84, 1.14), 0.01)], until = int(w.get("season", 2026)) + 1 + rng.randi() % 4, num = 0}
	_six(m); m.value = worth(m); return m
static func _six(m: Dictionary) -> void:
	var c: Dictionary = m.can; var f := func(ks: Array) -> int: return roundi(ks.reduce(func(a: float, k: String) -> float: return a + float(c[k]), 0.0) / ks.size())
	m.six = {pace = c.Reach, shooting = c.Reflexes, passing = f.call(["Short pass", "Long pass"]), dribbling = c.Handling, defending = c.Positioning, physical = c.Strength} if m.pos == "GK" else {pace = f.call(["Acceleration", "Top speed", "Top speed"]), shooting = f.call(["Finishing", "Finishing", "Shot power", "Long shots"]), passing = f.call(["Short pass", "Short pass", "Long pass", "Crossing"]), dribbling = f.call(["Dribbling", "Ball control", "Agility"]), defending = f.call(["Tackling", "Marking", "Marking"]), physical = f.call(["Strength", "Stamina", "Heading"])}
## What the market would pay, in millions: level first, then youth, then the years left on his contract.
static func worth(m: Dictionary) -> float:
	var lv := float(m.all) + clampf((24.0 - m.age) * 1.3, 0.0, 9.0) * 0.8 - clampf((m.age - 28) * 1.6, 0.0, 14.0); return snappedf(clampf(0.3 * pow(10.0, (lv - 52.0) / 13.6), 0.05, 220.0), 0.05)
static func wage_for(m: Dictionary) -> int: return int(snappedf(clampf(700.0 * exp((float(m.all) - 50.0) * 0.142), 400.0, 420000.0), 100.0)) ## a week
static func _settle_in(i: int) -> void:
	var c: Dictionary = w.clubs[i]; var p := power(i); c.power = p; c.cash = clampf(exp((p - 60.0) * 0.21) * 2.2e6, 3e5, 1.3e8); c.coach = {name = _coach(c.land), skill = clampi(roundi(p + rng.randf_range(-6, 6)), 45, 92), since = 0}; c.trust = 60.0; c.hope = p
	for m: Dictionary in c.men: m.wage = wage_for(m); m.until = maxi(int(m.until), int(w.season) + 1); _byname[m.name] = [i, m]
static func _coach(land: String) -> String: var p: Array = _names[land] if _names.has(land) and _names[land] is Array else _names["any"]; return "%s %s" % [_one(p[0]), _one(p[1])]
## The strength of the best eleven that is fit today.
static func power(i: int) -> float:
	var c: Dictionary = w.clubs[i]
	if c.men.is_empty(): return c.power
	var a: Array = Fixture.pick(c.men, c.plays).slice(0, 11); var t := 0.0; var posts: Array = Fixture.FORMS[c.plays]
	for k in a.size(): t += Fixture.suits(a[k], posts[k][3]) - (100.0 - float(a[k].get("fresh", 100.0))) * 0.10 + (float(a[k].get("mood", 60.0)) - 60.0) * 0.03
	return t / 11.0
static func _first_places() -> void:
	for land: String in LANDS: w.leagues[land].last = _ranked(w.leagues[land].tiers[0])
	for land: String in AFRICA: w.leagues[land].last = _ranked(w.leagues[land].tiers[0])
static func _ranked(a: Array) -> Array: var b := a.duplicate(); b.sort_custom(func(x: int, y: int) -> bool: return power(x) > power(y)); return b

# ---- the calendar of a season
static func date(d := -1) -> Dictionary: return Time.get_date_dict_from_unix_time((int(w.start) + (int(w.day) if d < 0 else d)) * 86400)
const MONTHS := ["", "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
const DAYS := ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
static func date_text(d := -1, year := false) -> String: var t := date(d); return "%s %d %s%s" % [DAYS[t.weekday], t.day, MONTHS[t.month], " %d" % t.year if year else ""]
static func window() -> String:
	var t := date()
	return "summer" if t.month in [7, 8] or t.month == 9 and t.day == 1 or t.month == 6 and t.day > 14 else "winter" if t.month == 1 or t.month == 2 and t.day <= 2 else ""
static func _comp(name_: String, kind: String, land: String, clubs: Array, more := {}) -> Dictionary: var c := {name = name_, kind = kind, land = land, clubs = clubs, ties = [], table = {}, stage = "", won = -1}; c.merge(more, true); w.comps.append(c); return c
static func _tie(c: Dictionary, d: int, a: int, b: int, round_: String, more := {}) -> Dictionary: var t := {d = d, a = a, b = b, r = round_, s = []}; t.merge(more); c.ties.append(t); return t
static func _league(name_: String, land: String, clubs: Array, tie: Array, days: Array, tier: int) -> void:
	var c := _comp(name_, "league", land, clubs, {tie = tie, tier = tier}); var a := clubs.duplicate(); _shuffle(a); var n := a.size(); var half := n - 1
	for i: int in clubs: c.table[i] = [0, 0, 0, 0, 0, 0, 0, 0]
	for r in half * 2:
		for k in n / 2:
			var x: int = a[k]; var y: int = a[n - 1 - k]; var home := r % 2 == 0 if k == 0 else (k + r / half) % 2 == 0 # home and away in turn, and the other way round in the second half
			_tie(c, days[r], x if home else y, y if home else x, "Round %d" % (r + 1))
		a.insert(1, a.pop_back()) # the circle turns
static func _shuffle(a: Array) -> void: for i in range(a.size() - 1, 0, -1): var j := rng.randi() % (i + 1); var t: Variant = a[i]; a[i] = a[j]; a[j] = t
static func _days(n: int, rounds: int) -> Array:
	var free: Array = []
	for i in WEEKENDS: if not i in AWAY_WEEKS and not (n <= 18 and i in [19, 20, 21]): free.append(weekend(i))
	var mid_ := [17, 24, 5, 12, 31, 3, 19, 6, 20, 18]; var k := 0
	while free.size() < rounds: free.append(midweek(mid_[k])); k += 1
	free = free.slice(0, rounds) if free.size() == rounds else free.slice(free.size() - rounds); free.sort(); return free
static func _new_season() -> void:
	w.comps = []; w.day = 0; cal = {}
	for land: String in LANDS:
		var l: Dictionary = LANDS[land]; var t: Array = w.leagues[land].tiers; _league(l.top, land, t[0], l.tie, _days(t[0].size(), (t[0].size() - 1) * 2), 0); _league(l.low, land, t[1], l.tie, _days(t[1].size(), (t[1].size() - 1) * 2), 1)
		for i: int in t[0]: w.clubs[i].league = l.top
		for i: int in t[1]: w.clubs[i].league = l.low
		var field: Array = _ranked(t[0]) + _ranked(t[1]); var filler := 0
		field = field.slice(0, int(l.field))
		while field.size() < int(l.field): # clubs from below the second league
			if not w.leagues[land].has("below"): w.leagues[land].below = []
			var bl: Array = w.leagues[land].below
			if filler >= bl.size(): bl.append(_invent(land, l.lang, rng.randf_range(48.0, 57.0))); w.clubs[bl[-1]].league = "Lower leagues"; _settle_in(bl[-1])
			field.append(bl[filler]); filler += 1
		var slots: Array = [21, 25, 28, 33, 36, -1] if land == "England" else [2, 15, 21, 25, 28, -1] if l.field == 64 else [15, 21, 25, 28, -1]
		_draw_round(_comp(l.cup, "cup", land, field, {slots = slots, two = l.two, step = 0}), field)
		_super_cup(land, l)
	var eng: Array = _ranked(w.leagues.England.tiers[0]) + _ranked(w.leagues.England.tiers[1]); eng = eng.slice(0, 32)
	_draw_round(_comp("English League Cup", "cup", "England", eng, {slots = [2, 9, 15, 18, -1], two = [2], gap = 2, final = weekend(28) + 1, step = 0}), eng)
	for land: String in AFRICA: var t: Array = w.leagues[land].tiers[0]; _league(land + " League", land, t, ["h2h", "h2hgd", "gd", "gf"], _days(18, 30), 0)
	_europe(); _africa(); _holders_meet()
	if story and not w.nations.is_empty(): story.qualifying()
	for i in w.clubs.size():
		var c: Dictionary = w.clubs[i]; c.hope = power(i); c.season_cash = c.cash
		for m: Dictionary in c.men: m.app = 0; m.g = 0; m.lg = 0; m.as = 0; m.yc = 0; m.rc = 0; m.rat = 0.0; m.mins = 0; m.cs = 0; m.erase("sv")
	_index(); _targets()
## The season opens with champions against cup winners; in Spain and Italy four clubs play for it in the winter.
static func _super_cup(land: String, l: Dictionary) -> void:
	var last: Array = w.leagues[land].last; var a: Array = []; var four: bool = land in ["Spain", "Italy"]
	for i: int in [last[0], int(w.leagues[land].get("cup", last[1])), last[1], int(w.leagues[land].get("cup_second", last[2])), last[2], last[3]]: if not i in a and a.size() < (4 if four else 2): a.append(i)
	var c := _comp((l.cup as String).replace("Cup", "Super Cup"), "cup", land, a, {slots = [20, -1], two = [], step = 0, neutral = true, final = midweek(24)})
	if four: _draw_round(c, a)
	else: c.stage = "Final"; _tie(c, weekend(-1), a[0], a[1], "Final", {n = true, ko = true})
## The two European holders in August, and the champions of Europe and Africa in December.
static func _holders_meet() -> void:
	var top := _ranked(w.comps.filter(func(c: Dictionary) -> bool: return c.name == "Champions Trophy")[0].clubs); var one: int = w.get("holder", -1); var two: int = w.get("holder_two", -1); var afr: int = w.get("africa_holder", -1)
	if one < 0: one = top[0]
	if two < 0 or two == one: two = top[1] if top[1] != one else top[0]
	if afr < 0: afr = _ranked(w.comps.filter(func(c: Dictionary) -> bool: return c.name == "African Champions")[0].clubs)[0]
	for q: Array in [["European Super Cup", two, midweek(0)], ["Intercontinental Cup", afr, midweek(18)]]: var c := _comp(q[0], "cup", "", [one, q[1]], {slots = [-1], two = [], step = 0}); c.stage = "Final"; _tie(c, q[2], one, q[1], "Final", {n = true, ko = true})
## A cup final on a league weekend: the league match waits for a free evening, as it does in life.
static func _postpone(i: int, d: int) -> void:
	for q: Array in cal.get(d, []).duplicate() + cal.get(d - 1, []).duplicate():
		var t: Dictionary = q[1]; if q[0].kind != "league" or not i in [int(t.a), int(t.b)] or not t.s.is_empty(): continue
		cal[int(t.d)].erase(q); t.d = midweek(32); while not _rested(t, 1) and int(t.d) < midweek(40): t.d = int(t.d) + 1
		_book(q[0], t)
static func _rested(t: Dictionary, by: int) -> bool:
	for d in range(int(t.d) - by, int(t.d) + by + 1): if cal.get(d, []).any(func(q: Array) -> bool: return q[1] != t and (int(q[1].a) in [int(t.a), int(t.b)] or int(q[1].b) in [int(t.a), int(t.b)])): return false
	return true
static func _index() -> void:
	cal = {}
	for c: Dictionary in w.comps: for t: Dictionary in c.ties: _book(c, t)
static func _book(c: Dictionary, t: Dictionary) -> void:
	if not cal.has(int(t.d)): cal[int(t.d)] = []
	cal[int(t.d)].append([c, t])

## European places: 36 clubs in one table, eight matches each; the second cup has the same shape.
static func _europe() -> void:
	var a: Array = []; var b: Array = []
	for land: String in LANDS: var last: Array = w.leagues[land].last; var n: int = LANDS[land].europe; a += last.slice(0, n); b += last.slice(n, n + 2)
	var o: Array = w.second.duplicate(); o.sort_custom(func(x: int, y: int) -> bool: return power(x) > power(y))
	if w.get("holder", -1) >= 0 and not w.holder in a: a[-1] = w.holder
	a += o.slice(0, 36 - a.size()); o = o.filter(func(i: int) -> bool: return not i in a); b = b.filter(func(i: int) -> bool: return not i in a); b += o.slice(0, 36 - b.size())
	while b.size() < 36: b.append(_invent(_one(OTHERS)[0], "xx", rng.randf_range(62, 66))); w.second.append(b[-1]); _settle_in(b[-1])
	_phase("Champions Trophy", a); _phase("Continental Cup", b)
static func _phase(name_: String, clubs: Array) -> void:
	var c := _comp(name_, "europe", "", clubs, {tie = ["gd", "gf", "away", "wins"], stage = "League phase", tier = 0, step = 0}); var p := _ranked(clubs); var pots: Array = [p.slice(0, 9), p.slice(9, 18), p.slice(18, 27), p.slice(27, 36)]
	for i: int in clubs: c.table[i] = [0, 0, 0, 0, 0, 0, 0, 0]
	# Eight rounds: against each of the other three pots twice, once at home and once away, and twice inside the own pot (nine is odd, so one from each pot steps outside it).
	var best: Array = []; var least := 999
	for go in 12: # drawn again until no two clubs of one country meet
		for q: Array in pots: _shuffle(q)
		var rounds: Array = []; var same := 0
		for m: Array in [[0, 1, 2, 3], [0, 2, 1, 3], [0, 3, 1, 2]]:
			for turn in 2:
				var a: Array = []
				for e in 2:
					for k in 9: var x: int = pots[m[e * 2]][k]; var y: int = pots[m[e * 2 + 1]][(k + turn * 4 + 1) % 9]; a.append([x, y] if turn == 0 else [y, x])
				rounds.append(a)
		for turn in 2:
			var a: Array = []
			for q: Array in pots: for k in 4: a.append([q[k * 2 + turn], q[k * 2 + 1 + turn]])
			var left := 8 if turn == 0 else 0; a.append([pots[0][left], pots[1][left]]); a.append([pots[2][left], pots[3][left]]); rounds.append(a)
		_keep_apart(rounds)
		for a: Array in rounds: for t: Array in a: same += int(w.clubs[t[0]].land == w.clubs[t[1]].land)
		if same < least: least = same; best = rounds
		if least == 0: break
	_shuffle(best); _home_and_away(best)
	for k in 8:
		var day := midweek([4, 8, 10, 11, 14, 16, 22, 23][k]) - (0 if name_ == "Champions Trophy" else -1)
		for t: Array in best[k]: _tie(c, day, t[0], t[1], "Matchday %d" % (k + 1))
## Clubs of one country do not meet, and nobody meets the same club twice: opponents from the same pots are exchanged until it holds.
static func _keep_apart(rounds: Array) -> void:
	var met := {}; var land := {}; var pot := {}; var i_ := 0
	for a: Array in rounds: for t: Array in a: var k: int = mini(t[0], t[1]) * 100000 + maxi(t[0], t[1]); met[k] = int(met.get(k, 0)) + 1; land[t[0]] = w.clubs[t[0]].land; land[t[1]] = w.clubs[t[1]].land
	var ids: Array = land.keys(); ids = _ranked(ids); for i in ids.size(): pot[ids[i]] = i / 9
	var key := func(x: int, y: int) -> int: return mini(x, y) * 100000 + maxi(x, y)
	for turn in 40:
		var bad := 0
		for a: Array in rounds:
			for m in a.size():
				var t: Array = a[m]
				if land[t[0]] != land[t[1]] and met[key.call(t[0], t[1])] < 2: continue
				bad += 1; i_ = rng.randi() % a.size()
				for q in a.size():
					var u: Array = a[(q + i_) % a.size()]; if u == t: continue
					var x: Array = u if pot[u[1]] == pot[t[1]] and pot[u[0]] == pot[t[0]] else [u[1], u[0]]
					if pot[x[1]] != pot[t[1]] or pot[x[0]] != pot[t[0]]: continue
					var c1: int = key.call(t[0], x[1]); var c2: int = key.call(x[0], t[1])
					if land[t[0]] == land[x[1]] or land[x[0]] == land[t[1]] or int(met.get(c1, 0)) > 0 or int(met.get(c2, 0)) > 0: continue
					met[key.call(t[0], t[1])] -= 1; met[key.call(x[0], x[1])] -= 1; met[c1] = 1; met[c2] = 1; var old: int = t[1]; var other: int = x[1]; var xh: int = x[0]
					t[1] = other; u[0] = xh; u[1] = old; bad -= 1; break
		if bad == 0: return
## Four at home and four away for everybody: walk from club to club along the matches, each one at home to the next, until every match is walked.
static func _home_and_away(rounds: Array) -> void:
	var of := {}
	for a: Array in rounds: for t: Array in a: for i: int in t: of[i] = of.get(i, []); of[i].append(t)
	var walked := {}
	for first: int in of:
		var at := first
		while true:
			var next: Array = []
			for t: Array in of[at]: if not walked.has("%d %d" % [mini(t[0], t[1]), maxi(t[0], t[1])]): next = t; break
			if next.is_empty(): break
			walked["%d %d" % [mini(next[0], next[1]), maxi(next[0], next[1])]] = true; var to: int = next[1] if next[0] == at else next[0]; next[0] = at; next[1] = to; at = to
## Africa: sixteen clubs in four groups of four, home and away; two go through.
static func _africa() -> void:
	var a: Array = []
	for land: String in AFRICA: a += w.leagues[land].last.slice(0, 2)
	a = _ranked(a); var hold: int = w.get("africa_holder", -1)
	if hold >= 0 and not hold in a: a[-1] = hold
	var c := _comp("African Champions", "africa", "", a, {tie = ["h2h", "h2hgd", "gd", "gf"], stage = "Second round", tier = 0, step = 0, groups = []}); var low: Array = a.slice(12); _shuffle(low)
	for k in 4: _two_legs(c, low[k * 2], low[k * 2 + 1], midweek(4), midweek(9), "Second round")
static func _groups(c: Dictionary, clubs: Array, n: int, days: Array, home: bool) -> void:
	var g: Array = []; var p := _ranked(clubs) if c.kind == "africa" else clubs; c.stage = "Groups"
	for k in n: g.append([])
	for i in p.size(): var row := i / n; g[i % n if row % 2 == 0 else n - 1 - i % n].append(p[i])
	c.groups = g; c.table = {}
	for q: Array in g:
		for i: int in q: c.table[i] = [0, 0, 0, 0, 0, 0, 0, 0]
		var r := [[0, 3, 1, 2], [2, 0, 3, 1], [0, 1, 2, 3]]
		for d in days.size(): var m: Array = r[d % 3]; for e in 2: var x: int = q[m[e * 2]]; var y: int = q[m[e * 2 + 1]]; _tie(c, days[d], x if d < 3 else y, y if d < 3 else x, "Group match %d" % (d + 1), {} if home else {n = true})

static func _two_legs(c: Dictionary, a: int, b: int, d1: int, d2: int, r: String) -> void: _tie(c, d1, a, b, r, {leg = 1}); _tie(c, d2, b, a, r, {leg = 2})
static func _round_name(n: int) -> String: return {2: "Final", 4: "Semi-final", 8: "Quarter-final"}.get(n, "Round of %d" % n)
## A domestic round: the draw is open, one match; the final on neutral ground. Semi-finals over two legs where that country plays them so.
static func _draw_round(c: Dictionary, a: Array) -> void:
	var b := a.duplicate(); var n := b.size(); var r := _round_name(n); var slot: int = c.slots[c.step]; c.stage = r; c.left = b.duplicate()
	if c.step == 0: # the big clubs are kept apart in their first round and visit the small ones
		var big := b.slice(0, n / 2); var small := b.slice(n / 2); _shuffle(small); b = []
		for i in big.size(): b += [small[i], big[i]]
	else: _shuffle(b)
	for i in range(0, n, 2):
		if n == 2:
			var d: int = int(c.final) if c.has("final") else weekend(41) - 1 if c.land != "England" else weekend(41)
			if c.has("final"): _postpone(b[0], d); _postpone(b[1], d)
			_tie(c, d, b[0], b[1], r, {n = true, ko = true})
		elif n == 4 and 2 in c.two: _two_legs(c, b[i], b[i + 1], midweek(slot), midweek(slot + int(c.gap) if c.has("gap") else slot + 3 if slot + 3 < 31 else 36), r)
		else: _tie(c, midweek(slot) - (1 if i % 4 == 0 else 0), b[i], b[i + 1], r, {ko = true} if not c.has("neutral") else {ko = true, n = true})
	c.step += 1

# ---- standings
static func ranking(c: Dictionary, only: Array = []) -> Array:
	var a: Array = (only if not only.is_empty() else c.table.keys()).duplicate(); var t: Dictionary = c.table; var tie: Array = c.get("tie", ["gd", "gf"]); var mini := {}
	if tie[0] == "h2h" or tie.has("h2h"):
		var pts := {}
		for i: int in a: pts[t[i][6]] = pts.get(t[i][6], []) + [i]
		for p: int in pts:
			var q: Array = pts[p]
			if q.size() < 2: continue
			for i: int in q: mini[i] = [0, 0, 0]
			for x: Dictionary in c.ties:
				if x.s.is_empty() or not x.a in q or not x.b in q or x.has("leg") or x.has("ko"): continue
				mini[x.a][0] += 3 if x.s[0] > x.s[1] else int(x.s[0] == x.s[1]); mini[x.b][0] += 3 if x.s[1] > x.s[0] else int(x.s[0] == x.s[1]); mini[x.a][1] += x.s[0] - x.s[1]; mini[x.b][1] += x.s[1] - x.s[0]
	var key := {}
	for i: int in a:
		var q: Array = [t[i][6]]
		for k: String in tie: q.append({"gd": t[i][4] - t[i][5], "gf": t[i][4], "h2h": mini.get(i, [0, 0])[0], "h2hgd": mini.get(i, [0, 0])[1], "wins": t[i][1], "away": t[i][7]}[k])
		key[i] = q
	a.sort_custom(func(x: int, y: int) -> bool:
		for k in key[x].size(): if key[x][k] != key[y][k]: return key[x][k] > key[y][k]
		return x < y)
	return a

# ---- playing a day
static func your_tie(d := -1) -> Array:
	for q: Array in cal.get(int(w.day) if d < 0 else d, []): if q[1].s.is_empty() and yours(q[1]): return q
	return []
static func yours(t: Dictionary) -> bool: return int(t.a) == you_club() or int(t.b) == you_club()
static func you_club() -> int: return int(w.you.get("club", -1))
static func next_tie() -> Array:
	var ds := cal.keys(); ds.sort()
	for d: int in ds: if d >= int(w.day): var q := your_tie(d); if not q.is_empty(): return q
	return []
## On to the next day. Stops and returns false when your own match is still to be played today.
static func advance() -> bool:
	if not your_tie().is_empty() or story and not story.nation_tie().is_empty(): return false
	for q: Array in cal.get(int(w.day), []).duplicate(): if q[1].s.is_empty(): simulate(q[0], q[1])
	_after_day(); w.day += 1; _morning()
	return true
static func fit(i: int) -> void:
	for m: Dictionary in w.clubs[i].men: m.out = int(int(m.get("hurt", -1)) > int(w.day) or int(m.get("ban", 0)) > 0 or m.get("away_", false))
static func _poisson(l: float) -> int:
	var p := exp(-l); var s := p; var k := 0; var u := rng.randf()
	while u > s and k < 12: k += 1; p *= l / k; s += p
	return k
static func simulate(c: Dictionary, t: Dictionary) -> void:
	if c.kind == "world": _nation_match(c, t); return
	var men: Array = [[], []]; var p: Array = [0.0, 0.0]
	for s in 2:
		var i: int = [t.a, t.b][s]; var q: Dictionary = w.clubs[i]
		if q.men.is_empty(): p[s] = float(q.power)
		else: fit(i); p[s] = power(i); men[s] = Fixture.pick(q.men, q.plays).slice(0, 16)
		p[s] += (float(q.coach.skill) - 66.0) * 0.05 + rng.randfn(0.0, 1.6)
	if not t.get("n", false): p[0] += 1.9
	var d: float = p[0] - p[1]; var goals := [_poisson(1.36 * exp(d * 0.055)), _poisson(1.36 * exp(-d * 0.055))]; var said := {score = goals, goals = [], cards = [], changes = [[], []]}
	if (t.get("ko", false) or t.get("leg", 0) == 2) and _level(c, t, goals): # extra time, then penalties
		goals[0] += _poisson(0.45 * exp(d * 0.05)); goals[1] += _poisson(0.45 * exp(-d * 0.05)); said.et = true
		if _level(c, t, goals): var k := [0, 0]; k = _shoot_out(d); said.pens = k
	for s in 2:
		if men[s].is_empty(): continue
		for g in int(goals[s]):
			var x := _scorer(men[s]); var y := _scorer(men[s], true); said.goals.append([s, x.name, "%d'" % rng.randi_range(1, 93), false, y.name if y != x and rng.randf() < 0.75 else ""])
		for m: Dictionary in men[s].slice(0, 11):
			if rng.randf() < (0.24 if m.pos in ["CB", "DM"] else 0.13): said.cards.append([s, m.name, "", "yellow"])
			elif rng.randf() < 0.0045: said.cards.append([s, m.name, "", "red"])
	record(c, t, said, men)
static func _shoot_out(d: float) -> Array:
	var k := [0, 0]
	for i in 5: for s in 2: k[s] += int(rng.randf() < 0.76 + (d if s == 0 else -d) * 0.004)
	while k[0] == k[1]: for s in 2: k[s] += int(rng.randf() < 0.74)
	return k
static func _level(c: Dictionary, t: Dictionary, goals: Array) -> bool:
	if t.get("leg", 0) != 2: return goals[0] == goals[1]
	for x: Dictionary in c.ties: if x.get("leg", 0) == 1 and x.a == t.b and x.b == t.a and x.r == t.r: return goals[0] + x.s[1] == goals[1] + x.s[0]
	return false
static func _scorer(men: Array, passer := false) -> Dictionary:
	var a: Array = []; var sum := 0.0
	for m: Dictionary in men.slice(0, 11):
		var v: float = {"CF": 7.4, "RW": 5.2, "LW": 5.2, "AM": 4.4, "RM": 3.0, "LM": 3.0, "CM": 2.4, "DM": 1.2, "CB": 1.0, "RB": 0.8, "LB": 0.8, "GK": 0.0}[m.pos] if not passer else {"CF": 4.0, "RW": 7.0, "LW": 7.0, "AM": 8.0, "RM": 5.0, "LM": 5.0, "CM": 5.0, "DM": 2.5, "CB": 1.0, "RB": 3.5, "LB": 3.5, "GK": 0.2}[m.pos]
		v *= pow(maxf(float(m.six.shooting if not passer else m.six.passing), 20.0) / 60.0, 1.5); sum += v; a.append([sum, m])
	var u := rng.randf() * sum
	for q: Array in a: if u <= q[0]: return q[1]
	return men[mini(10, men.size() - 1)]

## Whatever happened, on the pitch or on paper, is written down in one place: score, table, scorers, cards and bans, tiredness, injuries, marks out of ten, money.
static func record(c: Dictionary, t: Dictionary, r: Dictionary, men: Array) -> void:
	t.s = [int(r.score[0]), int(r.score[1])]
	if r.has("pens") and not (r.pens as Array).is_empty(): t.p = r.pens
	if r.get("et", false): t.et = true
	if c.table.has(int(t.a)) and not t.has("leg") and not t.has("ko"):
		for s in 2: var q: Array = c.table[int([t.a, t.b][s])]; var f: int = t.s[s]; var g: int = t.s[1 - s]; q[0] += 1; q[1 if f > g else 2 if f == g else 3] += 1; q[4] += f; q[5] += g; q[7] += f * s; q[6] += 3 if f > g else 1 if f == g else 0
	for s in 2:
		var i: int = [t.a, t.b][s]; var q: Dictionary = w.clubs[i]; var f: int = t.s[s]; var g: int = t.s[1 - s]; q.form = (q.get("form", "") + ("W" if f > g else "D" if f == g else "L")).right(5)
		if s == 0 and not t.get("n", false): q.cash += gate(q, c)
		if q.men.is_empty(): continue
		var on: Array = men[s].slice(0, 11); var came: Array = []
		if r.has("changes") and r.changes.size() == 2 and not r.changes[s].is_empty():
			for x: Array in r.changes[s]: for m: Dictionary in q.men: if m.name == x[1]: came.append(m)
		else:
			for m: Dictionary in men[s].slice(12, 16): if rng.randf() < 0.8: came.append(m)
		for m: Dictionary in q.men: if int(m.get("ban", 0)) > 0 and (c.kind == "league" or m.get("ban_all", false)): m.ban = int(m.ban) - 1
		for m: Dictionary in on + came:
			var full := m in on; var mins := 90 if full else 25; var mark := 6.4 + (0.45 if f > g else -0.35 if f < g else 0.0) + rng.randfn(0.0, 0.45) + (0.5 if g == 0 and Fixture.LINE[m.pos] <= 1 else -0.18 * g if Fixture.LINE[m.pos] <= 1 else 0.0)
			if m.pos == "GK" and full: m.cs = int(m.get("cs", 0)) + int(g == 0)
			if m.get("yours", false) and r.has("saves"): mark += 0.22 * int(r.saves); m.sv = int(m.get("sv", 0)) + int(r.saves)
			for x: Array in r.goals: if int(x[0]) == s and not x[3]: mark += 1.0 if x[1] == m.name else 0.6 if x[4] == m.name else 0.0; m.g = int(m.get("g", 0)) + int(x[1] == m.name); m.lg = int(m.get("lg", 0)) + int(x[1] == m.name and c.kind == "league"); m.as = int(m.get("as", 0)) + int(x[4] == m.name)
			for x: Array in r.cards:
				if x[1] != m.name: continue
				if x[3] == "red": mark -= 1.6; m.rc = int(m.get("rc", 0)) + 1; m.ban = int(m.get("ban", 0)) + 1 + rng.randi() % 3; m.ban_all = false
				else: m.yc = int(m.get("yc", 0)) + 1; if int(m.yc) % 5 == 0 and c.kind == "league": m.ban = int(m.get("ban", 0)) + 1
			m.app = int(m.get("app", 0)) + 1; m.mins = int(m.get("mins", 0)) + mins; m.month = int(m.get("month", 0)) + mins; m.last = snappedf(clampf(mark, 3.0, 10.0), 0.1); m.rat = float(m.get("rat", 0.0)) + float(m.last); m.fresh = clampf(float(m.get("fresh", 100.0)) - mins * 0.33 * (1.45 - float(m.can.Stamina) / 130.0), 25.0, 100.0); m.mood = clampf(float(m.get("mood", 60.0)) + (2.0 if f > g else -1.5 if f < g else 0.3) + 0.6, 0.0, 100.0)
			if rng.randf() < 0.0085 * mins / 90.0 * (1.6 - float(m.fresh) / 100.0) * _care(i): _hurt(i, m)
		for m: Dictionary in q.men: if not m in on and not m in came and not int(m.get("out", 0)): m.mood = clampf(float(m.get("mood", 60.0)) - 0.7 * smoothstep(-6.0, 4.0, float(m.all) - float(q.power)), 0.0, 100.0)
		if i == you_club(): _board(c, t, s)
	if t.get("r", "") == "Final" and t.get("leg", 0) != 1: _crowned(c, winner(c, t))
	if yours(t): _match_news(c, t, r)
static func winner(c: Dictionary, t: Dictionary) -> int:
	if t.has("p"): return int(t.a) if t.p[0] > t.p[1] else int(t.b)
	if t.get("leg", 0) == 2:
		for x: Dictionary in c.ties: if x.get("leg", 0) == 1 and x.a == t.b and x.b == t.a and x.r == t.r: return int(t.a) if t.s[0] + x.s[1] > t.s[1] + x.s[0] else int(t.b)
	return int(t.a) if t.s[0] > t.s[1] else int(t.b)
const HURTS := [["a knock", 5], ["a dead leg", 6], ["a twisted ankle", 18], ["a groin strain", 21], ["a hamstring strain", 28], ["a calf tear", 35], ["a broken foot", 75], ["knee ligament damage", 200]]
static func _hurt(i: int, m: Dictionary) -> void:
	var h: Array = HURTS[mini(int(rng.randf() * rng.randf() * 8.6), 7)]; var days := int(h[1] * rng.randf_range(0.7, 1.35) * (_care(i) * 0.5 + 0.5)); m.hurt = int(w.day) + days; m.ail = h[0]
	if i == you_club() and h[1] > 10 or m.all > 86: news("injury", "%s out with %s" % [m.name, h[0]], "%s will be without him until about %s." % [w.clubs[i].name, date_text(mini(int(w.day) + days, 363))], i, m)
static func gate(q: Dictionary, c: Dictionary) -> float: var full := clampf(0.62 + (float(q.power) - 60.0) * 0.012 + (0.1 if c.kind in ["europe", "africa"] else 0.0), 0.25, 1.0); return float(q.ground.seats) * full * float(q.get("ticket", clampf(8.0 + (float(q.power) - 50.0) * 1.35, 4.0, 60.0)))

# ---- what follows from a day's results: next rounds, promotion, prizes
static func _after_day() -> void:
	for c: Dictionary in w.comps:
		if c.kind == "league" or c.won >= 0 or c.ties.is_empty() or not (c.ties as Array).any(func(t: Dictionary) -> bool: return int(t.d) == int(w.day)): continue
		if (c.ties as Array).any(func(t: Dictionary) -> bool: return t.s.is_empty()): continue
		var at: int = c.ties.size(); _next_round(c)
		for k in range(at, c.ties.size()):
			var t: Dictionary = c.ties[k]
			for j in 6: # nobody plays twice in a day, nor two days running if it can be helped
				if _rested(t, 0 if t.has("n") else 1): break
				t.d = int(t.d) + 1
			while not _rested(t, 0): t.d = int(t.d) + 1
			_book(c, t)
static func _next_round(c: Dictionary) -> void:
	var through: Array = []
	for t: Dictionary in c.ties: if t.r == c.stage and (t.has("ko") or t.get("leg", 0) == 2): through.append(winner(c, t))
	match c.kind:
		"cup": if through.size() > 1: _draw_round(c, through)
		"europe":
			if c.stage == "League phase":
				var a := ranking(c); c.rank = a; c.stage = "Play-off"
				for i in a.size(): w.clubs[a[i]].cash += (2.1e6 * w_prize(c) * maxf(0, 36 - i) * 0.12 + float(c.table[a[i]][1]) * 2.1e6 * w_prize(c))
				for k in 8: _two_legs(c, a[23 - k], a[8 + k], midweek(26), midweek(27), "Play-off") # 9th to 24th; the higher placed at home second
			elif c.stage == "Play-off":
				c.stage = "Round of 16"
				for k in 8: _two_legs(c, through[7 - k], c.rank[k], midweek(29), midweek(30), "Round of 16")
			else:
				var n := through.size(); var r := _round_name(n); c.stage = r; if n > 1: _shuffle(through)
				for i: int in through: w.clubs[i].cash += 9e6 * w_prize(c)
				if n == 2: _tie(c, weekend(42), through[0], through[1], r, {n = true, ko = true})
				elif n > 2: for k in range(0, n, 2): _two_legs(c, through[k], through[k + 1], midweek(34 if n == 8 else 37), midweek(35 if n == 8 else 38), r)
		"africa":
			if c.stage == "Second round": _groups(c, c.clubs.slice(0, 12) + through, 4, [midweek(14), midweek(16), midweek(22), midweek(23), midweek(26), midweek(27)], true)
			elif c.stage == "Groups":
				var a: Array = []; var b: Array = []
				for g: Array in c.groups: var q := ranking(c, g); a.append(q[0]); b.append(q[1])
				b.reverse(); c.stage = "Quarter-final"; for k in 4: _two_legs(c, b[k], a[k], midweek(33), midweek(34), "Quarter-final")
			elif through.size() > 1: var n := through.size(); var r := _round_name(n); c.stage = r; for k in range(0, n, 2): _two_legs(c, through[k], through[k + 1], midweek(37) if n == 4 else midweek(40), midweek(38) if n == 4 else weekend(41) + 1, r)
		"world": _world_round(c, through)
static func w_prize(c: Dictionary) -> float: return 1.0 if c.name == "Champions Trophy" else 0.25
static func _crowned(c: Dictionary, i: int) -> void:
	c.won = i
	if c.kind == "world": return
	var q: Dictionary = w.clubs[i]; q.cash += {"cup": 3e6 if c.clubs.size() > 4 else 1.5e6, "europe": 2.5e7 * w_prize(c), "africa": 4e6}.get(c.kind, 0.0); q.cups = q.get("cups", []) + ["%s %d" % [c.name, int(w.season) + 1]]; w.honours.append([int(w.season) + 1, c.name, q.name])
	if c.name == "Champions Trophy": w.holder = i
	elif c.name == "Continental Cup": w.holder_two = i
	elif c.name == "African Champions": w.africa_holder = i
	news("trophy", "%s win the %s" % [q.name, c.name], "Their supporters will not sleep tonight.", i)
	if i == you_club(): w.media.append({kind = "trophy", title = c.name, day = int(w.day)}); trust(18.0)

static func _morning() -> void:
	for c: Dictionary in w.clubs:
		for m: Dictionary in c.men:
			m.fresh = minf(100.0, float(m.get("fresh", 100.0)) + 5.2 + float(m.can.Stamina) * 0.022)
			if int(m.get("hurt", -1)) == int(w.day): m.erase("hurt")
	var t := date()
	if t.weekday == 1: _week()
	if t.day == 1: _month()
	if window() != "": _market()
	_calls(t)
	for q: Array in cal.get(int(w.day) + 1, []): if yours(q[1]) and q[1].s.is_empty(): _eve(q[0], q[1])
	if int(w.day) >= 364: _season_over()

static func news(kind: String, head: String, body_: String, club_ := -1, man: Variant = null) -> void:
	w.news.push_front({k = kind, h = head, b = body_, c = club_, m = man.name if man else "", look = man.look if man else [], d = date_text(-1, true)}); if w.news.size() > 160: w.news.resize(160)
static func find(n: String) -> Array:
	var q: Array = _byname.get(n, [])
	return q if not q.is_empty() and q[1] in w.clubs[q[0]].men else _look_up(n)
static func _look_up(n: String) -> Array:
	for i in w.clubs.size(): for m: Dictionary in w.clubs[i].men: if m.name == n: _byname[n] = [i, m]; return [i, m]
	return []

# ---- money, week by week and month by month
static func wages(i: int) -> float: return w.clubs[i].men.reduce(func(a: float, m: Dictionary) -> float: return a + float(m.get("wage", 0)), 0.0)
static func running(i: int) -> float: return wages(i) * (0.60 + 0.65 * clampf((float(w.clubs[i].power) - 60.0) / 25.0, 0.0, 1.0)) + float(w.clubs[i].ground.seats) ## a week: travel, the ground, the academy, everybody who is not on the pitch
static func _week() -> void:
	for i in w.clubs.size():
		var c: Dictionary = w.clubs[i]
		if c.men.is_empty(): continue
		var tv := exp((float(c.hope) - 60.0) * 0.135) * 5.0e4; c.cash += tv + float(c.ground.seats) * 0.8 - wages(i) - running(i) - float(c.get("staff_cost", 0.0)); c.power = power(i)
	if you_club() >= 0: _staff_week()
static func _month() -> void:
	for i in w.clubs.size():
		var c: Dictionary = w.clubs[i]
		for m: Dictionary in c.men: grow(m, i)
		if i != you_club() and float(c.cash) < 0.0 and c.men.size() > 20: # in debt: somebody has to be sold
			var a: Array = c.men.filter(func(m: Dictionary) -> bool: return not m.has("loan") and not m.get("yours", false)); a.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.value > y.value); if a.size() > 4: a[1 + rng.randi() % 3].listed = true
	_manager_news()

## Men grow by playing and by training, never by buying: how much is left in him, his age, his minutes this month, how he played, and the coaches he works with. After thirty the legs go first.
static func grow(m: Dictionary, i: int) -> void:
	var mins := minf(float(m.get("month", 0)) / 360.0, 1.0); var c: Dictionary = w.clubs[i]; var teach := float(c.get("teach", 0.0)) + (float(c.power) - 60.0) * 0.004; var gap := maxf(0.0, float(m.cap) - float(m.all)); m.month = 0
	var young: float = (1.0 if m.age <= 19 else 0.95 if m.age <= 21 else 0.80 if m.age <= 23 else 0.55 if m.age <= 26 else 0.28 if m.age <= 29 else 0.0) * (0.62 if m.get("yours", false) else 1.0); var form := clampf((float(m.get("last", 6.6)) - 6.0) * 0.35, -0.1, 0.6) if mins > 0 else 0.0
	m.xp = float(m.get("xp", 0.0)) + (minf(gap, 14.0) * 0.036 + 0.03) * young * (0.34 + 0.95 * mins + form * 0.4 + teach) * (0.0 if int(m.get("hurt", -1)) > int(w.day) else 1.0)
	if m.age >= 31: m.xp -= (0.03 + 0.035 * (m.age - 31)) * (0.65 if m.pos == "GK" and m.age < 36 else 1.0) * (1.15 - 0.4 * mins)
	while m.xp >= 1.0 and m.all < m.cap: m.xp -= 1.0; _step(m, 1)
	while m.xp <= -1.0: m.xp += 1.0; _step(m, -1)
	m.xp = clampf(m.xp, -1.0, 1.0); m.value = worth(m)
const DRILLS := {"Balanced": [], "Finishing": ["Finishing", "Shot power", "Long shots"], "Passing": ["Short pass", "Long pass", "Crossing"], "Dribbling": ["Dribbling", "Ball control", "Agility"], "Defending": ["Tackling", "Marking", "Heading"], "Pace": ["Acceleration", "Top speed"], "Strength": ["Strength", "Stamina"], "Keeping": ["Reflexes", "Handling", "Reach", "Rushing out", "Positioning"]}
static func _step(m: Dictionary, up: int) -> void:
	m.all = clampi(int(m.all) + up, 35, 95); var ks: Array = m.can.keys(); var drill: Array = DRILLS.get(m.get("drill", "Balanced"), [])
	for k: String in ks:
		var p := 1.0
		if up < 0: p = 2.0 if k in ["Acceleration", "Top speed", "Agility", "Stamina"] else 0.4 if k in ["Short pass", "Long pass", "Marking", "Positioning"] else 1.0
		elif not drill.is_empty(): p = 2.6 if k in drill else 0.7
		var add := int(p) + int(rng.randf() < p - int(p)); m.can[k] = clampi(int(m.can[k]) + up * add, 15, 97)
	_six(m)

# ---- the market. Fee, a man in exchange, a top-up; then his own terms. Only in a window; free men at any time.
static func ask(m: Dictionary, i: int) -> float:
	var c: Dictionary = w.clubs[i]; var a: Array = (c.men as Array).map(func(x: Dictionary) -> int: return x.all); a.sort(); a.reverse(); var rank := a.find(m.all); var left := int(m.until) - int(w.season)
	var k := 1.75 if rank < 3 else 1.4 if rank < 8 else 1.15 if rank < 15 else 0.92
	k *= 0.55 if left <= 1 else 0.85 if left == 2 else 1.0
	if m.get("listed", false): k *= 0.75
	if float(m.get("mood", 60.0)) < 30.0: k *= 0.85
	return snappedf(maxf(worth(m) * k, 0.05) * 1e6, 5e4)
static func bid(name_: String, fee: float, swap: String = "", buyer := -1) -> Dictionary:
	var b: int = you_club() if buyer < 0 else buyer; var f := find(name_)
	if f.is_empty(): return {ok = false, say = "He has left that club."}
	var i: int = f[0]; var m: Dictionary = f[1]; var given := 0.0
	if window() == "" : return {ok = false, say = "The window is closed. He can only move when it opens."}
	if m.has("loan"): return {ok = false, say = "He is only on loan there."}
	if fee > float(w.clubs[b].cash): return {ok = false, say = "We cannot pay that. We have %s." % money(w.clubs[b].cash)}
	if w.clubs[i].men.size() <= 18: return {ok = false, say = "%s have too few players to let anybody go." % w.clubs[i].name}
	if swap != "":
		var s := find(swap)
		if s.is_empty() or int(s[0]) != b: return {ok = false, say = "That man is not ours to offer."}
		if s[1].has("loan"): return {ok = false, say = "He is only on loan with us."}
		if -fee > float(w.clubs[i].cash): return {ok = false, say = "%s cannot pay that much back." % w.clubs[i].name}
		given = worth(s[1]) * 1e6 * (0.95 if float(s[1].all) > float(w.clubs[i].power) - 5.0 else 0.55) # worth less to them if he would not play
	var want := ask(m, i); var total := fee + given
	if total > want * 1.15 and given > want and fee > -given + want: return {ok = true, say = "%s accept at once: he is worth more. You could ask for up to %s back." % [w.clubs[i].name, money(given - want)], want = want}
	if total >= want: return {ok = true, say = "%s accept." % w.clubs[i].name, want = want}
	if total >= want * 0.72: return {ok = false, say = "%s want %s%s." % [w.clubs[i].name, money(maxf(want - given, 0.0)), " on top of him" if swap != "" else ""], want = want - given}
	return {ok = false, say = "%s will not discuss that." % w.clubs[i].name, want = -1.0}
static func terms(m: Dictionary, wage: float, years: int, i := -1) -> Dictionary:
	var c: Dictionary = w.clubs[you_club() if i < 0 else i]; var f := find(m.name); var from: Dictionary = w.clubs[f[0]] if not f.is_empty() else {}; var want := float(wage_for(m)) * (1.15 if not from.is_empty() and from != c else 1.0)
	want = maxf(want, float(m.get("wage", 0)) * (1.08 if m.age < 31 else 0.9)); var step := float(c.power) - float(m.all)
	if step < -9.0 and m.age < 32: return {ok = false, say = "He wants to play at a higher level.", want = -1.0}
	want *= 1.0 + clampf(-step * 0.03, -0.1, 0.35)
	if years > 5: return {ok = false, say = "Five years is the longest contract the rules allow.", want = want}
	if m.age >= 32 and years > 2: return {ok = false, say = "At %d he is offered two years at most." % m.age, want = want}
	if wage >= want: return {ok = true, say = "He agrees.", want = want}
	return {ok = false, say = "He asks for %s a week." % money(snappedf(want, 100.0)), want = snappedf(want, 100.0)}
static func move(name_: String, to: int, fee: float, wage: float, years: int, swap := "") -> void:
	squad(to); var f := find(name_); var m: Dictionary
	if f.is_empty():
		for x: Dictionary in w.free: if x.name == name_: m = x
		if m.is_empty(): return
		w.free.erase(m)
	else: m = f[1]; w.clubs[f[0]].men.erase(m); w.clubs[f[0]].cash += fee; _number(w.clubs[f[0]])
	w.clubs[to].cash -= fee; m.wage = wage; m.until = int(w.season) + years; m.num = 0; m.erase("listed"); m.mood = 72.0; w.clubs[to].men.append(m); _number(w.clubs[to]); _byname[name_] = [to, m]
	if swap != "" and not f.is_empty(): var s := find(swap); w.clubs[to].men.erase(s[1]); s[1].num = 0; s[1].until = int(w.season) + 3; w.clubs[f[0]].men.append(s[1]); _number(w.clubs[f[0]]); _byname[swap] = [f[0], s[1]]
	w.log.push_front([date_text(-1, true), name_, w.clubs[f[0]].name if not f.is_empty() else "Free agent", w.clubs[to].name, fee, swap]); if w.log.size() > 200: w.log.resize(200)
	if fee > 4e7 or to == you_club() or not f.is_empty() and int(f[0]) == you_club(): news("transfer", "%s join%s %s" % [name_, "s", w.clubs[to].name], ("%s from %s" % [money(fee), w.clubs[f[0]].name] if fee > 0 else "No fee was paid") + (", with %s going the other way." % swap if swap != "" else "."), to, m); if to == you_club() and m.all >= float(w.clubs[to].power): w.media.append({kind = "unveil", man = name_, day = int(w.day)})
## On loan until the end of the season: he plays there, and his own club keeps him.
static func loan(name_: String, to: int) -> bool:
	squad(to); var f := find(name_)
	if f.is_empty() or window() == "" or f[1].has("loan") or f[1].get("yours", false) or w.clubs[f[0]].men.size() <= 18 or w.clubs[to].men.size() >= 29 or int(f[0]) == to: return false
	var m: Dictionary = f[1]; var a: Dictionary = w.clubs[f[0]]; a.men.erase(m); m.loan = int(f[0]); m.num = 0; m.erase("listed"); w.clubs[to].men.append(m); _number(w.clubs[to]); _byname[name_] = [to, m]
	w.log.push_front([date_text(-1, true), name_, a.name, w.clubs[to].name, 0.0, "on loan"]); if w.log.size() > 200: w.log.resize(200)
	if to == you_club() or int(f[0]) == you_club(): news("transfer", "%s joins %s on loan" % [name_, w.clubs[to].name], "He goes back to %s in June." % a.name, to, m)
	return true
static func loan_to(m: Dictionary) -> int: ## a club where he would play
	var best := -1; var d := 99.0; var at := you_club()
	for i in w.clubs.size():
		var c: Dictionary = w.clubs[i]; var v := absf(float(c.power) - float(m.all) + 1.0) + rng.randf() * 2.0
		if i != at and not c.men.is_empty() and c.men.size() < 27 and v < d: d = v; best = i
	return best if d < 6.0 else -1
static func may_borrow(m: Dictionary) -> String: ## "" when his club lets him go for a season
	var f := find(m.name); if f.is_empty() or m.has("loan"): return "He cannot be borrowed."
	if window() == "": return "The window is closed."
	var c: Dictionary = w.clubs[f[0]]; var better: int = c.men.filter(func(x: Dictionary) -> bool: return x.all > m.all).size()
	if better < 13 or c.men.size() <= 20: return "%s need him themselves." % c.name
	return "He would rather stay and fight for his place." if float(mine().power) < float(m.all) - 9.0 else "" if mine().men.size() < 29 else "Our squad is full."
static func _loans_home() -> void:
	for i in w.clubs.size():
		for m: Dictionary in w.clubs[i].men.filter(func(x: Dictionary) -> bool: return x.has("loan")): var to: int = m.loan; m.erase("loan"); w.clubs[i].men.erase(m); m.num = 0; w.clubs[to].men.append(m); _byname[m.name] = [to, m]
static func _small_market() -> void:
	if you_club() >= 0 and w.you.kind == "coach": # men you put up for sale are shown around
		for m: Dictionary in mine().men:
			if not m.get("listed", false) or m.has("loan") or rng.randf() > 0.09: continue
			var fee := ask(m, you_club()) * rng.randf_range(0.7, 1.08); var near: Array = range(w.clubs.size()).filter(func(i: int) -> bool: var c: Dictionary = w.clubs[i]; return i != you_club() and not c.men.is_empty() and c.men.size() < 28 and float(c.cash) > fee and float(c.power) > float(m.all) - 9.0 and float(c.power) < float(m.all) + 7.0)
			if not near.is_empty(): _offer_for(m, _one(near), fee)
	w.free.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.all > y.all)
	for m: Dictionary in w.free.slice(0, 40): # free men find a club: the better, the sooner
		if m.get("yours", false) or rng.randf() > 0.12: continue
		var near: Array = range(w.clubs.size()).filter(func(i: int) -> bool: var c: Dictionary = w.clubs[i]; return i != you_club() and not c.men.is_empty() and c.men.size() < 27 and float(c.power) > float(m.all) - 7.0 - (6.0 if m.all > 78 else 0.0) and float(c.power) < float(m.all) + 5.0)
		if not near.is_empty(): move(m.name, _one(near), 0.0, float(wage_for(m)), 1 + rng.randi() % 3)
	for k in 6: # boys go where they can play
		var i: int = rng.randi() % w.clubs.size(); var c: Dictionary = w.clubs[i]; if i == you_club() or c.men.size() < 24: continue
		var m: Dictionary = _one(c.men)
		if m.age <= 22 and float(m.all) < float(c.power) - 5.0 and not m.has("loan") and m.pos != "GK": var to := loan_to(m); if to >= 0 and to != i: loan(m.name, to)
static func _market() -> void:
	_small_market()
	for k in 34:
		var b: int = rng.randi() % w.clubs.size(); var c: Dictionary = w.clubs[b]
		if b == you_club() or c.men.is_empty() or c.men.size() > 27: continue
		var posts: Array = Fixture.FORMS[c.plays]; var xi: Array = Fixture.pick(c.men, c.plays).slice(0, 11); var weak := 1; var low := 99.0
		for q in 11: var v := Fixture.suits(xi[q], posts[q][3]) + rng.randf_range(-3, 3); if v < low: low = v; weak = q
		var pos: String = posts[weak][3]; var best: Array = []; var top := low + 0.5
		for n in 150:
			var i: int = rng.randi() % w.clubs.size(); var s: Dictionary = w.clubs[i]
			if i == b or s.men.size() <= 20: continue
			var m: Dictionary = _one(s.men)
			if m.pos != pos or m.all <= top or m.all > float(c.power) + 7.0 or m.get("yours", false) or m.has("loan") or ask(m, i) > float(c.cash) * 0.6: continue
			top = m.all; best = [m, i]
		if best.is_empty(): continue
		var fee := ask(best[0], best[1])
		if best[1] == you_club(): _offer_for(best[0], b, fee * rng.randf_range(0.75, 1.1))
		elif float(best[0].all) - float(w.clubs[best[1]].power) < 6.0 or rng.randf() < 0.3: move(best[0].name, b, fee, float(wage_for(best[0])) * 1.1, 4)
static func _offer_for(m: Dictionary, b: int, fee: float) -> void:
	if w.offers.any(func(o: Dictionary) -> bool: return o.man == m.name): return
	w.offers.append({man = m.name, club = b, fee = snappedf(fee, 5e4), until = int(w.day) + 7}); news("offer", "%s bid for %s" % [w.clubs[b].name, m.name], "They offer %s. You have a week to answer." % money(fee), b, m)
static func answer(o: Dictionary, yes: bool) -> void:
	w.offers.erase(o); var f := find(o.man)
	if yes and not f.is_empty() and int(f[0]) == you_club(): move(o.man, int(o.club), float(o.fee), float(wage_for(f[1])) * 1.1, 4)
	elif not yes and not f.is_empty() and float(w.clubs[o.club].power) > float(mine().power) + 4.0: f[1].mood = clampf(float(f[1].get("mood", 60.0)) - 10.0, 0.0, 100.0)

# ---- the end of a season: who goes up and down, contracts, birthdays, retirements, and boys from the academy
static func _season_over() -> void:
	_loans_home(); var done := {}
	for land: String in LANDS:
		var l: Dictionary = LANDS[land]; var top: Dictionary = w.comps.filter(func(c: Dictionary) -> bool: return c.name == l.top)[0]; var low: Dictionary = w.comps.filter(func(c: Dictionary) -> bool: return c.name == l.low)[0]; var a := ranking(top); var b := ranking(low); var n: int = l.down
		var up: Array = b.slice(0, 2); var down: Array = a.slice(a.size() - n)
		if l.playoff == "up": up.append(_play_off(b.slice(2, 6))) # third to sixth play for the last place
		elif _paper(a[a.size() - n - 1], b[2]) == b[2]: up.append(b[2]); down.append(a[a.size() - n - 1]) # the club above the drop meets the third from below
		var cup: Dictionary = w.comps.filter(func(c: Dictionary) -> bool: return c.name == l.cup)[0]; var last := a.duplicate()
		if cup.won in a and a.find(cup.won) >= int(l.europe): last.erase(cup.won); last.insert(int(l.europe), cup.won) # the cup winner goes to Europe too
		w.leagues[land].cup = cup.won; var fin: Dictionary = cup.ties[-1]; w.leagues[land].cup_second = int(fin.b) if int(fin.a) == int(cup.won) else int(fin.a)
		w.leagues[land].last = last; _league_done(top, a, l.top, 1); _league_done(low, b, l.low, 2)
		w.leagues[land].tiers = [a.filter(func(i: int) -> bool: return not i in down) + up, _from_below(land, l.lang, b.filter(func(i: int) -> bool: return not i in up), b, 3) + down]
		for i: int in up: if i == you_club(): news("trophy", "%s are up" % w.clubs[i].name, "Next season they play in the %s." % l.top, i); trust(25.0)
		for i: int in down: if i == you_club(): news("board", "%s are down" % w.clubs[i].name, "Next season they play in the %s." % l.low, i); trust(-35.0)
	for land: String in AFRICA: var c: Dictionary = w.comps.filter(func(x: Dictionary) -> bool: return x.name == land + " League")[0]; var a := ranking(c); w.leagues[land].last = a; _league_done(c, a, c.name, 1); w.leagues[land].tiers = [_from_below(land, AFRICA[land], a, a, 3)]
	_awards(); _judged(); w.season += 1; w.free = w.free.filter(func(m: Dictionary) -> bool: return m.age < 35).slice(0, 60)
	for i in w.clubs.size():
		var c: Dictionary = w.clubs[i]
		if c.men.is_empty(): c.power = clampf(float(c.power) + rng.randfn(0.0, 1.0), 46.0, 80.0); continue
		var room := minf(exp((float(c.power) - 60.0) * 0.19) * 1.6e6, 1.3e8)
		if float(c.cash) > room and (i != you_club() or not w.you.get("owner", false)): # owners take profit, grounds and training pitches cost money
			var kept := room + (float(c.cash) - room) * 0.25
			if i == you_club() and w.you.kind == "coach": news("board", "The board take %s out" % money(float(c.cash) - kept), "It pays old loans and the new training pitches. You keep %s for players." % money(kept), i)
			c.cash = kept
		if i != you_club(): c.cash = maxf(float(c.cash), -room * 0.5) # the bank waits no longer than that
		for m: Dictionary in c.men.duplicate():
			if m.age <= 28 and int(m.get("app", 0)) >= 15 and rate(m) > 6.7: m.cap = mini(95, int(m.cap) + rng.randi() % (4 if m.age <= 23 else 3)) # a good season shows there is more in him
			m.age = int(m.age) + 1; m.career = m.get("career", []) + [[int(w.season), c.name, int(m.get("app", 0)), int(m.get("g", 0)), int(m.get("as", 0)), snappedf(float(m.get("rat", 0.0)) / maxf(1.0, float(m.get("app", 0))), 0.01)]]
			if m.has("hurt"): m.hurt = int(m.hurt) - 364; if m.hurt <= 0: m.erase("hurt")
			m.fresh = 100.0
			if m.get("yours", false): continue
			if m.age >= 34 and rng.randf() < 0.14 * (m.age - 32) - (0.2 if m.pos == "GK" else 0.0): 
				c.men.erase(m)
				if m.all > 84 or i == you_club(): news("retire", "%s retires" % m.name, "He was %d." % m.age, i, m)
			elif int(m.until) <= int(w.season):
				if i != you_club() and rng.randf() < 0.78: m.until = int(w.season) + 1 + rng.randi() % 4; m.wage = wage_for(m)
				elif i != you_club() or not m.has("renewed"): c.men.erase(m); w.free.append(m); if i == you_club(): news("contract", "%s leaves for nothing" % m.name, "His contract ran out on 30 June.", i, m)
		_academy(i)
	for i in w.clubs.size(): # nobody starts a season without a team
		var c: Dictionary = w.clubs[i]
		if c.men.is_empty(): continue
		for pos: String in ["GK", "CB", "CB", "RB", "LB", "CM", "CM", "DM", "RW", "LW", "CF"]:
			if c.men.size() < 21 or c.men.filter(func(m: Dictionary) -> bool: return m.pos == pos).is_empty(): c.men.append(person(pos, float(c.power) - rng.randf_range(2, 9), 18 + rng.randi() % 9, c.land)); c.men[-1].wage = wage_for(c.men[-1]); c.men[-1].until = int(w.season) + 3; _byname[c.men[-1].name] = [i, c.men[-1]]
		while c.men.size() > (30 if i == you_club() else 25): var o: Array = c.men.filter(func(m: Dictionary) -> bool: return not m.get("yours", false)); o.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.cap + x.all < y.cap + y.all); c.men.erase(o[0]); w.free.append(o[0])
		_number(c)
	w.start = int(w.start) + 364; if int(Time.get_date_dict_from_unix_time(int(w.start) * 86400).day) < 4: w.start += 7
	_new_season()
## The last `n` of the lowest league we follow go down, and as many come up from the leagues beneath it.
static func _from_below(land: String, lang: String, stay: Array, order: Array, n: int) -> Array:
	var out: Array = order.slice(order.size() - n)
	if you_club() in out: # we do not follow the leagues below: a club above them is refused its licence instead, which does happen
		out.erase(you_club()); var next: int = order[order.size() - n - 1]; out.append(next); news("board", "%s are spared" % mine().name, "They finished in the bottom three, but %s were refused a licence and go down in their place." % w.clubs[next].name, you_club()); trust(-35.0)
	if not w.leagues[land].has("below"): w.leagues[land].below = []
	var bl: Array = w.leagues[land].below; var level := 0.0; for i: int in order.slice(order.size() / 2): level += power(i) / float(order.size() - order.size() / 2)
	while bl.size() < n + 3: bl.append(_invent(land, lang, level - rng.randf_range(1.0, 6.0))); w.clubs[bl[-1]].league = "Lower leagues"; _settle_in(bl[-1])
	var up: Array = bl.duplicate(); up.sort_custom(func(x: int, y: int) -> bool: return float(w.clubs[x].power) > float(w.clubs[y].power)); up = up.slice(0, n)
	for i: int in up: bl.erase(i); squad(i); _settle_in(i); if story and land == mine().get("land", ""): news("trophy", "%s come up" % w.clubs[i].name, "They have not played at this level before." if (w.clubs[i].get("cups", []) as Array).is_empty() else "They are back.", i)
	for i: int in out: bl.append(i); w.clubs[i].league = "Lower leagues"
	return stay.filter(func(i: int) -> bool: return not i in out) + up
static func _academy(i: int) -> void:
	var c: Dictionary = w.clubs[i]; var good := float(c.get("academy", clampf((float(c.power) - 50.0) / 40.0, 0.1, 0.9)))
	for k in 2 + int(rng.randf() < good): var m := person(_one(POSTS), float(c.power) - rng.randf_range(12, 22), 16 + rng.randi() % 2, c.land if rng.randf() < 0.85 else ""); m.cap = roundi(clampf(float(m.all) + rng.randf_range(4, 16) + good * 10.0 * rng.randf(), m.all, 94)); m.wage = 600; m.until = int(w.season) + 3; m.home = true; c.men.append(m); _byname[m.name] = [i, m]; if i == you_club(): news("academy", "%s, %d, joins from the academy" % [m.name, m.age], "%s, rated %d now. The coaches think he could reach %d." % [m.pos, m.all, m.cap], i, m)
static func _paper(a: int, b: int) -> int: return a if rng.randf() < 1.0 / (1.0 + exp(-(power(a) - power(b)) * 0.16)) else b
static func _play_off(q: Array) -> int: return _paper(_paper(q[0], q[3]), _paper(q[1], q[2]))
static func _league_done(c: Dictionary, a: Array, name_: String, tier: int) -> void:
	c.won = a[0]; var n := a.size()
	for k in n: w.clubs[a[k]].cash += (n - k) * exp((float(w.clubs[a[0]].power) - 60.0) * 0.16) * 6e4 / tier
	w.honours.append([int(w.season) + 1, name_, w.clubs[a[0]].name]); w.clubs[a[0]].cups = w.clubs[a[0]].get("cups", []) + ["%s %d" % [name_, int(w.season) + 1]]
	if a[0] == you_club() or tier == 1 and LANDS.has(c.land): news("trophy", "%s win the %s" % [w.clubs[a[0]].name, name_], "They finished %d points clear." % (c.table[a[0]][6] - c.table[a[1]][6]), a[0])
	if a[0] == you_club(): w.media.append({kind = "trophy", title = name_, day = int(w.day)}); trust(30.0)
	if you_club() in a: w.you.finish = a.find(you_club()) + 1

# ---- awards, from what men really did
static func men_of_league(c: Dictionary) -> Array:
	var a: Array = []
	for i: int in c.clubs: for m: Dictionary in w.clubs[i].men: if int(m.get("app", 0)) > 0: a.append([m, i])
	return a
static func scorers(c: Dictionary, key := "lg", n := 10) -> Array: var a := men_of_league(c).filter(func(q: Array) -> bool: return float(q[0].get(key, 0)) > 0.0); a.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0].get(key, 0)) > float(y[0].get(key, 0)) or float(x[0].get(key, 0)) == float(y[0].get(key, 0)) and x[0].app < y[0].app); return a.slice(0, n)
static func rate(m: Dictionary) -> float: return float(m.get("rat", 0.0)) / maxf(1.0, float(m.get("app", 0)))
static func season_mark(m: Dictionary) -> float: return rate(m) * minf(1.0, float(m.get("app", 0)) / 22.0) + float(m.get("g", 0)) * 0.018 + float(m.get("as", 0)) * 0.012 + float(m.all) * 0.012
static func _awards() -> void:
	var out: Array = []; var world: Array = []
	for c: Dictionary in w.comps:
		if c.kind != "league" or c.tier != 0: continue
		var a := men_of_league(c); if a.is_empty(): continue
		a.sort_custom(func(x: Array, y: Array) -> bool: return season_mark(x[0]) > season_mark(y[0])); world += a.slice(0, 3); var g: Array = scorers(c, "lg", 1)[0]; var y := a.filter(func(q: Array) -> bool: return q[0].age <= 21)
		if LANDS.has(c.land) or w.clubs[you_club()].land == c.land if you_club() >= 0 else true:
			out.append([c.name + " Player of the Season", a[0][0].name, w.clubs[a[0][1]].name, a[0][0].look]); out.append([c.name + " Top Scorer", "%s, %d goals" % [g[0].name, g[0].lg], w.clubs[g[1]].name, g[0].look]); if not y.is_empty(): out.append([c.name + " Young Player", y[0][0].name, w.clubs[y[0][1]].name, y[0][0].look])
	world.sort_custom(func(x: Array, y: Array) -> bool: return season_mark(x[0]) > season_mark(y[0])); w.awards = {season = int(w.season) + 1, list = out, world = world.slice(0, 10).map(func(q: Array) -> Array: return [q[0].name, w.clubs[q[1]].name, q[0].look, int(q[0].get("g", 0)), snappedf(rate(q[0]), 0.01)])}
	if not world.is_empty(): news("award", "%s is the World Player of the Year" % world[0][0].name, "%d goals and an average mark of %.2f for %s." % [world[0][0].get("g", 0), rate(world[0][0]), w.clubs[world[0][1]].name], world[0][1], world[0][0])
	w.media.append({kind = "awards", day = 0})

# ---- you: the board, the staff and the job (see career.gd for the player's own story)
static func trust(d: float) -> void: w.you.trust = clampf(float(w.you.get("trust", 60.0)) + d, 0.0, 100.0)
static func _targets() -> void:
	if you_club() < 0: return
	for c: Dictionary in w.comps: # everybody you meet in your league is a real side with men, scorers and injuries
		if c.kind == "league" and you_club() in c.clubs: for i: int in c.clubs: if w.clubs[i].men.is_empty(): squad(i); for m: Dictionary in w.clubs[i].men: m.wage = wage_for(m); m.until = maxi(int(m.until), int(w.season) + 1)
	for c: Dictionary in w.comps:
		if c.kind == "league" and you_club() in c.clubs: var k := _ranked(c.clubs).find(you_club()) + 1; w.you.want = clampi(k + 1, 1, c.clubs.size() - (int(LANDS[c.land].down) if LANDS.has(c.land) else 2)); w.you.league = c.name
static func _board(c: Dictionary, t: Dictionary, s: int) -> void:
	if w.you.kind != "coach": return
	var me_: float = power(you_club()); var foe := power(int(t.b if s == 0 else t.a)); var hope := 1.0 / (1.0 + exp(-(me_ - foe + (2.0 if s == 0 else -2.0)) * 0.13)); var got := 1.0 if winner_side(t) == s else 0.5 if winner_side(t) < 0 else 0.0; var run: String = mine().get("form", ""); var bad := run.length() - run.replace("L", "").length(); trust((got - hope) * (8.5 if c.kind == "league" else 5.0) - (2.5 * (bad - 2) if got == 0.0 and bad > 2 else 0.0) - (1.0 if absi(t.s[0] - t.s[1]) > 2 and got == 0.0 else 0.0)); w.you.played = int(w.you.get("played", 0)) + 1; w.you.wins = int(w.you.get("wins", 0)) + int(got == 1.0)
	if float(w.you.trust) < 12.0 and int(w.you.get("games_here", 0)) > 6: sacked("results")
	w.you.games_here = int(w.you.get("games_here", 0)) + 1
static func winner_side(t: Dictionary) -> int: return -1 if t.s[0] == t.s[1] and not t.has("p") else 0 if t.s[0] > t.s[1] or t.has("p") and t.p[0] > t.p[1] else 1
static func sacked(_why: String) -> void:
	if w.you.get("owner", false): return # it is your own club
	var c := mine(); news("board", "%s dismiss their coach" % c.name, "%s leaves after %d matches." % [w.you.name, int(w.you.get("games_here", 0))], you_club()); c.coach = {name = _coach(c.land), skill = clampi(roundi(float(c.power) + rng.randf_range(-3, 5)), 45, 92), since = int(w.day)}; w.media.append({kind = "sacked", day = int(w.day), club = c.name}); w.you.club = -1; w.you.fame = clampf(float(w.you.get("fame", 40.0)) - 8.0, 0, 100); open_jobs(4)
static func open_jobs(n := 2) -> void:
	w.jobs = w.get("jobs", []); var fame := float(w.you.get("fame", 40.0)); var pool := range(w.clubs.size()).filter(func(i: int) -> bool: return i != you_club() and w.clubs[i].league != "Lower leagues" and licence_for(i) <= int(w.you.get("licence", 1)) and absf(float(w.clubs[i].power) - (52.0 + fame * 0.33)) < 7.0 and not w.jobs.has(i)); _shuffle(pool); w.jobs += pool.slice(0, n); w.jobs = w.jobs.slice(-6)
static func take_job(i: int) -> void:
	squad(i); for m: Dictionary in w.clubs[i].men: if not m.has("wage"): m.wage = wage_for(m)
	w.clubs[i].coach = {name = w.you.name, skill = 66, since = int(w.day)}; w.you.club = i; w.you.trust = 60.0; w.you.games_here = 0; w.jobs = []; _targets(); _hire_basic(); news("job", "%s take on %s" % [w.clubs[i].name, w.you.name], "The new coach meets the press this afternoon.", i); w.media.append({kind = "press", topic = "arrival", day = int(w.day)})
## Coaching licences, our own ladder: which one a club asks for depends on the league it plays in.
const LICENCES := ["No licence", "Community Licence", "National C", "National B", "Continental A", "Continental Pro"]
static func licence_for(i: int) -> int: var c: Dictionary = w.clubs[i]; return 5 if LANDS.has(c.land) and c.league == LANDS[c.land].top else 4 if LANDS.has(c.land) and c.league == LANDS[c.land].low or float(c.power) > 70.0 else 3 if float(c.power) > 62.0 else 2
static func study() -> String:
	var l := int(w.you.get("licence", 1))
	if l >= 5: return "You hold the highest licence."
	if w.you.has("course"): return "You are already on a course. It ends on %s." % date_text(int(w.you.course))
	if int(w.you.get("played", 0)) < l * 12: return "You need %d matches in charge before the next course. You have %d." % [l * 12, int(w.you.get("played", 0))]
	w.you.course = mini(int(w.day) + 60 + l * 30, 363); return "You start the %s course. It ends on %s." % [LICENCES[l + 1], date_text(int(w.you.course))]
const ROLES := {"Assistant": "team", "Fitness coach": "fit", "Keeper coach": "keep", "Attack coach": "attack", "Defence coach": "defend", "Physio": "care", "Chief scout": "eyes", "Academy head": "youth"}
static func _hire_basic() -> void: var c := mine(); c.staff = {}; for r: String in ROLES: c.staff[r] = _helper(float(c.power) - 6.0); _count_staff()
static func _helper(level: float) -> Dictionary: var s := clampi(roundi(level + rng.randfn(0.0, 6.0)), 30, 95); return {name = _coach(_one(LANDS.keys())), skill = s, wage = int(snappedf(180.0 * exp((s - 45.0) * 0.075), 50.0))}
static func staff_market(r: String) -> Array:
	var g := RandomNumberGenerator.new(); g.seed = hash(r + str(int(w.season) * 12 + int(date().month))); var keep := rng; rng = g; var a := [_helper(float(mine().power) - 8.0), _helper(float(mine().power)), _helper(float(mine().power) + 7.0)]; rng = keep; return a
static func hire(r: String, who: Dictionary) -> void:
	var old: Dictionary = mine().staff.get(r, {}); if not old.is_empty(): mine().cash -= float(old.wage) * 12.0 # the man who leaves is paid three months
	mine().staff[r] = who; _count_staff(); news("staff", "%s joins as %s" % [who.name, r.to_lower()], "He is paid %s a week." % money(who.wage), you_club())
static func fire(r: String) -> void:
	var old: Dictionary = mine().staff.get(r, {}); if old.is_empty(): return
	mine().cash -= float(old.wage) * 12.0; mine().staff.erase(r); _count_staff()
static func _count_staff() -> void:
	var c := mine(); var t := 0.0; var a := 0.0
	for r: String in c.staff: a += float(c.staff[r].wage); if ROLES[r] in ["team", "attack", "defend", "keep"]: t += (float(c.staff[r].skill) - 50.0) * 0.0022
	c.staff_cost = a; c.teach = t; c.academy = clampf((float(c.staff.get("Academy head", {skill = 40}).skill) - 40.0) / 50.0, 0.1, 1.0)
static func _care(i: int) -> float: return clampf(1.35 - float(w.clubs[i].get("staff", {}).get("Physio", {skill = 60}).skill) / 170.0, 0.7, 1.2)
static func _staff_week() -> void:
	if int(w.you.get("course", 999)) <= int(w.day): w.you.erase("course"); w.you.licence = int(w.you.get("licence", 1)) + 1; news("licence", "%s passes the %s" % [w.you.name, LICENCES[w.you.licence]], "Bigger clubs can now call.", you_club())
	w.offers = w.offers.filter(func(o: Dictionary) -> bool: return int(o.until) >= int(w.day))
	if w.you.kind == "coach" and rng.randf() < 0.05 and float(w.you.trust) > 72.0: open_jobs(1); if not w.jobs.is_empty(): news("job", "%s are interested in you" % w.clubs[w.jobs[-1]].name, "See Jobs.", w.jobs[-1])
static func _manager_news() -> void:
	for c: Dictionary in w.comps:
		if c.kind != "league" or c.tier != 0 or c.table.is_empty() or int(c.table[c.clubs[0]][0]) < 8: continue
		var a := ranking(c); var hope := _ranked(c.clubs)
		for k in range(a.size() / 2, a.size()):
			var i: int = a[k]
			if i == you_club() or k - hope.find(i) < 6 or rng.randf() > 0.3: continue
			var q: Dictionary = w.clubs[i]; var old: String = q.coach.name; q.coach = {name = _coach(q.land), skill = clampi(roundi(float(q.power) + rng.randf_range(-4, 6)), 45, 92), since = int(w.day)}; if LANDS.has(q.land) or i == you_club(): news("board", "%s dismiss %s" % [q.name, old], "%d%s in the table was not what they hoped for. %s takes over." % [k + 1, ["th", "st", "nd", "rd"][(k + 1) % 10] if (k + 1) % 10 < 4 and (k + 1) / 10 != 1 else "th", q.coach.name], i)
			if w.you.kind == "coach" and you_club() < 0: open_jobs(1)
static func _judged() -> void:
	if w.you.kind != "coach" or you_club() < 0: return
	var d := int(w.you.get("want", 10)) - int(w.you.get("finish", 10)); trust(d * 4.0); w.you.fame = clampf(float(w.you.get("fame", 40.0)) + d * 1.6 + 2.0, 0.0, 100.0)
	var down := false
	for c: Dictionary in w.comps:
		if c.kind == "league" and you_club() in c.clubs and c.tier == 0 and LANDS.has(c.land): down = int(w.you.get("finish", 1)) > c.clubs.size() - int(LANDS[c.land].down)
	if float(w.you.trust) < 30.0 or down and float(w.you.trust) < 70.0: sacked("season")

# ---- hooks filled by career.gd: the press, the paparazzi, your own player's story, the national teams
static var story: GDScript
static func _match_news(c: Dictionary, t: Dictionary, r: Dictionary) -> void: if story: story.match_news(c, t, r)
static func _eve(c: Dictionary, t: Dictionary) -> void: if story: story.eve(c, t)
static func _calls(t: Dictionary) -> void: if story: story.day(t)
static func _nation_match(c: Dictionary, t: Dictionary) -> void: if story: story.nation_match(c, t)
static func _world_round(c: Dictionary, through: Array) -> void: if story: story.world_round(c, through)

# ---- keeping it
static func save() -> void: var f := FileAccess.open_compressed(FILE, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD); if f: f.store_var(w); f.close()
static func has_save() -> bool: return FileAccess.file_exists(FILE)
static func restore() -> bool:
	var f := FileAccess.open_compressed(FILE, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null: return false
	var v: Variant = f.get_var(); if not v is Dictionary or v.get("v", 0) != 1: return false
	w = v; _names = {}; _byname = {}; rng.randomize()
	for c: Dictionary in w.clubs: for m: Dictionary in c.men: _enrol(m); _byname[m.name] = [int(c.id), m]
	_index(); return true
