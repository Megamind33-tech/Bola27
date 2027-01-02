class_name Duty extends WorldCup
## His country, in the career of one man. He cannot sign up for it: the coach of the country calls him when he is good enough and in form, and leaves him at home when he is not. In the first season the qualifiers for the cup of his part of the world run beside the league and the cup itself follows in the summer; in the next season it is the World Cup, and so on in turn. Who wins one of them plays the Cup of Champions before the next season.
var man: Career
var due := false ## he has been called: the next match is his
var caps := 0
var goals := 0
var trust := 0.0 ## what the coach of the country thinks of him, on the scale of the skill
var mark := 0.0
var learnt := []
var news := "" ## CALL, DROPPED, or nothing: what has changed since he last looked
var face: int:
	get: return man.face
var place: int:
	get: return man.place
var now: Dictionary:
	get: return {"goals": goals}

func _init(m, c: Career) -> void: man = c; part = "duty"; super(m)
func _alone() -> bool: return true
func men() -> Array: var f := Nations.faces(me, [man.face]); f[man.place] = man.face; return f
func names() -> Array:
	var n: Array = Nations.names(me).duplicate(); var spare: String = n[man.place]; n[man.place] = man.name_
	for i in 4: if i != man.place and n[i] == man.name_: n[i] = spare # nobody else there is called what he is called
	return n
func field(them: Array) -> void:
	var f := men(); for i in 4: main.club.wear(them[i], i, f[i], man.able() if i == man.place else Nations.can(me, i), Kit.nation(me, shirt(), Nations.ALL[me][4]), man.traits() if i == man.place else {})
	them[man.place].able.mood = man.spirit()
func starts() -> bool: return true
func brittle() -> float: return man.brittle()
func asks() -> String: return "%s is watching" % Nations.name_of(me).capitalize()

## Is he wanted? The small countries need him sooner than the great ones.
func asks_for() -> float: return Nations.good(me) - 17.0
func worth() -> float: return man.skill() + (man.form() - 6.3) * 3.0 + trust
func fit_() -> bool: return main.fives.fit.of("me", man.face).out <= 0
func wanted() -> bool: return fit_() and worth() >= asks_for()
func choose(k: String) -> void: if me == "" and Nations.ALL.has(k): _road(k); after_club()
func _road(k: String) -> void: caps = caps if k == me else 0; enter(k, "cq" if man.season % 2 else "wq"); due = false
func _call() -> void:
	var was := due or news == "CALL"; due = state == "on" and wanted(); if due and not was: news = "CALL"
## They play without him.
func _without(why := "") -> void:
	due = false; var by := level(0) - against(); var a: int = main.league._lot(by); var b: int = main.league._lot(-by); 
	if not grouped() and a == b: a += int(dice.randf() < 0.5); b += int(a == b)
	super.finish(a, b, false); if why: said += "\n" + why
## Between two rounds of his league.
func after_club() -> void:
	if me == "": return
	if due: trust = maxf(trust - 1.5, -4.0); _without("You were not there")
	if state == "on" and road() and day() >= man.round_ - 2: return # the next match day has not come yet
	if state != "on" and kind == "champ" and man.round_ < 4: _road(me)
	if state != "on": return
	_call(); if not due: _without("You were not called")
## The league is over: what is left of the qualifiers is played, and the summer begins.
func summer() -> void:
	if me == "": return
	if due: _without("You were not there")
	while state == "on": _without()
	if state == "in": go_on(); _go()
func _go() -> void: # from one match of a cup to the next
	while state == "on":
		_call(); if due: return
		_without("You were not called")
## A new season.
func turn() -> void:
	if me == "": return
	while state == "on": _without("You were not there")
	if state == "won" and kind != "champ": go_on(); _go()
	if state != "on" or not due: _road(me)
func finish(mine: int, theirs: int, there := true) -> void:
	due = false; super.finish(mine, theirs, there)
	if state == "on" and not road(): _go()
	main.league.store()
func rated(m: Dictionary, did: Array, mine: int, theirs: int, share: float, hard: float) -> void:
	var c := man; mark = snappedf(Career.stops(m, mine, theirs, share) if place == 0 else Career.rate(m, mine, theirs, place == 1, share), 0.1); caps += 1; goals += int(m.goals); trust = clampf(trust + (mark - 6.2) * 1.2, -4.0, 5.0)
	c.marks.append(mark); if c.marks.size() > 5: c.marks.pop_front()
	var x := clampf((mark - 4.0) / 2.3 if mark > 6.3 else (mark - 4.9) / 1.4, 0.0, 2.0); learnt = Season.grow(c.can, did, x * c._learns(hard), Career.TOP); for i in c.can.size(): c.peak[i] = maxf(c.peak[i], c.can[i])
	c.fans += roundi((400.0 if road() else 1500.0 + 1500.0 * stage()) * maxf(0.3 + mark - 6.0 + 0.4 * m.goals, 0.1)); c.mood = clampf(c.mood + (mark - 6.3) * 4.0 + (6.0 if mine > theirs else -3.0 if mine < theirs else 0.0), 0.0, 100.0)
func walked(m: Dictionary, _shares := {}, _scored := {}) -> void: mark = 4.0; caps += 1; goals += int(m.goals); trust = clampf(trust - 2.6, -4.0, 5.0)
func open() -> void: main.menu.pages.tab = "COUNTRY"; main.menu.pages.tell = ""; main.menu.open("career")
func write(c: ConfigFile) -> void: super.write(c); for k in ["due", "caps", "goals", "trust", "mark", "news"]: c.set_value(part, k, get(k))
func fetch() -> void:
	super.fetch(); var c := ConfigFile.new(); var f: String = main.league.file; if me == "" or f == "" or c.load(f) != OK: return
	for k in ["due", "caps", "goals", "trust", "mark", "news"]: _back(c, k)
	due = due and state == "on"
func _back(c: ConfigFile, k: String) -> void:
	var v = c.get_value(part, k, get(k)); if typeof(v) == typeof(get(k)): set(k, v)
func leave_() -> void: me = ""; kind = "wq"; teams = []; played = []; ties = []; state = ""; said = ""; due = false; caps = 0; goals = 0; trust = 0.0; news = ""; mark = 0.0 ## another man
