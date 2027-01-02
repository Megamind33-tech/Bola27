class_name Career extends Season
## The career of one man. His owner makes him once: name, place, face, better foot. What he can do he gets from nothing but his matches, slowly, and loses slowly if he plays badly for long. He goes with the same man from club to club.
## The coach sends out whoever is better at the moment: him, or the other man for his place. Clubs and firms come to him when he plays well; how he lives between the matches counts too. All names are made up.
const FACES := [1, 2, 3, 4, 6, 7, 9, 10, 12, 14, 16, 18, 20, 21, 25, 26, 27, 28, 29, 30, 32, 33, 34, 35, 37, 38, 39, 40, 41, 42, 43, 44, 45, 47]
const KEEPERS := [0, 5, 8, 19, 24, 36, 46]
const PLACES := ["IN GOAL", "DEFENCE", "MIDFIELD", "ATTACK"]
const CALLED := ["ZIGGY", "TANGO", "PEPPER", "NOVA", "BISCUIT", "TURBO", "MANGO", "SHADOW", "KITE", "DYNAMO", "COCOA", "FALCON", "JAZZ", "PIXEL", "RIO GRANDE", "THUNDER"]
const MATES := ["ABARO", "BENTU", "CORVIN", "DALEKO", "EMBAR", "FENNICK", "GORUBA", "HALVEN", "IKANDO", "JORVIK", "KASEMBE", "LUNARDO", "MOTTAR", "NYLAND", "OSUNDE", "PELLARO", "QUARSH", "RENDELO", "SITALI", "TORVALE", "UMBEKI", "VANTOR"]
const BEGIN := [[60, 61, 60, 58], [61, 55, 60, 58, 65], [60, 57, 65, 63, 55], [65, 63, 56, 61, 55]] ## on the first day, by place: pace, shooting, passing, control, strength; in goal reach, reflexes, hands, kicking
const TOP := 97
const WAGE := [30, 50, 80, 130, 220, 360] ## coins a match, by league, for a man who belongs to the first team
const ROLES := [["PROSPECT", 0.6], ["SQUAD PLAYER", 0.8], ["FIRST TEAM", 1.0], ["KEY PLAYER", 1.3], ["STAR OF THE TEAM", 1.7]]
const TASKS := {"passes": ["Play %d good passes", [11, 12, 10]], "won": ["Win the ball %d times", [15, 13, 12]], "goals": ["Score %d goal", [1, 1, 1]], "assists": ["Set up %d goal", [1, 1, 1]], "shots": ["Shoot %d times", [3, 4, 4]]}
const GLOVES := {"saves": ["Make %d saves", 4], "passes": ["Find a team mate %d times", 3], "clean": ["Let in no more than %d", 2]}
# --- how he lives
const WEEK := {"TRAIN": ["EXTRA TRAINING", "Learns a quarter more in the next match, but it tires him"], "REST": ["REST", "Stays in bed: he gets his wind back"], "FRIENDS": ["FAMILY AND FRIENDS", "Good for the mood, costs next to nothing"], "SHOOT": ["SPONSOR DAY", "Coins and followers; a tiring day"], "NIGHT": ["NIGHT OUT", "The best for the mood, the worst for the legs"]}
const LIFE := {"home": ["HOME", [["A SHARED ROOM", 0], ["OWN FLAT", 600], ["TOWN HOUSE", 3000], ["VILLA BY THE SEA", 12000]], "Where he lives: his mood settles higher"], "table": ["FOOD", [["STREET FOOD", 0], ["A COOK", 800], ["NUTRITIONIST", 3500]], "What he eats: he is fresh again sooner"], "body": ["HEALTH", [["NOBODY", 0], ["PHYSIO", 1000], ["OWN DOCTOR", 4000]], "Who looks after him: hurt less often, back sooner"], "ride": ["TRANSPORT", [["THE BUS", 0], ["BICYCLE", 300], ["SCOOTER", 1200], ["CAR", 5000], ["SPORTS CAR", 15000]], "How he comes to the ground: people notice him"]}
var on := false
var name_ := ""
var face := 4
var place := 2 ## 0 in goal (only from before), 1 defence, 2 midfield, 3 attack
var foot := 1
var can := [] ## what he can do, the part behind the dot is the way to the next point
var peak := [] ## the best he has ever been at each
var marks := [] ## his last five
var team := 6.3 ## how much of a team player he is, on the scale of the marks
var mate := {} ## the other man for his place: face, name, skill, form
var task := "passes"
var now := {} ## this season: matches, goals, assists, sum of the marks
var all := {} ## and the whole career, with titles and awards
var past := [] ## a line for each season
var offers := [] ## clubs that want him now: [club, coins a match, matches it stands]
var wage := 50
var since := 5 ## matches with this club: he cannot move again at once
var mood := 60.0
var fans := 120
var deals := [] ## firms he works for: {name, pay, left, bad}
var pitch := [] ## a firm that wants him: [name, pay, matches, at once], or nothing
var own_ := {"home": 0, "table": 0, "body": 0, "ride": 0}
var week := "" ## what he has done since the last match
var said := ""
var mark := 0.0 ## for the last match
var parts := {} ## the same in four: attack, team play, defence, discipline
var learnt := []
var lost := [] ## what he has got worse at
var one := true
var duty: Duty ## his country

