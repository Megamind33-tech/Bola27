class_name Manager extends Season
## The owner runs a club: eight to ten men who tire, learn and grow old, a market, the club's money (it is only ever earned by playing), a board that wants something. The game plays both teams; he stands at the line and tells his men how.
const CALLED := ["COACH BARO", "COACH LINDE", "COACH OKORO", "COACH VEGA", "COACH MIRA", "COACH STONE", "COACH ADANU", "COACH REY"]
const ORDERS := {"style": ["HOLD BACK", "BALANCED", "ATTACK"], "press": ["DROP OFF", "NORMAL", "PRESS HIGH"], "ball": ["SHORT", "MIXED", "DIRECT"]}
const WORK := ["BALANCED", "ATTACK", "DEFENCE", "REST"] ## the week's training
const MOST := 10
const LEAST := 6
const WANTS := [3, 3, 4, 4] ## the place the board asks for in the first season, by division
const SPOTS := ["KEEPER", "DEFENCE", "MIDFIELD", "ATTACK"]
var on := false
var one := true
var name_ := ""
var home := [] ## [name, shirt, shorts]: his club keeps them when it goes up
var squad := [] ## of men: see _man
var plays := [] ## the faces of the four who start, goalkeeper first
var market := []
var money := 0
var trust := 50.0
var wants := 3
var plan := {"style": 1, "press": 1, "ball": 1}
var work := 0
var said := ""
var offers := []
var all := {}
var past := []
var gone := false ## the board has had enough of him
var goals := {} ## in this match: face -> goals

func _init(m) -> void: main = m; dice.randomize(); fetch()
static func none() -> Dictionary: return {"matches": 0, "won": 0, "titles": 0, "bought": 0}
func begin(who: String, c: int) -> void:
	on = true; name_ = who; division = 0; season = 1; all = none(); past = []; _take(c); main.league.store()
func quit() -> void: on = false; main.league.store()
## He takes over a club of this division.
func _take(c: int) -> void:
	club = c; home = [League.TEAMS[division][c], League.SHIRTS[c][0], League.SHIRTS[c][1]]; squad = []; market = []; plays = []; gone = false; offers = []; trust = 50.0; money = 30 + 30 * division; wants = WANTS[division]; plan = {"style": 1, "press": 1, "ball": 1}; work = 0
	for spot in [0, 0, 1, 1, 2, 2, 3, 3]: squad.append(_man(spot, 73 + 6 * division))
	_best(); _rows(); _market(); said = "The board wants %s or better." % TH[wants - 1]
const TH := ["1st", "2nd", "3rd", "4th", "5th", "6th"]
func own() -> String: return home[0]
func shirt() -> Color: return home[1]
func kit() -> Dictionary: return Kit.club(home[0], home[1], home[2])

# --- his men
## A man nobody in the club or on the market looks like: face, name, place, what he can do, years, how fresh he is, matches, goals.
func _man(spot: int, good: int) -> Dictionary:
	var used := (squad + market).map(func(q): return q.face); var left := (Career.KEEPERS if spot == 0 else Career.FACES).filter(func(k): return k not in used)
	if left.is_empty(): return {}
	var names := (squad + market).map(func(q): return q.name); var free := Career.MATES.filter(func(n): return n not in names); var c := []
	for i in (4 if spot == 0 else 5): c.append(float(clampi(good + dice.randi_range(-5, 5) + (4 if i == [9, 4, 2, 1][spot] else 0), 55, 96)))
	return {"face": left[dice.randi() % left.size()], "name": free[dice.randi() % free.size()], "spot": spot, "can": c, "age": dice.randi_range(17, 33), "fresh": 1.0, "played": 0, "goals": 0}
func of(face: int) -> Dictionary:
	for q in squad: if q.face == face: return q
	return {}
