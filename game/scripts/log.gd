extends RefCounted
## The referee's notebook: halves, added time, extra time and the shoot-out, cards, substitutions, and the numbers the pundits talk about.
const Fixture := preload("res://scripts/fixture.gd")
const LONG := [2700.0, 2700.0, 900.0, 900.0]
const FROM := [0.0, 2700.0, 5400.0, 6300.0]
const CALLED := ["HALF TIME", "FULL TIME", "HALF TIME IN EXTRA TIME", "END OF EXTRA TIME"]
var g: Node
var period := 0
var began := 0.0               ## the engine's clock when this half started
var wasted := 0.0              ## seconds the referee adds
var added := -1                ## minutes on the board, -1 until it is held up
var pause := ""                ## what the full-screen report is called while play rests
var first := 0                 ## who kicked off
var goals: Array = []          ## [side, name, minute, own goal, helped by]
var cards: Array = []          ## [side, name, minute, "yellow" or "red"]
var changes: Array = [[], []]  ## [off, on, minute]
var windows := [0, 0]          ## stoppages used for changes; half-time is free
var _window := [-1, -1]
var n := {shots = [0, 0], target = [0, 0], corners = [0, 0], fouls = [0, 0], offsides = [0, 0], passes = [0, 0], reached = [0, 0], held = [0.0, 0.0]}
var off := {}                  ## men who have come off or been sent off
var _shown := []
var _gone := {}               ## place in the team: who left it, and until when a card is still his
var _stops := 0
var kicks := []                ## shoot-out: [side, name, scored]
var over := false

func start(game: Node) -> void: g = game; _shown.resize(22); _shown.fill(0); _gone.clear()
func at() -> float: return FROM[period] + maxf(g.clock - began, 0.0)
func minute() -> int: return int(at() / 60.0) + 1
## 45+2 rather than 47
func stamp() -> String:
	var end: float = FROM[period] + LONG[period]; return "%d'" % minute() if at() < end else "%d+%d'" % [int(end / 60.0), int((at() - end) / 60.0) + 1]
func clock_text() -> String:
	if period == 4: return "PENS"
	var t := minf(at(), FROM[period] + LONG[period]); return "%02d:%02d" % [int(t) / 60, int(t) % 60]

func goal(side: int, who: String, own: bool, helper := "") -> void: goals.append([side, who, stamp(), own, helper]); wasted += 45.0

## Once a picture, while play is on.
func tick(dt: float) -> void:
	if pause != "" or period == 4: return
	var s: PackedFloat32Array = g.s
	if g.owner_of_ball: n.held[g.owner_of_ball.side] += dt
	for i in 22:
		var c := int(s[g.HEAD + i * g.PERSON + 11])
		if c > _shown[i]:
			var m: Dictionary = Fixture.sides[i / 11].men[i % 11]
			if _gone.has(i) and at() < _gone[i][1] and c < 2: m = _gone[i][0] # a card shown just after the change was for the man who went off
			var red: bool = c >= 2; cards.append([i / 11, m.name, stamp(), "red" if red else "yellow"]); wasted += 30.0; _shown[i] = c
			if red: off[m.name] = true
			if red and cards.filter(func(x: Array) -> bool: return x[0] == i / 11 and x[3] == "red").size() >= 5: _abandon(i / 11); return
	var left: float = LONG[period] - (g.clock - began)
	if left <= 0.0 and added < 0: added = clampi(roundi((wasted + 40.0) / 60.0), 1, 8); g._say("ADDED TIME", "%d minute%s" % [added, "" if added == 1 else "s"], 0)
	if added < 0 or left > -added * 60.0: return
	var threat: bool = absf(g.sim.pos.x) > 32.0 and s[9] > 0.5 or g.set_piece in ["penalty", "corner"] # an attack may finish; a penalty must be taken
	if threat and left > -added * 60.0 - (90.0 if g.set_piece != "penalty" else 100000.0): return
	if g._reset > 0.0 or g.replaying(): return
	whistle()

## Law 3: a side with fewer than seven cannot go on. The match goes to the others, three goals to nil or by more if they led by more.
func _abandon(side: int) -> void:
	var by := maxi(3, g.score[1 - side] - g.score[side]); g.score[side] = 0; g.score[1 - side] = by; over = true; g.play("whistle"); g.hud.let_go(); g._say("MATCH ABANDONED", "Fewer than seven men", 1 - side); pause = "FULL TIME"