func _init(m) -> void: main = m; dice.randomize(); fetch(); duty = Duty.new(m, self); if not on: duty.leave_()
static func none() -> Dictionary: return {"matches": 0, "goals": 0, "assists": 0, "marks": 0.0, "titles": 0, "awards": 0}
func begin(who: String, f: int, p: int, left := false) -> void:
	on = true; name_ = who; face = f; place = clampi(p, 0, 3); foot = 0 if left else 1; can = BEGIN[p].map(func(v): return float(v)); peak = can.duplicate(); world = Pyramid.fresh(); division = 0; me = world[0][1 + dice.randi() % 5]; season = 1; all = none(); now = none(); past = []; offers = []; marks = []; team = 6.3; mood = 60.0; fans = 120; deals = []; pitch = []; own_ = {"home": 0, "table": 0, "body": 0, "ride": 0}; week = ""; mark = 0.0; parts = {}; learnt = []; lost = []; since = 5; task = "won"
	main.fives.fit.book.erase("me"); duty.leave_(); _rows(); _mate(-1.0); wage = _wage(); _ask(); said = "Welcome to %s. Show what you can do." % own().capitalize(); if main.globe: main.globe.began(self)
	main.league.store()
func quit() -> void:
	on = false; if main.globe: main.globe.quit(self)
	main.league.store()

static func total(c: Array) -> int:
	var s := 0.0; for v in c: s += int(float(v) + 0.0001)
	return roundi(s / maxi(c.size(), 1))
func skill() -> int: return total(can)
func able() -> Array: return can.map(func(v): return int(v + 0.0001))
func traits() -> Dictionary: return Trait.of(face, able(), foot)

# --- his team
## The four, goalkeeper first: [face, name, what he can do].
func four() -> Array:
	var d := RandomNumberGenerator.new(); d.seed = hash(me) + season; var left := FACES.filter(func(k): return k != face and k != mate.get("face", -1)); var names := MATES.filter(func(n): return n != mate.get("name", "") and n != name_); var o := []; var at := Pyramid.good(level(0)); var his: Dictionary = Globe.now.get("street", {}).get(me, {}) if me != "@" else {}
	for i in 4:
		if i == place: o.append([face, name_, able()]); continue
		var k: int = KEEPERS[d.randi() % KEEPERS.size()] if i == 0 else left.pop_at(d.randi() % left.size()); var n: String = names.pop_at(d.randi() % names.size()); var c := []; for q in (4 if i == 0 else 5): c.append(clampi(at + d.randi_range(-4, 4) + (4 if q == [9, 4, 2, 1][i] else 0), 45, 97))
		if his and his.faces[i] != face and his.faces[i] != mate.get("face", -1) and his.names[i] != name_ and his.names[i] != mate.get("name", ""): k = his.faces[i]; n = his.names[i] # the same man who plays for this club everywhere else
		if o.any(func(q): return q[0] == k): k = left.pop_back()
		o.append([k, n, c])
	return o
func field(men: Array) -> void:
	var t := four()
	for i in 4: main.club.wear(men[i], i, t[i][0], t[i][2], kit(), traits() if i == place else {})
	men[place].able.mood = spirit()
func called(k: int) -> String:
	for q in four(): if q[0] == k: return q[1]
	return name_

