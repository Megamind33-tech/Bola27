class_name Universe extends RefCounted
## The one football world: every club, every man and every match in it has a number of its own, and every fact stands in one place.
## Who scored is written into the match; tables, scorers' lists and what a man has done are counted from that and can be counted again (see wrong).
## Brought over from the older game (game/scripts/world.gd) and put right: there a man was found by his name, clubs without men scored goals nobody had scored, and who was sold took his goals along.
## All clubs and men in here are made up. Nothing of game/data/clubs.json is used: it was made from the squads of real clubs.
const FILE := "user://world.sav"
const FIRST := "2026-07-08" ## a Wednesday; a season is 52 weeks, or 53 when the calendar has slipped
const GONE := -1 ## the club of a man who has none

class Man extends RefCounted:
	var id := 0
	var name := ""
	var nation := ""
	var club := GONE ## the number of the club he plays for
	var pos := "CM"
	var age := 20
	var foot := 1 ## 1 right, 0 left
	var face := 1 ## which head (see Men)
	var can := PackedFloat32Array() ## pace, shooting, passing, control, strength; in goal reach, reflexes, hands, kicking
	var all := 60.0 ## all of it together
	var cap := 60.0 ## as good as he can become
	var num := 0
	var wage := 0
	var until := 0 ## his contract runs out in the June of that year
	var loan := GONE ## the club he belongs to, if he is only lent
	var listed := false
	var fresh := 100.0 ## as it was on the day `seen`
	var seen := 0
	var hurt := -1 ## cannot play before that day
	var ail := ""
	var ban := 0 ## so many matches
	var xp := 0.0
	var month := 0 ## minutes since the last look at him
	var last := 6.5 ## his mark in the last match
	var now := {} ## this season, club by club: number of the club -> [matches, goals, set up, yellow, red, sum of the marks]
	var past := [] ## [season, number of the club, matches, goals, set up, yellow, red, sum of the marks]
	var caps := 0 ## for his country, in matches the owner has played
	var capgoals := 0
	const KEEP := ["id", "name", "nation", "club", "pos", "age", "foot", "face", "can", "all", "cap", "num", "wage", "until", "loan", "listed", "fresh", "seen", "hurt", "ail", "ban", "xp", "month", "last", "now", "past", "caps", "capgoals"]
	func sum(k: int) -> float:
		var s := 0.0; for c in now: s += now[c][k]
		return s
	func ever(k: int) -> float:
		var s := sum(k); for q in past: s += q[k + 2]
		return s
	func mark() -> float: return sum(5) / maxf(sum(0), 1.0)

class Crew extends RefCounted: ## a club
	var id := 0
	var name := ""
	var short := ""
	var land := ""
	var league := ""
	var a := 0 ## shirt and shorts, as places in Kit.INKS
	var b := 0
	var form := "4-3-3"
	var ground := ""
	var seats := 5000
	var men: Array[Man] = []
	var power := 60.0 ## of its best eleven
	var cash := 0.0
	var coach := ""
	var craft := 60.0 ## how good the coach is
	var run := "" ## its last five
	var cups := [] ## [season, what]
	var street := false ## one of the small clubs of the two careers: four a side, eight men, no market
	var _xi: Array[Man] = [] ## best eleven, then the bench; not kept, worked out again
	const KEEP := ["id", "name", "short", "land", "league", "a", "b", "form", "ground", "seats", "power", "cash", "coach", "craft", "run", "cups", "street"]

class Tie extends RefCounted: ## a match
	var id := 0
	var d := 0 ## the day, counted from the first day of this world
	var a := 0
	var b := 0
	var r := ""
	var leg := 0
	var ko := false
	var n := false ## on neutral ground
	var s := [] ## the score, empty until it has been played
	var p := [] ## penalties
	var ev := PackedInt32Array() ## what happened, five numbers each: kind, side, whose, minute, who set it up (0 = nobody)
	const KEEP := ["id", "d", "a", "b", "r", "leg", "ko", "n", "s", "p", "ev"]

class Comp extends RefCounted: ## a competition of this season
	var name := ""
	var kind := "league" ## league, cup, europe, africa
	var land := ""
	var tier := 0
	var clubs := []
	var ties: Array[Tie] = []
	var table := {} ## club -> [played, won, drawn, lost, scored, let in, points, scored away]
	var tie := ["gd", "gf"] ## what settles a tie on points
	var stage := ""
	var won := GONE
	var step := 0
	var slots := []
	var two := []
	var gap := 3
	var final := -1
	var groups := []
	var rank := []
	var men := {} ## man -> [matches, goals, set up, yellow, red]: his goals stay here if he is sold
	const KEEP := ["name", "kind", "land", "tier", "clubs", "table", "tie", "stage", "won", "step", "slots", "two", "gap", "final", "groups", "rank", "men"]

enum { GOAL = 1, OWN, YELLOW, RED, GIVEN } ## GIVEN: awarded to a side because the others walked off
var clubs: Array[Crew] = []
var who := {} ## number -> Man: everybody who still plays
var free: Array[Man] = [] ## without a club
var comps: Array[Comp] = []
var leagues := {} ## land -> {tiers, last, below, cup, cup_second}
var second := [] ## clubs of the smaller countries
var hold := {} ## who holds which cup
var honours := [] ## [season, what, club, its name, top scorer's number, his name, his goals]
var news := [] ## [day, kind, head, club, man]
var moves := [] ## [day, man, his name, from, to, coins]
var season := 2026
var t := 0 ## the day, counted from the first
var open_ := 0 ## the day this season began
var next_man := 1
var next_tie := 1
var rng := RandomNumberGenerator.new()
## The two careers in this world
var street := {} ## name of a street club ("@" is the owner's) -> its number
var me := {} ## the owner's own men: "career", or "owner face name" -> number
var four := {} ## code of a country -> the numbers of its four, goalkeeper first; chosen once a season
var abroad := [] ## matches between countries: [day, what, code, code, the score, what happened, who played]
var noted := 0 ## the last note taken in
var starts := {} ## which career -> [how many rounds it had behind it, the day]; the world goes on from there
var want := 0 ## so far it may go on
var _cal := {} ## day -> [[competition, match], ...]
var _pools := {}

## League rules: how many go down and up, what settles a tie, how many come into the cup.
const LANDS := {
	"England": {top = "English League", low = "English Second League", n = 20, m = 24, down = 3, playoff = "up", tie = ["gd", "gf", "h2h"], cup = "English Cup", field = 64, two = [], europe = 5},
	"Spain": {top = "Spanish League", low = "Spanish Second League", n = 20, m = 22, down = 3, playoff = "up", tie = ["h2h", "h2hgd", "gd", "gf"], cup = "Spanish Cup", field = 32, two = [2], europe = 5},
	"Italy": {top = "Italian League", low = "Italian Second League", n = 20, m = 20, down = 3, playoff = "up", tie = ["h2h", "h2hgd", "gd", "gf"], cup = "Italian Cup", field = 32, two = [2], europe = 4},
	"Germany": {top = "German League", low = "German Second League", n = 18, m = 18, down = 2, playoff = "both", tie = ["gd", "gf", "h2h"], cup = "German Cup", field = 64, two = [], europe = 4},
	"France": {top = "French League", low = "French Second League", n = 18, m = 18, down = 2, playoff = "both", tie = ["gd", "h2h", "h2hgd", "gf"], cup = "French Cup", field = 64, two = [], europe = 4}}
const AFRICA := ["Egypt", "Morocco", "Algeria", "Tunisia", "South Africa", "DR Congo", "Tanzania", "Zambia", "Ivory Coast", "Nigeria"]
const BEST := {"England": 84, "Spain": 84, "Italy": 82, "Germany": 82, "France": 81, "Egypt": 74, "Morocco": 73, "Algeria": 70, "Tunisia": 71, "South Africa": 73, "DR Congo": 68, "Tanzania": 68, "Zambia": 66, "Ivory Coast": 67, "Nigeria": 67} ## the best club of each
const OTHERS := [["Portugal", 77], ["Portugal", 75], ["Netherlands", 76], ["Netherlands", 73], ["Belgium", 72], ["Türkiye", 75], ["Scotland", 70], ["Austria", 69], ["Greece", 71], ["Czech Republic", 70], ["Switzerland", 68], ["Denmark", 69], ["Norway", 69], ["Ukraine", 70], ["Croatia", 69], ["Serbia", 68], ["Poland", 68], ["Sweden", 66], ["Portugal", 72], ["Portugal", 70], ["Netherlands", 71], ["Netherlands", 70], ["Belgium", 70], ["Belgium", 69], ["Türkiye", 72], ["Türkiye", 70], ["Scotland", 68], ["Austria", 67], ["Greece", 69], ["Greece", 68], ["Czech Republic", 68], ["Switzerland", 66], ["Denmark", 67], ["Norway", 66], ["Ukraine", 67], ["Croatia", 66], ["Serbia", 66], ["Poland", 66], ["Sweden", 65], ["Romania", 66], ["Romania", 64], ["Hungary", 65], ["Cyprus", 64], ["Slovakia", 63], ["Slovenia", 63], ["Bulgaria", 63], ["Israel", 64], ["Finland", 61]]
## Which names a country has (assets/names.txt), which towns (TOWNS), and which heads (Nations.FIELD).
const TALK := {"England": "en en m", "Scotland": "en en e", "Ireland": "en en e", "United States": "en en m", "Spain": "es es s", "Argentina": "es es s", "Uruguay": "es es s", "Colombia": "es es b", "Chile": "es es s", "Mexico": "es es s", "Paraguay": "es es s", "Italy": "it it e", "Germany": "de de m", "Austria": "de de e", "Switzerland": "de de m", "France": "fr fr m", "Portugal": "pt es s", "Brazil": "pt es b", "Angola": "pt es a", "Netherlands": "nl nl m", "Belgium": "nl nl m", "Norway": "no no e", "Sweden": "no no e", "Denmark": "no no e", "Finland": "no no e", "Poland": "sl sl e", "Czech Republic": "sl sl e", "Slovakia": "sl sl e", "Slovenia": "sl sl e", "Croatia": "sl sl e", "Serbia": "sl sl e", "Ukraine": "sl sl e", "Bulgaria": "sl sl e", "Romania": "ro sl e", "Hungary": "hu sl e", "Israel": "he sl n", "Greece": "gr sl s", "Cyprus": "gr sl s", "Türkiye": "tr sl n",
	"Nigeria": "ng af a", "Ghana": "gh af a", "Cameroon": "cm af a", "Kenya": "ke af a", "Tanzania": "ke af a", "Zambia": "zm af a", "South Africa": "za af a", "Senegal": "wa af a", "Mali": "wa af a", "Ivory Coast": "wa af a", "DR Congo": "cd af a", "Morocco": "ar ar n", "Algeria": "ar ar n", "Tunisia": "ar ar n", "Egypt": "ar ar n", "Saudi Arabia": "ar ar n", "Iran": "ir ar n", "Kazakhstan": "kz sl k", "Japan": "jp sl k", "South Korea": "kr sl k", "Thailand": "th sl k"}
