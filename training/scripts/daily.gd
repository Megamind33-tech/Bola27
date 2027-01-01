class_name Daily extends RefCounted
## Three street challenges a day, one of each weight: 1, 2 and 3 stars. They count in every match he leads, league or friendly.
## The day picks them, so they are the same all day; what is not done by midnight simply makes room for new ones. Kept with the league.
## Each: what it says, how many, whether it adds up over the day ("day") or has to happen in one match ("match").
const ALL := {
	"goals3": ["Score 3 goals", 3, "day", 1], "win": ["Win a match", 1, "match", 1], "won6": ["Win the ball back 6 times", 6, "match", 1], "pass12": ["12 good passes", 12, "match", 1], "early": ["Score in the first minute", 1, "match", 1],
	"far": ["Score from 12 metres or more", 1, "day", 2], "two": ["Win by two goals or more", 1, "match", 2], "same": ["Two goals by the same player", 2, "match", 2], "hard": ["Score with a shot of 80 km/h", 1, "day", 2], "one": ["Win as ONE PLAYER", 1, "match", 2], "beach": ["Win at the BEACH", 1, "match", 2],
	"clean": ["Win without letting one in", 1, "match", 3], "air": ["Score with a header or a volley", 1, "day", 3], "top": ["Beat a STRONG team or better", 1, "match", 3], "back": ["Win after being behind", 1, "match", 3], "four": ["Score 4 goals", 4, "match", 3],
	"late": ["Score in the last minute", 1, "match", 2], "power": ["Score with a POWER SHOT", 1, "day", 2], "magic": ["Score with a special shot", 1, "day", 3], "ten": ["Win the ball back 10 times", 10, "match", 2], "fine": ["20 good passes", 20, "match", 2], "set": ["Two goals with a last pass from a friend", 2, "match", 2], "three": ["Three different scorers", 3, "match", 3],
	"winning": ["Win two matches", 2, "day", 1], "near": ["Score from less than 5 metres", 1, "day", 1], "firstgoal": ["Score the first goal of a match", 1, "day", 1]}
## And those that only he gets, because of what he has done: {n} is his own number, {who} the side that owes him something, {court} where he has been least.
const OWN := {
	"more_pass": ["Your record is {was} good passes. Make {n}", 0, "match", 2], "more_won": ["Your record is {was} balls won back. Make {n}", 0, "match", 2], "more_goals": ["Your record is {was} goals in a match. Make {n}", 0, "match", 3],
	"owed": ["Beat {who}. They beat you last time", 1, "match", 3], "court": ["Win at the {court}. You are never there", 1, "match", 2], "again": ["You have won {was} in a row. Win the next one", 1, "match", 2], "stop": ["You have lost {was} in a row. Do not lose the next one", 1, "match", 2]}
var main
var day := ""
var list := [] ## three names out of ALL
var have := {} ## name -> how far he is
var done := [] ## and which he has done
var streak := 0 ## all of them together: how many days he has done all three
var best := {"more_pass": 0, "more_won": 0, "more_goals": 0} ## his records in one match
var owes := "" ## who beat him last, and has not been beaten since
var been := {} ## court -> how many matches
var run := 0 ## wins in a row; below nothing: defeats
var old := [] ## what the last days were about: not again so soon
var words := {} ## the personal ones of today: name -> [what it says, how many]
var _by := {} ## goals in this match, by man
var _behind := false
var _mine := 0
var _did := [0, 0] ## good passes and balls won in this match
var fresh := [] ## done since the glass last looked: [words, stars]

func _init(m) -> void: main = m; fetch(); today()
static func date() -> String: return Time.get_date_string_from_system()
static func pick(d: String) -> Array:
	var dice := RandomNumberGenerator.new(); dice.seed = hash("street " + d); var o := []
	for w in [1, 2, 3]: var some := ALL.keys().filter(func(k): return ALL[k][3] == w); o.append(some[dice.randi() % some.size()])
	return o
func says(k: String) -> String: return words[k][0] if words.has(k) else ALL[k][0]
func many(k: String) -> int: return words[k][1] if words.has(k) else ALL[k][1]
static func of(k: String) -> Array: return OWN[k] if OWN.has(k) else ALL[k]
## The day's three: not what the last days were about, and one of them, when he has a history, out of that history.
func today(d := date()) -> void:
	if d == day: return
	old = (old + list).slice(-15); day = d; list = pick(d); have = {}; done = []; words = {}; var dice := RandomNumberGenerator.new(); dice.seed = hash("fresh " + d)
	for i in 3: var some := ALL.keys().filter(func(k): return ALL[k][3] == i + 1 and k not in old); if list[i] in old and some: list[i] = some[dice.randi() % some.size()]
	var own := _own(); var fits := own.keys().filter(func(k): return k not in old.slice(-9)); if fits: var k: String = fits[dice.randi() % fits.size()]; words[k] = own[k]; list[OWN[k][3] - 1] = k
	if d != "" and main.league: main.league.store()
func _own() -> Dictionary:
	var o := {}
	for q in [["more_pass", 8], ["more_won", 5], ["more_goals", 2]]: if int(best[q[0]]) >= q[1]: o[q[0]] = [OWN[q[0]][0].format({"was": best[q[0]], "n": int(best[q[0]]) + 1}), int(best[q[0]]) + 1]
	if owes != "": o.owed = [OWN.owed[0].format({"who": Names.said(owes)}), 1, owes]
	if been.size() > 0: var c: Array = Place.COURTS.duplicate(); c.sort_custom(func(a, b): return int(been.get(a, 0)) < int(been.get(b, 0))); if int(been.get(c[-1], 0)) >= int(been.get(c[0], 0)) + 3: o.court = [OWN.court[0].format({"court": Place.LIST[c[0]].name}), 1]; o.court.append(c[0])
	if run >= 2: o.again = [OWN.again[0].format({"was": run}), 1]
	if run <= -2: o.stop = [OWN.stop[0].format({"was": -run}), 1]
	return o
