class_name Club extends RefCounted
## His own club: who is in it, who plays, whom he can buy, and what they wear. Paid for with the stars the league brings; never with money. All names are made up.
const SPOTS := ["KEEPER", "DEFENCE", "MIDFIELD", "ATTACK"]
const NUMBER := [1, 4, 7, 11]
const TELLS := [["REACH", "REFLEXES", "HANDS", "KICKING"], ["PACE", "SHOOTING", "PASSING", "CONTROL", "STRENGTH"]]
const START := [0, 2, 4, 10]
const HIDDEN := [5, 9, 12, 16, 20] ## only a scout finds these
## The number is his face, too. [name, place, what he can do]
const MEN := {
	0: ["LATCH", 0, [75, 75, 80, 85]], 2: ["JET", 1, [80, 80, 85, 84, 86]], 4: ["ECHO", 2, [82, 83, 88, 87, 76]], 10: ["SPARK", 3, [84, 87, 83, 86, 77]],
	8: ["GRANITE", 0, [84, 80, 86, 78]], 19: ["LONGARM", 0, [91, 88, 84, 86]], 5: ["THE WALL", 0, [94, 95, 93, 88]],
	1: ["ANVIL", 1, [76, 74, 80, 78, 94]], 6: ["BRICK", 1, [84, 78, 86, 84, 91]], 14: ["RAZOR", 1, [90, 84, 88, 88, 88]], 9: ["HARBOUR", 1, [88, 86, 93, 91, 95]],
	3: ["COMPASS", 2, [78, 78, 92, 86, 72]], 7: ["DOMINO", 2, [86, 85, 90, 90, 80]], 18: ["VELVET", 2, [84, 88, 94, 95, 76]], 12: ["SWITCH", 2, [92, 91, 95, 96, 84]],
	21: ["ROCKET", 3, [95, 80, 74, 80, 72]], 16: ["PHANTOM", 3, [93, 95, 88, 95, 80]], 20: ["COMET", 3, [96, 92, 86, 92, 86]],
	11: ["", 0, []], 13: ["", 1, []], 15: ["", 2, []], 17: ["", 3, []]} ## the others' men
const KITS := {"BLUE": [Color(0.048, 0.095, 0.225), Color(0.048, 0.095, 0.225), 0], "WHITE": [Color(0.74, 0.74, 0.73), Color(0.05, 0.05, 0.055), 3], "BLACK": [Color(0.045, 0.045, 0.05), Color(0.045, 0.045, 0.05), 4], "ORANGE": [Color(0.66, 0.23, 0.03), Color(0.05, 0.05, 0.055), 4], "GREEN": [Color(0.02, 0.24, 0.10), Color(0.74, 0.74, 0.73), 5], "SKY": [Color(0.20, 0.44, 0.66), Color(0.74, 0.74, 0.73), 5]}
const FEE := 100 ## for the scout
const MOST := 8 ## men in the club
var league: League
var squad := START.duplicate()
var plays := START.duplicate() ## who is in the team, by place
var found := [] ## by the scout
var away := false ## the scout is on his way: he is back after the next match of the league
var news := "" ## what he brought
var design := Kit.START.duplicate() ## his shirt, as he designed it
var emblem := Emblem.OWN.duplicate()
var cuts := [] ## patterns he has bought
var goods := {} ## sort -> what he has bought, see Goods
var worn := {} ## sort -> what he has chosen

func _init(l: League) -> void: league = l; fetch()
static func called(k: int) -> String: return MEN[k][0] if MEN.has(k) else ""
static func spot(k: int) -> int: return MEN[k][1]
## What he can do today: what he came with, and what he has learnt since.
func can(k: int) -> Array:
	if not grown.has(k): return MEN[k][2]
	var o: Array = MEN[k][2].duplicate(); for i in o.size(): o[i] += up_(k, i)
	return o
func worth(k: int) -> int:
	var s := 0.0; for v in can(k): s += v
	return roundi(s / maxi(can(k).size(), 1))
# --- men grow by playing. What a man does in a match he gets better at; every point costs more than the one before, and nobody goes further than MORE above what he came with.
const MORE := 10
const BEST := 97
const A_MATCH := 0.5 ## points in one thing from one match, at most
var grown := {} ## man -> how much he has learnt of each thing, in points; the part behind the dot is the way to the next one
var learnt := [] ## in the last match: [man, thing, points]
func up_(k: int, i: int) -> int: return int(grown[k][i] + 0.0001) if grown.has(k) else 0
func room(k: int, i: int) -> int: return clampi(BEST - MEN[k][2][i], 0, MORE)
func way(k: int, i: int) -> float: return 1.0 if up_(k, i) >= room(k, i) else fmod(grown[k][i] + 0.0001, 1.0) if grown.has(k) else 0.0
## After a match: what each of his men has done in it, the hardness of the others counts too.
func learn(did: Dictionary, level: float) -> void:
	learnt = []
	for k in did:
		if k not in squad: continue
		if not grown.has(k): var o := []; o.resize(can(k).size()); o.fill(0.0); grown[k] = o
		for i in mini(grown[k].size(), did[k].size()):
			var was := up_(k, i); var a: float = grown[k][i]; a += minf(did[k][i] * 0.22 * (0.6 + 0.4 * level) / (1.0 + 0.35 * a), A_MATCH); grown[k][i] = minf(a, room(k, i))
			if up_(k, i) > was: learnt.append([k, i, up_(k, i) - was])
	learnt.sort_custom(func(a, b): return a[2] > b[2]); store()
