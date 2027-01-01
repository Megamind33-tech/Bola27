class_name Tale extends RefCounted
## What happened in one match, written down while it is played: the goals with who set them up, the shots, the cards. The cards on the screen, the highlights, the studio and the press all read from here, so that they speak of this match and of no other.
const NTH := ["", "GOAL!", "2ND GOAL!", "HAT-TRICK!", "4TH GOAL!", "5TH GOAL!", "6TH GOAL!", "7TH GOAL!", "8TH GOAL!"]
var f: Fives
var goals := [] ## {clock, half, side, name, face, number, by (who set it up: {name, face, number} or nothing), nth, own, how, kmh, far, a, b, at}
var shots := [] ## {clock, side, name, face, at, far, kmh, end: GOAL, SAVED, WIDE, BLOCKED}
var cards := [] ## {clock, side, name, face, red}
var hurt := [] ## {clock, side, name}
var _mine := [] ## the last shot, not ended yet

func _init(x: Fives) -> void: f = x
func wipe() -> void: goals = []; shots = []; cards = []; hurt = []; _mine = []
func _who(r: Runner) -> Dictionary: return {"name": f.named(r), "face": r.face, "number": r.number}
func shot(r: Runner) -> void:
	_mine = [shots.size(), r]; var w := _who(r); w.merge({"clock": f.clock, "side": f.team[r], "at": Vector2(f._shot.x * f.of(r).dir, f._shot.z * f.of(r).dir), "far": Fives.flat(f.of(r).goal.position - f._shot).length(), "kmh": roundi(f.fast * 3.6), "end": "WIDE"}); shots.append(w)
func saved(side: int) -> void: ## the goalkeeper of this side has stopped one
	if _mine and shots[_mine[0]].side != side and shots[_mine[0]].end == "WIDE" and f.clock - shots[_mine[0]].clock < 3.5: shots[_mine[0]].end = "SAVED"
## side: who gets the goal. kicker: who touched it last, by: who passed to him just before.
func goal(side: int, kicker: Runner, by: Runner) -> void:
	var own: bool = kicker != null and f.team[kicker] != side; var g := _who(kicker if kicker else f.hero); var at: Vector3 = f._shot if kicker else f.ball.spot; var s: Fives.Five = f.sides[side]
	g.merge({"clock": f.clock, "half": f.half, "side": side, "own": own, "how": f.how if not own else "", "kmh": roundi(f.fast * 3.6), "far": Fives.flat(s.goal.position - at).length(), "at": Vector2(at.x * s.dir, at.z * s.dir), "a": f.sides[0].score, "b": f.sides[1].score, "golden": f.golden, "by": _who(by) if by and not own else {}})
	g.nth = 0 if own else 1 + goals.filter(func(q): return q.side == side and not q.own and q.name == g.name).size(); goals.append(g)
	if _mine and shots[_mine[0]].side == side and f.clock - shots[_mine[0]].clock < 5.0: shots[_mine[0]].end = "GOAL"
	elif not own: shots.append(g.duplicate()); shots[-1].end = "GOAL"
	_mine = []
func last() -> Dictionary: return goals[-1] if goals else {}
static func title(g: Dictionary) -> String: return "OWN GOAL" if g.own else NTH[mini(g.nth, 8)]
static func at_(clock: float) -> String: return "%d:%02d" % [int(clock) / 60, int(clock) % 60]
## Who scored for this side, in the order of their first goal: ["CHANDA 0:20, 1:05", ...]; an own goal stands with the side that gets it.
func scorers(side: int) -> Array:
	var o := []; var at := {}
	for g in goals:
		if g.side != side: continue
		var k: String = g.name + (" (OG)" if g.own else ""); if at.has(k): o[at[k]][1].append(at_(g.clock))
		else: at[k] = o.size(); o.append([k, [at_(g.clock)]])
	return o.map(func(q): return "%s  %s" % [q[0], ", ".join(q[1])])