func start() -> void: today(); begin()
func begin() -> void:
	_by = {}; _mine = 0; _did = [0, 0]; _behind = false; for k in list: if of(k)[2] == "match" and k not in done: have[k] = 0

func _reach(k: String, n: int) -> void:
	if k not in list or k in done: return
	have[k] = mini(maxi(int(have.get(k, 0)), n), many(k)); if have[k] < many(k): return
	done.append(k); main.league.coins += of(k)[3] * 50; fresh.append([says(k), of(k)[3] * 50]); if done.size() == 3: streak += 1; main.league.coins += 100; fresh.append(["All three of today", 100])
	main.league.store()
func _add(k: String) -> void: _reach(k, int(have.get(k, 0)) + 1)

## His side has scored: who, how hard (m/s), from how far, how, and when (s). who = null: it went in off one of the others.
func goal(who, fast: float, far: float, how: String, clock: float, passed := false, first := false) -> void:
	_add("goals3"); _add("four"); _mine += 1; _reach("more_goals", _mine); if clock <= 60.0: _reach("early", 1)
	if clock >= Fives.HALF * 2.0 - 60.0: _reach("late", 1)
	if first: _reach("firstgoal", 1)
	if who == null: return
	if passed: _add("set")
	_by[who] = _by.get(who, 0) + 1; _reach("same", _by[who]); _reach("three", _by.size()); if far < 5.0: _reach("near", 1)
	if how == "POWER SHOT": _reach("power", 1)
	if how in Flair.NAMES: _reach("magic", 1)
	if far >= 12.0: _reach("far", 1)
	if fast * 3.6 >= 80.0: _reach("hard", 1)
	if how in ["HEADER", "VOLLEY", "BICYCLE KICK"]: _reach("air", 1)
	main.league.store()
func against() -> void: _behind = true
func count(good: int, won: int) -> void: _did = [good, won]; for q in [["pass12", good], ["fine", good], ["more_pass", good], ["won6", won], ["ten", won], ["more_won", won]]: _reach(q[0], q[1])
func over(mine: int, theirs: int, level: float, where: String, one: bool, who := "") -> void:
	if mine >= theirs: _reach("stop", 1)
	_kept(mine, theirs, where, who); if mine <= theirs: return
	_add("winning"); _reach("again", 1); if who != "" and words.has("owed") and words.owed[2] == who: _reach("owed", 1)
	if words.has("court") and where == words.court[2]: _reach("court", 1)
	_reach("win", 1); if mine - theirs >= 2: _reach("two", 1)
	if theirs == 0: _reach("clean", 1)
	if level >= 1.4: _reach("top", 1)
	if where == "beach": _reach("beach", 1)
	if one: _reach("one", 1)
	if _behind: _reach("back", 1)

## What stays of a match, for the days to come.
func _kept(mine: int, theirs: int, where: String, who: String) -> void:
	been[where] = int(been.get(where, 0)) + 1; best.more_goals = maxi(best.more_goals, _mine); best.more_pass = maxi(best.more_pass, _did[0]); best.more_won = maxi(best.more_won, _did[1])
	if mine < theirs: run = mini(run, 0) - 1; owes = who if who != "" else owes
	elif mine > theirs: run = maxi(run, 0) + 1; owes = "" if who == owes else owes
	else: run = 0

func write(c: ConfigFile) -> void: for k in ["day", "list", "have", "done", "streak", "best", "owes", "been", "run", "old", "words"]: c.set_value("daily", k, get(k))
func fetch() -> void:
	var c := ConfigFile.new(); if main.league.file == "" or c.load(main.league.file) != OK: return
	var l = c.get_value("daily", "list", []); var h = c.get_value("daily", "have", {}); var d = c.get_value("daily", "done", []); streak = maxi(int(c.get_value("daily", "streak", 0)), 0)
	var b = c.get_value("daily", "best", {}); if b is Dictionary: for k in best: if b.get(k) is int: best[k] = clampi(b[k], 0, 99)
	var n = c.get_value("daily", "been", {}); if n is Dictionary: for k in n: if k is String and n[k] is int: been[k] = n[k]
	var o = c.get_value("daily", "owes", ""); owes = o if o is String else ""; var r = c.get_value("daily", "run", 0); run = r if r is int else 0; var a = c.get_value("daily", "old", []); old = a.filter(func(k): return k is String).slice(-15) if a is Array else []
	var w = c.get_value("daily", "words", {}); words = {}; if w is Dictionary: for k in w: if OWN.has(k) and w[k] is Array and w[k].size() >= 2 and w[k][0] is String and w[k][1] is int and (k not in ["owed", "court"] or w[k].size() == 3): words[k] = w[k]
	if not (l is Array and l.size() == 3 and l.all(func(k): return k is String and (ALL.has(k) or words.has(k))) and h is Dictionary and h.values().all(func(x): return x is int) and d is Array and d.all(func(k): return k in l)): return
	list = l; have = h; done = d; day = str(c.get_value("daily", "day", ""))
