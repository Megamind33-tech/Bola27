class_name Daily extends RefCounted
## Three street challenges a day, one of each weight: 1, 2 and 3 stars. They count in every match he leads, league or friendly.
## The day picks them, so they are the same all day; what is not done by midnight simply makes room for new ones. Kept with the league.
## Each: what it says, how many, whether it adds up over the day ("day") or has to happen in one match ("match").
const ALL := {
	"goals3": ["Score 3 goals", 3, "day", 1], "win": ["Win a match", 1, "match", 1], "won6": ["Win the ball back 6 times", 6, "match", 1], "pass12": ["12 good passes", 12, "match", 1], "early": ["Score in the first minute", 1, "match", 1],
	"far": ["Score from 12 metres or more", 1, "day", 2], "two": ["Win by two goals or more", 1, "match", 2], "same": ["Two goals by the same player", 2, "match", 2], "hard": ["Score with a shot of 80 km/h", 1, "day", 2], "one": ["Win as ONE PLAYER", 1, "match", 2], "beach": ["Win at the BEACH", 1, "match", 2],
	"clean": ["Win without letting one in", 1, "match", 3], "air": ["Score with a header or a volley", 1, "day", 3], "top": ["Beat a STRONG team or better", 1, "match", 3], "back": ["Win after being behind", 1, "match", 3], "four": ["Score 4 goals", 4, "match", 3]}
var main
var day := ""
var list := [] ## three names out of ALL
var have := {} ## name -> how far he is
var done := [] ## and which he has done
var streak := 0 ## all of them together: how many days he has done all three
var _by := {} ## goals in this match, by man
var _behind := false
var fresh := [] ## done since the glass last looked: [words, stars]

func _init(m) -> void: main = m; fetch(); today()
static func date() -> String: return Time.get_date_string_from_system()
static func pick(d: String) -> Array:
	var dice := RandomNumberGenerator.new(); dice.seed = hash("street " + d); var o := []
	for w in [1, 2, 3]: var some := ALL.keys().filter(func(k): return ALL[k][3] == w); o.append(some[dice.randi() % some.size()])
	return o
func today(d := date()) -> void:
	if d == day: return
	day = d; list = pick(d); have = {}; done = []
	if d != "" and main.league: main.league.store()
func start() -> void:
	today(); _by = {}; _behind = false; for k in list: if ALL[k][2] == "match" and k not in done: have[k] = 0

func _reach(k: String, n: int) -> void:
	if k not in list or k in done: return
	have[k] = mini(maxi(int(have.get(k, 0)), n), ALL[k][1]); if have[k] < ALL[k][1]: return
	done.append(k); main.league.coins += ALL[k][3] * 50; fresh.append([ALL[k][0], ALL[k][3] * 50]); if done.size() == 3: streak += 1; main.league.coins += 100; fresh.append(["All three of today", 100])
	main.league.store()
func _add(k: String) -> void: _reach(k, int(have.get(k, 0)) + 1)

## His side has scored: who, how hard (m/s), from how far, how, and when (s). who = null: it went in off one of the others.
func goal(who, fast: float, far: float, how: String, clock: float) -> void:
	_add("goals3"); _add("four"); if clock <= 60.0: _reach("early", 1)
	if who == null: return
	_by[who] = _by.get(who, 0) + 1; _reach("same", _by[who]); if far >= 12.0: _reach("far", 1)
	if fast * 3.6 >= 80.0: _reach("hard", 1)
	if how in ["HEADER", "VOLLEY", "BICYCLE KICK"]: _reach("air", 1)
	main.league.store()
func against() -> void: _behind = true
func count(good: int, won: int) -> void: _reach("pass12", good); _reach("won6", won)
func over(mine: int, theirs: int, level: float, where: String, one: bool) -> void:
	if mine <= theirs: return
	_reach("win", 1); if mine - theirs >= 2: _reach("two", 1)
	if theirs == 0: _reach("clean", 1)
	if level >= 1.4: _reach("top", 1)
	if where == "beach": _reach("beach", 1)
	if one: _reach("one", 1)
	if _behind: _reach("back", 1)

func write(c: ConfigFile) -> void: for k in ["day", "list", "have", "done", "streak"]: c.set_value("daily", k, get(k))
func fetch() -> void:
	var c := ConfigFile.new(); if main.league.file == "" or c.load(main.league.file) != OK: return
	var l = c.get_value("daily", "list", []); var h = c.get_value("daily", "have", {}); var d = c.get_value("daily", "done", []); streak = maxi(int(c.get_value("daily", "streak", 0)), 0)
	if not (l is Array and l.size() == 3 and l.all(func(k): return k is String and ALL.has(k)) and h is Dictionary and h.values().all(func(n): return n is int) and d is Array and d.all(func(k): return k in l)): return
	list = l; have = h; done = d; day = str(c.get_value("daily", "day", ""))
