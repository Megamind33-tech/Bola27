class_name Cup extends RefCounted
## The tournament: eight teams, whoever loses is out. Quarter-final, semi-final, final. Four cups, each open once the one before it is won. Level after two halves: the next goal wins, however long it takes.
const CUPS := [["BACKYARD CUP", 0.95, 5], ["DISTRICT CUP", 1.2, 8], ["CITY CUP", 1.45, 12], ["CUP OF THE LAND", 1.7, 18]] ## [name, how good they are, stars for winning the final]
const STAGES := ["QUARTER-FINAL", "SEMI-FINAL", "FINAL"]
const WINS := [2, 3] ## stars for the first two
var main
var cup := -1 ## the one he is in, -1 = none
var teams := [] ## seven of them: [division, place in the list]; he himself is number 0, they are 1 to 7
var ties := [] ## for each stage: [a, b, goals of a, goals of b]; -1 goals = not played yet
var state := "" ## on, out, won
var won := [0, 0, 0, 0] ## how often he has won each
var said := ""
var dice := RandomNumberGenerator.new()

func _init(m) -> void: main = m; dice.randomize(); fetch()
var one: bool: ## one player or the whole team: as in the league
	get: return main.league.one
	set(v): main.league.one = v
func open_(i: int) -> bool: return i == 0 or won[i - 1] > 0
func stage() -> int: return clampi(ties.size() - 1, 0, 2)
func name_of(i: int) -> String: return League.YOU if i == 0 else League.TEAMS[teams[i - 1][0]][teams[i - 1][1]]
func colours(i: int) -> Array: return League.SHIRTS[teams[i - 1][1]]
func level(i: int) -> float: return clampf(CUPS[cup][1] + [0.0, 0.10, 0.24][stage()] + 0.03 * (teams[i - 1][1] - 2), 0.0, 2.0)
func rival() -> int: return ties[-1][0][1]
func foe() -> Dictionary:
	var i := rival(); var c := colours(i); var q := Clubs.fill({"name": name_of(i), "shirt": c[0], "shorts": c[1], "level": level(i)}, main.club.plays)
	q.mood = WorldCup.NERVE[stage() + 1]; if stage() == 2: q.plan = {"style": 1, "press": 2, "ball": 1} # they come at you in a final
	return q
func title() -> String: return CUPS[cup][0]
func when_() -> String: return STAGES[stage()]
func ground_() -> String: return Place.VENUES[1 - cup % 2] if stage() == 2 and cup >= 0 else Place.COURTS[(maxi(cup, 0) + stage() * 2) % Place.COURTS.size()]

func enter(i: int) -> void:
	if not open_(i): return
	var own := range(5).map(func(k): return [i, k]); var more := range(5).map(func(k): return [i + 1 if i < 3 else i - 1, k]); _mix(more); teams = own + more.slice(0, 2); _mix(teams); cup = i; state = "on"; said = ""; ties = [_draw(range(8))]; main.league.store()
func _mix(a: Array) -> void: for i in range(a.size() - 1, 0, -1): var j := dice.randi() % (i + 1); var x = a[i]; a[i] = a[j]; a[j] = x
func _draw(who: Array) -> Array: return range(0, who.size(), 2).map(func(i): return [who[i], who[i + 1], -1, -1])
static func _through(t: Array) -> int: return t[0] if t[2] > t[3] else t[1]

## His tie is over; the others of this stage are drawn by lot.
func finish(mine: int, theirs: int) -> void:
	if state != "on" or ties[-1][0][2] >= 0: return
	var now: Array = ties[-1]; var at := stage(); var beat := mine > theirs; now[0][2] = mine; now[0][3] = theirs
	for t in now.slice(1): _lots(t)
	var got := 0; if beat: got = CUPS[cup][2] if at == 2 else WINS[at]
	got *= 50; main.league.coins += got; said = "%s\n%s %d - %d %s\n%s" % [("YOU HAVE WON THE CUP" if at == 2 else "YOU ARE THROUGH") if beat else "YOU ARE OUT", League.YOU, mine, theirs, name_of(now[0][1]), "+%d COINS" % got]; main.club.home(dice)
	if not beat: state = "out"; _rest()
	elif at == 2: state = "won"; won[cup] += 1; main.league.cabinet_("cup%d" % cup, CUPS[cup][0], League.YOU)
	else: ties.append(_draw(now.map(_through)))
	main.league.store()
## He is out: the others play it to the end without him.
func _rest() -> void:
	while ties.size() < 3:
		ties.append(_draw(ties[-1].map(_through)))
		for t in ties[-1]: _lots(t)
func _lots(t: Array) -> void:
	var by := level(t[0]) - level(t[1]); t[2] = main.league._lot(by); t[3] = main.league._lot(-by); if t[2] == t[3]: t[2 if dice.randf() < 0.5 + by else 3] += 1
func leave() -> void: cup = -1; state = ""; ties = []; teams = []; said = ""; main.league.store()

func open() -> void: main.menu.open("cup")
func line() -> String: return "Four cups to win" if state == "" else "%s next" % when_().capitalize() if state == "on" else "The cup is yours" if state == "won" else "You are out"

func write(c: ConfigFile) -> void: for k in ["cup", "teams", "ties", "state", "won", "said"]: c.set_value("cup", k, get(k))
func fetch() -> void:
	var c := ConfigFile.new(); var f: String = main.league.file; if f == "" or c.load(f) != OK: return
	var w = c.get_value("cup", "won", []); if w is Array and w.size() == 4 and w.all(func(n): return n is int): won = w
	var t = c.get_value("cup", "teams", []); var q = c.get_value("cup", "ties", []); var i = c.get_value("cup", "cup", -1); var s = c.get_value("cup", "state", "")
	if not (i is int and i >= 0 and i < 4 and s in ["on", "out", "won"] and t is Array and t.size() == 7 and t.all(func(x): return x is Array and x.size() == 2 and x[0] is int and x[1] is int and x[0] >= 0 and x[0] < 4 and x[1] >= 0 and x[1] < 5)): return
	if not (q is Array and q.size() >= 1 and q.size() <= 3 and range(q.size()).all(func(n): return q[n] is Array and q[n].size() == [4, 2, 1][n] and q[n].all(func(x): return x is Array and x.size() == 4 and x.all(func(v): return v is int) and x[0] >= 0 and x[0] < 8 and x[1] >= 1 and x[1] < 8))): return
	if s == "on" and q[-1][0][0] != 0: return
	cup = i; teams = t; ties = q; state = s; said = str(c.get_value("cup", "said", ""))
