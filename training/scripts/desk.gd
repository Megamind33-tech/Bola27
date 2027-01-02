class_name Desk extends RefCounted
## Whoever owns a club is asked things between two matches: one man speaks, there are three answers, and each of them costs something, brings something, or both. What they say stands in art/lines3.py.
const WHO := {"raise": "G", "kids": "D", "bar": "P", "tired": "M", "tickets": "D", "losing": "C", "scout": "S", "winning": "C", "storm": "D", "bench": "C"}
## The head of each answer: what it is about, and how many matches' pay it costs (less than nothing: brings).
const ANSWERS := {"raise": [["PAY HIM", 1.5], ["TALK TO HIM", 0.0], ["LET THEM BID", 0.0]], "kids": [["YES", 0.5], ["ONE DAY", 0.0], ["NO", 0.0]], "bar": [["TAKE IT", -2.0], ["ASK FOR MORE", 0.0], ["NO", 0.0]], "tired": [["REST", 0.0], ["CARE", 1.0], ["GO ON", 0.0]], "tickets": [["RAISE IT", -1.5], ["LEAVE IT", 0.0], ["CHILDREN FREE", 0.5]], "losing": [["TRAIN", 0.0], ["DINNER", 1.0], ["PROMISE", 0.0]], "scout": [["FETCH HIM", 1.5], ["LET HIM COME", 0.0], ["OUR OWN", 0.0]], "winning": [["A PARTY", 1.0], ["DAYS OFF", 0.0], ["TRAIN", 0.0]], "storm": [["BUILDERS", 1.2], ["OURSELVES", 0.0], ["LEAVE IT", 0.0]], "bench": [["HE PLAYS", 0.0], ["WORK", 0.0], ["BE BETTER", 0.0]]}
const EVERY := 2 ## matches between two of them, at least

static func cost(c: Manager, k: String, i: int) -> int: return roundi(float(ANSWERS[k][i][1]) * Manager.PAYS[c.division])
static func _young(c: Manager) -> Dictionary: # who waits for his chance
	var l := c.squad.filter(func(q): return q.face not in c.plays and q.age <= 23 and q.spot > 0); l.sort_custom(func(a, b): return a.age < b.age); return l[0] if l else {}
static func _top(c: Manager) -> Dictionary:
	var l := c.squad.filter(func(q): return q.played > 1); l.sort_custom(func(a, b): return Manager.worth(a) > Manager.worth(b)); return l[0] if l else {}
static func _fresh(c: Manager) -> float: return c.plays.reduce(func(a, k): return a + float(c.of(k).fresh), 0.0) / c.plays.size()
static func can_be(c: Manager, k: String) -> bool:
	match k:
		"raise": return not _top(c).is_empty() and c.bid_for(_top(c).face).is_empty()
		"tired": return _fresh(c) < 0.8 and c.work != 3
		"losing": return Told.streak("desk", "L") >= 2
		"winning": return Told.streak("desk", "W") >= 3
		"scout": return c.squad.size() < Manager.MOST
		"bench": return not _young(c).is_empty()
	return true
## What is on his desk after this match, or nothing. What has happened comes before what may come at any time; nothing comes twice before the rest has had its turn.
static func due(c: Manager) -> String:
	if c.ended or Told.ago("desk") < EVERY: return ""
	var l := WHO.keys().filter(func(k): return Told.ago("desk_" + k) >= 8 and can_be(c, k)); if l.is_empty(): return ""
	for k in ["losing", "winning", "tired"]: if k in l: return k
	l.sort_custom(func(a, b): return Told.ago("desk_" + a) > Told.ago("desk_" + b)); var old := Told.ago("desk_" + l[0]); return l.filter(func(k): return Told.ago("desk_" + k) == old).pick_random()
static func heard(k: String) -> void: Told.when_.desk = Told.n; Told.when_["desk_" + k] = Told.n
static func _all(c: Manager, fresh: float, can_ := 0.0) -> void:
	for q in c.squad:
		q.fresh = clampf(q.fresh + fresh, 0.1, 1.0); if can_ > 0.0: _learns(q, can_)
static func _learns(q: Dictionary, by: float) -> void: for i in q.can.size(): q.can[i] = minf(q.can[i] + by, Career.TOP)
## He has said it. What comes of it, in a few words, and whether that is good news.
static func answer(c: Manager, k: String, i: int) -> Array:
	var pay := cost(c, k, i); if pay > c.money: return ["THE CLUB CANNOT PAY THAT", false]
	c.money -= pay; var o := _comes(c, k, i); c.trust = clampf(c.trust, 0.0, 100.0); c.said = str(o[0]).capitalize().left(1) + str(o[0]).to_lower().substr(1) + "."; c.main.league.store(); return o
