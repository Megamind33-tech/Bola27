class_name League extends RefCounted
## The league he plays alone against the game: four divisions of six teams, everybody once against everybody. The first two go up, the last one goes down.
## His own matches are played on the court; the others are drawn by lot, by how good the teams are. All names are made up.
const DIVISIONS := ["STREET LEAGUE", "DISTRICT LEAGUE", "CITY LEAGUE", "NATIONAL LEAGUE"]
const EASY := [0.95, 1.2, 1.45, 1.7] ## how good they are in each
const TEAMS := [["RED CLAY", "TIN ROOF", "BUS STOP BOYS", "CORNER SHOP", "DUST ROAD"], ["MARKET LANE", "RAILSIDE", "NIGHT SHIFT", "BRIDGE END", "WATER TOWER"], ["ROOFTOP KINGS", "FLOODLIGHT", "COPPER LANE", "SIXTH STREET", "THE FOUNDRY"], ["CAGE MASTERS", "IRON CURB", "GOLDEN HOUR", "BLACK TARMAC", "LAST BUS HOME"]]
const SHIRTS := [[Color(0.43, 0.05, 0.05), Color(0.75, 0.75, 0.74)], [Color(0.72, 0.72, 0.70), Color(0.05, 0.05, 0.055)], [Color(0.62, 0.20, 0.02), Color(0.05, 0.05, 0.055)], [Color(0.05, 0.05, 0.055), Color(0.05, 0.05, 0.055)], [Color(0.22, 0.05, 0.30), Color(0.72, 0.72, 0.70)]]
static var YOU := "BOLA 27" ## what the owner calls his club
const FILE := "user://league.cfg"
var file := FILE if OS.has_feature("mobile") else "" ## the checks give it one of their own
var main
var division := 0
var round_ := 0
var rows := [] ## for each team, he first: [won, drawn, lost, scored, let in]
var coins := 0 ## gold coins: earned by playing, in every mode, never bought
var cups := [] ## what he has won: [which cup, what it says, where, how often, the day of the last]
var titles := 0
var season := 1
var matches := 0 ## so many have been played on this phone: every one has its number (see Ledger)
var one := false
var results := [] ## of the last round, for the strip on the first page
var sore := [] ## who has beaten him, until he has beaten them
var said := "" ## what the last match brought
var ended := "" ## the season is over: what it brought
var dice := RandomNumberGenerator.new()

func _init(m) -> void: main = m; dice.randomize(); _fresh(); fetch()
func _fresh() -> void:
	rows = []; round_ = 0; ended = ""
	for i in 6: rows.append([0, 0, 0, 0, 0])
func name_of(i: int) -> String: return YOU if i == 0 else TEAMS[division][i - 1]
func level(i: int) -> float: return clampf(EASY[division] + 0.05 * (i - 3), 0.0, 2.0)
static func skill(v: float) -> int: return roundi(lerpf(78, 97, clampf((v - 0.85) / 1.15, 0.0, 1.0)))
func points(i: int) -> int: return rows[i][0] * 3 + rows[i][1]
## Everybody once against everybody: the first stands still, the others go round.
func pairs(r: int) -> Array:
	var ring := [0]; for k in 5: ring.append((k + r) % 5 + 1)
	return [[ring[0], ring[5]], [ring[1], ring[4]], [ring[2], ring[3]]]
func rival() -> int: return pairs(round_)[0][1]
func foe() -> Dictionary: var i := rival(); var c: Array = SHIRTS[i - 1]; return Clubs.fill({"name": name_of(i), "shirt": c[0], "shorts": c[1], "level": level(i)}, main.club.plays)
func title() -> String: return DIVISIONS[division]
func when_() -> String: return "MATCH %d OF 5" % (round_ + 1)
func order() -> Array:
	var o := range(6); o.sort_custom(func(a, b):
		var x := [points(a), rows[a][3] - rows[a][4], rows[a][3]]; var y := [points(b), rows[b][3] - rows[b][4], rows[b][3]]; return x > y if x != y else a < b)
	return o

func _book(a: int, b: int, x: int, y: int) -> void:
	for q in [[a, x, y], [b, y, x]]: var r: Array = rows[q[0]]; r[0 if q[1] > q[2] else 1 if q[1] == q[2] else 2] += 1; r[3] += q[1]; r[4] += q[2]

## His match is over: the table, his stars, and at the end of the season up or down.
func finish(mine: int, theirs: int) -> void:
	if ended != "" or round_ > 4: return
	var got := (3 if mine > theirs else 1 if mine == theirs else 0) + int(mine > theirs and theirs == 0) + int(mine > theirs and mine >= 3); var foe := name_of(rival()); var back := mine > theirs and foe in sore; got += 2 * int(back); got *= 50; coins += got
	if back: sore.erase(foe)
	elif mine < theirs and foe not in sore: sore.append(foe)
	said = "%s\n%s %d - %d %s\n%s" % ["REVENGE!" if back else "YOU WON" if mine > theirs else "A DRAW" if mine == theirs else "YOU LOST", YOU, mine, theirs, name_of(rival()), "+%d COINS" % got]
	results = ["%s %d - %d %s" % [YOU, mine, theirs, name_of(rival())]]; _book(0, rival(), mine, theirs); var p := pairs(round_)
	for k in [1, 2]: var a: int = p[k][0]; var b: int = p[k][1]; var x := _lot(level(a) - level(b)); var y := _lot(level(b) - level(a)); _book(a, b, x, y); results.append("%s %d - %d %s" % [name_of(a), x, y, name_of(b)])
	round_ += 1; main.club.home(dice)
	if round_ == 5:
		var place := order().find(0) + 1
		if place == 1: titles += 1; cabinet_("street", DIVISIONS[division], League.YOU)
		if place <= 2 and division < 3: ended = "UP"
		elif place == 6 and division > 0: ended = "DOWN"
		else: ended = "STAY"
	store()