static func worth(q: Dictionary) -> int: return roundi(q.can.reduce(func(a, b): return a + b, 0.0) / q.can.size())
## How good he is today in that place: tired men, and men out of their place, are worth less.
static func today(q: Dictionary, spot: int) -> float: return worth(q) * (0.86 + 0.14 * q.fresh) - (0.0 if q.spot == spot else 30.0 if spot == 0 or q.spot == 0 else 3.0 * absi(q.spot - spot))
func _best() -> void: # the best four
	plays = []
	for spot in 4:
		var top: Dictionary = {}
		for q in squad: if q.face not in plays and (top.is_empty() or today(q, spot) > today(top, spot)): top = q
		plays.append(top.face)
func put(face: int, spot: int) -> String: ## he plays there; who stood there takes his place, or sits down
	var q := of(face); if q.is_empty() or (q.spot == 0) != (spot == 0): return "ONLY A KEEPER CAN KEEP GOAL" if spot == 0 else "A KEEPER STAYS IN GOAL"
	var at := plays.find(face); if at >= 0: plays[at] = plays[spot]
	plays[spot] = face; return ""
func four() -> Array: return range(4).map(func(i): var q := of(plays[i]); return [q.face, q.name, now_(q, i)])
## What he can do today, for the match.
static func now_(q: Dictionary, spot: int) -> Array: var k := (0.9 + 0.1 * float(q.fresh)) * (1.0 if q.spot == spot else 0.97); return q.can.map(func(v): return v * k)
func field(men: Array) -> void:
	for i in 4:
		var q := of(plays[i]); main.club.wear(men[i], i, q.face, now_(q, i), kit()); var g := more(); men[i].mind.skill = lerpf(0.5, 1.0, g); men[i].mind.keen = lerpf(0.5, 1.0, g); if i: men[i].mind.best *= 0.92 + 0.08 * q.fresh
func called(k: int) -> String: var q := of(k); return q.name if q else ""
func strength() -> float: return range(4).reduce(func(a, i): return a + today(of(plays[i]), i), 0.0) / 4.0
func team_skill() -> int: return roundi(strength())
## His four on the scale of the others: 0.95 in the street, 1.7 among the professionals.
func as_level() -> float: return clampf(0.95 + (strength() - 75.0) / 6.0 * 0.25, 0.5, 2.0)
func more() -> float: return clampf(as_level() - 1.0, 0.0, 1.0)
func foe() -> Dictionary: # no two men on the court look the same
	var f := super.foe(); var d := RandomNumberGenerator.new(); d.seed = hash(f.name) + season; var mine := squad.map(func(q): return q.face); var fs := []
	for i in 4: var left := (Career.KEEPERS if i == 0 else Career.FACES).filter(func(k): return k not in mine and k not in fs); fs.append(left[d.randi() % left.size()] if left else Menu.RIVALS[i])
	f.faces = fs; return f

# --- the match
func tick(dt: float) -> void: # those who play get tired: pressing high costs most
	for k in plays: var q := of(k); q.fresh = maxf(q.fresh - dt * 0.00115 * [0.8, 1.0, 1.35][plan.press] * (0.5 if q.spot == 0 else 1.0) * (1.0 + maxf(q.age - 29, 0) * 0.05), 0.0)
func goal(face: int) -> void: goals[face] = goals.get(face, 0) + 1
func played(did: Dictionary, mine: int, theirs: int) -> void: # what they have learnt from it
	if ended or round_ > 4: return
	for k in did:
		var q := of(k); if q.is_empty(): continue
		for i in q.can.size(): q.can[i] = minf(q.can[i] + minf(did[k][i] * 0.35 * _young(q), 1.0), Career.TOP)
	for k in plays: of(k).played += 1
	for k in goals: var q := of(k); if q: q.goals += goals[k]
	goals = {}
