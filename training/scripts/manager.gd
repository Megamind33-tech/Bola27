class_name Manager extends Season
## The owner runs his own club, in his own shirt, from the backyards up through six leagues: eight to ten men who tire, get hurt, learn and grow old, a market to buy and sell on, other clubs that bid for his men, a ground, a training place and a doctor to build. And he plays the matches himself; he can also stand at the line and only give the orders. The money is only ever earned by playing.
const ORDERS := {"style": ["HOLD BACK", "BALANCED", "ATTACK"], "press": ["DROP OFF", "NORMAL", "PRESS HIGH"], "ball": ["SHORT", "MIXED", "DIRECT"]}
const WORK := ["BALANCED", "ATTACK", "DEFENCE", "REST"] ## the week's training
const MOST := 10
const LEAST := 6
const SPOTS := ["KEEPER", "DEFENCE", "MIDFIELD", "ATTACK"]
const TH := ["1st", "2nd", "3rd", "4th", "5th", "6th"]
const WORKS := {"ground": ["THE GROUND", [0, 150, 450, 1200, 3000], "More people, more money at every match"], "school": ["TRAINING GROUND", [0, 200, 600, 1500, 3500], "Your men learn faster, and better ones come to look"], "doctor": ["THE DOCTOR", [0, 120, 400, 1000, 2400], "Fresh again sooner, hurt less often"]}
const PAYS := [14, 24, 40, 65, 105, 170] ## coins a match, by league
var on := false
var one := false ## he leads one man, or the whole team
var watch := false ## he only stands at the line
var squad := [] ## of men: see _man
var plays := [] ## the faces of the four who start, goalkeeper first
var market := []
var bids := [] ## for his men: [face, club, coins]
var money := 0
var trust := 50.0 ## the people of the quarter: the more they like the club, the more of them come
var built := {"ground": 0, "school": 0, "doctor": 0}
var plan := {"style": 1, "press": 1, "ball": 1}
var work := 0
var said := ""
var all := {}
var past := []
var word := false ## he has promised that they win the next one
var boss := 0 ## his own face, when somebody comes to speak to him: nobody else here has it

func _init(m) -> void: main = m; me = "@"; division = 0; dice.randomize(); fetch()
static func none() -> Dictionary: return {"matches": 0, "won": 0, "titles": 0, "bought": 0, "sold": 0}
func begin() -> void:
	on = true; me = "@"; world = Pyramid.fresh(); division = 0; season = 1; all = none(); past = []; squad = []; market = []; bids = []; plays = []; trust = 50.0; money = 120; built = {"ground": 0, "school": 0, "doctor": 0}; plan = {"style": 1, "press": 1, "ball": 1}; work = 0; word = false; boss = 0; main.fives.fit.book.erase("owner")
	for spot in [0, 0, 1, 1, 2, 2, 3, 3]: squad.append(_man(spot, 59))
	_rows(); _best_(); _market(); said = "%s enters the %s." % [own().capitalize(), title().capitalize()]; if main.globe: main.globe.began(self)
	main.league.store()
func quit() -> void:
	on = false; if main.globe: main.globe.quit(self)
	main.league.store()
func shirt() -> Color: return main.club.shirt()

# --- his men
## A man nobody in the club or on the market looks like: face, name, place, what he can do, years, how fresh he is, matches, goals.
func _man(spot: int, good: int) -> Dictionary:
	var used := (squad + market).map(func(q): return q.face) + [boss]; var left := (Career.KEEPERS if spot == 0 else Career.FACES).filter(func(k): return k not in used)
	if left.is_empty(): return {}
	var names := (squad + market).map(func(q): return q.name); var free := Career.MATES.filter(func(n): return n not in names); var c := []
	for i in (4 if spot == 0 else 5): c.append(float(clampi(good + dice.randi_range(-5, 5) + (4 if i == [9, 4, 2, 1][spot] else 0), 42, 96)))
	return {"face": left[dice.randi() % left.size()], "name": free[dice.randi() % free.size()], "spot": spot, "can": c, "age": dice.randi_range(17, 33), "fresh": 1.0, "played": 0, "goals": 0}
