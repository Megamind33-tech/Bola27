class_name Flair extends RefCounted
## Good football earns a side one shot out of the ordinary. Passes that arrive, men beaten and tricks with an opponent near fill it up; losing the ball costs some of it. When it is full the next SHOOT is the striker's own special shot (see Trait.SHOTS), and it starts again from nothing.
const NEED := 6.0
const PASS := 1.0
const BEAT := 2.0
const TRICK := 1.5
const LOSE := 1.5
const FAR := 22.0 ## from further out it is an ordinary shot
const NAMES := ["THUNDERBOLT", "THE BANANA", "THE GHOST", "MOONDROP", "SKY HIGH"]
var f: Fives
var has := [0.0, 0.0]
var shots := [0, 0] ## how many of them, for the checks, and how many went in
var scored := [0, 0]
var beaten := [0, 0]
var lit := -1.0 ## seconds since it became full, for the glass
var last := "" ## and the latest one
var _who: Runner
var _tricks := 0
var _front := {} ## opponents between the man with the ball and their goal
var _side := -1
var _told := -1

func _init(m: Fives) -> void: f = m
func start() -> void: has = [0.0, 0.0]; shots = [0, 0]; scored = [0, 0]; beaten = [0, 0]; _who = null; _front = {}; _side = -1; lit = -1.0; last = ""
func add(i: int, n: float) -> void:
	var was := ready(i); has[i] = clampf(has[i] + n, 0.0, NEED); if i == 0 and ready(0) and not was: lit = 0.0
func full(i: int) -> bool: return has[i] >= NEED - 0.01
func ready(i: int) -> bool: return full(i) and (i == 0 or f.by_itself or f.level + f.edge > 1.1) ## the weakest opponents leave it alone
func passed(i: int) -> void: add(i, PASS)
func tick(dt: float) -> void:
	if lit >= 0.0: lit += dt
	var h := f.holder; if h == null or not f.has(h): return
	var i: int = f.team[h]; if i != _side: if _side >= 0: add(_side, -LOSE)
	_side = i; var t := h.touch
	if h != _who: _who = h; _tricks = t.tricks + t.drags; _front = {}
	if h == f.of(h).men[0]: return
	if t.tricks + t.drags != _tricks: _tricks = t.tricks + t.drags; if t.foe.length() > 0.1 and t.foe.length() < 4.0: add(i, TRICK)
	if f._n % 4: return
	for r in f.sides[1 - i].men: # he was in the way, and now he is not
		if r == f.sides[1 - i].men[0]: continue
		var d := Fives.flat(r.position - h.position); var on: float = d.x * f.of(h).dir
		if d.length() > 4.5: _front.erase(r)
		elif on > 0.5 and d.length() < 3.2: _front[r] = true
		elif on < -0.35 and _front.has(r) and d.length() < 3.0: _front.erase(r); beaten[i] += 1; add(i, BEAT)
## It has been struck.
func used(i: int, name_: String) -> void:
	has[i] = 0.0; shots[i] += 1; last = name_; f.main.say(name_); f._cheer(i, 0.7); f.main.sounds.air.wow(i); if i == 0: lit = -1.0