static func _young(q: Dictionary) -> float: return clampf((31.0 - q.age) / 9.0, 0.1, 1.2)
## Without watching: by how good both are, and by how he lets them play.
func lot() -> Array:
	var by: float = as_level() - level(rival()); var up: float = (int(plan.style) - 1) * 0.09; var a: int = main.league._lot(by + up); var b: int = main.league._lot(-by + up); goals = {}
	for i in a: goal(plays[[1, 2, 2, 3, 3, 3][dice.randi() % 6]])
	tick(300.0); played({}, a, b); finish(a, b); return [a, b]
func finish(mine: int, theirs: int) -> void:
	if ended or round_ > 4: return
	var who := name_of(rival()).capitalize(); var by: float = level(rival()) - as_level(); _round(mine, theirs); all.matches += 1; all.won += int(mine > theirs); var got: int = 4 * (division + 1) + (6 if mine > theirs else 2 if mine == theirs else 0) * (division + 1); money += got
	trust = clampf(trust + (7.0 + 10.0 * maxf(by, 0.0) if mine > theirs else 0.5 if mine == theirs else -8.0 + 10.0 * clampf(by, 0.0, 0.5)), 0.0, 100.0)
	said = "%s %s, %d - %d. The club earns %d coins." % ["You beat" if mine > theirs else "You drew with" if mine == theirs else "You lost to", who, mine, theirs, got]; _week(); if round_ == 5: _over()
	main.league.store()
func _week() -> void: # between two matches
	for q in squad:
		q.fresh = minf(q.fresh + (0.45 if work == 3 else 0.28), 1.0)
		if work == 3: continue
		for n in 2: var i: int = [range(q.can.size()), [1, 2], [0, 4]][work][dice.randi() % [q.can.size(), 2, 2][work]] if q.spot else dice.randi() % 4; q.can[i] = minf(q.can[i] + 0.32 * _young(q), Career.TOP)
	_market()
func _over() -> void:
	ended = true; var at := order().find(0) + 1; if at == 1: all.titles += 1; money += 30 * (division + 1)
	trust = clampf(trust + (12.0 if at <= wants else -14.0), 0.0, 100.0); gone = trust < 15.0; offers = []; past.append([season, own(), division, at]); if past.size() > 12: past.pop_front()
	var up := mini(division + 1, 3) if at <= 2 and not gone else division if not gone else maxi(division - 1, 0); var from := range(5).filter(func(k): return up != division or k != club)
	if gone or at <= 2 and trust > 60.0: for n in 2: offers.append([up, from.pop_at(dice.randi() % from.size())])
func move() -> int: var at := order().find(0) + 1; return 1 if at == 1 and division < 3 else -1 if at == 6 and division > 0 else 0 ## his club goes up, or down
## n = one of the offers, -1 = he stays and his club starts the next season.
func sign_(n: int) -> void:
	if not ended or n >= offers.size() or n < 0 and gone: return
	season += 1
	if n >= 0: var o: Array = offers[n]; division = o[0]; _take(o[1]); main.league.store(); return
	division += move(); wants = clampi(mini(order().find(0) + 1, WANTS[division]), 1, 4) if move() == 0 else WANTS[division]
	for q in squad: # a year older
		q.age += 1; q.fresh = 1.0; if q.age > 31: for i in q.can.size(): q.can[i] = maxf(q.can[i] - 0.5 * (q.age - 31), 55.0)
	_rows(); offers = []; _market(); _best(); said = "Season %d. The board wants %s or better." % [season, TH[wants - 1]]; main.league.store()

# --- the market, in the club's own coins
static func price(q: Dictionary) -> int: return maxi(roundi(pow(maxf(worth(q) - 62, 1.0), 2.0) / 9.0 * clampf(1.35 - (q.age - 20) * 0.045, 0.45, 1.35)), 4)
func _market() -> void:
	market = []; for spot in [dice.randi() % 4, 1, 2, 3]: var q := _man(spot, 74 + 6 * division + dice.randi_range(-3, 6)); if q: market.append(q)