func of(face: int) -> Dictionary:
	for q in squad: if q.face == face: return q
	return {}
static func worth(q: Dictionary) -> int: return roundi(q.can.reduce(func(a, b): return a + b, 0.0) / q.can.size())
## How good he is today in that place: tired men, and men out of their place, are worth less.
static func today(q: Dictionary, spot: int) -> float: return worth(q) * (0.86 + 0.14 * q.fresh) - (0.0 if q.spot == spot else 30.0 if spot == 0 or q.spot == 0 else 3.0 * absi(q.spot - spot))
func fit_(q: Dictionary) -> bool: return not main.fives.fit.out_("owner", q.face)
func _best_() -> void: # the best four who can play
	plays = []
	for spot in 4:
		var top: Dictionary = {}
		for q in squad: if q.face not in plays and (top.is_empty() or today(q, spot) - (0.0 if fit_(q) else 200.0) > today(top, spot) - (0.0 if fit_(top) else 200.0)): top = q
		plays.append(top.face)
var waits := false ## somebody has been sent on and is not there yet
func put(face: int, spot: int) -> String: ## he plays there; who stood there takes his place, or sits down
	var q := of(face); if q.is_empty() or (q.spot == 0) != (spot == 0): return "ONLY A KEEPER CAN KEEP GOAL" if spot == 0 else "A KEEPER STAYS IN GOAL"
	if not fit_(q): return "HE CANNOT PLAY: " + main.fives.fit.says("owner", face)
	if main.fives.contest == self and main.fives.fit.off_(face): return "HE WAS SENT OFF"
	if main.fives.contest == self and main.fives.fit.hurts.has(face): return "HE IS HURT"
	var at := plays.find(face); if at >= 0: plays[at] = plays[spot]
	plays[spot] = face; waits = true; return ""
## Before a match: who is hurt or banned is not sent out, if there is anybody else.
func ready_() -> bool: return plays.all(func(k): return fit_(of(k)))
func four() -> Array: return range(4).map(func(i): var q := of(plays[i]); return [q.face, q.name, now_(q, i)])
## What he can do today, for the match.
static func now_(q: Dictionary, spot: int) -> Array: var k := (1.0 if q.spot == spot else 0.97); return q.can.map(func(v): return v * k)
func field(men: Array) -> void:
	for i in 4: stands_in(men[i], i)
func stands_in(r: Runner, i: int) -> void: ## who is to play there takes this body
	var q := of(plays[i]); main.club.wear(r, i, q.face, now_(q, i), kit()); var g := more(); if watch: r.mind.skill = lerpf(0.5, 1.0, g); r.mind.keen *= lerpf(0.5, 1.0, g)
	r.able.wind = q.fresh; r.able.brittle *= [1.0, 0.85, 0.7, 0.55, 0.4][built.doctor]
func called(k: int) -> String: var q := of(k); return q.name if q else ""
func strength() -> float: return range(4).reduce(func(a, i): return a + today(of(plays[i]), i), 0.0) / 4.0
func team_skill() -> int: return roundi(strength())
## His four on the scale of the others.
func as_level() -> float: return Pyramid.as_level(strength())
func more() -> float: return clampf(as_level() - 1.0, 0.0, 1.0)
func foe() -> Dictionary: var f := super.foe(); return Clubs.fill(f, squad.map(func(q): return q.face)) # no two men on the court look the same

# --- the match
## shares: who was on the court, and for how much of the match; scored: who scored how many. Both by face, both from the ledger.
func played(did: Dictionary, mine: int, theirs: int, shares := {}, scored := {}) -> void: # what they have learnt from it: as slowly as anybody else, the young faster than the old
	if ended or round_ >= ROUNDS: return
	var x: float = (1.15 if mine > theirs else 1.0 if mine == theirs else 0.85) * (0.8 + 0.3 * level(rival())) * (1.0 + 0.15 * built.school)
	if shares.is_empty(): for k in plays: shares[k] = 1.0
	for k in shares: var q := of(k); if q: q.played += 1; grow(q.can, did.get(k, []), x * _young(q) * lerpf(0.5, 1.0, shares[k]), Career.TOP)
	for k in scored: var q := of(k); if q: q.goals += scored[k]