static func _comes(c: Manager, k: String, i: int) -> Array:
	var d := c.dice
	match "%s%d" % [k, i]:
		"raise0": var q := _top(c); _learns(q, 0.5); q.fresh = 1.0; return ["%s PLAYS FOR YOU, AND FOR NOBODY ELSE" % q.name, true]
		"raise1":
			var q := _top(c); if d.randf() < 0.3 + c.trust / 200.0: _learns(q, 0.3); return ["%s STAYS, AND DOES NOT ASK FOR MORE" % q.name, true]
			q.fresh = maxf(q.fresh - 0.15, 0.1); return ["%s IS HURT THAT YOU SAID NO" % q.name, false]
		"raise2":
			var q := _top(c); var l: Array = c.world[mini(c.division + 1, 5)].filter(func(z): return z != c.me); c.bids.append([q.face, l[d.randi() % l.size()], roundi(Manager.price(q) * 1.5)]); return ["A BIG BID FOR %s LIES ON YOUR DESK" % q.name, true]
		"kids0": c.trust += 8.0; return ["THE QUARTER LOVES YOU FOR IT", true]
		"kids1": c.trust += 3.0; return ["THE QUARTER LIKED THAT", true]
		"kids2": c.trust -= 6.0; _all(c, 0.0, 0.25); return ["MORE TRAINING, FEWER FRIENDS", false]
		"bar0": c.trust -= 8.0; return ["THE MONEY IS THERE. THE PARENTS ARE ANGRY", false]
		"bar1":
			if d.randf() < 0.5: c.money += Manager.PAYS[c.division]; return ["HE PAYS FOR ONE BOARD", true]
			return ["HE WENT TO ANOTHER CLUB", false]
		"bar2": c.trust += 4.0; return ["THE PARENTS WILL REMEMBER THAT", true]
		"tired0": _all(c, 0.2); c.work = 3; return ["THEY REST THIS WEEK, AND NOBODY TRAINS", true]
		"tired1": _all(c, 0.25); return ["FRESH LEGS, AND THEY TRAIN AS WELL", true]
		"tired2": _all(c, -0.1, 0.25); return ["THEY LEARN, BUT THE LEGS ARE HEAVY", false]
		"tickets0": c.trust -= 7.0; return ["MORE MONEY, AND LOUD WORDS AT THE GATE", false]
		"tickets1": c.trust += 1.0; return ["NOBODY COMPLAINS", true]
		"tickets2": c.trust += 7.0; return ["THE WHOLE SCHOOL IS COMING", true]
		"losing0": _all(c, -0.12, 0.5); return ["THEY LEARN A LOT, AND THEY ARE TIRED", false]
		"losing1": _all(c, 0.12); c.trust += 2.0; return ["THEY LAUGH AGAIN", true]
		"losing2": c.word = true; return ["EVERYBODY WILL REMEMBER WHAT YOU SAID", true]
		"scout0": return _boy(c, 4)
		"scout1": return _boy(c, 4) if d.randf() < 0.35 else ["HE NEVER CAME", false]
		"scout2": var l := c.squad.duplicate(); l.sort_custom(func(a, b): return a.age < b.age); _learns(l[0], 0.8); return ["%s HAS LEARNT A LOT" % l[0].name, true]
		"winning0": c.trust += 8.0; _all(c, -0.05); return ["NOBODY SLEPT, AND EVERYBODY SANG", true]
		"winning1": _all(c, 0.2); return ["THEY COME BACK FRESH", true]
		"winning2": _all(c, -0.05, 0.3); return ["THEY LEARN, AND STAY HUNGRY", true]
		"storm0": c.trust += 2.0; return ["THE FENCE STANDS AGAIN", true]
		"storm1": c.trust += 5.0; _all(c, -0.08); return ["HALF THE QUARTER CAME TO HELP. ALL ARE TIRED", true]
		"storm2": c.trust -= 5.0; return ["THE NEIGHBOURS ARE COLLECTING BALLS", false]
		"bench0":
			var q := _young(c); _learns(q, 0.5); if c.fit_(q): c.put(q.face, q.spot); return ["%s PLAYS IN THE NEXT MATCH" % q.name, true]
			return ["%s IS HAPPY, BUT HE CANNOT PLAY YET" % q.name, true]
		"bench1": var q := _young(c); _learns(q, 1.0); q.fresh = maxf(q.fresh - 0.1, 0.1); return ["%s HAS LEARNT A LOT" % q.name, true]
		"bench2":
			var q := _young(c); if d.randf() < 0.5: _learns(q, 1.5); return ["%s WANTS TO SHOW YOU" % q.name, true]
			q.fresh = maxf(q.fresh - 0.1, 0.1); return ["%s DID NOT SAY A WORD" % q.name, false]
	return ["", true]
static func _boy(c: Manager, more: int) -> Array: # a young one who can do something already, and learns fast
	var q := c._man(1 + c.dice.randi() % 3, Pyramid.good(Pyramid.LEVEL[c.division]) + more); if q.is_empty() or c.squad.size() >= Manager.MOST: return ["ANOTHER CLUB WAS FASTER", false]
	q.age = c.dice.randi_range(17, 19); c.squad.append(q); return ["%s, %d, IS ONE OF YOURS NOW" % [q.name, q.age], true]