# --- does he play?
func _mate(by := 0.0) -> void:
	var t := four().map(func(q): return q[0]); var fs := (KEEPERS if place == 0 else FACES).filter(func(k): return k not in t); var ns := MATES.filter(func(n): return n not in four().map(func(q): return q[1])); mate = {"face": fs[dice.randi() % fs.size()], "name": ns[dice.randi() % ns.size()], "skill": float(Pyramid.good(level(0))) + by + dice.randf_range(-1.5, 1.5), "form": 6.3}
	var his: Dictionary = Globe.now.get("street", {}).get(me, {}) if me != "@" else {}; if his and his.faces[place] != face and his.faces[place] not in t and his.names[place] != name_: mate.face = his.faces[place]; mate.name = his.names[place]
## What he has been worth lately: the last match counts as much as the two before it.
var waits := 0 ## matches outside the squad, one after the other
func form() -> float:
	var o := 0.0
	for i in 3: o += [0.5, 0.3, 0.2][i] * (marks[-1 - i] if marks.size() > i else 6.3)
	return o
func liked() -> float: return clampf((team - 6.3) * 1.6, -2.0, 2.0) ## a coach likes a man who plays for the others
func worth() -> float: return skill() + (form() - 6.3) * 3.0 + liked()
func his_worth() -> float: return clampf(mate.skill, skill() - 4.0, skill() + 2.5) + (mate.form - 6.3) * 3.0 ## nobody so much better that playing well would not help
func ahead() -> float: return worth() - his_worth() ## of the other man
func stands() -> String: ## START, BENCH, OUT; or INJURED, BANNED
	var q: Dictionary = main.fives.fit.of("me", face); if q.out > 0: return q.why
	return "START" if ahead() >= 0.0 else "BENCH" if ahead() > -6.0 or waits >= 2 else "OUT" # nobody is forgotten: after two matches outside he gets his chance
func starts() -> bool: return stands() == "START"
func plays_() -> bool: return stands() in ["START", "BENCH"]
func role() -> int: var d := ahead(); return 0 if d < -6.0 else 1 if d < 0.0 else 2 if d < 4.0 else 3 if d < 9.0 else 4
func _wage() -> int: return roundi(WAGE[division] * ROLES[role()][1] / 5.0) * 5
func kind_() -> String: return "TEAM PLAYER" if team >= 6.9 else "SOLOIST" if team < 5.7 else "BALANCED"

func _ask() -> void:
	if place == 0: var g := GLOVES.keys().filter(func(q): return q != task); task = g[dice.randi() % g.size()]; return
	var k := TASKS.keys().filter(func(q): return q != task and not (place == 1 and q == "goals")); task = k[dice.randi() % k.size()]
func asks() -> String: return (GLOVES if place == 0 else TASKS)[task][0] % need()
func need() -> int: return ceili(GLOVES[task][1] * (1.0 if starts() else 0.5)) if place == 0 else ceili(TASKS[task][1][place - 1] * (1.0 if starts() else 0.5))
## On the bench: what the score is when he comes on.
func before() -> Array: var by := level(0) - level(rival()); return [mini(main.league._lot(by), 3), mini(main.league._lot(-by), 3)]
## What a goalkeeper is worth: what he stops, what he lets in, and whether his side has the ball again when he has played it.
static func stops(m: Dictionary, mine: int, theirs: int, part: float) -> float: return clampf(5.9 + m.get("saves", 0) * 0.28 + (m.passes - 2.5 * part) * 0.07 + m.assists * 0.8 + m.goals * 1.5 - (theirs - 2.0 * part) * 0.45 + (0.6 if theirs == 0 and part >= 1.0 else 0.0) + (0.4 if mine > theirs else -0.4 if mine < theirs else 0.0), 3.0, 10.0)
static func rate(m: Dictionary, mine: int, theirs: int, back: bool, part: float) -> float:
	var v: float = m.goals * 1.0 + m.assists * 0.9 + m.shots * 0.06 + (m.passes - 9.0 * part) * 0.08 + (m.won - 12.0 * part) * 0.08 - (m.lost - 8.0 * part) * 0.07; if back and theirs == 0: v += 0.5 # 9 passes, 12 balls won and 8 lost are an ordinary match (tools/career_play.gd)
	return clampf(6.0 + v - 1.8 * m.get("reds", 0) + (0.4 if mine > theirs else -0.4 if mine < theirs else 0.0), 3.0, 10.0)