func walked(_m: Dictionary, shares: Dictionary, scored: Dictionary) -> void:
	if ended or round_ >= ROUNDS: return
	for k in shares: var q := of(k); if q: q.played += 1
	for k in scored: var q := of(k); if q: q.goals += scored[k]
static func _young(q: Dictionary) -> float: return clampf((32.0 - q.age) / 8.0, 0.1, 1.6)
## Without playing it: by how good both are, and by how he lets them play.
func lot() -> Array:
	if not ready_(): _best_()
	var by: float = as_level() - level(rival()); var up: float = (int(plan.style) - 1) * 0.09; var a: int = main.league._lot(by + up); var b: int = main.league._lot(-by + up); var scored := {}
	for i in a: var who: int = plays[[1, 2, 2, 3, 3, 3][dice.randi() % 6]]; scored[who] = scored.get(who, 0) + 1
	for k in plays: var q := of(k); q.fresh = maxf(q.fresh - [0.34, 0.38, 0.46][plan.press] * (0.5 if q.spot == 0 else 1.0), 0.1)
	main.fives.fit.rest("owner"); played({}, a, b, {}, scored); drawn = {"who": plays.duplicate(), "scored": scored}; finish(a, b); drawn = {}; return [a, b]
var drawn := {} ## of a match that was not played: who was there, and who scored
func crowd() -> int: return roundi([40, 90, 250, 700, 2000, 6000][division] * (0.5 + trust / 100.0) * (1.0 + 0.35 * built.ground))
func finish(mine: int, theirs: int) -> void:
	if ended or round_ >= ROUNDS: return
	var who := name_of(rival()).capitalize(); var by: float = level(rival()) - as_level(); var got: int = roundi(PAYS[division] * (1.0 + (0.9 if mine > theirs else 0.3 if mine == theirs else 0.0)) * (0.7 + 0.6 * trust / 100.0) * (1.0 + 0.3 * built.ground)); _round(mine, theirs); all.matches += 1; all.won += int(mine > theirs); money += got; main.league.coins += 60 if mine > theirs else 20
	trust = clampf(trust + (6.0 + 8.0 * maxf(by, 0.0) if mine > theirs else 0.5 if mine == theirs else -5.0), 0.0, 100.0)
	said = "%s %s, %d - %d. The club takes %d." % ["You beat" if mine > theirs else "You drew with" if mine == theirs else "You lost to", who, mine, theirs, got]
	if word: word = false; trust = clampf(trust + (10.0 if mine > theirs else -12.0), 0.0, 100.0); said += " You kept your word." if mine > theirs else " You gave your word, and did not keep it."
	_week(); if round_ == ROUNDS: _over()
	main.league.store()
func _week() -> void: # between two matches
	for q in squad:
		q.fresh = lerpf(q.fresh, 1.0, minf((0.9 if work == 3 else 0.62) + 0.07 * built.doctor, 0.97))
		if work == 3: continue
		for n in 2: var i: int = [range(q.can.size()), [1, 2], [0, 4]][work][dice.randi() % [q.can.size(), 2, 2][work]] if q.spot else dice.randi() % 4; q.can[i] = minf(q.can[i] + 0.35 * pace_(q.can[i]) * _young(q) * (1.0 + 0.3 * built.school), Career.TOP)
	_market(); _bid()
func _over() -> void:
	ended = true; var at := place_(); if at == 1: all.titles += 1; main.league.cabinet_("owner%d" % division, title(), own()); main.league.coins += 300 * (division + 1)
	money += [0, 6, 4, 2, 1, 0, 0][at] * PAYS[division]; trust = clampf(trust + (12.0 if at <= 2 else -8.0 if at >= 5 else 0.0), 0.0, 100.0); past.append([season, division, at]); if past.size() > 12: past.pop_front()