func _lot(by: float) -> int:
	var n := 0
	for i in 6: n += int(dice.randf() < 0.36 + by * 0.6)
	return n

func next_season() -> void:
	division = clampi(division + (1 if ended == "UP" else -1 if ended == "DOWN" else 0), 0, 3); season += 1; said = ""; _fresh(); store()

## One more for the cabinet.
var lifts := [] ## the cups of this very match
var fresh_cup := [] ## won just now: shown once
func cabinet_(k: String, what: String, where: String) -> void:
	fresh_cup = [k, what, where]; if k not in ["player", "boot"]: lifts.append(fresh_cup)
	for q in cups: if q[0] == k and q[1] == what: q[2] = where; q[3] += 1; q[4] = Daily.date(); return
	cups.append([k, what, where, 1, Daily.date()])
func store() -> void:
	if file == "": return
	var c := ConfigFile.new(); for k in ["division", "round_", "rows", "coins", "cups", "titles", "season", "one", "ended", "said", "results", "sore", "matches"]: c.set_value("league", k, get(k))
	Names.write(c); main.club.write(c); if main.cup: main.cup.write(c)
	if main.career: main.career.write(c)
	if main.manager: main.manager.write(c)
	if main.world: main.world.write(c)
	if main.globe: main.globe.write(c)
	if main.daily: main.daily.write(c)
	if main.fives and main.fives.fit: main.fives.fit.write(c)
	if c.save(file + ".new") == OK: DirAccess.rename_absolute(file + ".new", file) # never half a file
func fetch() -> void:
	var c := ConfigFile.new(); if file == "" or c.load(file) != OK: return
	main.fives.fit.read(c); Names.read(c); var r = c.get_value("league", "rows", []); if not (r is Array and r.size() == 6 and r.all(func(x): return x is Array and x.size() == 5 and x.all(func(n): return n is int))): return
	rows = r; division = clampi(int(c.get_value("league", "division", 0)), 0, 3); round_ = clampi(int(c.get_value("league", "round_", 0)), 0, 5); coins = maxi(int(c.get_value("league", "coins", 50 * int(c.get_value("league", "stars", 0)))), 0); var cu = c.get_value("league", "cups", []); cups = cu.filter(func(q): return q is Array and q.size() == 5) if cu is Array else []; titles = maxi(int(c.get_value("league", "titles", 0)), 0); season = maxi(int(c.get_value("league", "season", 1)), 1)
	var mt = c.get_value("league", "matches", 0); matches = maxi(mt, 0) if mt is int else 0; one = bool(c.get_value("league", "one", false)); said = str(c.get_value("league", "said", "")); ended = str(c.get_value("league", "ended", "")); var x = c.get_value("league", "results", []); results = x if x is Array else []; x = c.get_value("league", "sore", []); sore = x.filter(func(q): return q is String) if x is Array else []; if round_ == 5 and ended not in ["UP", "DOWN", "STAY"]: ended = "STAY"

# --- the page (see Menu)
func open() -> void: main.menu.open("league")
## What stands beside the table: [words, how large, important].
func words() -> Array:
	var o := []; if said != "": var q := said.split("\n"); o += [[q[0] + "  " + q[2], 34, true], [q[1], 24, false], ["", 6, false]]
	if ended == "":
		var i := rival(); o += [["NEXT MATCH, %d OF 5" % (round_ + 1), 22, false], [name_of(i), 38, true], ["%s, at the %s" % ["Easy" if level(i) < 1.1 else "Fair" if level(i) < 1.35 else "Strong" if level(i) < 1.6 else "Very strong", str(Place.LIST[ground_()].name).to_lower()], 24, false]]
		o += main.fives.fit.lines("club", main.club.plays)
		if name_of(i) in sore: o += [["They beat you. Win, and it is 100 coins more.", 24, true]]
		var near: String = main.club.next_(); if near: o += [[near, 24, true]]
		if division < 3: o += [["The first two go up%s." % ("" if division == 0 else ", the last one goes down"), 22, false]]
	else:
		var place := order().find(0) + 1; o += [["SEASON OVER", 22, false], ["YOU FINISHED %s" % ["1ST", "2ND", "3RD", "4TH", "5TH", "6TH"][place - 1], 38, true], ["Up to the " + str(DIVISIONS[division + 1]).capitalize() if ended == "UP" else "Down to the " + str(DIVISIONS[division - 1]).capitalize() if ended == "DOWN" else "Champions of the land!" if place == 1 and division == 3 else "You stay in the " + str(DIVISIONS[division]).capitalize(), 24, false]]
	return o
## Each match of a season is played somewhere else.
func ground_() -> String: return Place.COURTS[(division + round_) % Place.COURTS.size()]
func go() -> void:
	if ended != "": next_season(); open()
	else: main.menu.contest = self; main.menu.open("match")