## The same match in four parts.
static func split(m: Dictionary, part: float, theirs: int) -> Dictionary:
	var c := func(v: float) -> float: return snappedf(clampf(v, 2.0, 10.0), 0.1)
	return {"ATTACK": c.call(5.4 + m.goals * 1.6 + m.shots * 0.2), "TEAM PLAY": c.call(6.2 + m.assists * 1.3 + (m.passes - 9.0 * part) * 0.16 - (m.lost - 8.0 * part) * 0.10 - m.shots * 0.06), "DEFENCE": c.call(6.2 + (m.won - 12.0 * part) * 0.17 - theirs * 0.15), "DISCIPLINE": c.call(8.0 - m.get("fouls", 0) * 0.9 - 4.0 * m.get("reds", 0))}

## How he feels is how he plays, and how he learns.
func spirit() -> float: return lerpf(0.94, 1.04, mood / 100.0)
func _learns(hard: float) -> float: return (0.75 + 0.35 * hard) * lerpf(0.85, 1.12, mood / 100.0) * (1.25 if week == "TRAIN" else 1.0)
## The whistle: his mark, and what he has learnt. part: 1 = the whole match, less if he came on later.
func played(m: Dictionary, did: Array, mine: int, theirs: int, part: float, hard: float) -> void:
	if ended or round_ >= ROUNDS: return
	waits = 0; learnt = []; lost = []; mark = snappedf(stops(m, mine, theirs, part) if place == 0 else rate(m, mine, theirs, place == 1, part), 0.1); parts = split(m, part, theirs); team = lerpf(team, parts["TEAM PLAY"], 0.3)
	var done: bool = theirs <= need() if task == "clean" else m.get(task, 0) >= need(); marks.append(minf(mark + (0.3 if done else 0.0), 10.0)); if marks.size() > 5: marks.pop_front()
	var x := clampf((mark - 4.0) / 2.3 if mark > 6.3 else (mark - 4.9) / 1.4, 0.0, 2.0); learnt = grow(can, did, x * lerpf(0.5, 1.0, part) * _learns(hard), TOP)
	if form() < 5.9 and mark < 5.9: # badly, and not for the first time: what he has used least goes first, and never far
		for i in can.size():
			var was := int(can[i] + 0.0001); var less := 0.14 * (6.1 - form()) * (1.5 if i >= did.size() or did[i] < 0.2 else 0.7); can[i] = maxf(can[i] - less, maxf(peak[i] - 6.0, minf(BEGIN[place][i] - 3.0, can[i]))); if int(can[i] + 0.0001) < was: lost.append([i, was - int(can[i] + 0.0001)])
	for i in can.size(): peak[i] = maxf(peak[i], can[i])
	var got := wage + (wage / 2 if done else 0); var more := _sponsors(m); main.league.coins += got + more
	var crowd: float = [40, 90, 250, 700, 2000, 6000][division]; fans += roundi(crowd * (0.2 + 0.8 * maxf(mark - 6.0, -0.2) + 0.35 * m.goals) * (1.0 + 0.12 * own_.ride)); mood = clampf(mood + (mark - 6.3) * 5.0 + (4.0 if mine > theirs else -4.0 if mine < theirs else 0.0), 0.0, 100.0)
	for q in [now, all]: q.matches += 1; q.goals += m.goals; q.assists += m.assists; q.marks += mark
	said = "%s\nMark %.1f, %s\n+%d coins%s" % ["The coach got what he asked for." if done else "The coach wanted more.", mark, "%d save%s, %d let in" % [m.get("saves", 0), "" if m.get("saves", 0) == 1 else "s", theirs] if place == 0 else "%d goal%s, %d set up" % [m.goals, "" if m.goals == 1 else "s", m.assists], got + more, ", %d from sponsors" % more if more else ""]
## He has walked away from it: it counts as a match, with the worst of marks, and teaches him nothing.
func walked(m: Dictionary, _shares := {}, _scored := {}) -> void:
	if ended or round_ >= ROUNDS: return
	waits = 0; learnt = []; lost = []; parts = {}; mark = 4.0; marks.append(mark); if marks.size() > 5: marks.pop_front()
	for q in [now, all]: q.matches += 1; q.goals += m.goals; q.assists += m.assists; q.marks += mark