## The next season: up, down, or once more.
func next_() -> void:
	if not ended: return
	var was := division; _turn()
	for q in squad: # a year older
		q.age += 1; q.fresh = 1.0; if q.age > 31: for i in q.can.size(): q.can[i] = maxf(q.can[i] - 0.5 * (q.age - 31), 45.0)
	_rows(); _market(); _best_(); said = "Season %d in the %s.%s" % [season, title().capitalize(), " You went up!" if division > was else " You went down." if division < was else ""]; main.league.store()

# --- the market, in the club's own money
static func price(q: Dictionary) -> int: return maxi(roundi(pow(maxf(worth(q) - 48, 1.0), 2.0) / 2.6 * clampf(1.35 - (q.age - 20) * 0.045, 0.45, 1.35)), 8)
func _market() -> void:
	market = []; for spot in [dice.randi() % 4, 1, 2, 3]: var q := _man(spot, Pyramid.good(Pyramid.LEVEL[division]) + built.school + dice.randi_range(-4, 6)); if q: market.append(q)
## Somebody who does well is wanted elsewhere.
func _bid() -> void:
	bids = bids.filter(func(b): return dice.randf() < 0.6 and not of(b[0]).is_empty()); if bids.size() > 1 or dice.randf() > 0.4: return
	var best := squad.filter(func(q): return q.played > 1 and bids.all(func(b): return b[0] != q.face)); if best.is_empty(): return
	best.sort_custom(func(a, b): return worth(a) + a.goals > worth(b) + b.goals); var q: Dictionary = best[dice.randi() % mini(best.size(), 3)]; var t := mini(division + dice.randi() % 2, 5); var c: Array = world[t].filter(func(k): return k != me); bids.append([q.face, c[dice.randi() % c.size()], roundi(price(q) * dice.randf_range(0.95, 1.45))])
func bid_for(face: int) -> Array:
	for b in bids: if b[0] == face: return b
	return []
func buy(face: int) -> String:
	for q in market:
		if q.face != face: continue
		if squad.size() >= MOST: return "THE SQUAD IS FULL: SELL SOMEBODY FIRST"
		if q.spot == 0 and squad.filter(func(k): return k.spot == 0).size() > 2: return "THREE KEEPERS ARE ENOUGH"
		if money < price(q): return "THE CLUB NEEDS %d MORE" % (price(q) - money)
		money -= price(q); market.erase(q); squad.append(q); all.bought += 1; main.league.store(); return ""
	return ""
func back_for(q: Dictionary) -> int: var b := bid_for(q.face); return b[2] if b else maxi(roundi(price(q) * 0.7), 4)
func sell(face: int) -> String:
	var q := of(face); if q.is_empty(): return ""
	if squad.size() <= LEAST or squad.filter(func(k): return (k.spot == 0) == (q.spot == 0)).size() <= (1 if q.spot == 0 else 3): return "YOU NEED HIM: THE SQUAD IS TOO SMALL"
	if main.globe: var b := bid_for(face); main.globe.sold(q, str(b[1]) if b else "")
	money += back_for(q); all.sold += 1; squad.erase(q); bids = bids.filter(func(b): return b[0] != face); if face in plays: _best_()
	main.league.store(); return ""
func build(k: String) -> String:
	var l: Array = WORKS[k][1]; var n: int = built[k] + 1; if n >= l.size(): return ""
	if money < l[n]: return "THE CLUB NEEDS %d MORE" % (l[n] - money)
	money -= l[n]; built[k] = n; main.league.store(); return "%s, LEVEL %d" % [WORKS[k][0], n]

func face_() -> int: ## his own
	if boss == 0 or not of(boss).is_empty(): var used := (squad + market).map(func(q): return q.face); var left := Career.FACES.filter(func(k): return k not in used); boss = left.back() if left else Career.FACES[0]
	return boss