const TOWNS := {"en": ["Wren Hallow Marsh Copper Raven Briar Elder Thorn Harrow Silver Winter Fen Moor Alder Cinder Holly", "ford wick ley mere dale worth stead combe", "%s Town|%s Rovers|%s Albion|%s Athletic|%s Wanderers|%s Borough"], "es": ["Mon Val Alca Torre Villa Puerto Campo Rio Sierra Fuente", "blanca verde mora dorada clara alta nueva serena", "CD %s|UD %s|Deportivo %s|Atlético %s"], "it": ["Monte Castel Rocca Borgo Porto Campo Villa Ponte", "rosso chiaro nero verde bello alto fiore sole", "AC %s|US %s|Virtus %s|%s Calcio"],
	"de": ["Alten Neuen Stein Grün Falken Linden Mühl Rosen Winter Eichen", "bach berg feld burg hausen tal see", "SV %s|TSV %s|Eintracht %s|VfB %s|SpVgg %s"], "fr": ["Mont Beau Clair Roche Val Haute Belle Saint", "mont vigne lac fort pierre rive bois mer", "FC %s|AS %s|Stade %s|Olympique %s|US %s"], "nl": ["Ooster Wester Zand Groen Water Molen Duin", "dijk veld drecht kerk meer horst", "%s SV|FC %s|%s Boys|Sparta %s"], "no": ["Fjell Sol Nord Elv Bjørk Stor", "vik havn dal nes by lund", "%s IF|%s BK|IK %s"],
	"sl": ["Novo Staro Belo Gorno Zele Kras Visoko", "grad polje brod vac nica gora", "FK %s|Dynamo %s|SK %s|NK %s"], "ar": ["Bab Ain Dar Oued Ksar Borj Hassi", "Nour Zitoun Rih Warda Bahr Nakhil Qamar Jadid", "%s SC|Étoile %s|Union %s|%s Stars"], "af": ["Kala Mwen Ama Luko Ndo Zima Boma Tala Kiso", "bani zi kulu langa sera wayo tembe ndu", "%s Stars|%s United|%s Lions|%s Warriors|%s Rangers"]}
const POSTS := ["GK", "GK", "RB", "RB", "CB", "CB", "CB", "CB", "LB", "LB", "DM", "DM", "CM", "CM", "CM", "AM", "AM", "RW", "RW", "LW", "LW", "CF", "CF", "CF"]
const FORMS := {"4-3-3": ["GK", "RB", "CB", "CB", "LB", "DM", "CM", "CM", "RW", "LW", "CF"], "4-2-3-1": ["GK", "RB", "CB", "CB", "LB", "DM", "DM", "RW", "AM", "LW", "CF"], "4-4-2": ["GK", "RB", "CB", "CB", "LB", "RW", "CM", "CM", "LW", "CF", "CF"], "3-5-2": ["GK", "CB", "CB", "CB", "RB", "DM", "CM", "CM", "LB", "CF", "CF"]}
const LINE := {"GK": 0, "RB": 1, "CB": 1, "LB": 1, "DM": 2, "CM": 2, "AM": 2, "RW": 3, "LW": 3, "CF": 3}
const NEAR := {"RB": ["RW"], "LB": ["LW"], "DM": ["CM"], "CM": ["DM", "AM"], "AM": ["CM", "RW", "LW"], "RW": ["LW", "AM"], "LW": ["RW", "AM"], "CF": ["AM", "RW", "LW"], "CB": ["DM"]}
const GIFT := {"GK": [1, 1, 1, -3], "CB": [-3, -13, -1, -4, 7], "RB": [4, -9, 1, 0, 1], "LB": [4, -9, 1, 0, 1], "DM": [-2, -6, 3, 1, 3], "CM": [-1, -2, 4, 3, -1], "AM": [1, 2, 3, 4, -6], "RW": [6, 1, 0, 4, -8], "LW": [6, 1, 0, 4, -8], "CF": [2, 7, -3, 1, 2]} ## what a place asks for
const SCORES := {"CF": 7.4, "RW": 5.2, "LW": 5.2, "AM": 4.4, "CM": 2.4, "DM": 1.2, "CB": 1.0, "RB": 0.8, "LB": 0.8, "GK": 0.0}
const GIVES := {"CF": 4.0, "RW": 7.0, "LW": 7.0, "AM": 8.0, "CM": 5.0, "DM": 2.5, "CB": 1.0, "RB": 3.5, "LB": 3.5, "GK": 0.2}
const HURTS := [["a knock", 5], ["a dead leg", 6], ["a twisted ankle", 18], ["a groin strain", 21], ["a hamstring strain", 28], ["a calf tear", 35], ["a broken foot", 75], ["knee ligament damage", 200]]
const WEEKENDS := 41
const AWAY_WEEKS := [6, 7, 13, 32] ## the countries play
static func weekend(i: int) -> int: return 38 + 7 * i ## Saturdays from the middle of August, in days of the season
static func midweek(i: int) -> int: return 42 + 7 * i

# ---- a new world
func begin(seed_ := 0) -> void:
	rng.seed = seed_ if seed_ else int(Time.get_unix_time_from_system()); clubs = []; who = {}; free = []; comps = []; leagues = {}; second = []; hold = {}; street = {}; me = {}; four = {}; abroad = []; noted = 0; starts = {}; want = 0; _taken = {}; honours = []; news = []; moves = []; season = 2026; t = 0; open_ = 0; next_man = 1; next_tie = 1
	for land: String in LANDS:
		var l: Dictionary = LANDS[land]; var top := []; var low := []
		for i in int(l.n): top.append(_invent(land, BEST[land] - 13.0 * pow(i / float(l.n), 0.8) + rng.randf_range(-0.8, 0.8), l.top))
		for i in int(l.m): low.append(_invent(land, 70.5 - 9.0 * i / float(l.m) + rng.randf_range(-1.0, 1.0), l.low))
		leagues[land] = {"tiers": [top, low], "below": []}
	for land: String in AFRICA:
		var top := []; for i in 16: top.append(_invent(land, BEST[land] - 0.85 * i + rng.randf_range(-1.0, 1.0), _league_of(land)))
		leagues[land] = {"tiers": [top], "below": []}
	for o: Array in OTHERS: second.append(_invent(o[0], float(o[1]), ""))
	for land: String in leagues: leagues[land].last = ranked(leagues[land].tiers[0])
	_new_season()
static func _league_of(land: String) -> String: return LANDS[land].top if LANDS.has(land) else land + " League"
func _one(a: Array) -> Variant: return a[rng.randi() % a.size()]
func _shuffle(a: Array) -> void: for i in range(a.size() - 1, 0, -1): var j := rng.randi() % (i + 1); var x: Variant = a[i]; a[i] = a[j]; a[j] = x
var _taken := {} ## names of clubs
func _invent(land: String, power: float, league: String) -> int:
	var w: Array = TOWNS[str(TALK[land]).get_slice(" ", 1)]; var n := ""; var town := ""; var tries := 0; var gap := " " if str(TALK[land]).get_slice(" ", 1) == "ar" else ""
	while n == "" or _taken.has(n) or tries < 30 and _taken.has(town): # no two clubs of one town, while there are towns left
		town = str(_one((w[0] as String).split(" "))) + gap + str(_one((w[1] as String).split(" "))); n = str(_one((w[2] as String).split("|"))) % town; tries += 1
	_taken[n] = true; _taken[town] = true; var c := Crew.new(); c.id = clubs.size(); c.name = n; c.land = land; c.league = league; c.power = power; c.a = rng.randi() % Kit.INKS.size(); c.b = (c.a + 1 + rng.randi() % (Kit.INKS.size() - 1)) % Kit.INKS.size()
	for q in town.to_upper().replace(" ", "").replace("-", ""): if c.short.length() < 3 and (c.short == "" or not q in "AEIOUÉ"): c.short += q
	c.form = _one(FORMS.keys()); c.ground = str(_one(["%s Park", "%s Arena", "%s Road", "Stadium of %s"] if gap == "" else ["Stadium %s"])) % town; c.seats = int(snappedf(maxf(4000.0, (power - 50.0) * 1200.0 + rng.randf_range(-3000, 6000)), 100.0)); clubs.append(c)
	for k in POSTS.size(): _joins(person(POSTS[k], power + 3.0 - 3.3 * POSTS.slice(0, k).count(POSTS[k]) + rng.randf_range(-2.5, 2.5), int(clampf(rng.randfn(25.5, 4.0), 17, 35)), land if rng.randf() < 0.7 else ""), c.id)
	c.power = strength(c); c.cash = clampf(exp((c.power - 60.0) * 0.21) * 2.2e6, 3e5, 1.3e8); c.coach = _named(land); c.craft = clampf(c.power + rng.randf_range(-6, 6), 45, 92); return c.id
func _pool(k: String) -> Array:
	if _pools.is_empty():
		for l in FileAccess.get_file_as_string("res://assets/names.txt").split("\n"): var q := l.split("|"); if q.size() == 4: _pools[q[0]] = [q[1].split(","), q[2].split(","), q[3].split(",")]
	return _pools[k]
func _named(land: String) -> String: ## put together by chance, but never into the name of a real player (see art/names.py)
	var p := _pool(str(TALK[land]).get_slice(" ", 0)); var a := 0; var b := 0
	while true: a = rng.randi() % p[0].size(); b = rng.randi() % p[1].size(); if not "%d.%d" % [a, b] in p[2]: break
	return "%s %s" % [p[0][a], p[1][b]]