func finish(mine: int, theirs: int) -> void:
	if ended or round_ >= ROUNDS: return
	_round(mine, theirs); _after(); if round_ == ROUNDS: _over()
	main.league.store()
## He does not play: the match goes by without him, he trains, and the coach looks at him with fresh eyes.
func sit_out() -> void:
	if ended or round_ >= ROUNDS or plays_(): return
	if stands() == "OUT": waits += 1
	var why := stands(); var by := level(0) - level(rival()); var who := name_of(rival()); var a: int = main.league._lot(by); var b: int = main.league._lot(-by); learnt = []; lost = []; mark = 0.0; parts = {}; main.fives.fit.rest("me"); marks.append(lerpf(form(), 6.6, 0.8)); if marks.size() > 5: marks.pop_front()
	var got := roundi(wage * 0.5); main.league.coins += got; mood = maxf(mood - 3.0, 0.0); said = "%s: %s %d - %d %s without you.\nHalf your wage: +%d coins" % ["You were hurt" if why == "INJURED" else "You were banned" if why == "BANNED" else "You were not in the squad", own().capitalize(), a, b, who.capitalize(), got]; finish(a, b)
func mean(q: Dictionary) -> float: return q.marks / maxf(q.matches, 1.0)
func _after() -> void: # between two matches
	since += 1; week = ""
	if since % 5 == 0 and _wage() > wage: wage = _wage(); said += "\nA new contract: %d coins a match" % wage # he has become more than they pay him for
	mate.form = clampf(lerpf(mate.form, dice.randfn(6.35, 0.6), 0.5), 5.0, 8.0); mate.skill = lerpf(mate.skill, Pyramid.good_(level(0)), 0.06); mood = lerpf(mood, 50.0 + 8.0 * own_.home, 0.12); var e: Dictionary = main.fives.fit._rec("me", face); e.fresh = lerpf(e.fresh, 1.0, [0.0, 0.25, 0.5][own_.table]); _ask(); _calls(); duty.after_club()

# --- who wants him
static func asks_(tier_: int) -> float: return Pyramid.good_(Pyramid.LEVEL[tier_]) - 2.5 ## how good he has to be for a club there to ring: good enough to play for it
func price() -> float: return skill() + clampf(form() - 6.3, -1.0, 1.5) * 1.6 + liked() * 0.5 ## what the others see in him
func _best() -> int:
	var o := 0
	for t in 6: if worth() >= asks_(t): o = t
	return o
func _offer(t: int) -> void:
	var not_ := offers.map(func(q): return q[0]) + [me]; var from: Array = world[t].filter(func(k): return k not in not_); if from.is_empty(): return
	offers.append([from[dice.randi() % from.size()], roundi(WAGE[t] * clampf(1.0 + (price() - asks_(t)) * 0.05, 0.8, 1.8) / 5.0) * 5, 3])
func _calls() -> void:
	for q in offers: q[2] -= 1
	offers = offers.filter(func(q): return q[2] > 0); var hot := 0.10 + 0.25 * (form() - 6.5) + (0.15 if _best() > division else 0.0); if since >= 4 and offers.size() < 2 and dice.randf() < clampf(hot, 0.03, 0.6): _offer(mini(_best(), division + 1) if dice.randf() < 0.7 else maxi(mini(_best(), division), 0))
	var free := Brand.ALL.keys().filter(func(k): return fans >= Brand.ALL[k][4] and deals.all(func(d): return d.name != k)); if pitch.is_empty() and free and deals.size() < 3 and mark >= 6.0 and dice.randf() < 0.35: var k: String = free[-1 - dice.randi() % mini(free.size(), 3)]; var p := Brand.pay(fans); pitch = [k, p, 8, p * 3]
## He asks around himself: up to three clubs that would take him now.
func agent() -> String:
	if since < 4: return "YOU HAVE ONLY JUST COME: PLAY %d MORE" % (4 - since)
	var top := mini(_best(), division + 1); offers = offers.slice(0, 1); for t in [top, maxi(top - 1, 0)]: _offer(t)
	main.league.store(); return "" if offers else "NOBODY HAS ROOM JUST NOW"