func open() -> void: main.menu.open("manager")
func line() -> String: return "Own it, play it, build it" if not on else "%s  ·  %s" % [title().capitalize(), TH[place_() - 1]]
const KEEPS := ["on", "world", "me", "division", "season", "round_", "rows", "ended", "squad", "plays", "market", "bids", "money", "trust", "built", "plan", "work", "one", "watch", "said", "all", "past"]
func write(c: ConfigFile) -> void:
	for k in KEEPS + ["word", "boss"]: c.set_value("manager", k, get(k))
static func _sound(q) -> bool: # is this a man?
	return q is Dictionary and q.has_all(["face", "name", "spot", "can", "age", "fresh", "played", "goals"]) and q.spot in range(4) and q.face in (Career.KEEPERS if q.spot == 0 else Career.FACES) and q.name is String and q.can is Array and q.can.size() == (4 if q.spot == 0 else 5) and q.can.all(func(v): return v is float and v >= 30.0 and v <= 99.0) and q.age is int and q.age > 10 and q.fresh is float and q.fresh >= 0.0 and q.fresh <= 1.0 and q.played is int and q.goals is int
static func _team(v: Dictionary) -> bool:
	var fs: Array = v.squad.map(func(q): return q.face); return v.plays.size() == 4 and range(4).all(func(i): return v.plays[i] in fs and v.plays.count(v.plays[i]) == 1 and (v.squad[fs.find(v.plays[i])].spot == 0) == (i == 0))
func fetch() -> void:
	var c := ConfigFile.new(); var f: String = main.league.file; if f == "" or c.load(f) != OK or not c.has_section("manager"): return
	if not c.has_section_key("manager", "world"): _older(c); return
	var v := {}
	for k in KEEPS:
		if not c.has_section_key("manager", k): return
		v[k] = c.get_value("manager", k, null); if typeof(v[k]) != typeof(get(k)): return
	if not (v.on and v.me == "@" and Pyramid.sound(v.world) and Pyramid.tier(v.world, "@") == v.division and v.season > 0 and v.round_ in range(ROUNDS + 1) and v.ended == (v.round_ == ROUNDS) and v.money >= 0 and v.work in range(4) and v.trust >= 0.0 and v.trust <= 100.0 and built.keys().all(func(k): return v.built.get(k) is int and v.built[k] in range(5))): return
	if not (ORDERS.keys().all(func(k): return v.plan.get(k) in range(3)) and v.squad.size() >= 4 and v.squad.size() <= MOST and v.squad.all(_sound) and v.market.all(_sound) and _team(v) and v.bids.all(func(b): return b is Array and b.size() == 3 and b[0] is int and Pyramid.tier(v.world, str(b[1])) >= 0 and b[2] is int)): return
	if not (v.rows.size() == 6 and v.rows.all(func(r): return r is Array and r.size() == 5 and r.all(func(n): return n is int)) and none().keys().all(func(k): return v.all.get(k) is int) and v.past.all(func(q): return q is Array and q.size() == 3)): return
	for k in KEEPS: set(k, v[k])
	var w = c.get_value("manager", "word", false); word = w is bool and w; var b = c.get_value("manager", "boss", 0); boss = b if b is int and b in Career.FACES and of(b).is_empty() else 0 # newer than the rest: who has not got them loses nothing
## From before he owned it: his men and the money come along, on the new scale.
func _older(c: ConfigFile) -> void:
	if not c.get_value("manager", "on", false) is bool or not c.get_value("manager", "on", false): return
	var q = c.get_value("manager", "squad", []); var p = c.get_value("manager", "plays", []); var m = c.get_value("manager", "money", 0); if not (q is Array and p is Array and m is int and q.size() >= 4 and q.size() <= MOST and q.all(_sound) and _team({"squad": q, "plays": p})): return
	on = true; world = Pyramid.fresh(); division = 0; season = 1; all = none(); squad = q; plays = p; for k in squad: k.can = k.can.map(func(v): return maxf(v - 11.0, 45.0))
	money = maxi(m, 120) * 2; _rows(); _market(); said = "The club is yours now: %s starts in the %s." % [own().capitalize(), title().capitalize()]