func level() -> bool: return g.score[0] + Fixture.agg[0] == g.score[1] + Fixture.agg[1]
func whistle() -> void:
	g.play("whistle"); g.hud.let_go(); pause = CALLED[period]
	if period == 1 and not (Fixture.must_win and level()) or period == 3 and not level(): over = true; pause = "FULL TIME"
	elif period == 3: pause = "PENALTY SHOOT-OUT"

func go_on() -> void: ## the report is closed: next half, or the end
	if pause == "": return
	pause = ""
	if over: g.finish(); return
	period += 1; began = g.clock; added = -1; wasted = 0.0; _window = [-1, -1]
	if period < 4: g.core.piece(1, 1 - first if period % 2 else first, 0.0, 0.0, 1.5); g.turn_round(period % 2 == 1)
	else: g.shoot_out()

# ---- changes: five men in three stoppages, half-time free, one more man and one more stoppage in extra time
func allowed() -> int: return 6 if period >= 2 else 5
func may_change(side: int) -> bool: return changes[side].size() < allowed() and period < 4 and (pause != "" or windows[side] < (4 if period >= 2 else 3) or _window[side] == _stops)
func change(side: int, slot: int, from_bench: int) -> bool:
	var men: Array = Fixture.sides[side].men
	if not may_change(side) or from_bench >= men.size() or off.has(men[from_bench].name) or off.has(men[slot].name): return false
	var out: Dictionary = men[slot]; var on: Dictionary = men[from_bench]
	if pause == "" and _window[side] != _stops: _window[side] = _stops; windows[side] += 1
	changes[side].append([out.name, on.name, stamp()]); off[out.name] = true; _gone[side * 11 + slot] = [out, at() + 25.0]; wasted += 30.0; men[slot] = on; men[from_bench] = out; var t: ImageTexture = Fixture.marks[side][slot]; Fixture.marks[side][slot] = Fixture.marks[side][from_bench]; Fixture.marks[side][from_bench] = t
	g.core.swap(side, slot, Fixture.sheet(on, Fixture.FORMS[Fixture.sides[side].form][slot][3])); _shown[side * 11 + slot] = 0; var q: PackedFloat32Array = g.s; q[g.HEAD + (side * 11 + slot) * g.PERSON + 11] = 0.0; g.s = q; g.bring_on(side, slot); return true

## The other bench thinks for itself: legs first, then the score.
func stoppage() -> void:
	_stops += 1
	for side in 2:
		if side == Fixture.human and Fixture.only < 0 and not g.demo or minute() < 58 or not may_change(side): continue
		var tired := []
		for i in range(1, 11):
			if not off.has(Fixture.sides[side].men[i].name) and not (side == 0 and i == Fixture.only): tired.append([g.squad[side * 11 + i].stamina * 100.0 - (8.0 if _shown[side * 11 + i] == 1 else 0.0), i])
		tired.sort(); var most := 2 if minute() < 75 else 1
		for k in mini(most, tired.size()):
			if tired[k][0] > 78.0 or randf() < 0.45: continue
			var slot: int = tired[k][1]; var post: String = Fixture.FORMS[Fixture.sides[side].form][slot][3]; var men: Array = Fixture.sides[side].men; var best := -1; var top := 0.0
			for j in range(11, men.size()):
				if off.has(men[j].name) or men[j].pos == "GK": continue
				var v := Fixture.suits(men[j], post)
				if v > top: top = v; best = j
			if best > 0: change(side, slot, best)

func share(side: int) -> int: return roundi(100.0 * n.held[side] / maxf(n.held[0] + n.held[1], 0.01))

# ---- shoot-out, Law 10: five each, turn about, stop when it is settled, then kick for kick
func tally(side: int) -> int: return kicks.filter(func(k: Array) -> bool: return k[0] == side and k[2]).size()
func taken(side: int) -> int: return kicks.filter(func(k: Array) -> bool: return k[0] == side).size()
func settled() -> int: ## the winner, or -1
	var a := tally(0); var b := tally(1); var ta := taken(0); var tb := taken(1)
	if ta <= 5 and tb <= 5:
		if a > b + maxi(5 - tb, 0): return 0
		if b > a + maxi(5 - ta, 0): return 1
		if ta == 5 and tb == 5 and a != b: return 0 if a > b else 1
		return -1
	return -1 if ta != tb or a == b else 0 if a > b else 1
