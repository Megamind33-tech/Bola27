class_name Trait extends RefCounted
## What a man is known for: what he is good at and what he is not, his better foot, his tricks, and the one shot that is his own. It follows from what he can do and who he is (his face), so it is the same man every time; and all of it counts on the court.
const SHOTS := {
	"thunder": ["THUNDERBOLT", "Flat and harder than anybody else can hit it"], "banana": ["THE BANANA", "Leaves wide of the post and bends back inside it"],
	"ghost": ["THE GHOST", "No spin at all: it swerves and nobody knows where"], "moon": ["MOONDROP", "Up over the goalkeeper and down under the bar"],
	"sky": ["SKY HIGH", "Flicks it up himself: a volley, or an overhead kick with his back to goal"]}
const GOOD := {"pace": ["SPRINTER", "Runs away from most"], "shooting": ["FINISHER", "Hits what he aims at"], "passing": ["EAGLE EYE", "His passes arrive"], "control": ["VELVET TOUCH", "The ball sticks to him"], "strength": ["ROCK", "Hard to push off it"],
	"foot": ["TWO-FOOTED", "Either foot will do"], "breath": ["ENGINE", "Hardly ever tires"], "air": ["IN THE AIR", "Strong with high balls"], "turn": ["QUICK TURN", "Turns on a coin"], "temper": ["COOL HEAD", "Seldom fouls"], "body": ["IRON MAN", "Seldom hurt"],
	"reach": ["LONG ARMS", "Gets to what others do not"], "reflexes": ["CAT", "Very quick off his line"], "hands": ["SAFE HANDS", "Holds what he gets to"], "kicking": ["LONG KICK", "Starts attacks himself"]}
const BAD := {"pace": ["SLOW", "Others run past him"], "shooting": ["WILD SHOT", "His shots go astray"], "passing": ["LOOSE PASSES", "Too many go to the others"], "control": ["HEAVY TOUCH", "The ball jumps off his foot"], "strength": ["LIGHTWEIGHT", "Easily pushed off the ball"],
	"foot": ["ONE-FOOTED", "His other foot is poor"], "breath": ["SHORT OF BREATH", "Tires quickly"], "air": ["POOR IN THE AIR", "High balls trouble him"], "turn": ["SLOW TO TURN", "Like a lorry in a lane"], "temper": ["HOT-HEADED", "Often booked"], "body": ["BRITTLE", "Often hurt"],
	"reach": ["SHORT ARMS", "The corners are far away"], "reflexes": ["SLOW TO REACT", "Close shots beat him"], "hands": ["SLIPPERY HANDS", "Drops too many"], "kicking": ["POOR KICKER", "Gives it away"]}
const FIELD := ["pace", "shooting", "passing", "control", "strength"]
const GLOVES := ["reach", "reflexes", "hands", "kicking"]
const ELSE := ["foot", "breath", "air", "turn", "temper", "body"]

## {good: [two], bad: [two], shot, tricks 1-5, weak 1-5 (the other foot), foot, high (cm), kilos}
static func of(face: int, can: Array, foot := -1) -> Dictionary:
	var d := RandomNumberGenerator.new(); d.seed = 9173 + face * 77; var gloves := can.size() == 4; var what: Array = GLOVES if gloves else FIELD; var hi := 0; var lo := 0
	for i in can.size():
		if can[i] > can[hi]: hi = i
		if can[i] < can[lo] or lo == hi and i != hi: lo = i
	if lo == hi: lo = (hi + 1) % can.size()
	var more: Array = ["breath", "body", "turn"] if gloves else ELSE.duplicate(); var g: String = more.pop_at(d.randi() % more.size()); var b: String = more[d.randi() % more.size()]
	var weak := 5 if g == "foot" else 1 if b == "foot" else 2 + d.randi() % 3; var high := d.randi_range(0, 9); var left := d.randf() < 0.24
	var o := {"good": [what[hi], g], "bad": [what[lo], b], "weak": weak, "foot": foot if foot >= 0 else 0 if left else 1, "tricks": 1, "shot": "", "high": [176, 181, 188, 172, 184][Men.build(face)] + high - 4, "kilos": int(Men.KILOS[Men.build(face)]) + high - 4}
	var touch: float = can[3]; var pick := d.randi(); if gloves: return o
	o.tricks = clampi(1 + int(touch >= 70) + int(touch >= 78) + int(touch >= 85) + int(touch >= 91) + int(what[hi] == "control") - int(what[lo] == "control"), 1, 5)
	var list: Array = {"pace": ["thunder", "sky", "banana"], "shooting": ["banana", "ghost", "thunder", "moon"], "passing": ["banana", "moon"], "control": ["sky", "moon", "banana"], "strength": ["thunder", "ghost"]}[what[hi]]; o.shot = list[pick % list.size()]
	return o

## It counts on the court. Called after what he can do has been laid on him.
static func wear(r: Runner, t: Dictionary) -> void:
	var a := r.able; var c := a.can; a.foot = t.foot; a.shot = t.shot; a.stars = t.tricks; a.lungs = 1.0; a.temper = 1.0; a.brittle = 1.0; a.air = 0.0; var keen := 0.0; c.weak_foot = [0.2, 0.36, 0.54, 0.7, 0.88][t.weak - 1]
	for q in [[t.good, 1.0], [t.bad, -1.0]]:
		for k: String in q[0]:
			var s: float = q[1]; var by := 0.05 if s > 0.0 else -0.09
			match k:
				"pace": r.mind.best *= 1.0 + by * 0.45
				"shooting": for j in ["finishing", "long_shot", "volleys"]: c[j] = c.get(j, 0.78) + by
				"passing": for j in ["passing", "long_ball"]: c[j] = c.get(j, 0.78) + by
				"control": for j in ["control", "dribbling"]: c[j] = c.get(j, 0.78) + by
				"strength": for j in ["strength", "balance"]: c[j] = c.get(j, 0.78) + by
				"reach", "reflexes": c[k] = c.get(k, 0.78) + by * 0.6
				"hands": c.handling = c.get("handling", 0.78) + by
				"kicking": c.distribution = c.get("distribution", 0.78) + by
				"breath": a.lungs = 0.72 if s > 0.0 else 1.4
				"temper": a.temper = 0.45 if s > 0.0 else 1.9
				"body": a.brittle = 0.4 if s > 0.0 else 2.0
				"air": a.air = by; c.volleys = c.get("volleys", 0.78) + by
				"turn": keen = 0.2 * s
	r.mind.keen = clampf(r.mind.keen + keen, 0.0, 1.15)
## The moves he has, out of those his owner allows: the harder ones only from so many stars.
const HARD := {"roll": 2, "drag_sprint": 3, "double": 3}
static func moves(a: Able, allowed: Dictionary) -> Dictionary:
	var o := allowed.duplicate(); for k in HARD: o[k] = o[k] and a.stars >= HARD[k]
	return o
static func words(t: Dictionary, good: bool) -> Array: return (t.good if good else t.bad).map(func(k): return (GOOD if good else BAD)[k])
static func foot_(t: Dictionary) -> String: return "LEFT" if t.foot == 0 else "RIGHT"
