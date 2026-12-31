class_name Career extends RefCounted
## The career of one man: he is made by his owner, begins at a small street club and is one player in every match. He learns what he does, the coach trusts him or leaves him on the bench, and at the end of a season better clubs may ask for him. In the last division he is a professional. All names are made up.
const FACES := [1, 2, 3, 4, 6, 7, 9, 10, 12, 14, 16, 18, 20, 21]
const KEEPERS := [0, 5, 8, 19]
const PLACES := ["DEFENCE", "MIDFIELD", "ATTACK"]
const CALLED := ["ZIGGY", "TANGO", "PEPPER", "NOVA", "BISCUIT", "TURBO", "MANGO", "SHADOW", "KITE", "DYNAMO", "COCOA", "FALCON", "JAZZ", "PIXEL", "RIO GRANDE", "THUNDER"]
const MATES := ["ABARO", "BENTU", "CORVIN", "DALEKO", "EMBAR", "FENNICK", "GORUBA", "HALVEN", "IKANDO", "JORVIK", "KASEMBE", "LUNARDO", "MOTTAR", "NYLAND", "OSUNDE", "PELLARO", "QUARSH", "RENDELO", "SITALI", "TORVALE", "UMBEKI", "VANTOR"]
const BEGIN := [[72, 66, 70, 69, 76], [71, 68, 75, 73, 67], [75, 74, 67, 71, 67]] ## what he can do on the first day, by place: pace, shooting, passing, control, strength
const TOP := 97
const A_MATCH := 2
const SHARE := [1.2, 1.0, 0.9, 0.7, 0.35] ## one man under the thumb does much of some things
const NEED := [0.0, 75.0, 82.0, 88.0] ## how good he has to be for each division to ask for him
const PAY := [1, 2, 3, 5] ## stars for each match
const BENCH := 40.0 ## trusted less than this he comes on at half time
const TASKS := {"passes": ["Play %d good passes", [11, 12, 10]], "won": ["Win the ball %d times", [15, 13, 12]], "goals": ["Score %d goal", [1, 1, 1]], "assists": ["Set up %d goal", [1, 1, 1]], "shots": ["Shoot %d times", [3, 4, 4]]}
var main
var on := false
var name_ := ""
var face := 4
var place := 2 ## 1 defence, 2 midfield, 3 attack
var can := [] ## what he can do, the part behind the dot is the way to the next point
var division := 0
var club := 0 ## the place of his club in League.TEAMS[division]
var trust := 45.0
var season := 1
var round_ := 0
var rows := [] ## his club first: [won, drawn, lost, scored, let in]
var task := "passes"
var now := {} ## this season: matches, goals, assists, sum of the marks
var all := {} ## and the whole career, with titles and awards
var past := [] ## a line for each season
var ended := false
var offers := [] ## [division, club]
var said := ""
var mark := 0.0 ## for the last match
var learnt := []
var one := true
var dice := RandomNumberGenerator.new()

func _init(m) -> void: main = m; dice.randomize(); fetch()
static func none() -> Dictionary: return {"matches": 0, "goals": 0, "assists": 0, "marks": 0.0, "titles": 0, "awards": 0}
func begin(who: String, f: int, p: int) -> void:
	on = true; name_ = who; face = f; place = p; can = BEGIN[p - 1].map(func(v): return float(v)); division = 0; club = dice.randi() % 5; trust = 45.0; season = 1; all = none(); past = []; offers = []; said = "Welcome to %s. Show what you can do." % League.TEAMS[0][club].capitalize(); mark = 0.0; learnt = []; _fresh(); main.league.store()
func _fresh() -> void:
	rows = []; round_ = 0; ended = false; now = none(); offers = []
	for i in 6: rows.append([0, 0, 0, 0, 0])
	_ask()
func quit() -> void: on = false; main.league.store()

# --- who plays whom. 0 = his club, 1 to 5 the others; the sixth team of each division is the owner's own
func _is(i: int) -> int: return club if i == 0 else range(6).filter(func(k): return k != club)[i - 1]
func name_of(i: int) -> String: var k := _is(i); return League.YOU if k == 5 else League.TEAMS[division][k]
func colours(i: int) -> Array:
	var k := _is(i); if k < 5: return League.SHIRTS[k]
	var c: Array = Club.KITS.BLUE; return c if Club._off(c[0], shirt()) > 0.28 else Club.KITS.WHITE