func buy(face: int) -> String:
	for q in market:
		if q.face != face: continue
		if squad.size() >= MOST: return "THE SQUAD IS FULL: SELL SOMEBODY FIRST"
		if q.spot == 0 and squad.filter(func(k): return k.spot == 0).size() > 2: return "THREE KEEPERS ARE ENOUGH"
		if money < price(q): return "THE CLUB NEEDS %d MORE COINS" % (price(q) - money)
		money -= price(q); market.erase(q); squad.append(q); all.bought += 1; main.league.store(); return ""
	return ""
func back_for(q: Dictionary) -> int: return maxi(roundi(price(q) * 0.7), 2)
func sell(face: int) -> String:
	var q := of(face); if q.is_empty(): return ""
	if squad.size() <= LEAST or squad.filter(func(k): return (k.spot == 0) == (q.spot == 0)).size() <= (1 if q.spot == 0 else 3): return "YOU NEED HIM: THE SQUAD IS TOO SMALL"
	money += back_for(q); squad.erase(q); if face in plays: _best()
	main.league.store(); return ""

func open() -> void: main.menu.open("manager")
func line() -> String: return "Run a club" if not on else "%s  ·  %s" % [own().capitalize(), TH[order().find(0)]]
const KEEPS := ["on", "name_", "home", "division", "club", "season", "round_", "rows", "ended", "squad", "plays", "market", "money", "trust", "wants", "plan", "work", "said", "offers", "all", "past", "gone"]
func write(c: ConfigFile) -> void:
	for k in KEEPS: c.set_value("manager", k, get(k))
static func _sound(q) -> bool: # is this a man?
	return q is Dictionary and q.has_all(["face", "name", "spot", "can", "age", "fresh", "played", "goals"]) and q.spot in range(4) and q.face in (Career.KEEPERS if q.spot == 0 else Career.FACES) and q.name is String and q.can is Array and q.can.size() == (4 if q.spot == 0 else 5) and q.can.all(func(v): return v is float and v >= 40.0 and v <= 99.0) and q.age is int and q.age > 10 and q.fresh is float and q.fresh >= 0.0 and q.fresh <= 1.0 and q.played is int and q.goals is int
func fetch() -> void:
	var c := ConfigFile.new(); var f: String = main.league.file; if f == "" or c.load(f) != OK or not c.has_section("manager"): return
	var v := {}
	for k in KEEPS:
		if not c.has_section_key("manager", k): return
		v[k] = c.get_value("manager", k, null); if typeof(v[k]) != typeof(get(k)): return
	if not (v.on and v.name_ != "" and v.division in range(4) and v.club in range(5) and v.season > 0 and v.round_ in range(6) and v.ended == (v.round_ == 5) and v.money >= 0 and v.wants in range(1, 7) and v.work in range(4) and v.trust >= 0.0 and v.trust <= 100.0): return
	if not (v.home.size() == 3 and v.home[0] is String and v.home[1] is Color and v.home[2] is Color and ORDERS.keys().all(func(k): return v.plan.get(k) in range(3)) and v.squad.size() >= 4 and v.squad.size() <= MOST and v.squad.all(_sound) and v.market.all(_sound)): return
	var fs: Array = v.squad.map(func(q): return q.face); if not (v.plays.size() == 4 and range(4).all(func(i): return v.plays[i] in fs and v.plays.count(v.plays[i]) == 1 and (v.squad[fs.find(v.plays[i])].spot == 0) == (i == 0))): return
	if not (v.rows.size() == 6 and v.rows.all(func(r): return r is Array and r.size() == 5 and r.all(func(n): return n is int)) and none().keys().all(func(k): return v.all.get(k) is int) and v.offers.all(func(o): return o is Array and o.size() == 2 and o[0] in range(4) and o[1] in range(5)) and v.past.all(func(q): return q is Array and q.size() == 4)): return
	for k in KEEPS: set(k, v[k])