const ROAMS := ["Brazil", "Argentina", "France", "Nigeria", "Senegal", "Portugal", "Croatia", "Serbia", "Ghana", "Morocco", "Netherlands", "Japan", "Colombia", "Ivory Coast", "Mali", "Denmark", "Uruguay", "Cameroon", "Belgium", "Ukraine", "Angola", "Zambia", "Kenya", "South Africa", "Iran", "Kazakhstan", "Thailand", "South Korea", "Saudi Arabia", "United States", "Mexico", "Paraguay", "Egypt", "Sweden", "Poland"]
func person(pos: String, level: float, age: int, nation := "") -> Man:
	if nation == "": nation = _one(ROAMS)
	var m := Man.new(); m.id = next_man; next_man += 1; who[m.id] = m; m.nation = nation; m.name = _named(nation); m.pos = pos; m.age = age; level = clampf(level, 42.0, 92.0); m.foot = int(rng.randf() > (0.8 if pos in ["LB", "LW"] else 0.18)); var kind := str(TALK[nation]).get_slice(" ", 2); m.face = _one(Nations.KEEPERS[kind] if pos == "GK" else Nations.FIELD[kind])
	for v in GIFT[pos]: m.can.append(clampf(level + v + rng.randfn(0.0, 2.5), 25.0, 97.0))
	_count(m); m.cap = clampf(m.all + maxf(0.0, (25.0 - age) * 1.5) + (rng.randf_range(-2.0, 9.0) if age < 22 else 0.0), m.all, 95.0); m.seen = t; m.until = season + 1 + rng.randi() % 4; m.wage = wage_for(m); return m
## What he is worth all together: in every place other things count.
static func _count(m: Man) -> void:
	var s := 0.0; var g: Array = GIFT[m.pos]; for i in m.can.size(): s += m.can[i] - g[i]
	m.all = s / m.can.size()
func _joins(m: Man, c: int) -> void:
	m.club = c; m.num = 0; clubs[c].men.append(m); clubs[c]._xi = []; var got := {}
	for x in clubs[c].men: got[x.num] = true
	for n in range(1, 99): if not got.has(n): m.num = n; break
func _leaves(m: Man) -> void: if m.club != GONE: clubs[m.club].men.erase(m); clubs[m.club]._xi = []; m.club = GONE
## What the market would pay, in millions: level first, then youth.
static func worth(m: Man) -> float: var lv := m.all + clampf((24.0 - m.age) * 1.3, 0.0, 9.0) * 0.8 - clampf((m.age - 28) * 1.6, 0.0, 14.0); return snappedf(clampf(0.3 * pow(10.0, (lv - 52.0) / 13.6), 0.05, 220.0), 0.05)
static func wage_for(m: Man) -> int: return int(snappedf(clampf(700.0 * exp((m.all - 50.0) * 0.142), 400.0, 420000.0), 100.0)) ## a week

# ---- who plays
static func suits(m: Man, post: String) -> float: return m.all - _less(post)[m.pos]
func wind(m: Man) -> float: return minf(100.0, m.fresh + (t - m.seen) * (5.2 + (m.can[4] if m.can.size() > 4 else 70.0) * 0.022))
func can_play(m: Man) -> bool: return m.hurt <= t and m.ban <= 0
## The best eleven for its line-up, then the bench. Worked out once a week, and when somebody comes or goes.
func line_up(c: Crew) -> Array[Man]:
	if c._xi.is_empty():
		var ok: Array[Man] = []; var all: Array[Man] = c.men.duplicate(); all.sort_custom(_better); var o: Array[Man] = []
		for m in all: if m.hurt <= t and m.ban <= 0: ok.append(m)
		if ok.size() < 14: ok = all.duplicate()
		for post: String in FORMS[c.form]:
			var best := 0; var top := -999.0; var less: Dictionary = _less(post)
			for k in ok.size():
				var m := ok[k]; if m.all <= top: break # the best come first: nobody after him can be better here
				var v: float = m.all - less[m.pos]; if v > top: top = v; best = k
			o.append(ok[best]); all.erase(ok[best]); ok.remove_at(best)
		c._xi = o + all
	return c._xi
static func _better(x: Man, y: Man) -> bool: return x.all > y.all or x.all == y.all and x.id < y.id
static var _miss := {}
static func _less(post: String) -> Dictionary: ## how much less every kind of man is worth in this place
	if _miss.is_empty():
		for p: String in LINE:
			var q := {}; for k: String in LINE: q[k] = 0.0 if k == p else 60.0 if (k == "GK") != (p == "GK") else 3.0 if k in NEAR.get(p, []) else 8.0 if LINE[k] == LINE[p] else 20.0
			_miss[p] = q
	return _miss[post]
## Today: whoever is hurt, banned or spent makes room for the next best for his place.
func picked(c: Crew) -> Array[Man]:
	var q := line_up(c).duplicate(); var posts: Array = FORMS[c.form]
	for i in 11:
		var m: Man = q[i]; var ok := can_play(m); if ok and wind(m) > 62.0: continue
		var best := -1; var top := -999.0 if not ok else m.all - 9.0
		for k in range(11, q.size()): var x: Man = q[k]; if can_play(x) and wind(x) > 62.0: var v := suits(x, posts[i]); if v > top: top = v; best = k
		if best >= 0: q[i] = q[best]; q[best] = m
	var bench: Array[Man] = []; for k in range(11, q.size()): if can_play(q[k]) and bench.size() < 9: bench.append(q[k])
	return q.slice(0, 11) + bench
func strength(c: Crew) -> float:
	var q := line_up(c); var posts: Array = FORMS[c.form]; var s := 0.0; for i in 11: s += suits(q[i], posts[i])
	return s / 11.0
func ranked(a: Array) -> Array: var b := a.duplicate(); b.sort_custom(func(x: int, y: int) -> bool: return clubs[x].power > clubs[y].power or clubs[x].power == clubs[y].power and x < y); return b