static func thing(k: int, i: int) -> String: return TELLS[0 if spot(k) == 0 else 1][i]

func price(k: int) -> int: var p := maxi(roundi((worth(k) - 76) * 1.3), 3); return 50 * (maxi(roundi(p * 0.7), 3) if k in found else p)
func back_for(k: int) -> int: return maxi(price(k) / 2, 1)
## The nearest thing to play for: the first man on the market who is better than the one in his place.
func next_() -> String:
	for k in market():
		if worth(k) <= worth(plays[spot(k)]): continue
		var more: int = price(k) - league.coins; return "%s (%d) can be yours: see the market." % [called(k), worth(k)] if more <= 0 else "%d coins more and %s (%d) can be yours." % [more, called(k), worth(k)]
	return ""
## On the market: everybody who is free and known.
func market() -> Array:
	var o := []; for k in MEN: if called(k) != "" and k not in squad and (k not in HIDDEN or k in found): o.append(k)
	o.sort_custom(func(a, b): return price(a) < price(b)); return o
func buy(k: int) -> String:
	if k in squad or k not in market(): return ""
	if squad.size() >= MOST: return "YOUR SQUAD IS FULL"
	if league.coins < price(k): return "NOT ENOUGH COINS"
	league.coins -= price(k); squad.append(k); store(); return "%s IS YOURS" % called(k)
func sell(k: int) -> String:
	if k not in squad: return ""
	if k in plays: return "HE IS IN THE TEAM"
	league.coins += back_for(k); squad.erase(k); grown.erase(k); store(); return "%s SOLD" % called(k)
func pick(k: int) -> void:
	if k in squad: plays[spot(k)] = k; store()
func send() -> String:
	if away: return ""
	if HIDDEN.all(func(k): return k in found): return "HE KNOWS EVERYBODY"
	if league.coins < FEE: return "NOT ENOUGH COINS"
	league.coins -= FEE; away = true; news = ""; store(); return "THE SCOUT IS ON HIS WAY"
## After a match of the league.
func home(dice: RandomNumberGenerator) -> void:
	if not away: return
	var left := HIDDEN.filter(func(k): return k not in found); away = false; if left.is_empty(): return
	var k: int = left[dice.randi() % left.size()]; found.append(k); news = "FOUND: %s, %s" % [called(k), SPOTS[spot(k)]]
## A pattern for the shirt: bought once with stars, or free.
func cut(i: int) -> String:
	if i not in cuts and Kit.COST[i] > 0:
		if league.coins < Kit.COST[i]: return "NOT ENOUGH COINS"
		league.coins -= Kit.COST[i]; cuts.append(i)
	design.design = i; store(); return ""
func has_cut(i: int) -> bool: return Kit.COST[i] == 0 or i in cuts
func has(sort: String, k: String) -> bool: return Goods.ALL[sort][1][k][1] == 0 or k in goods.get(sort, [])
func wears(sort: String) -> String: return worn.get(sort, Goods.first(sort))
func hue(sort: String) -> Color: return Goods.ALL[sort][1][wears(sort)][0]
func get_(sort: String, k: String) -> String: ## bought with coins if it is not his yet, and put on
	if not has(sort, k):
		var cost: int = Goods.ALL[sort][1][k][1]; if league.coins < cost: return "%d COINS MORE" % (cost - league.coins)
		league.coins -= cost; if not goods.has(sort): goods[sort] = []
		goods[sort].append(k)
	worn[sort] = k; store(); return ""

## How the colours look in a picture lit by the sun.
static func bright(c: Color) -> Color: return Color.from_hsv(c.h, c.s * 0.92, clampf(0.12 + c.v * 1.55, 0.13, 0.96)) if c.s > 0.2 else Color.from_hsv(c.h, c.s, clampf(0.08 + c.v * 1.15, 0.13, 0.93))
var against := Color(0, 0, 0, 0) ## the others' shirt: if his looks like theirs, his men wear another one
## His colours as the others need them: his own; if theirs look the same, his two colours changed over, or white, or navy.
func look() -> Dictionary:
	var o := Kit.of(design, League.YOU, emblem); if against.a < 0.5 or _off(o.shirt, against) > 0.28: return o
	for c: int in [design.second, 16, 0, 6]:
		if _off(Kit.INKS[c], against) > 0.28: var d := design.duplicate(); d.second = d.shirt if c != d.shirt else d.second; d.shirt = c; d.socks = c; d.shorts = c; return Kit.of(d, League.YOU, emblem)
	return o