func level(i: int) -> float: return clampf(League.EASY[division] + 0.05 * (_is(i) % 5 - 2), 0.0, 2.0)
func rival() -> int: return main.league.pairs(round_)[0][1]
func foe() -> Dictionary: var i := rival(); var c := colours(i); return {"name": name_of(i), "shirt": c[0], "shorts": c[1], "level": level(i)}
func title() -> String: return League.DIVISIONS[division]
func when_() -> String: return "MATCH %d OF 5" % (round_ + 1)
func ground_() -> String: return Place.COURTS[(division + round_ + 1) % Place.COURTS.size()]
func shirt() -> Color: return League.SHIRTS[club][0]
func kit() -> Dictionary: return Kit.club(name_of(0), League.SHIRTS[club][0], League.SHIRTS[club][1])
func points(i: int) -> int: return rows[i][0] * 3 + rows[i][1]
func order() -> Array:
	var o := range(6); o.sort_custom(func(a, b):
		var x := [points(a), rows[a][3] - rows[a][4], rows[a][3]]; var y := [points(b), rows[b][3] - rows[b][4], rows[b][3]]; return x > y if x != y else a < b)
	return o
func skill() -> int:
	var s := 0.0; for v in can: s += int(v + 0.0001)
	return roundi(s / 5.0)
func able() -> Array: return can.map(func(v): return int(v + 0.0001))

# --- his team
## The four, goalkeeper first: [face, name, what he can do].
func four() -> Array:
	var d := RandomNumberGenerator.new(); d.seed = hash(League.TEAMS[division][club]); var left := FACES.filter(func(k): return k != face); var names := MATES.duplicate(); var o := []; var good := 75 + division * 6
	for i in 4:
		if i == place: o.append([face, name_, able()]); continue
		var k: int = KEEPERS[d.randi() % 4] if i == 0 else left.pop_at(d.randi() % left.size()); var n: String = names.pop_at(d.randi() % names.size()); var c := []; for q in (4 if i == 0 else 5): c.append(clampi(good + d.randi_range(-4, 4), 60, 97))
		o.append([k, n, c])
	return o
func field(men: Array) -> void:
	var t := four(); for i in 4: main.club.wear(men[i], i, t[i][0], t[i][2], kit())
func called(k: int) -> String:
	for q in four(): if q[0] == k: return q[1]
	return name_
func team_skill() -> int:
	var s := 0.0
	for q in four(): for v in q[2]: s += v / float(q[2].size())
	return roundi(s / 4.0)

# --- the coach
func starts() -> bool: return trust >= BENCH
func _ask() -> void: var k := TASKS.keys().filter(func(q): return q != task and not (place == 1 and q == "goals")); task = k[dice.randi() % k.size()]
func asks() -> String: return TASKS[task][0] % need()
func need() -> int: return ceili(TASKS[task][1][place - 1] * (1.0 if starts() else 0.5))
## On the bench: what the score is when he comes on.
func before() -> Array: var by := level(0) - level(rival()); return [mini(main.league._lot(by), 3), mini(main.league._lot(-by), 3)]
static func rate(m: Dictionary, mine: int, theirs: int, back: bool, part: float) -> float:
	var v: float = m.goals * 1.0 + m.assists * 0.8 + m.shots * 0.06 + (m.passes - 9.0 * part) * 0.08 + (m.won - 12.0 * part) * 0.08 - (m.lost - 8.0 * part) * 0.07; if back and theirs == 0: v += 0.5 # 9 passes, 12 balls won and 8 lost are an ordinary match (tools/career_play.gd)
	return clampf(6.0 + v + (0.4 if mine > theirs else -0.4 if mine < theirs else 0.0), 3.0, 10.0)

## The whistle: what he has learnt, and his mark. part: 1 = the whole match, less if he came on later.
func played(m: Dictionary, did: Array, mine: int, theirs: int, part: float, hard: float) -> void:
	if ended or round_ > 4: return
	learnt = []; mark = snappedf(rate(m, mine, theirs, place == 1, part), 0.1)
	for i in mini(5, did.size()):
		var was := int(can[i] + 0.0001); can[i] = minf(can[i] + minf(did[i] * SHARE[i] * (0.6 + 0.4 * hard) * clampf((mark - 4.0) / 3.0, 0.2, 1.3) / (0.9 + 0.12 * maxf(can[i] - BEGIN[place - 1][i], 0.0)), A_MATCH), TOP); if int(can[i] + 0.0001) > was: learnt.append([i, int(can[i] + 0.0001) - was])
	var done: bool = m[task] >= need(); trust = clampf(trust + (mark - 6.3) * 7.0 + (5.0 if done else -2.0), 0.0, 100.0); var got: int = PAY[division] + int(done); main.league.stars += got
	for q in [now, all]: q.matches += 1; q.goals += m.goals; q.assists += m.assists; q.marks += mark
	said = "%s\nMark %.1f, %s\n+%d STAR%s" % ["The coach got what he asked for." if done else "The coach wanted more.", mark, "%d goal%s, %d set up" % [m.goals, "" if m.goals == 1 else "s", m.assists], got, "" if got == 1 else "S"]