# ---- the calendar
func day() -> int: return t - open_ ## of the season
func date(d := -1) -> Dictionary: return Time.get_date_dict_from_unix_time(int(Time.get_unix_time_from_datetime_string(FIRST)) + (t if d < 0 else d) * 86400)
const MONTHS := ["", "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
func date_text(d := -1) -> String: var q := date(d); return "%d %s %d" % [q.day, MONTHS[q.month], q.year]
func window() -> bool: var q := date(); return q.month in [7, 8] or q.month == 9 and q.day == 1 or q.month == 6 and q.day > 14 or q.month == 1 or q.month == 2 and q.day <= 2
func _comp(name_: String, kind: String, land: String, of: Array) -> Comp: var c := Comp.new(); c.name = name_; c.kind = kind; c.land = land; c.clubs = of.duplicate(); comps.append(c); return c
func _tie(c: Comp, d: int, a: int, b: int, r: String, ko := false, n := false, leg := 0) -> Tie: var x := Tie.new(); x.id = next_tie; next_tie += 1; x.d = open_ + d; x.a = a; x.b = b; x.r = r; x.ko = ko; x.n = n; x.leg = leg; c.ties.append(x); return x
func _league(name_: String, land: String, of: Array, tie: Array, days: Array, tier: int) -> void:
	var c := _comp(name_, "league", land, of); c.tie = tie; c.tier = tier; var a := of.duplicate(); _shuffle(a); var n := a.size(); var half := n - 1
	for i: int in of: c.table[i] = [0, 0, 0, 0, 0, 0, 0, 0]; clubs[i].league = name_
	for r in half * 2:
		for k in n / 2:
			var x: int = a[k]; var y: int = a[n - 1 - k]; var home := r % 2 == 0 if k == 0 else (k + r / half) % 2 == 0
			_tie(c, days[r], x if home else y, y if home else x, "Round %d" % (r + 1))
		a.insert(1, a.pop_back()) # the circle turns
func _days(n: int, rounds: int) -> Array:
	var o := []; for i in WEEKENDS: if not i in AWAY_WEEKS and not (n <= 18 and i in [19, 20, 21]): o.append(weekend(i))
	var mid_ := [17, 24, 5, 12, 31, 3, 19, 6, 20, 18]; var k := 0
	while o.size() < rounds: o.append(midweek(mid_[k])); k += 1
	o = o.slice(o.size() - rounds); o.sort(); return o
func _below(land: String, n: int, level: float) -> Array: ## so many clubs from under the lowest league we follow
	var l: Dictionary = leagues[land]; while l.below.size() < n: l.below.append(_invent(land, level - rng.randf_range(1.0, 7.0), "Lower leagues"))
	return l.below.slice(0, n)
func _new_season() -> void:
	comps = []; _cal = {}
	for land: String in LANDS:
		var l: Dictionary = LANDS[land]; var q: Array = leagues[land].tiers; _league(l.top, land, q[0], l.tie, _days(q[0].size(), (q[0].size() - 1) * 2), 0); _league(l.low, land, q[1], l.tie, _days(q[1].size(), (q[1].size() - 1) * 2), 1)
		var field: Array = (ranked(q[0]) + ranked(q[1])).slice(0, int(l.field)); field += _below(land, int(l.field) - field.size(), 57.0); var c := _comp(l.cup, "cup", land, field); c.two = l.two; c.slots = [21, 25, 28, 33, 36, -1] if land == "England" else [2, 15, 21, 25, 28, -1] if l.field == 64 else [15, 21, 25, 28, -1]; _draw_round(c, field); _super_cup(land)
	var eng: Array = (ranked(leagues.England.tiers[0]) + ranked(leagues.England.tiers[1])).slice(0, 32); var lc := _comp("English League Cup", "cup", "England", eng); lc.slots = [2, 9, 15, 18, -1]; lc.two = [2]; lc.gap = 2; lc.final = weekend(28) + 1; _draw_round(lc, eng)
	for land: String in AFRICA: _league(_league_of(land), land, leagues[land].tiers[0], ["h2h", "h2hgd", "gd", "gf"], _days(18, 30), 0)
	_europe(); _africa(); _holders_meet()
	for c in comps: for x in c.ties: _book(c, x)
## The season opens with champions against cup winners; in Spain and Italy four clubs play for it in the winter.
func _super_cup(land: String) -> void:
	var g: Dictionary = leagues[land]; var last: Array = g.last; var a := []; var four := land in ["Spain", "Italy"]
	for i: int in [last[0], int(g.get("cup", last[1])), last[1], int(g.get("cup_second", last[2])), last[2], last[3]]: if not i in a and a.size() < (4 if four else 2): a.append(i)
	var c := _comp(str(LANDS[land].cup).replace("Cup", "Super Cup"), "cup", land, a); c.slots = [20, -1]; c.final = midweek(24)
	if four: _draw_round(c, a)
	else: c.stage = "Final"; _tie(c, weekend(-1), a[0], a[1], "Final", true, true)
func _get_comp(n: String) -> Comp:
	for c in comps: if c.name == n: return c
	return null
func _holders_meet() -> void: # the two European holders in August, the champions of Europe and Africa in December
	var top := ranked(_get_comp("Champions Trophy").clubs); var one: int = hold.get("Champions Trophy", top[0]); var two: int = hold.get("Continental Cup", GONE); var afr: int = hold.get("African Champions", ranked(_get_comp("African Champions").clubs)[0])
	if two == GONE or two == one: two = top[1] if top[1] != one else top[0]
	for q: Array in [["European Super Cup", two, midweek(0)], ["Intercontinental Cup", afr, midweek(18)]]: var c := _comp(q[0], "cup", "", [one, q[1]]); c.slots = [-1]; c.stage = "Final"; _tie(c, q[2], one, q[1], "Final", true, true)
func _busy(d: int, x: Tie, by: int) -> bool:
	for e in range(d - by, d + by + 1): for q: Array in _cal.get(e, []): var y: Tie = q[1]; if y != x and (y.a == x.a or y.a == x.b or y.b == x.a or y.b == x.b): return true
	return false
func _book(c: Comp, x: Tie) -> void:
	while _busy(x.d, x, 0): x.d += 1 # nobody plays twice in a day
	if not _cal.has(x.d): _cal[x.d] = []
	_cal[x.d].append([c, x])
## A cup final on a league weekend: the league match waits for a free evening.
func _postpone(i: int, d: int) -> void:
	for q: Array in _cal.get(d, []).duplicate() + _cal.get(d - 1, []).duplicate():
		var x: Tie = q[1]; if (q[0] as Comp).kind != "league" or not i in [x.a, x.b] or not x.s.is_empty(): continue
		(_cal[x.d] as Array).erase(q); x.d = maxi(open_ + midweek(32), t + 1); while _busy(x.d, x, 1) and x.d < open_ + midweek(40): x.d += 1
		_book(q[0], x)

## Europe: 36 clubs in one table, eight matches each; the second cup has the same shape.
func _europe() -> void:
	var a := []; var b := []
	for land: String in LANDS: var last: Array = leagues[land].last; var n: int = LANDS[land].europe; a += last.slice(0, n); b += last.slice(n, n + 2)
	var o := ranked(second); var h: int = hold.get("Champions Trophy", GONE); if h != GONE and not h in a: a[-1] = h
	o = o.filter(func(i: int) -> bool: return not i in a); a += o.slice(0, 36 - a.size()); o = o.filter(func(i: int) -> bool: return not i in a); b = b.filter(func(i: int) -> bool: return not i in a); b += o.slice(0, 36 - b.size())
	while b.size() < 36: var q: Array = _one(OTHERS); b.append(_invent(q[0], rng.randf_range(62, 66), "")); second.append(b[-1])
	_phase("Champions Trophy", a); _phase("Continental Cup", b)
func _phase(name_: String, of: Array) -> void:
	var c := _comp(name_, "europe", "", of); c.tie = ["gd", "gf", "away", "wins"]; c.stage = "League phase"; var p := ranked(of); var pots := [p.slice(0, 9), p.slice(9, 18), p.slice(18, 27), p.slice(27, 36)]
	for i: int in of: c.table[i] = [0, 0, 0, 0, 0, 0, 0, 0]
	# Eight rounds: against each of the other three pots twice, once at home and once away, and twice inside the own pot (nine is odd, so one from each pot steps outside it).
	var best := []; var least := 999
	for go in 12: # drawn again until no two clubs of one country meet
		for q: Array in pots: _shuffle(q)
		var rounds := []; var same := 0
		for m: Array in [[0, 1, 2, 3], [0, 2, 1, 3], [0, 3, 1, 2]]:
			for turn in 2:
				var a := []
				for e in 2: for k in 9: var x: int = pots[m[e * 2]][k]; var y: int = pots[m[e * 2 + 1]][(k + turn * 4 + 1) % 9]; a.append([x, y] if turn == 0 else [y, x])
				rounds.append(a)
		for turn in 2:
			var a := []; for q: Array in pots: for k in 4: a.append([q[k * 2 + turn], q[k * 2 + 1 + turn]])
			var left := 8 if turn == 0 else 0; a.append([pots[0][left], pots[1][left]]); a.append([pots[2][left], pots[3][left]]); rounds.append(a)
		_keep_apart(rounds, p)
		for a: Array in rounds: for x: Array in a: same += int(clubs[x[0]].land == clubs[x[1]].land)
		if same < least: least = same; best = rounds
		if least == 0: break
	_shuffle(best); _home_and_away(best)
	for k in 8: for x: Array in best[k]: _tie(c, midweek([4, 8, 10, 11, 14, 16, 22, 23][k]) + int(name_ != "Champions Trophy"), x[0], x[1], "Matchday %d" % (k + 1))
## Clubs of one country do not meet, and nobody meets the same club twice: opponents from the same pots are exchanged until it holds.
func _keep_apart(rounds: Array, order_: Array) -> void:
	var met := {}; var pot := {}; for i in order_.size(): pot[order_[i]] = i / 9
	var key := func(x: int, y: int) -> int: return mini(x, y) * 100000 + maxi(x, y)
	for a: Array in rounds: for x: Array in a: var k: int = key.call(x[0], x[1]); met[k] = int(met.get(k, 0)) + 1
	for turn in 40:
		var bad := 0
		for a: Array in rounds:
			for x: Array in a:
				if clubs[x[0]].land != clubs[x[1]].land and met[key.call(x[0], x[1])] < 2: continue
				bad += 1; var from := rng.randi() % a.size()
				for q in a.size():
					var u: Array = a[(q + from) % a.size()]; if u == x: continue
					var y: Array = u if pot[u[1]] == pot[x[1]] and pot[u[0]] == pot[x[0]] else [u[1], u[0]]
					if pot[y[1]] != pot[x[1]] or pot[y[0]] != pot[x[0]]: continue
					var c1: int = key.call(x[0], y[1]); var c2: int = key.call(y[0], x[1])
					if clubs[x[0]].land == clubs[y[1]].land or clubs[y[0]].land == clubs[x[1]].land or int(met.get(c1, 0)) > 0 or int(met.get(c2, 0)) > 0: continue
					met[key.call(x[0], x[1])] -= 1; met[key.call(y[0], y[1])] -= 1; met[c1] = 1; met[c2] = 1; var old: int = x[1]; var other: int = y[1]; var yh: int = y[0]
					x[1] = other; u[0] = yh; u[1] = old; bad -= 1; break
		if bad == 0: return
## Four at home and four away for everybody: walk from club to club along the matches, each one at home to the next, until every match is walked.
func _home_and_away(rounds: Array) -> void:
	var of := {}; for a: Array in rounds: for x: Array in a: for i: int in x: if not of.has(i): of[i] = []
	for a: Array in rounds: for x: Array in a: for i: int in x: of[i].append(x)
	var walked := {}
	for first: int in of:
		var at := first
		while true:
			var next := []
			for x: Array in of[at]: if not walked.has("%d %d" % [mini(x[0], x[1]), maxi(x[0], x[1])]): next = x; break
			if next.is_empty(): break
			walked["%d %d" % [mini(next[0], next[1]), maxi(next[0], next[1])]] = true; var to: int = next[1] if next[0] == at else next[0]; next[0] = at; next[1] = to; at = to
## Africa: sixteen clubs in four groups of four, home and away; two go through.
func _africa() -> void:
	var a := []; for land: String in AFRICA: a += leagues[land].last.slice(0, 2)
	a = ranked(a); var h: int = hold.get("African Champions", GONE); if h != GONE and not h in a: a[-1] = h
	var c := _comp("African Champions", "africa", "", a); c.tie = ["h2h", "h2hgd", "gd", "gf"]; c.stage = "Second round"; var low := a.slice(12); _shuffle(low)
	for k in 4: _two_legs(c, low[k * 2], low[k * 2 + 1], midweek(4), midweek(9), "Second round")
func _groups(c: Comp, of: Array, n: int, days: Array) -> void:
	var g := []; var p := ranked(of); c.stage = "Groups"; for k in n: g.append([])
	for i in p.size(): g[i % n if i / n % 2 == 0 else n - 1 - i % n].append(p[i])
	c.groups = g
	for q: Array in g:
		for i: int in q: c.table[i] = [0, 0, 0, 0, 0, 0, 0, 0]
		for d in days.size(): var m: Array = [[0, 3, 1, 2], [2, 0, 3, 1], [0, 1, 2, 3]][d % 3]; for e in 2: var x: int = q[m[e * 2]]; var y: int = q[m[e * 2 + 1]]; _tie(c, days[d], x if d < 3 else y, y if d < 3 else x, "Group match %d" % (d + 1))
func _two_legs(c: Comp, a: int, b: int, d1: int, d2: int, r: String) -> void: _tie(c, d1, a, b, r, false, false, 1); _tie(c, d2, b, a, r, false, false, 2)
static func _round_name(n: int) -> String: return {2: "Final", 4: "Semi-final", 8: "Quarter-final"}.get(n, "Round of %d" % n)
func _draw_round(c: Comp, a: Array) -> void:
	var b := a.duplicate(); var n := b.size(); var r := _round_name(n); var slot: int = c.slots[c.step]; c.stage = r
	if c.step == 0: # the big clubs are kept apart in their first round and visit the small ones
		var big := b.slice(0, n / 2); var small := b.slice(n / 2); _shuffle(small); b = []; for i in big.size(): b += [small[i], big[i]]
	else: _shuffle(b)
	for i in range(0, n, 2):
		if n == 2:
			var d: int = c.final if c.final >= 0 else weekend(41) - int(c.land != "England"); if c.final >= 0: _postpone(b[0], open_ + d); _postpone(b[1], open_ + d)
			_tie(c, d, b[0], b[1], r, true, true)
		elif n == 4 and 2 in c.two: _two_legs(c, b[i], b[i + 1], midweek(slot), midweek(slot + c.gap if slot + c.gap < 31 else 36), r)
		else: _tie(c, midweek(slot) - int(i % 4 == 0), b[i], b[i + 1], r, true, c.name.ends_with("Super Cup"))
	c.step += 1

# ---- tables
static func ranking(c: Comp, only := []) -> Array:
	var a: Array = (only if only else c.table.keys()).duplicate(); var q: Dictionary = c.table; var mini_ := {}; for i: int in a: mini_[i] = [0, 0]
	if "h2h" in c.tie: # level on points: first what they did against each other
		var pts := {}; for i: int in a: if not pts.has(q[i][6]): pts[q[i][6]] = {}
		for i: int in a: pts[q[i][6]][i] = true
		for x in c.ties:
			if x.s.is_empty() or x.leg or x.ko or not mini_.has(x.a) or not mini_.has(x.b) or q[x.a][6] != q[x.b][6]: continue
			mini_[x.a][0] += 3 if x.s[0] > x.s[1] else int(x.s[0] == x.s[1]); mini_[x.b][0] += 3 if x.s[1] > x.s[0] else int(x.s[0] == x.s[1]); mini_[x.a][1] += x.s[0] - x.s[1]; mini_[x.b][1] += x.s[1] - x.s[0]
	var key := {}
	for i: int in a: var v: Array = q[i]; var k := [v[6]]; for w: String in c.tie: k.append({"gd": v[4] - v[5], "gf": v[4], "h2h": mini_[i][0], "h2hgd": mini_[i][1], "wins": v[1], "away": v[7]}[w]); key[i] = k
	a.sort_custom(func(x: int, y: int) -> bool: return key[x] > key[y] if key[x] != key[y] else x < y); return a
## [man, goals (or set up, or whatever k is), matches], best first.
func scorers(c: Comp, k := 1, n := 10) -> Array:
	var a := []; for i: int in c.men: if c.men[i][k] > 0: a.append([i, c.men[i][k], c.men[i][0]])
	a.sort_custom(func(x: Array, y: Array) -> bool: return x[1] > y[1] or x[1] == y[1] and (x[2] < y[2] or x[2] == y[2] and x[0] < y[0])); return a.slice(0, n)

# ---- a day
func advance() -> void:
	if _cal.has(t): (_cal[t] as Array).sort_custom(func(x: Array, y: Array) -> bool: return x[1].id < y[1].id) # the same order in a world read from the store
	for q: Array in _cal.get(t, []): if (q[1] as Tie).s.is_empty(): _simulate(q[0], q[1])
	_after_day(); t += 1; _morning()
func _poisson(l: float) -> int:
	var p := exp(-l); var s := p; var k := 0; var u := rng.randf(); while u > s and k < 12: k += 1; p *= l / k; s += p
	return k
func _simulate(c: Comp, x: Tie) -> void:
	var men := []; var p := [0.0, 0.0]
	for s in 2:
		var q := clubs[[x.a, x.b][s]]; var m := picked(q); men.append(m); var posts: Array = FORMS[q.form]
		for i in 11: p[s] += (suits(m[i], posts[i]) - (100.0 - wind(m[i])) * 0.10) / 11.0
		p[s] += (q.craft - 66.0) * 0.05 + rng.randfn(0.0, 1.6)
	if not x.n: p[0] += 1.9
	var d: float = p[0] - p[1]; var g := [_poisson(1.36 * exp(d * 0.055)), _poisson(1.36 * exp(-d * 0.055))]; var long := false
	if (x.ko or x.leg == 2) and _level(c, x, g): # extra time, then penalties
		long = true; g[0] += _poisson(0.45 * exp(d * 0.05)); g[1] += _poisson(0.45 * exp(-d * 0.05))
		if _level(c, x, g):
			var k := [0, 0]; for i in 5: for s in 2: k[s] += int(rng.randf() < 0.76 + (d if s == 0 else -d) * 0.004)
			while k[0] == k[1]: for s in 2: k[s] += int(rng.randf() < 0.74)
			x.p = k
	x.s = g; var on := []; var came := []
	for s in 2: # who comes on: after the hour, three to five of the bench
		var q: Array[Man] = men[s].slice(11); var into: Array[Man] = []; for m: Man in q: if into.size() < 5 and m.pos != "GK" and rng.randf() < 0.62: into.append(m)
		on.append(men[s].slice(0, 11)); came.append(into)
	for s in 2:
		for i in int(g[s]):
			var at := rng.randi_range(1, 120 if long else 90)
			if rng.randf() < 0.03: var back: Array = on[1 - s].filter(func(m: Man) -> bool: return LINE[m.pos] == 1); x.ev.append_array([OWN, s, (back[rng.randi() % back.size()] if back else on[1 - s][0]).id, at, 0]); continue
			var there: Array = on[s] + (came[s] if at > 62 else []); var by := _by(there, SCORES, 1, null); var give := _by(there, GIVES, 2, by) if rng.randf() < 0.75 else null; x.ev.append_array([GOAL, s, by.id, at, give.id if give else 0])
		for m: Man in on[s]:
			if rng.randf() < (0.24 if m.pos in ["CB", "DM"] else 0.13): x.ev.append_array([YELLOW, s, m.id, rng.randi_range(5, 90), 0])
			elif rng.randf() < 0.0045: x.ev.append_array([RED, s, m.id, rng.randi_range(20, 90), 0])
	record(c, x, on, came)
func _by(men: Array, w: Dictionary, k: int, but: Man) -> Man:
	var a := PackedFloat32Array(); var sum := 0.0
	for m: Man in men: sum += 0.0 if m == but or m.pos == "GK" else w[m.pos] * pow(maxf(m.can[k], 20.0) / 60.0, 1.5); a.append(sum)
	var u := rng.randf() * sum; for i in a.size(): if u < a[i]: return men[i]
	return men[-1] if men[-1] != but else men[-2]
func _level(c: Comp, x: Tie, g: Array) -> bool:
	if x.leg != 2: return g[0] == g[1]
	var f := _first_leg(c, x); return g[0] + f.s[1] == g[1] + f.s[0]
static func _first_leg(c: Comp, x: Tie) -> Tie:
	for y in c.ties: if y.leg == 1 and y.a == x.b and y.b == x.a and y.r == x.r: return y
	return null
static func winner(c: Comp, x: Tie) -> int:
	if x.p: return x.a if x.p[0] > x.p[1] else x.b
	if x.leg == 2: var f := _first_leg(c, x); return x.a if x.s[0] + f.s[1] > x.s[1] + f.s[0] else x.b
	return x.a if x.s[0] > x.s[1] else x.b

## The match is over. Everything that anybody knows about it is counted here, and only here, from its score and its events.
func record(c: Comp, x: Tie, on: Array, came: Array, marks := {}) -> void:
	if c.table.has(x.a) and not x.leg and not x.ko:
		for s in 2: var q: Array = c.table[[x.a, x.b][s]]; var f: int = x.s[s]; var g: int = x.s[1 - s]; q[0] += 1; q[1 if f > g else 2 if f == g else 3] += 1; q[4] += f; q[5] += g; q[6] += 3 if f > g else int(f == g); q[7] += f * s
	var did := {} ## man -> [goals, set up, yellow, red]
	for i in range(0, x.ev.size(), 5):
		var k := x.ev[i]; var m := x.ev[i + 2]; if k == OWN or k == GIVEN: continue
		if not did.has(m): did[m] = [0, 0, 0, 0]
		did[m][[0, 0, 0, 2, 3][k]] += 1; var h := x.ev[i + 4]
		if h: if not did.has(h): did[h] = [0, 0, 0, 0]
		if h: did[h][1] += 1
	for s in 2:
		var q := clubs[[x.a, x.b][s]]; var f: int = x.s[s]; var g: int = x.s[1 - s]; q.run = (q.run + ("W" if f > g else "D" if f == g else "L")).right(5); if s == 0 and not x.n: q.cash += _gate(q, c)
		for m in q.men: if m.ban > 0: m.ban -= 1
		for m: Man in on[s] + came[s]:
			var full: bool = m in on[s]; var mins := 90 if full else 25; var h: Array = did.get(m.id, [0, 0, 0, 0]); var back: bool = LINE[m.pos] <= 1
			var v: float = 6.4 + (0.45 if f > g else -0.35 if f < g else 0.0) + rng.randfn(0.0, 0.45) + (0.5 if back and g == 0 else -0.18 * g if back else 0.0) + h[0] * 1.0 + h[1] * 0.6 - h[3] * 1.6; v = marks.get(m.id, snappedf(clampf(v, 3.0, 10.0), 0.1))
			if not m.now.has(q.id): m.now[q.id] = [0, 0, 0, 0, 0, 0.0]
			if not c.men.has(m.id): c.men[m.id] = [0, 0, 0, 0, 0]
			var z: Array = m.now[q.id]; var y: Array = c.men[m.id]; z[0] += 1; y[0] += 1; z[5] += v
			for k in 4: z[k + 1] += h[k]; y[k + 1] += h[k]
			if q.street: pass
			elif h[3]: m.ban += 1 + rng.randi() % 3
			elif h[2] and int(m.sum(3)) % 5 == 0: m.ban += 1
			m.last = v; m.month += mins; m.fresh = clampf(wind(m) - mins * 0.33 * (1.45 - (m.can[4] if m.can.size() > 4 else 70.0) / 130.0), 25.0, 100.0); m.seen = t
			if not q.street and rng.randf() < 0.0085 * mins / 90.0 * (1.6 - m.fresh / 100.0): _hurt(m)
	if x.r == "Final" and x.leg != 1: _crowned(c, winner(c, x))
func _hurt(m: Man) -> void: var h: Array = HURTS[mini(int(rng.randf() * rng.randf() * 8.6), 7)]; m.hurt = t + maxi(int(h[1] * rng.randf_range(0.7, 1.35)), 1); m.ail = h[0]; if h[1] > 10 and m.all > 82.0: tell("injury", "%s out with %s" % [m.name, h[0]], m.club, m.id)
static func _gate(q: Crew, c: Comp) -> float: return q.seats * clampf(0.62 + (q.power - 60.0) * 0.012 + (0.1 if c.kind in ["europe", "africa"] else 0.0), 0.25, 1.0) * clampf(8.0 + (q.power - 50.0) * 1.35, 4.0, 60.0)
func tell(kind: String, head: String, club := GONE, man := 0) -> void: news.push_front([t, kind, head, club, man]); if news.size() > 120: news.resize(120)

# ---- what follows from a day: next rounds and prizes
func _after_day() -> void:
	var seen := {}
	for q: Array in _cal.get(t, []).duplicate():
		var c: Comp = q[0]; if seen.has(c) or c.kind == "league" or c.won != GONE: continue
		seen[c] = true; if c.ties.any(func(x: Tie) -> bool: return x.s.is_empty()): continue
		var at := c.ties.size(); _next_round(c)
		for k in range(at, c.ties.size()):
			var x := c.ties[k]; x.d = maxi(x.d, t + 1); for j in 6: if _busy(x.d, x, 0 if x.n else 1): x.d += 1 # nor two days running, if it can be helped
			_book(c, x)
func _next_round(c: Comp) -> void:
	var on := []; for x in c.ties: if x.r == c.stage and (x.ko or x.leg == 2): on.append(winner(c, x))
	var pay := 1.0 if c.name == "Champions Trophy" else 0.25; var n := on.size(); var r := _round_name(n)
	match c.kind:
		"cup": if n > 1: _draw_round(c, on)
		"europe":
			if c.stage == "League phase":
				c.rank = ranking(c); c.stage = "Play-off"; for i in 36: clubs[c.rank[i]].cash += 2.1e6 * pay * ((36 - i) * 0.12 + c.table[c.rank[i]][1])
				for k in 8: _two_legs(c, c.rank[23 - k], c.rank[8 + k], midweek(26), midweek(27), "Play-off") # the 9th to the 24th; the higher placed at home second
			elif c.stage == "Play-off": c.stage = "Round of 16"; for k in 8: _two_legs(c, on[7 - k], c.rank[k], midweek(29), midweek(30), "Round of 16")
			else:
				c.stage = r; if n > 1: _shuffle(on)
				for i: int in on: clubs[i].cash += 9e6 * pay
				if n == 2: _tie(c, weekend(42), on[0], on[1], r, true, true)
				elif n > 2: for k in range(0, n, 2): _two_legs(c, on[k], on[k + 1], midweek(34 if n == 8 else 37), midweek(35 if n == 8 else 38), r)
		"africa":
			if c.stage == "Second round": _groups(c, c.clubs.slice(0, 12) + on, 4, [midweek(14), midweek(16), midweek(22), midweek(23), midweek(26), midweek(27)])
			elif c.stage == "Groups":
				var a := []; var b := []; for g: Array in c.groups: var q := ranking(c, g); a.append(q[0]); b.append(q[1])
				b.reverse(); c.stage = "Quarter-final"; for k in 4: _two_legs(c, b[k], a[k], midweek(33), midweek(34), "Quarter-final")
			elif n > 1: c.stage = r; for k in range(0, n, 2): _two_legs(c, on[k], on[k + 1], midweek(37) if n == 4 else midweek(40), midweek(38) if n == 4 else weekend(41) + 1, r)
func _crowned(c: Comp, i: int) -> void: c.won = i; hold[c.name] = i; _honour(c, i); clubs[i].cash += {"cup": 3e6 if c.clubs.size() > 4 else 1.5e6, "europe": 2.5e7 * (1.0 if c.name == "Champions Trophy" else 0.25), "africa": 4e6}.get(c.kind, 0.0)
func _honour(c: Comp, i: int) -> void:
	var g := scorers(c, 1, 1); var m: int = g[0][0] if g else 0; clubs[i].cups.append([season + 1, c.name]); honours.append([season + 1, c.name, i, clubs[i].name, m, who[m].name if who.has(m) else "", g[0][1] if g else 0]); tell("trophy", "%s win the %s" % [clubs[i].name, c.name], i)

func _morning() -> void:
	var q := date(); if q.weekday == 1: _week()
	if q.day == 1: _month()
	if window(): _market()
	if day() >= 364: _season_over()
func _week() -> void:
	for c in clubs:
		if c.street: continue
		c._xi = []; c.power = strength(c); var pay := 0.0; for m in c.men: pay += m.wage
		c.cash += exp((c.power - 60.0) * 0.135) * 5.0e4 - c.seats * 0.2 - pay * (1.60 + 0.65 * clampf((c.power - 60.0) / 25.0, 0.0, 1.0))
## Men grow by playing and by training: how much is left in him, his age, his minutes this month, how he played. After thirty the legs go first.
func _month() -> void:
	for c in clubs:
		if c.street: continue
		for m in c.men:
			var mins := minf(m.month / 360.0, 1.0); m.month = 0; var young := 1.0 if m.age <= 19 else 0.95 if m.age <= 21 else 0.80 if m.age <= 23 else 0.55 if m.age <= 26 else 0.28 if m.age <= 29 else 0.0; var form := clampf((m.last - 6.0) * 0.35, -0.1, 0.6) if mins > 0.0 else 0.0
			if m.hurt <= t: m.xp += (minf(maxf(m.cap - m.all, 0.0), 14.0) * 0.036 + 0.03) * young * (0.34 + 0.95 * mins + form * 0.4 + (c.power - 60.0) * 0.004)
			if m.age >= 31: m.xp -= (0.03 + 0.035 * (m.age - 31)) * (0.65 if m.pos == "GK" and m.age < 36 else 1.0) * (1.15 - 0.4 * mins)
			if absf(m.xp) >= 0.5 and (m.xp < 0.0 or m.all < m.cap): _step(m, m.xp); m.xp = 0.0
			m.xp = clampf(m.xp, -1.0, 1.0)
		if c.cash < 0.0 and c.men.size() > 20: # in debt: somebody has to be sold
			var a := c.men.filter(func(m: Man) -> bool: return m.loan == GONE); a.sort_custom(func(x: Man, y: Man) -> bool: return x.all > y.all); if a.size() > 4: a[1 + rng.randi() % 3].listed = true
func _step(m: Man, by: float) -> void:
	for i in m.can.size(): m.can[i] = clampf(m.can[i] + by * (1.0 if by > 0.0 or m.pos == "GK" else [2.0, 0.8, 0.3, 0.6, 1.3][i]) * rng.randf_range(0.6, 1.4), 20.0, 97.0)
	_count(m)

# ---- the market among the clubs
func ask(m: Man) -> float:
	var c := clubs[m.club]; var rank := 0; for x in c.men: rank += int(x.all > m.all)
	var left := m.until - season; return snappedf(maxf(worth(m) * (1.75 if rank < 3 else 1.4 if rank < 8 else 1.15 if rank < 15 else 0.92) * (0.55 if left <= 1 else 0.85 if left == 2 else 1.0) * (0.75 if m.listed else 1.0), 0.05) * 1e6, 5e4)
func move(m: Man, to: int, fee: float, years: int) -> void:
	var from := m.club; if from != GONE: clubs[from].cash += fee; _leaves(m)
	else: free.erase(m)
	clubs[to].cash -= fee; m.wage = int(wage_for(m) * (1.1 if fee > 0.0 else 1.0)); m.until = season + years; m.listed = false; _joins(m, to); moves.push_front([t, m.id, m.name, from, to, fee]); if moves.size() > 200: moves.resize(200)
	if fee > 4e7: tell("transfer", "%s joins %s" % [m.name, clubs[to].name], to, m.id)
func lend(m: Man, to: int) -> void: var from := m.club; _leaves(m); m.loan = from; m.listed = false; _joins(m, to); moves.push_front([t, m.id, m.name, from, to, -1.0]); if moves.size() > 200: moves.resize(200)
func _any() -> Crew: ## of the big game
	var c := clubs[rng.randi() % clubs.size()]
	while c.street: c = clubs[rng.randi() % clubs.size()]
	return c
func _market() -> void:
	free.sort_custom(_better)
	for m in free.slice(0, 40): # free men find a club: the better, the sooner
		if rng.randf() > 0.12: continue
		for k in 30: var c := _any(); if c.men.size() < 27 and c.power > m.all - 7.0 - (6.0 if m.all > 78.0 else 0.0) and c.power < m.all + 5.0: move(m, c.id, 0.0, 1 + rng.randi() % 3); break
	for k in 6: # boys go where they can play
		var c := _any(); if c.men.size() < 24: continue
		var m: Man = _one(c.men); if m.age > 22 or m.all > c.power - 5.0 or m.loan != GONE or m.pos == "GK": continue
		for n in 30: var to := _any(); if to != c and to.men.size() < 27 and absf(to.power - m.all + 1.0) < 4.0: lend(m, to.id); break
	for k in 34:
		var c := _any(); if c.men.size() > 27: continue
		var posts: Array = FORMS[c.form]; var xi := line_up(c); var weak := 1; var low := 99.0
		for i in 11: var v := suits(xi[i], posts[i]) + rng.randf_range(-3, 3); if v < low: low = v; weak = i
		var best: Man = null; var top := low + 0.5
		for n in 150:
			var s := _any(); if s == c or s.men.size() <= 20: continue
			var m: Man = s.men[rng.randi() % s.men.size()]
			if m.pos != posts[weak] or m.all <= top or m.all > c.power + 7.0 or m.loan != GONE or ask(m) > c.cash * 0.6: continue
			top = m.all; best = m
		if best and (best.all - clubs[best.club].power < 6.0 or rng.randf() < 0.3): move(best, c.id, ask(best), 4)

# ---- the end of a season: who goes up and down, contracts, birthdays, farewells, and boys from the academy
func _season_over() -> void:
	for c in clubs: for m: Man in c.men.filter(func(x: Man) -> bool: return x.loan != GONE): var to := m.loan; _leaves(m); m.loan = GONE; _joins(m, to)
	for land: String in leagues:
		var g: Dictionary = leagues[land]; var top := _get_comp(_league_of(land)); var a := ranking(top); _champions(top, a)
		if not LANDS.has(land): g.last = a; g.tiers = [_from_below(land, a, a, 3)]; continue
		var l: Dictionary = LANDS[land]; var low := _get_comp(l.low); var b := ranking(low); _champions(low, b); var n: int = l.down; var up := b.slice(0, 2); var down := a.slice(a.size() - n)
		if l.playoff == "up": up.append(_paper(_paper(b[2], b[5]), _paper(b[3], b[4]))) # third to sixth play for the last place
		elif _paper(a[a.size() - n - 1], b[2]) == b[2]: up.append(b[2]); down.append(a[a.size() - n - 1]) # the club above the drop meets the third from below
		var cup := _get_comp(l.cup); var last := a.duplicate(); if cup.won in a and a.find(cup.won) >= int(l.europe): last.erase(cup.won); last.insert(int(l.europe), cup.won) # the cup winner goes to Europe too
		g.cup = cup.won; var fin := cup.ties[-1]; g.cup_second = fin.b if fin.a == cup.won else fin.a; g.last = last
		g.tiers = [a.filter(func(i: int) -> bool: return not i in down) + up, _from_below(land, b.filter(func(i: int) -> bool: return not i in up), b.filter(func(i: int) -> bool: return not i in up), 3) + down]
	season += 1
	for m in free.filter(func(x: Man) -> bool: return x.age >= 34): free.erase(m); who.erase(m.id)
	for m in free: _year(m)
	for c in clubs:
		if c.street: _street_year(c); continue
		var room := minf(exp((c.power - 60.0) * 0.19) * 1.6e6, 1.3e8); if c.cash > room: c.cash = room + (c.cash - room) * 0.25 # the owners take their profit
		c.cash = maxf(c.cash, -room * 0.5)
		for m in c.men.duplicate():
			if m.age <= 28 and m.sum(0) >= 15 and m.mark() > 6.7: m.cap = minf(95.0, m.cap + rng.randi() % (4 if m.age <= 23 else 3)) # a good season shows there is more in him
			_year(m)
			if m.age >= 34 and rng.randf() < 0.14 * (m.age - 32) - (0.2 if m.pos == "GK" else 0.0) or m.age > 41:
				if m.all > 82.0: tell("farewell", "%s stops at %d" % [m.name, m.age], c.id, m.id)
				_leaves(m); who.erase(m.id)
			elif m.until <= season:
				if rng.randf() < 0.78: m.until = season + 1 + rng.randi() % 4; m.wage = wage_for(m)
				else: _leaves(m); free.append(m)
		for k in 2 + int(rng.randf() < clampf((c.power - 50.0) / 40.0, 0.1, 0.9)): _academy(c)
		for pos: String in ["GK", "GK", "CB", "CB", "RB", "LB", "CM", "CM", "DM", "RW", "LW", "CF"]: # nobody starts a season without a team
			if c.men.size() < 21 or not c.men.any(func(m: Man) -> bool: return m.pos == pos): var m := person(pos, c.power - rng.randf_range(2, 9), 18 + rng.randi() % 9, c.land); m.until = season + 3; _joins(m, c.id)
		while c.men.size() > 25:
			var o: Man = null; var gk := c.men.filter(func(x: Man) -> bool: return x.pos == "GK").size()
			for m in c.men: if (o == null or m.cap + m.all < o.cap + o.all) and (m.pos != "GK" or gk > 2): o = m
			_leaves(o); free.append(o)
		c._xi = []; c.power = strength(c)
	free.sort_custom(_better); for m in free.slice(150): who.erase(m.id)
	free = free.slice(0, 150); _call_up(); open_ = t; if int(date().day) < 4: t += 7; open_ = t
	_new_season()
## The season goes into his book, one line for each club he played for.
func _year(m: Man) -> void:
	for c in m.now: m.past.append([season, c] + m.now[c])
	m.now = {}; m.age += 1; m.xp = clampf(m.xp, -1.0, 1.0)
func _champions(c: Comp, a: Array) -> void:
	c.won = a[0]; for k in a.size(): clubs[a[k]].cash += (a.size() - k) * exp((clubs[a[0]].power - 60.0) * 0.16) * 6e4 / (c.tier + 1)
	_honour(c, a[0])
func _paper(a: int, b: int) -> int: return a if rng.randf() < 1.0 / (1.0 + exp(-(clubs[a].power - clubs[b].power) * 0.16)) else b
## The last of the lowest league we follow go down, and as many come up from beneath it.
func _from_below(land: String, stay: Array, order_: Array, n: int) -> Array:
	var out := order_.slice(order_.size() - n); var level := 0.0; var half := order_.slice(order_.size() / 2); for i: int in half: level += clubs[i].power / half.size()
	_below(land, n + 3, level); var b: Array = leagues[land].below; var up := ranked(b).slice(0, n); for i: int in up: b.erase(i)
	for i: int in out: b.append(i); clubs[i].league = "Lower leagues"
	return stay.filter(func(i: int) -> bool: return not i in out) + up
func _academy(c: Crew) -> void: var m := person(_one(POSTS), c.power - rng.randf_range(12, 22), 16 + rng.randi() % 2, c.land if rng.randf() < 0.85 else ""); m.cap = clampf(m.all + rng.randf_range(6, 24), m.all, 94.0); m.wage = 600; m.until = season + 3; _joins(m, c.id)

# ---- the streets: the clubs the owner plays against in his two careers, his own men, and the matches he plays himself
## list: [name, how good, their four names, their four faces, which of them is the star, shirt, shorts]
func streets(list: Array) -> void:
	for q: Array in list:
		if street.has(q[0]): continue
		var c := Crew.new(); c.id = clubs.size(); c.name = q[0]; c.short = str(q[0]).left(3); c.land = "The streets"; c.league = "Street leagues"; c.street = true; c.a = q[5]; c.b = q[6]; c.power = q[1]; c.craft = q[1]; c.seats = 200; clubs.append(c); street[q[0]] = c.id
		for i in 8:
			var pos: String = ["GK", "CB", "CM", "CF"][i % 4]; var m := person(pos, q[1] - (8.0 if i >= 4 else 0.0) + (3.0 if i == q[4] else 0.0), rng.randi_range(19, 29), _land_of(q[3][i]) if i < 4 else ""); m.wage = 50
			if i < 4: m.name = str(q[2][i]).capitalize(); m.face = q[3][i]
			_joins(m, c.id)
	_call_up()
func _land_of(face: int) -> String: ## a country where men look like this
	var o := []; for k: String in TALK: var kind := str(TALK[k]).get_slice(" ", 2); if face in Nations.FIELD[kind] or face in Nations.KEEPERS[kind]: o.append(k)
	return _one(o) if o else ""
func _street_year(c: Crew) -> void:
	for m: Man in c.men.duplicate():
		_year(m); m.until = season + 2; if m.id in me.values(): continue
		if m.age > 33 and rng.randf() < 0.35 or m.age > 38: var n := person(m.pos, m.all + rng.randf_range(-2.0, 3.0), rng.randi_range(17, 21)); n.wage = 50; _leaves(m); who.erase(m.id); _joins(n, c.id)
## Goalkeeper, defence, midfield and attack: the best of each; no two with one head or one name. [] if the country has not got them.
func best_four(from: Array) -> Array:
	var all := from.duplicate(); all.sort_custom(_better); var o := []
	for of: Array in [["GK"], ["CB", "RB", "LB"], ["CM", "DM", "AM"], ["CF", "RW", "LW"]]:
		for m: Man in all: if m.pos in of and o.all(func(x: Man) -> bool: return x.face != m.face and sir(x) != sir(m)): o.append(m); break
	return o if o.size() == 4 else []
static func sir(m: Man) -> String: return (m.name.substr(m.name.find(" ") + 1) if " " in m.name else m.name).to_upper() ## what is written on his back
static func country(k: String) -> String: return str(Nations.ALL[k][0]).capitalize()
func _call_up() -> void:
	var of := {}; var his := me.values()
	for i: int in who:
		var m: Man = who[i]; if m.club == GONE or i in his: continue
		if not of.has(m.nation): of[m.nation] = []
		of[m.nation].append(m)
	four = {}; for k: String in Nations.ALL: var q := best_four(of.get(country(k), [])); if q: four[k] = q.map(func(m: Man) -> int: return m.id)
## What the game has to know of them on the court, as plain words and numbers: who plays for the street clubs and for the countries.
func seen() -> Dictionary:
	var o := {"street": {}, "land": {}}
	for k: String in street:
		var q := best_four(clubs[street[k]].men.filter(func(m: Man) -> bool: return not m.id in me.values())); if q.is_empty(): continue
		var star := 1; for i in [2, 3]: if q[i].all > q[star].all: star = i
		o.street[k] = {"ids": q.map(func(m: Man) -> int: return m.id), "names": q.map(sir), "faces": q.map(func(m: Man) -> int: return m.face), "star": star}
	for k: String in four: var q: Array = four[k].map(func(i: int) -> Man: return who[i]); o.land[k] = {"ids": four[k], "names": q.map(sir), "faces": q.map(func(m: Man) -> int: return m.face)}
	return o
## One of the owner's own men as he is today. q: name, face, place, can, age, foot, land
func mine(k: String, q: Dictionary, club: String) -> Man:
	var m: Man = who.get(me.get(k, -1))
	if m == null: m = person(["GK", "CB", "CM", "CF"][q.place], 60.0, q.get("age", 18), q.get("land", "")); me[k] = m.id; m.wage = 50
	m.name = str(q.name).capitalize(); m.face = q.face; m.foot = q.get("foot", m.foot); m.pos = ["GK", "CB", "CM", "CF"][q.place]; if q.get("land", "") != "": m.nation = q.land
	m.can = PackedFloat32Array(q.can); _count(m); m.all = 0.0; for v in m.can: m.all += v / m.can.size()
	if q.has("age"): m.age = q.age
	m.cap = maxf(m.cap, m.all); m.until = season + 2; var to: int = street[club]
	if m.club != to:
		if m.club == GONE: free.erase(m)
		var from := m.club; _leaves(m); _joins(m, to); moves.push_front([t, m.id, m.name, from, to, 0.0]); tell("transfer", "%s joins %s" % [m.name, League.YOU if club == "@" else club], to, m.id)
	return m
## Something has happened in one of the careers. Every note has a number and is taken in once.
func note(q: Dictionary) -> void:
	if q.n <= noted: return
	noted = q.n; if q.has("squad"): # the men of the owner's club: who is no longer among them has been sold, or let go
		var still := {}; for z: Dictionary in q.squad: var k := "owner %d %s" % [z.face, z.name]; still[k] = true; mine(k, z, "@")
		for k: String in me.keys(): if k.begins_with("owner ") and not still.has(k): var m: Man = who[me[k]]; me.erase(k); _leaves(m); _gone_to(m, str(q.get("sold", {}).get(k, "")))
	if q.has("man"):
		var new := not me.has("career"); if not new and who[me.career].name != str(q.man.name).capitalize(): var m: Man = who[me.career]; me.erase("career"); _leaves(m); free.append(m); new = true # somebody else has begun
		var m := mine("career", q.man, q.man.club); if new and q.man.get("before", []): m.past.append([season, m.club] + q.man.before) # what he had done before this world was there
	match q.what:
		"round": _street_round(q)
		"abroad": _abroad(q)
		"quit": for k: String in me.keys(): if k.begins_with(q.mode): var m: Man = who[me[k]]; me.erase(k); _leaves(m); free.append(m)
	if q.has("at"): # the world goes on with the career that is furthest
		if not starts.has(q.mode) or q.at < starts[q.mode][2]: starts[q.mode] = [q.at - int(q.what == "round"), t, q.at]
		starts[q.mode][2] = q.at; want = maxi(want, starts[q.mode][1] + roundi((q.at - starts[q.mode][0]) * 36.4))
func _gone_to(m: Man, club: String) -> void:
	if street.has(club) and club != "@": _joins(m, street[club])
	else: free.append(m)
func _whom(w: Variant, side: Crew, but := 0) -> Man: ## from the note to the man; somebody nobody knows is one from the bench
	var m: Man = who.get(w) if w is int else who.get(me.get(w, -1)); if m and m.club == side.id: return m
	var rest := side.men.filter(func(x: Man) -> bool: return x.id != but and not x.id in me.values()); return rest[rng.randi() % rest.size()]
func _another(side: Crew, there: Array) -> Man:
	for x in side.men: if not x in there and not x.id in me.values(): return x
	return null
## matches: [club, club, goals, goals, what happened or [], who played or [], marks]; the first is his own.
func _street_round(q: Dictionary) -> void:
	var c: Comp = null; for z in comps: if z.kind == "street" and z.name == q.title and z.land == q.mode and z.clubs.size() == 6 and q.clubs.all(func(k: String) -> bool: return street[k] in z.clubs): c = z
	if c == null:
		c = _comp(q.title, "street", q.mode, q.clubs.map(func(k: String) -> int: return street[k])); for i: int in c.clubs: c.table[i] = [0, 0, 0, 0, 0, 0, 0, 0]
	for z: Array in q.matches:
		var a := clubs[street[z[0]]]; var b := clubs[street[z[1]]]; var x := Tie.new(); x.id = next_tie; next_tie += 1; x.d = t; x.a = a.id; x.b = b.id; x.r = "Round %d" % q.round; x.n = true; x.s = [z[2], z[3]]; c.ties.append(x); var on := [[], []]; var marks := {}
		for s in 2:
			var side: Crew = [a, b][s]
			for w: Variant in (z[5][s] if z[5] else []):
				var m := _whom(w, side); if m in on[s]: m = _another(side, on[s])
				if m: on[s].append(m)
			if on[s].is_empty(): # drawn by lot: the owner's own men were not there, or it would have been told
				var rest := side.men.filter(func(m: Man) -> bool: return not m.id in me.values()); on[s] = best_four(rest); if on[s].is_empty(): on[s] = rest.slice(0, 4)
		if z[5]:
			for e: Array in z[4]: # kind, side, who, minute, who set it up
				if e[0] == GIVEN: x.ev.append_array([GIVEN, e[1], 0, e[3], 0]); continue
				var m := _whom(e[2], [a, b][1 - e[1] if e[0] == OWN else e[1]]); var h := 0; if str(e[4]) != "0" and e[0] == GOAL: h = _whom(e[4], [a, b][e[1]], m.id).id
				x.ev.append_array([e[0], e[1], m.id, e[3], h if h != m.id else 0])
				for w: int in [m.id, h]: if w and not who[w] in on[0] + on[1]: on[0 if who[w].club == a.id else 1].append(who[w])
			for w: Variant in z[6]: var m: Man = who.get(w) if w is int else who.get(me.get(w, -1)); if m: marks[m.id] = z[6][w]
		else:
			for s in 2: for i in int(x.s[s]): var by := _by(on[s], SCORES, 1, null); var h := _by(on[s], GIVES, 2, by) if rng.randf() < 0.6 else null; x.ev.append_array([GOAL, s, by.id, rng.randi_range(1, 90), h.id if h and h != by else 0])
		record(c, x, on, [[], []], marks)
func _abroad(q: Dictionary) -> void:
	var z: Array = q.match; var ev := PackedInt32Array(); var on := [[], []]; var known := func(w: Variant) -> int: var i: int = w if w is int else me.get(w, 0); return i if who.has(i) else 0
	for s in 2: for w: Variant in z[5][s]: var i: int = known.call(w); if i and not i in on[s]: on[s].append(i); who[i].caps += 1
	for e: Array in z[4]: var i: int = known.call(e[2]); ev.append_array([e[0], e[1], i, e[3], known.call(e[4])]); if e[0] == GOAL and i: who[i].capgoals += 1
	abroad.append([t, q.title, z[0], z[1], [z[2], z[3]], ev, on])

# ---- does everything say the same? Counted again from the matches themselves.
func wrong() -> Array:
	var o := []; var at := {}; var made := {}; var nums := {}; var days := {}
	for c in clubs:
		for m in c.men:
			if at.has(m.id): o.append("man %d stands twice" % m.id)
			at[m.id] = c.id; if m.club != c.id or who.get(m.id) != m: o.append("man %d does not know his club" % m.id)
		if c.men.size() < (4 if c.street else 16): o.append("%s has %d men" % [c.name, c.men.size()])
		if is_nan(c.cash) or is_nan(c.power): o.append(c.name + " has no number")
	for m in free:
		if at.has(m.id) or m.club != GONE or who.get(m.id) != m: o.append("free man %d has a club" % m.id)
		at[m.id] = GONE
	if at.size() != who.size(): o.append("%d men stand somewhere, %d are known" % [at.size(), who.size()])
	for c in comps:
		var tab := {}; var men := {}; var goals := 0; var own := 0; for i in c.table: tab[i] = [0, 0, 0, 0, 0, 0, 0, 0]
		if c.clubs.size() != _each(c.clubs): o.append(c.name + " has a club twice")
		for x in c.ties:
			if nums.has(x.id): o.append("match %d twice" % x.id)
			nums[x.id] = true; var k1 := "%d %d" % [x.d, x.a]; var k2 := "%d %d" % [x.d, x.b]; if c.kind != "street" and (days.has(k1) or days.has(k2)): o.append("a club plays twice on day %d" % x.d)
			if c.kind != "street": days[k1] = true; days[k2] = true
			if x.s.is_empty():
				if x.d < t: o.append("match %d was never played" % x.id)
				if x.ev: o.append("match %d has goals and no score" % x.id)
				continue
			var g := [0, 0]
			for i in range(0, x.ev.size(), 5):
				var k := x.ev[i]; if k <= OWN or k == GIVEN: g[x.ev[i + 1]] += 1
				if k == OWN or k == GIVEN: own += 1; continue
				var w := x.ev[i + 2]; if not men.has(w): men[w] = [0, 0, 0, 0]
				men[w][[0, 0, 0, 2, 3][k]] += 1; var h := x.ev[i + 4]; if h == w: o.append("match %d: he set up his own goal" % x.id)
				if h and not men.has(h): men[h] = [0, 0, 0, 0]
				if h: men[h][1] += 1
			if g != x.s: o.append("match %d ended %s, its goals say %s" % [x.id, x.s, g])
			goals += x.s[0] + x.s[1]
			if c.table.has(x.a) and not x.leg and not x.ko: for s in 2: var q: Array = tab[[x.a, x.b][s]]; var f: int = x.s[s]; var e: int = x.s[1 - s]; q[0] += 1; q[1 if f > e else 2 if f == e else 3] += 1; q[4] += f; q[5] += e; q[6] += 3 if f > e else int(f == e); q[7] += f * s
			if (x.ko or x.leg == 2) and winner(c, x) == GONE: o.append("match %d has no winner" % x.id)
		if tab != c.table: o.append(c.name + ": the table is not what the matches say")
		var sum := 0
		for w: int in c.men:
			sum += c.men[w][1]; if c.men[w].slice(1) != men.get(w, [0, 0, 0, 0]): o.append("%s: man %d has %s, the matches say %s" % [c.name, w, c.men[w].slice(1), men.get(w)])
			if not made.has(w): made[w] = [0, 0, 0, 0, 0]
			for k in 5: made[w][k] += c.men[w][k]
		if sum + own != goals: o.append("%s: %d goals, scored by somebody %d" % [c.name, goals, sum + own])
	for i in who: var m: Man = who[i]; var q: Array = made.get(i, [0, 0, 0, 0, 0]); for k in 5: if int(m.sum(k)) != q[k]: o.append("man %d: his book says %d, the competitions %d (%d)" % [i, int(m.sum(k)), q[k], k])
	var caps := {}
	for q: Array in abroad:
		for side: Array in q[6]: for i: int in side: caps[i] = caps.get(i, [0, 0]); caps[i][0] += 1
		for i in range(0, q[5].size(), 5): if q[5][i] == GOAL and q[5][i + 2]: caps[q[5][i + 2]] = caps.get(q[5][i + 2], [0, 0]); caps[q[5][i + 2]][1] += 1
	for i in who: if [who[i].caps, who[i].capgoals] != caps.get(i, [0, 0]): o.append("man %d: %d caps, %d goals for his country, the matches say %s" % [i, who[i].caps, who[i].capgoals, caps.get(i)])
	for k: String in me: if not who.has(me[k]): o.append("%s is nobody" % k)
	for k: String in street: if not clubs[street[k]].street: o.append(k + " is no street club")
	var in_ := {}; for land: String in leagues: for l: Array in leagues[land].tiers + [leagues[land].below]:
		for i: int in l:
			if in_.has(i): o.append("%s plays in two leagues" % clubs[i].name)
			in_[i] = true
	for land: String in LANDS: if leagues[land].tiers[0].size() != int(LANDS[land].n) or leagues[land].tiers[1].size() != int(LANDS[land].m): o.append(land + ": wrong number of clubs")
	return o
static func _each(a: Array) -> int:
	var d := {}; for i in a: d[i] = true
	return d.size()

# ---- keeping it
static func _pack(x: Object) -> Array: return x.KEEP.map(func(k: String) -> Variant: return x.get(k))
static func _open(x: Object, a: Array) -> Object:
	for i in mini(a.size(), x.KEEP.size()): x.set(x.KEEP[i], a[i])
	return x
const KEEP := ["leagues", "second", "hold", "honours", "news", "moves", "season", "t", "open_", "next_man", "next_tie", "_taken", "street", "me", "four", "abroad", "noted", "starts", "want"]
func pack() -> Dictionary:
	var o := {"v": 1, "seed": rng.seed, "state": rng.state, "clubs": clubs.map(_pack), "men": [], "free": free.map(_pack), "comps": [], "ties": [], "xi": []}
	for c in clubs: o.men.append(c.men.map(_pack)); o.xi.append(PackedInt32Array(c._xi.map(func(m: Man) -> int: return m.id))) # the eleven of this week is kept too, or a world read on a Wednesday would pick another
	for c in comps: o.comps.append(_pack(c)); o.ties.append(c.ties.map(_pack))
	for k in KEEP: o[k] = get(k)
	return o
func unpack(o: Variant) -> bool:
	if not o is Dictionary or o.get("v", 0) != 1 or not o.get("clubs") is Array or not o.get("men") is Array or o.men.size() != o.clubs.size(): return false
	clubs = []; who = {}; free = []; comps = []; _cal = {}; rng.seed = o.seed; rng.state = o.state; for k in KEEP: set(k, o[k])
	for i in o.clubs.size():
		var c: Crew = _open(Crew.new(), o.clubs[i])
		for a: Array in o.men[i]: var m: Man = _open(Man.new(), a); who[m.id] = m; c.men.append(m)
		for id in o.xi[i]: c._xi.append(who[id])
		clubs.append(c)
	for a: Array in o.free: var m: Man = _open(Man.new(), a); who[m.id] = m; free.append(m)
	for i in o.comps.size():
		var c: Comp = _open(Comp.new(), o.comps[i]); comps.append(c)
		for a: Array in o.ties[i]:
			var x: Tie = _open(Tie.new(), a); c.ties.append(x); if c.kind == "street": continue
			if not _cal.has(x.d): _cal[x.d] = []
			_cal[x.d].append([c, x])
	return true
func save(file := FILE) -> bool:
	var f := FileAccess.open_compressed(file + ".new", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD); if f == null: return false
	f.store_var(pack()); f.close(); return DirAccess.rename_absolute(file + ".new", file) == OK # never half a file
func fetch(file := FILE) -> bool:
	if not FileAccess.file_exists(file): return false
	var f := FileAccess.open_compressed(file, FileAccess.READ, FileAccess.COMPRESSION_ZSTD); return f != null and unpack(f.get_var())