static func _off(a: Color, b: Color) -> float: var x := bright(a); var y := bright(b); return Vector3(x.r - y.r, x.g - y.g, x.b - y.b).length()
func shirt() -> Color: return look().shirt

## His four go on the court as themselves, in his colours.
func field(men: Array) -> void: for i in 4: wear(men[i], i, plays[i], can(plays[i]), look())
## One man: his face, what he can do, his shirt.
func wear(r: Runner, i: int, k: int, c: Array, k_: Dictionary, like := {}) -> void:
	if r.face != k: r.recast(k)
	r.set_meta("figures", c); r.mind.keen = 1.0; r.able.mood = 1.0; if like.is_empty(): like = Trait.of(k, c)
	if i == 0: r.able.can = {"reach": c[0] / 100.0, "reflexes": c[1] / 100.0, "handling": c[2] / 100.0, "distribution": c[3] / 100.0}; Trait.wear(r, like); Kit.keeper(r, k_); return
	r.able.can = {"finishing": c[1] / 100.0, "power": c[1] / 100.0 - 0.07, "volleys": c[1] / 100.0 - 0.07, "passing": c[2] / 100.0, "control": c[3] / 100.0, "dribbling": c[3] / 100.0 - 0.07, "strength": c[4] / 100.0, "balance": c[4] / 100.0}; r.mind.best = Mover.TOP * (1.08 + (c[0] - 82) * 0.005); Trait.wear(r, like)
	var shoe_: Color = Ground.KITS[r.looks].boots if wears("boots") == "OWN" else hue("boots"); var b := hue("band"); r.paint(Kit.paint(r, k_).merged({"boots": shoe_, "band": Color(b, 0.0 if wears("band") == "NONE" else 1.0)}))

const KEEPS := ["squad", "plays", "found", "away", "news", "design", "emblem", "cuts", "goods", "worn", "grown"]
func store() -> void: league.store()
func write(c: ConfigFile) -> void:
	for k in KEEPS: c.set_value("club", k, get(k))
	c.set_value("club", "named", League.YOU)
func fetch() -> void:
	var c := ConfigFile.new(); if league.file == "" or c.load(league.file) != OK or not c.has_section("club"): return
	var s = c.get_value("club", "squad", []); var p = c.get_value("club", "plays", []); var known := func(k) -> bool: return k is int and MEN.has(k) and called(k) != ""
	if not (s is Array and p is Array and p.size() == 4 and s.size() <= MOST and s.all(known) and range(4).all(func(i): return p[i] in s and spot(p[i]) == i)): return
	squad = s; plays = p; var f = c.get_value("club", "found", []); if f is Array: found = f.filter(known)
	var g = c.get_value("club", "grown", {})
	if g is Dictionary: for k in g: if known.call(k) and k in squad and g[k] is Array and g[k].size() == MEN[k][2].size() and g[k].all(func(v): return v is float and v >= 0.0): grown[k] = range(g[k].size()).map(func(i): return minf(g[k][i], room(k, i)))
	away = bool(c.get_value("club", "away", false)); news = str(c.get_value("club", "news", ""))
	var de = c.get_value("club", "design", 0); var em = c.get_value("club", "emblem", 0); var cu = c.get_value("club", "cuts", []); if Kit.sound(de): design = de
	if Emblem.sound(em): emblem = em
	if cu is Array: cuts = cu.filter(func(i): return i is int and i >= 0 and i < Kit.DESIGNS.size())
	if not has_cut(design.design): design.design = 0
	var nm = c.get_value("club", "named", ""); if nm is String and tidy(nm): League.YOU = tidy(nm)
	var olds = c.get_value("club", "kits", 0)
	if olds is Array and de is int: # from before he could design: the shirt he wore stays, the stars he paid for shirts come back
		var was := str(c.get_value("club", "kit", "")); if KITS.has(was): var i := Kit.near(KITS[was][0]); var j := Kit.near(KITS[was][1]); design = {"design": 0, "shirt": i, "second": 16 if i != 16 else 0, "trim": 19 if i == 16 else 16, "shorts": j, "socks": i, "ink": 19 if i == 16 else 16, "font": 0}
		for k in olds: if KITS.has(k): league.coins += 50 * KITS[k][2]
	var go = c.get_value("club", "goods", {}); var wo = c.get_value("club", "worn", {}); var old = c.get_value("club", "boots", []); if old is Array and not go is Array and go.is_empty(): go = {"boots": old}; wo = {"boots": str(c.get_value("club", "boot", "OWN"))}
	if go is Dictionary: for k in go: if Goods.ALL.has(k) and go[k] is Array: goods[k] = go[k].filter(func(q): return Goods.ALL[k][1].has(q))
	if wo is Dictionary: for k in wo: if Goods.ALL.has(k) and Goods.ALL[k][1].has(wo[k]) and has(k, wo[k]): worn[k] = wo[k]
## A name for the club: capital letters, figures and spaces, twelve at most.
static func tidy(n: String) -> String:
	var o := ""; for ch in n.to_upper(): if ch in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 " and not (ch == " " and (o == "" or o.ends_with(" "))): o += ch
	return o.left(12).strip_edges()