func finish(mine: int, theirs: int) -> void:
	if ended or round_ > 4: return
	_book(0, rival(), mine, theirs); var p: Array = main.league.pairs(round_)
	for k in [1, 2]: var a: int = p[k][0]; var b: int = p[k][1]; _book(a, b, main.league._lot(level(a) - level(b)), main.league._lot(level(b) - level(a)))
	round_ += 1; _ask(); if round_ == 5: _over()
	main.league.store()
func _book(a: int, b: int, x: int, y: int) -> void:
	for q in [[a, x, y], [b, y, x]]: var r: Array = rows[q[0]]; r[0 if q[1] > q[2] else 1 if q[1] == q[2] else 2] += 1; r[3] += q[1]; r[4] += q[2]
func mean(q: Dictionary) -> float: return q.marks / maxf(q.matches, 1.0)

## The season is over: titles, and who wants him.
func _over() -> void:
	ended = true; var at := order().find(0) + 1; var m := mean(now); if at == 1: all.titles += 1
	if m >= 8.0: all.awards += 1
	past.append([season, League.TEAMS[division][club], at, now.goals, now.assists, snappedf(m, 0.1)]); if past.size() > 12: past.pop_front()
	var worth := skill() + clampf((m - 6.5) * 3.0, -4.0, 5.0); offers = []; var up := 0
	for d in 4: if worth >= NEED[d]: up = d
	up = mini(up, division + 1) if m >= 6.3 else mini(up, division); if up < division and not kept(): up = maxi(division - 1, 0)
	elif up < division: up = division
	var from := range(5).filter(func(k): return up != division or k != club)
	for n in (2 if up > division or not kept() else 1): offers.append([up, from.pop_at(dice.randi() % from.size())])
func kept() -> bool: return trust >= 15.0 ## or his club lets him go
## n = one of the offers, -1 = he stays.
func sign_(n: int) -> void:
	if not ended or n < 0 and not kept() or n >= offers.size(): return
	if n >= 0: division = offers[n][0]; club = offers[n][1]; trust = 45.0; said = "Welcome to %s." % str(League.TEAMS[division][club]).capitalize()
	else: said = "Another year at %s." % str(League.TEAMS[division][club]).capitalize()
	if n >= 0 and division == 3 and not all.get("pro", false): all.pro = true; said += " You are a professional now."
	season += 1; mark = 0.0; learnt = []; _fresh(); main.league.store()

func open() -> void: main.menu.open("career")
func line() -> String: return "From street to pro" if not on else "%s  ·  skill %d" % [name_.capitalize(), skill()]

const KEEPS := ["on", "name_", "face", "place", "can", "division", "club", "trust", "season", "round_", "rows", "task", "now", "all", "past", "ended", "offers", "said", "mark"]
func write(c: ConfigFile) -> void:
	for k in KEEPS: c.set_value("career", k, get(k))
func fetch() -> void:
	var c := ConfigFile.new(); var f: String = main.league.file; if f == "" or c.load(f) != OK or not c.has_section("career"): return
	var v := {}
	for k in KEEPS:
		if not c.has_section_key("career", k): return
		v[k] = c.get_value("career", k, null); if typeof(v[k]) != typeof(get(k)): return
	var num := func(n) -> bool: return (n is int or n is float) and n >= 0
	if not (v.on and v.name_ != "" and v.name_.length() < 20 and v.face in FACES and v.place in [1, 2, 3] and v.can.size() == 5 and v.can.all(func(n): return n is float and n >= 40.0 and n <= TOP) and v.division in range(4) and v.club in range(5) and v.trust >= 0.0 and v.trust <= 100.0 and v.season > 0 and v.round_ in range(6) and v.ended == (v.round_ == 5) and TASKS.has(v.task)): return
	if not (v.rows.size() == 6 and v.rows.all(func(r): return r is Array and r.size() == 5 and r.all(func(n): return n is int)) and [v.now, v.all].all(func(q): return q.has_all(none().keys()) and none().keys().all(func(k): return num.call(q[k])))): return
	if not (v.offers.all(func(o): return o is Array and o.size() == 2 and o[0] in range(4) and o[1] in range(5)) and v.past.all(func(q): return q is Array and q.size() == 6)): return
	for k in KEEPS: set(k, v[k])