## The same man at another club, at once: that league's table stands as if it had been played so far.
func join(n: int) -> void:
	if n < 0 or n >= offers.size(): return
	var q: Array = offers[n]; var r := round_; var over := ended; me = q[0]; division = Pyramid.tier(world, me); _rows()
	for i in r:
		for p in pairs(i): _book(p[0], p[1], main.league._lot(level(p[0]) - level(p[1])), main.league._lot(level(p[1]) - level(p[0])))
	round_ = r; ended = over; wage = q[1]; offers = []; since = 0; waits = 0; marks = [maxf(form(), 6.5)]; _mate(); mood = minf(mood + 10.0, 100.0); said = "Welcome to %s. They pay %d coins a match." % [own().capitalize(), wage]; if division == 5 and not all.get("pro", false): all.pro = true; said += " You have reached the top league."
	main.league.store()

# --- the firms
func sign_up() -> void:
	if pitch.is_empty(): return
	deals.append({"name": pitch[0], "pay": pitch[1], "left": pitch[2], "bad": 0}); main.league.coins += pitch[3]; pitch = []; main.league.store()
func refuse() -> void: pitch = []; main.league.store()
func _sponsors(_m: Dictionary) -> int:
	var o := 0; for d in deals: o += d.pay; d.left -= 1; d.bad = d.bad + 1 if mark < 5.5 else 0
	deals = deals.filter(func(d): return d.left > 0 and d.bad < 3); return o

# --- between the matches
func energy() -> float: return main.fives.fit.of("me", face).fresh
func spend(what: String) -> String: ## one thing before the next match
	if week != "" or not WEEK.has(what) or ended: return ""
	if what == "SHOOT" and deals.is_empty(): return "NO SPONSOR YET: PLAY WELL AND THEY COME"
	var e: Dictionary = main.fives.fit._rec("me", face); week = what
	match what:
		"TRAIN": e.fresh -= 0.13
		"REST": e.fresh += 0.28
		"FRIENDS": mood += 11.0; e.fresh -= 0.02
		"SHOOT": var p: int = deals.reduce(func(a, d): return a + d.pay, 0); main.league.coins += p; fans += roundi(fans * 0.05); e.fresh -= 0.09
		"NIGHT": mood += 20.0; e.fresh -= 0.24
	e.fresh = clampf(e.fresh, 0.05, 1.0); mood = clampf(mood, 0.0, 100.0); main.league.store(); return ""
func buy(k: String) -> String:
	var l: Array = LIFE[k][1]; var n: int = own_[k] + 1; if n >= l.size(): return ""
	if main.league.coins < l[n][1]: return "%d COINS MORE" % (l[n][1] - main.league.coins)
	main.league.coins -= l[n][1]; own_[k] = n; mood = minf(mood + 8.0, 100.0); if k == "ride": fans += roundi(fans * 0.1)
	main.league.store(); return "%s IS YOURS" % l[n][0]
func brittle() -> float: return [1.0, 0.65, 0.4][own_.body]

## The season is over: titles, and who wants him.
func _over() -> void:
	ended = true; var at := place_(); var m := mean(now); var what: String = Pyramid.TIERS[division]; if at == 1: all.titles += 1; main.league.cabinet_("league%d" % division, what, "with " + own())
	if m >= 7.5 and now.matches >= 6: all.awards += 1; main.league.cabinet_("player", "PLAYER OF THE SEASON", what)
	if now.goals >= 15: all.awards += 1; main.league.cabinet_("boot", "GOLDEN BOOT", "%d goals in the %s" % [now.goals, what])
	past.append([season, own(), at, now.goals, now.assists, snappedf(m, 0.1)]); if past.size() > 12: past.pop_front()
	main.league.coins += [0, 400, 250, 150, 0, 0, 0][at] * (division + 1); offers = offers.slice(0, 1); for n in 2: _offer(mini(_best(), division + 1))
	duty.summer()
## The next one: at his club, which has gone up or down or stayed.
func stay() -> void:
	if not ended: return
	var was := division; _turn(); _rows(); now = none(); wage = maxi(_wage(), wage if division >= was else 0); mate.skill = maxf(mate.skill, float(Pyramid.good(level(0))) - 1.5); said = "Season %d in the %s with %s." % [season, title().capitalize(), own().capitalize()]; if division > was: said = "You went up! " + said
	duty.turn()
	main.league.store()

func open() -> void: main.menu.open("career")
func line() -> String: return "Make your player" if not on else "%s  ·  skill %d" % [name_.capitalize(), skill()]

const KEEPS := ["waits", "on", "name_", "face", "place", "foot", "can", "peak", "marks", "team", "mate", "world", "me", "division", "season", "round_", "rows", "task", "now", "all", "past", "ended", "offers", "wage", "since", "mood", "fans", "deals", "pitch", "own_", "week", "said", "mark", "parts"]
func write(c: ConfigFile) -> void:
	for k in KEEPS: c.set_value("career", k, get(k))
	if duty: duty.write(c)
func fetch() -> void:
	var c := ConfigFile.new(); var f: String = main.league.file; if f == "" or c.load(f) != OK or not c.has_section("career"): return
	if not c.has_section_key("career", "world"): _older(c); return
	var v := {}
	for k in KEEPS:
		if not c.has_section_key("career", k): return
		v[k] = c.get_value("career", k, null); if typeof(v[k]) != typeof(get(k)): return
	var size := 4 if v.place == 0 else 5; var num := func(n) -> bool: return (n is int or n is float) and n >= 0
	var fit := func(a) -> bool: return a.size() == size and a.all(func(n): return n is float and n >= 40.0 and n <= TOP)
	if not (v.on and v.name_ != "" and v.name_.length() < 20 and v.face in FACES + KEEPERS and v.place in [0, 1, 2, 3] and v.foot in [0, 1] and fit.call(v.can) and fit.call(v.peak) and Pyramid.sound(v.world) and Pyramid.tier(v.world, v.me) == v.division and v.season > 0 and v.round_ in range(ROUNDS + 1) and v.ended == (v.round_ == ROUNDS) and (GLOVES if v.place == 0 else TASKS).has(v.task)): return
	if not (v.rows.size() == 6 and v.rows.all(func(r): return r is Array and r.size() == 5 and r.all(func(n): return n is int)) and [v.now, v.all].all(func(q): return q.has_all(none().keys()) and none().keys().all(func(k): return num.call(q[k]))) and v.marks.all(num) and v.mate.has_all(["face", "name", "skill", "form"]) and own_.keys().all(func(k): return v.own_.get(k) is int and v.own_[k] in range(LIFE[k][1].size()))): return
	if not (v.offers.all(func(o): return o is Array and o.size() == 3 and Pyramid.tier(v.world, str(o[0])) >= 0 and o[1] is int and o[2] is int) and v.past.all(func(q): return q is Array and q.size() == 6) and v.deals.all(func(d): return d is Dictionary and d.has_all(["name", "pay", "left", "bad"]) and Brand.ALL.has(d.name)) and (v.pitch.is_empty() or v.pitch.size() == 4 and Brand.ALL.has(v.pitch[0]))): return
	for k in KEEPS: set(k, v[k])
## One from before there was a pyramid: the same man, with what he has learnt, on the new scale.
func _older(c: ConfigFile) -> void:
	var g := func(k: String, d): var v = c.get_value("career", k, d); return v if typeof(v) == typeof(d) else d
	if not g.call("on", false): return
	var p: int = clampi(g.call("place", 2), 0, 3); var k: int = g.call("face", 4); var a: Array = g.call("can", []); var d: int = clampi(g.call("division", 0), 0, 3); var n: int = clampi(g.call("club", 0), 0, 4); var who: String = str(g.call("name_", "ZIGGY")).left(12); if who == "" or k not in FACES or a.size() != (4 if p == 0 else 5) or not a.all(func(v): return v is float): return
	on = true; name_ = who; face = k; place = p; can = range(a.size()).map(func(i): return clampf(BEGIN[p][i] + (a[i] - 70.0) * 1.1, 50.0, 92.0)); peak = can.duplicate(); division = d + 1; me = League.TEAMS[d][n]; season = maxi(g.call("season", 1), 1); all = none(); var was: Dictionary = g.call("all", {}); for q in was: if all.has(q) and (was[q] is int or was[q] is float): all[q] = was[q]
	now = none(); _rows(); _mate(-1.0); wage = _wage(); said = "%s goes on, in the new leagues." % name_.capitalize()
