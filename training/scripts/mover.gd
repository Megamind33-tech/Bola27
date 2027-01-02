class_name Mover extends RefCounted
## Where he is and what he does next, with no pictures attached. It always moves in equal ticks, so a copy of it can be run ahead
## to learn exactly where each boot will be a second from now: that is how he knows where to play the ball.
const TICK := 1.0 / 60.0
const GAITS := ["walk", "walk_fast", "trot", "jog", "run", "dash"]
const REST := ["idle_look", "idle_breathe", "idle_leg", "idle_arms", "idle_stretch", "idle_neck"]
const TOP := 6.4 ## m/s
const TOP_BALL := 5.7
static var clips: Dictionary
static var strides: PackedFloat32Array = []
static var paces: PackedFloat32Array = []
static var taps := {} ## per recording and foot: the moments the boot swings low through the front, where a ball can be played
const KEEP := ["want", "keen", "sprint", "pace", "facing", "phase", "state", "act", "t", "warp", "fast", "wait", "still", "rest", "cut", "running", "last", "turn", "pos", "ball", "gait", "ahead", "calm", "early", "n", "run_up", "twist", "slide", "rush", "again", "flow", "skill", "timing", "way0", "way1", "hold", "glide", "brake", "hurry", "until", "ease_in", "roams", "best", "burst", "kick_pace", "gloves", "back", "match_", "mass", "cap", "legs"]
var back := false ## he walks backwards, his eyes on the ball
var roams := false ## he keeps goal in a match
var ease_in := 1.0 ## a side step gathers pace: 0 = just begun
var gloves := false ## he keeps goal: between two saves he stands ready
var want := Vector2.ZERO
var sprint := false
var ball := false ## he has the ball: a little slower, shorter quicker steps
var pace := 0.0
var facing := 0.0
var phase := 0.0
var state := "idle"
var keen := 1.0 ## how sharply he turns without the ball, 0 = as on the training ground
var match_ := false ## in a match and not near the ball: he strolls off when he only wants to stroll, and turns as he goes
var act := "idle"
var t := 0.0
var warp := 1.0 ## how much further than the recorded man he turns
var fast := 1.0
var wait := 0.0
var still := 0.0
var rest := 0.0 ## time since the last cut
var cut := ""
var running := false ## walking and running are never mixed: he changes from one to the other
var last := ""
var turn := 0.0
var pos := Vector3.ZERO
var gait := 0.0
var ahead := 0.0 ## how far his phase or recording moved in the last tick
var tap := -1 ## the foot that can play a ball in this tick, or -1
var off := 0.0
var early := false ## his tackle has won the ball: he is off after it as soon as his foot is down
var calm := false ## about to kick: he shortens his run
var n := 0 ## ticks from the start of a kick to the strike, and how many are left
var run_up := 0
var twist := 0.0 ## turned and moved each tick so that the strike goes the right way and meets the ball
var slide := Vector3.ZERO
var again := 0 ## repetitions still to do of a warm-up exercise
var rush := 0.0 ## what he brings from his run
var flow := 0.0 ## after a shot: seconds of jogging on that his run still has in it
var best := TOP ## his own top speed
var legs := 1.0 ## and what is left of it: a tired man, or a hurt one
var burst := 1.0 ## and how fast he gets there
var mass := 76.0 ## in kilos: a heavy man takes longer to get going, to stop and to come round
func light(p: float) -> float: return pow(76.0 / mass, p)
var kick_pace := 0.0 ## how fast he came into the kick
var skill := 0.5 ## how good he is on the ball, 0 = ordinary, 1 = one of the best
var timing := 0.0 ## how well this turn was timed with the thumb, 0..1
var way0 := 0.0 ## a drag-back: the way he came
var hurry := false ## told to kick a ball that is running ahead of him: he goes after it flat out
var brake := false ## he stops himself out of a sprint, straight ahead, for a drag-back
var hold := 0 ## ticks he still brakes after his sole has come down on the ball
var lead := Vector3.ZERO ## how far he will still slide on while he brakes: his standing foot reaches that far ahead
var glide := Vector3.ZERO ## his speed over and above the recording's when he begins to brake
var lift := 0.0 ## a dive for a high ball: how much higher than the recorded one he takes off
var haste := 0.0 ## and how much sooner he is up again: the ball is still about
var way1 := 0.0 ## and the way he goes
var until := 0.0 ## a step-over or a sole roll: the moment of its recording at which he runs on
const PULL := 0.54 ## in that recording: his sole is on the ball, lets it go, and he is ready to run
const FREE := 0.88
const AWAY := 1.2
var cap := 99.0 ## no faster than this: the ball is not in front of him, and he shortens his steps for it
var struck := false ## the boot met the ball in this tick
# for the pictures:
var serial := 0
var fade := 0.0

## How quickly he gets round with the ball: his own gift, and what the thumb adds to it. The better he is, the more good timing brings.
static func _h(u: float) -> float: return u * (1.0 - u) * (1.0 - u)
func velocity() -> Vector3: return Vector3(sin(facing), 0, cos(facing)) * pace
func nimble() -> float: return clampf(skill * 0.55 + timing * (0.25 + 0.2 * skill), 0.0, 1.0) if ball else 0.0

static func read() -> void:
	if not clips.is_empty(): return
	clips = JSON.parse_string(FileAccess.get_file_as_string("res://assets/clips.json"))
	if ResourceLoader.exists("res://assets/joy.glb"): clips.merge(JSON.parse_string(FileAccess.get_file_as_string("res://assets/joy.json")))
	for g in GAITS: paces.append(clips[g].speed); strides.append(clips[g].stride)
	for c: String in clips:
		if clips[c].has("hand"): for i in 2: clips[c].hand[i] = clips[c].hand[i].map(func(v): return Vector3(v[0], v[2], v[1]))
		if not clips[c].has("toe"): continue
		taps[c] = [[], []]
		for i in 2:
			var a: Array = clips[c].toe[i]; var n := a.size() - 1; var loop: bool = clips[c].loop; clips[c].toe[i] = PackedVector3Array(a.map(func(v): return Vector3(v[0], v[2], v[1]))); var p: PackedVector3Array = clips[c].toe[i]
			for k in range(0 if loop else 1, n):
				var at := func(j: int) -> Vector3: return p[posmod(j, n)] if loop else p[clampi(j, 0, n)]
				var v: Vector3 = at.call(k)
				if v.z > 0.18 and v.z >= at.call(k - 1).z and v.z > at.call(k + 1).z and at.call(k - 5).z < v.z - 0.12:
					var j := k
					while at.call(j).z > v.z - 0.05: j -= 1
					taps[c][i].append((posmod(j, n) if loop else maxi(j, 0)) / 32.0)

func copy() -> Mover:
	var m := Mover.new()
	for k in KEEP: m.set(k, get(k))
	return m

func _go(to: String, f: float) -> void:
	state = to if to in ["idle", "move"] else "kick" if to.begins_with("kick") else "warm" if to.begins_with("warm") else ("rest" if to in REST else to.trim_suffix("_m").trim_suffix("_b").trim_suffix("_90").trim_suffix("_180")); act = to; still = 0.0; fade = f; serial += 1; ahead = 0.0

func _enter(clip: String, at: float, f: float, quick := 1.0, w := 1.0) -> void: t = at; fast = quick; warp = w; _go(clip, f)

## Starts a kick at a moment of its recording. way: the direction the ball should leave.
func kick(clip: String, at: float, quick: float, way: float) -> void:
	var c: Dictionary = clips[clip]; var v := pace; _enter(clip, at, 0.3, quick); n = maxi(roundi((c.hit - at) / quick / TICK), 1); run_up = n; fast = (c.hit - at) / (n * TICK); twist = wrapf(way - facing - c.aim, -PI, PI) / n; slide = Vector3.ZERO; rush = clampf(v - _at(clip, "pace", at) * quick, -0.5, 2.2); turn = 0.0; kick_pace = v

## How far out of position he is for the kick he is in: 0 = feet set, facing it; 1 = twisted, stretching, rushed and running flat out.
func strain() -> float:
	if n <= 0: return 0.0
	var turned := smoothstep(0.4, 1.15, absf(twist) * n); var stretch := smoothstep(0.12, 0.42, slide.length() * n) if not match_ else smoothstep(0.35, 0.95, slide.length() * n); var hurried := smoothstep(0.24, 0.12, n * TICK); var fast_in := smoothstep(4.6, 6.4, kick_pace)
	return 1.0 - (1.0 - 0.8 * turned) * (1.0 - 0.75 * stretch) * (1.0 - 0.45 * hurried) * (1.0 - 0.5 * fast_in)

## Starts a drag-back so that his sole is on the ball in so many ticks, and he has stopped a few ticks later. to: how far he turns; on: how much further than recorded he goes while he brakes.
func drag(right: bool, ticks: int, to: float, on: Vector3) -> void:
	var clip := "drag" if right else "drag_m"; var quick := 1.4 + 0.45 * nimble(); var at := clampf(PULL - ticks * TICK * quick, 0.0, PULL); var v := velocity()
	way0 = facing; way1 = facing + to; hold = roundi(11.0 - 4.0 * nimble()); n = ticks + hold; run_up = n; slide = on; turn = 0.0; var left := _at(clip, "face", AWAY) - _at(clip, "face", at); _enter(clip, at, 0.22, (PULL - at) / (ticks * TICK), clampf(to / left, 0.8, 1.6)); rush = quick
	var c := copy(); c.glide = Vector3.ZERO; c.slide = Vector3.ZERO; c.pos = Vector3.ZERO; c.tick(); glide = v - c.pos / TICK

## Starts a step-over or a sole roll out of his run. to: how far he has turned when he runs on.
func trick(clip: String, end: float, to: float) -> void:
	var v := velocity(); way0 = facing; way1 = facing + to; until = end; turn = 0.0; _enter(clip, 0.0, 0.28 if clip.begins_with("roll") else 0.2, 1.2 + 0.35 * nimble())
	var c := copy(); c.run_up = 0; c.pos = Vector3.ZERO; c.tick(); glide = v - c.pos / TICK; n = 16; run_up = n

## Goes up to a high ball: his thigh or his boot is at its spot in so many ticks. way: how he then faces; on: how far he moves for it meanwhile.
func air(clip: String, ticks: int, way: float, on: Vector3) -> void:
	var v := pace * (-1.0 if back else 1.0); back = false; n = ticks; run_up = n; _enter(clip, 0.0, 0.24, clips[clip].hit / (n * TICK)); twist = wrapf(way - facing, -PI, PI) / n; slide = on; rush = clampf(v, -1.2, 1.5); turn = 0.0
## Goes to ground after the ball: the outer foot leads, and out of the slide he is up again. foot: the one that reaches for the ball.
## with: "slide", or standing: "poke", "block" (his weight behind it), "hook" (across him; with the other foot than the rest).
func tackle(foot: int, way: float, with := "slide") -> void:
	early = false; var v := velocity(); var clip := with if (foot == 1) != (with == "hook") else with + "_m"; _enter(clip, 0.0, 0.14 if with == "slide" else 0.18, 1.0 if with == "slide" else 1.1); turn = 0.0; way0 = facing; way1 = way; n = 12; run_up = n; twist = wrapf(way - facing, -PI, PI) / n
	var c := copy(); c.run_up = 0; c.pos = Vector3.ZERO; c.tick(); glide = v - c.pos / TICK
const UP := {"slide": 2.05, "down": 3.45, "flail": 0.85, "flailb": 1.7, "hop": 1.0, "poke": 0.82, "block": 0.82, "hook": 0.66} ## from when he can run on
const UPS := {"gk_dive": 0.75, "gk_low": 0.5} ## a keeper who has not got the ball does not take his time getting up
const SOON := {"poke": 0.66, "block": 0.7, "hook": 0.52} ## and when he has won the ball
## Something took his legs, or nearly did: he goes down in his run and gets up again, or saves himself.
func upset(clip: String, at := -1.0) -> void:
	var v := velocity(); _enter(clip, at if at >= 0.0 else {"down": 0.12, "flail": 0.1, "flailb": 0.1}.get(clip, 0.0) as float, 0.16, 1.0); turn = 0.0; run_up = 0; n = 0; way0 = facing; way1 = facing
	var c := copy(); c.glide = Vector3.ZERO; c.pos = Vector3.ZERO; c.tick(); glide = v - c.pos / TICK
## A goalkeeper's recording, from a moment on. until (gk_side only): 0 = this is his last step.
func keep(clip: String, at: float, f: float, quick := 1.0) -> void: ease_in = 0.0; _enter(clip, at, f, quick); n = 0; run_up = 0; slide = Vector3.ZERO; turn = 0.0; pace = 0.0; way1 = facing; lift = 0.0; pos.y = 0.0; glide = Vector3.ZERO
## The save: moment k of the recording comes in so many ticks, and he is carried this much further meanwhile.
func save(clip: String, k: float, ticks: int, on: Vector3) -> void: keep(clip, 0.0, 0.12, k / (ticks * TICK)); n = ticks; run_up = n; slide = on
## Where his hand is then, seen from him: 0 left, 1 right, -1 the middle between both, and how far they are apart.
static func hand_at(clip: String, hand: int, s: float) -> Array:
	var h: Array = clips[clip].hand; var k := clampf(s * 32.0, 0.0, h[0].size() - 1.0); var i := mini(int(k), h[0].size() - 2); var p := []
	for q in 2: p.append((h[q][i] as Vector3).lerp(h[q][i + 1], k - i))
	return [p[hand] if hand >= 0 else (p[0] + p[1]) / 2.0, p[0].distance_to(p[1])]
static func foot_at(clip: String, foot: int, s: float) -> Array: return [_path(clip, foot, s) + Vector3(0, 0.06, 0), 0.0]
const LEAP := 0.42 ## the part of the way to a bicycle kick on which his feet are still on the ground
static func _push(u: float) -> float: return smoothstep(0.12, 1.0, u) ## he has to push off before he goes anywhere
func _on(u: float) -> float: return smoothstep(0.0, 1.0, u) if state != "bike" else 0.25 * smoothstep(0.0, LEAP, u) + 0.75 * clampf((u - LEAP) / (1.0 - LEAP), 0.0, 1.0)

## Starts a warm-up exercise; the recorded repetition is done again so many times.
func warm(clip: String, times: int) -> void: again = times if clips[clip].has("again") else 0; pace = 0.0; _enter(clip, 0.0, 0.45)

## The middle of the ball at the strike, if this tick is the strike.
func spot() -> Vector3: var a: Array = clips[act].spot; return pos + Basis(Vector3.UP, facing) * Vector3(a[0], 0, a[2])

func move_from(p: float, f: float) -> void: phase = fposmod(p, 1.0); running = pace > (1.75 if running else 2.0); _pick(); _go("move", f)

## Which of the six gaits his speed calls for. Known from the first picture on, or he would show a stride of his last run for one frame.
func _pick() -> void: var short := pace * (0.86 if ball else 1.0); gait = clampf(short, paces[2], paces[-1]) if running else clampf(short, paces[0], paces[1])

static func stride(v: float) -> float:
	for i in range(1, paces.size()):
		if v < paces[i]: return lerpf(strides[i - 1], strides[i], clampf((v - paces[i - 1]) / (paces[i] - paces[i - 1]), 0.0, 1.0))
	return strides[-1] # past the recorded sprint he only quickens, or his boots would skate

static func _at(clip: String, key: String, s: float) -> float:
	var r: Array = clips[clip][key]; var k := clampf(s * 32.0, 0.0, r.size() - 1.0); var i := mini(int(k), r.size() - 2); return lerpf(r[i], r[i + 1], k - i)

static func _meet(clip: String, s: float) -> float: var m: Array = clips[clip].meets; return m[clampi(roundi(s * 32.0), 0, m.size() - 1)]

static func _path(clip: String, foot: int, s: float) -> Vector3:
	var p: PackedVector3Array = clips[clip].toe[foot]; var k := clampf(s * 32.0, 0.0, p.size() - 1.0); var i := mini(int(k), p.size() - 2); return p[i].lerp(p[i + 1], k - i)

## Where the ball of this foot is now, in the world, as recorded.
func toe(foot: int) -> Vector3:
	var v := Vector3((0.12 if foot == 0 else -0.12), 0.01, 0.13)
	if state == "move":
		var i := 0
		while i < paces.size() - 2 and gait > paces[i + 1]: i += 1
		v = _path(GAITS[i], foot, phase).lerp(_path(GAITS[i + 1], foot, phase), clampf((gait - paces[i]) / (paces[i + 1] - paces[i]), 0.0, 1.0))
	elif clips[act].has("toe"): v = _path(act, foot, t)
	return pos + Basis(Vector3.UP, facing) * v

func _feel() -> void: # did a boot just reach the front?
	tap = -1
	if ahead <= 0.0: return
	if state == "move":
		var g: String = GAITS[0]
		for i in GAITS.size(): if gait >= paces[i] - 0.01: g = GAITS[i]
		for f in 2:
			for s: float in taps[g][f]: if fposmod(phase - s, 1.0) < ahead: tap = f
	elif taps.has(act) and not act.begins_with("turn") and state != "kick" and state != "drag" and state != "warm" and state != "step" and state not in ["roll", "thigh", "chest", "head", "nod", "volley", "bike", "rise", "slide", "down", "flail", "flailb", "hop", "poke", "block", "hook"] and not act.begins_with("gk"):
		for f in 2:
			for s: float in taps[act][f]: if t >= s and t - ahead < s: tap = f

## The recording and moment whose legs are where his are now, or [] if none is close enough yet.
func _catch(from: Array, until: float, near: float) -> Array:
	var best := []; var least := 1.0
	for c: String in from:
		for i in int(until * 32.0) + 1:
			var s := i / 32.0; var e: float = absf(wrapf(phase - _meet(c, s), -0.5, 0.5)) / near + absf(pace - _at(c, "pace", s)) / 1.6 + clips[c].off[i] * 8.0
			if e < least: least = e; best = [c, s]
	return best

## Plays the recording on and moves him the way the recorded man moved.
func _follow(dt: float) -> void:
	var a := t; ahead = dt * fast; t += ahead; var f0 := _at(act, "face", a); var on := _at(act, "road", t) - _at(act, "road", a); var side := _at(act, "side", t) - _at(act, "side", a)
	var w := facing - f0; pos += Vector3(sin(w), 0, cos(w)) * on + Vector3(cos(w), 0, -sin(w)) * side; pace = Vector2(on, side).length() / dt; facing += (_at(act, "face", t) - f0) * warp

const RUSH := 1.22 ## in a match, after a ball: 5 m/s in about 1.1 s and 6 m in about 1.5 s, like a quick footballer
func _start() -> void: _enter("run_start" if off >= 0.0 else "run_start_m", 0.0, 0.25, clampf(burst * light(0.5), 0.9, 1.07) * (1.0 + 0.08 * skill) * (RUSH if match_ and sprint and not ball else 1.0)) # his own weight has to be got moving: no quicker than the man who was recorded

func tick() -> void:
	if state != "move": back = false # he only backs away on his feet: anything else ends it
	var dt := TICK; struck = false; var push := want.length(); var aim := atan2(want.x, want.y) if push > 0.12 else facing; off = wrapf(aim - facing, -PI, PI); var before := pace; var go := 0.0; var steer := 0.0; var was := state
	var top := best * legs * (lerpf(0.86, 0.92, skill) if ball and not hurry else 1.0); var goal := 0.0 if push <= 0.12 else (top if sprint else lerpf(1.2, 4.2, smoothstep(0.25, 0.95, push)))
	if calm: goal = minf(goal, 3.6)
	goal = minf(goal, cap)
	if goal > 0.0 and state == "move": flow = 0.0
	elif flow > 0.0 and state == "move": flow -= dt; goal = 1.6
	match state:
		"idle", "rest":
			pace = move_toward(pace, 0.0, dt * 3.0); go = pace * dt; still += dt; t += dt
			var goes := match_ and not ball and goal > 1.25; var at_ease := match_ and not ball and goal < 3.4
			if goal > 0.0 and absf(off) > (2.5 if goes else 0.8):
				var big := absf(off) > 2.2; _enter(("turn_180" if big else "turn_90") + ("" if off >= 0.0 else "_m"), 0.12, 0.15, (2.5 if goes and sprint else 2.4 if match_ and ball else 2.0 if goes else 1.6 if goal > 2.0 or match_ else 1.3) * (1.0 + 0.25 * nimble()), clampf(absf(off) / (PI if big else PI / 2), 0.5, 1.5))
			elif goal > 2.0 and not at_ease and absf(off) < 0.8: _start()
			elif goal > 0.0: pace = 0.35; move_from(0.22 if off >= 0.0 else 0.72, 0.28)
			elif state == "rest" and t > clips[act].length - 0.5: _go("idle", 0.45)
			elif state == "idle" and still > 1.6: var pick: String = REST.filter(func(c): return c != last).pick_random(); last = pick; _enter(pick, 0.0, 0.45)
		"turn":
			_follow(dt); pace = 0.0
			if t > clips[act].length * 0.78 or absf(off) < 0.12 and t > 0.5 or match_ and ball and goal > 0.0 and absf(off) < 0.45 and t > 0.4: # with the ball he is off before he is quite round
				if goal > (3.4 if match_ and not ball else 2.0): _start()
				elif goal > 0.0: pace = 0.35; move_from(0.22 if off >= 0.0 else 0.72, 0.28)
				elif t > clips[act].length - 0.3: _go("idle", 0.3)
		"run_start":
			_follow(dt); steer = 2.5
			if goal == 0.0 and pace < 1.5: _go("idle", 0.3)
			elif t > 1.0 or pace > goal or (absf(off) > 0.9 and pace > 2.0) or (goal == 0.0 and pace > 2.0): move_from(_meet(act, t), 0.28)
		"run_stop":
			fast = maxf(fast - dt * 0.6, 1.0); _follow(dt); steer = 1.5
			if goal > 0.0 and pace > 1.2 and t < 0.9: move_from(_meet(act, t), 0.2)
			elif goal > 0.0 and pace <= 1.2: pace = 0.0; _go("idle", 0.2)
			elif t > clips[act].length - 0.25: _go("idle", 0.4)
		"cut":
			if match_ and ball: fast = move_toward(fast, 1.5 + 0.7 * nimble(), dt * (9.0 + 6.0 * nimble())) # with the ball at his feet it is over in 0.35 to 0.5 s, as measured in PES 2021: the clumsy man takes longest
			elif match_ and t > 0.08: fast = move_toward(fast, 1.0 + 0.65 * keen, dt * 9.0) # without the ball he is no slower about it than with it
			elif pace < 3.4: fast = maxf(fast, move_toward(fast, 1.0 + 0.9 * nimble(), dt * 4.0 * nimble()))
			elif t > 0.1: fast = maxf(fast - dt * 1.5, 1.0) # a nimble man comes round quicker, but he brakes first like any other
			_follow(dt); var left: float = clips[act].face[-1] - _at(act, "face", t)
			if t > clips[act].length - 0.12 or absf(left) < lerpf(0.2, 0.5, nimble()) or (goal == 0.0 and t > 0.6): move_from(_meet(act, t), 0.28)
		"drag":
			var here := pos
			if run_up > 0: # what is left of his run dies away while he plants his foot
				var u := 1.0 - float(run_up) / n; var k := u + 1.0 / n; var tt := n * TICK; pos += glide * tt * (_h(k) - _h(u)) + slide * (k * k * (3.0 - 2.0 * k) - u * u * (3.0 - 2.0 * u)); lead = (slide * (1.0 - k * k * (3.0 - 2.0 * k)) - glide * tt * _h(k)) * minf((n - run_up + 1) / 7.0, 1.0); run_up -= 1
			if run_up < hold: fast = rush
			var s0 := smoothstep(PULL - 0.1, AWAY, t); _follow(dt); var s1 := smoothstep(PULL - 0.1, AWAY, t); var out := smoothstep(FREE - 0.1, AWAY, t); pos += Vector3(sin(way1), 0, cos(way1)) * 1.9 * out * dt # he pushes off the way the ball went
			if s0 < 1.0: facing += wrapf(way1 - facing - (_at(act, "face", AWAY) - _at(act, "face", minf(t, AWAY))) * warp, -PI, PI) * (s1 - s0) / (1.0 - s0) # and is facing it by then
			if t >= AWAY: pace = clampf((pos - here).length() / dt, 1.5, 3.2); rest = 0.0; running = false; move_from(0.95 if act == "drag" else 0.45, 0.25)
		"step", "roll":
			var here := pos
			if run_up > 0: var k := float(run_up) / n; pos += glide * k * k * dt; run_up -= 1 # what is left of his run dies away
			var s0 := smoothstep(0.4, 0.9, t); _follow(dt); var s1 := smoothstep(0.4, 0.9, t)
			if state == "roll" and s0 < 1.0: facing += wrapf(way1 - facing - (_at(act, "face", 0.9) - _at(act, "face", minf(t, 0.9))) * warp, -PI, PI) * (s1 - s0) / (1.0 - s0) # he turns after the ball
			pace = (pos - here).length() / dt
			if t >= until: pace = clampf(pace, 1.4, 3.2); rest = 0.0; running = false; move_from(_meet(act, t), 0.22)
		"kick":
			if run_up > 0:
				facing += twist; var k := float(run_up) / n; pos += slide + Vector3(sin(facing), 0, cos(facing)) * rush * k * k * dt; run_up -= 1; struck = run_up == 0
			_follow(dt); var over: float = t - clips[act].hit
			if flow > 0.0 and over > 0.0: var on := 1.2 * smoothstep(0.06, 0.3, over); pos += Vector3(sin(facing), 0, cos(facing)) * on * dt; pace += on # his weight goes on over the standing foot
			if run_up == 0 and over > (0.42 if goal > 0.0 or flow > 0.0 else 0.75):
				if goal > 0.0 or flow > 0.0: pace = maxf(pace, 0.9); running = false; move_from(0.3 if clips[act].foot == 1 else 0.8, 0.35)
				elif t > clips[act].length - 0.15: _go("idle", 0.45)
		"slide", "down", "flail", "flailb", "hop", "poke", "block", "hook":
			if run_up > 0: facing += twist; run_up -= 1
			glide = glide.move_toward(Vector3.ZERO, dt * (lerpf(4.0, 9.0, smoothstep(0.3, 0.9, t)) if state in ["slide", "down"] else (11.0 if state in ["poke", "block", "hook"] else 1.5))); pos += glide * dt; _follow(dt)
			if t > ((SOON.get(state, UP[state]) if early else UP[state]) if goal > 0.0 else clips[act].length - 0.12): # on his feet
				if goal > 0.0: pace = maxf(_at(act, "pace", t) + glide.length(), 1.3); running = pace > 2.0; move_from(_meet(act, t), 0.34)
				else: pace = 0.0; _go("idle", 0.4)
		"gk_ready":
			facing += clampf(wrapf(way1 - facing, -PI, PI), -1.6 * dt, 1.6 * dt); t += dt; pace = 0.0
			pos += glide * dt; glide = glide.move_toward(Vector3.ZERO, 16.0 * dt) # what he brings into it from his run
			if not gloves: _go("idle", 0.3)
			elif t > clips[act].length - 0.5: _enter("gk_ready", 0.1, 0.5)
		"gk_side":
			if t + dt * fast >= clips[act].length - 0.02:
				if until > 0.0: t = 0.0
				elif not gloves: _go("idle", 0.25); return
				else: keep("gk_ready", 0.0, 0.2)
			var full := fast; if roams and state == "gk_side": ease_in = minf(ease_in + dt / 0.14, 1.0); fast = full * lerpf(0.25, 1.0, ease_in) # nobody is at full speed sideways from one picture to the next
			_follow(dt); fast = full
		"gk_dive", "gk_leap", "gk_jump", "gk_catch", "gk_scoop", "gk_kick", "gk_low", "gk_throw", "gk_hurl", "gk_bowl", "gk_pick":
			if run_up > 0: var u := 1.0 - float(run_up) / n; pos += slide * (_push(u + 1.0 / n) - _push(u)); run_up -= 1; struck = run_up == 0; pos.y = lift * smoothstep(0.3, 1.0, 1.0 - float(run_up) / n); wait = 0.0
			elif fast > 0.0:
				fast = move_toward(fast, 1.0 + haste * UPS.get(state, 0.0) * smoothstep(0.95, 1.3, t), dt * 3.0)
				if pos.y > 0.0: wait += dt; pos.y = maxf(lift - 5.0 * wait * wait, 0.0)
			_follow(dt); pace = 0.0
			if t > clips[act].length - 0.2 or fast < 0.0 and t < 0.12: keep("gk_ready", 0.0, 0.35)
		"thigh", "chest", "head", "nod", "volley", "bike":
			if run_up > 0:
				facing += twist; var u := 1.0 - float(run_up) / n; var k := 1.0 - u; pos += slide * (_on(u + 1.0 / n) - _on(u)) + Vector3(sin(facing), 0, cos(facing)) * rush * k * k * dt; run_up -= 1; struck = run_up == 0
			elif state != "thigh": fast = move_toward(fast, 1.2, dt)
			_follow(dt); var over: float = t - clips[act].hit; pace = 0.0
			if state == "bike":
				if t > 2.3: _enter("rise_m" if act == "bike_m" else "rise", 0.0, 0.32, 1.0) # his legs have come down; he lies as the other man lay before he got up
			elif over > 0.5 and goal > 0.0: pace = 0.7; running = false; move_from(0.22 if off >= 0.0 else 0.72, 0.35)
			elif t > clips[act].length - 0.1: _go("idle", 0.45)
		"rise":
			_follow(dt); pace = 0.0
			if goal > 0.0 and t > clips[act].length - 0.3: pace = 0.6; running = false; move_from(0.22 if off >= 0.0 else 0.72, 0.4)
			elif t > clips[act].length - 0.1: _go("idle", 0.5)
		"warm":
			_follow(dt); pace = 0.0; var c: Dictionary = clips[act]
			if goal > 0.0: pace = 0.5; running = false; move_from(0.22 if off >= 0.0 else 0.72, 0.45)
			elif again > 0 and t >= c.again[1]: again -= 1; _enter(act, t - c.again[1] + c.again[0], 0.3)
			elif t > c.length - 0.3: _go("idle", 0.5)
		"move":
			rest += dt; steer = 8.0; var sharp := absf(off) > 0.95 and pace > 1.9 and (goal == 0.0 or goal > 1.6)
			if back:
				pace = move_toward(pace, minf(goal, 2.2), dt * (5.0 if goal > 0.0 else 8.0)); steer = 0.0; running = false; _pick(); go = -pace * dt; ahead = -maxf(pace, 0.45) / stride(gait) * dt; phase = fposmod(phase + ahead, 1.0)
				if goal == 0.0 and pace < 0.35: back = false; pace = 0.0; _go("idle", 0.35)
			elif brake: goal = 2.6; steer = 0.0; wait = 0.0
			elif sharp: # brake into the turn, and take it on the foot that can push him round
				wait += dt; goal = 2.7 if not (match_ and ball) else lerpf(2.7, 1.5, smoothstep(1.4, 2.6, absf(off))); steer = 0.0 if rest > (0.15 if match_ else 0.3) else 3.0 # right round with the ball he all but stops first
				if pace < (lerpf(4.3, 5.0, nimble()) if match_ and ball else 4.6 if match_ else lerpf(3.9, 4.4, nimble())) and rest > (0.12 if match_ and ball else 0.16 if match_ else 0.3):
					var c := _catch((["cut", "cut_b"] if off > 0.0 else ["cut_m", "cut_b_m"]).filter(func(n): return n != cut or rest > 0.8), 0.4, lerpf(0.12, 0.3, clampf(wait / (0.1 if match_ and ball else 0.2 if match_ else lerpf(0.5, 0.2, nimble())), 0.0, 1.0)))
					if not c.is_empty(): cut = c[0]; rest = 0.0; _enter(c[0], c[1], 0.3, clampf(pace / maxf(_at(c[0], "pace", c[1]), 0.5), 1.0, 1.3), clampf(absf(off) / absf(clips[c[0]].face[-1]), 0.65, 2.0 if match_ and ball else 1.5)); go = pace * dt # he is running: the step in which the cut begins is a step like any other
			else: wait = 0.0
			if state == "move" and not back:
				var up := lerpf(4.5, 1.3, clampf(pace / best, 0.0, 1.0)) * burst * light(0.7) * (1.0 + (0.6 * nimble() if rest < 0.9 else 0.0)) * (1.5 if match_ and sprint and not ball else 1.0); pace = move_toward(pace, goal, dt * (up if goal > pace else light(0.7) * (7.0 + 4.0 * nimble() if brake else ((6.0 + 3.0 * nimble()) * (1.6 if match_ and ball else 1.0 + 0.45 * keen if match_ else 1.0) if sharp else (maxf(5.0 if pace > 3.3 else 3.0, 10.0 + 3.0 * nimble() if cap < pace else 0.0))))))
				if goal == 0.0 and before > 1.9 and pace < 4.4: # out of a sprint he first takes some braking steps
					var c := _catch(["run_stop", "run_stop_m"], 0.45, 0.14)
					if not c.is_empty(): _enter(c[0], c[1], 0.28, clampf(pace / maxf(_at(c[0], "pace", c[1]), 0.5), 1.0, 1.3))
				elif goal == 0.0 and pace < 0.75: _go("idle", 0.4)
				go = pace * dt
				if running != (pace > (1.75 if running else 2.0)): running = not running; if was == "move": fade = 0.32; serial += 1
				_pick()
				ahead = maxf(pace, 0.45) / stride(gait) * dt; phase = fposmod(phase + ahead, 1.0)
	# he can only bend his run as hard as his boots grip
	var grip := minf(minf((8.0 + 3.0 * nimble() + (3.0 if match_ and ball else 0.0)) / maxf(pace, 0.9), 7.5 if match_ and ball else 5.5), steer); var spin := clampf(off * 7.0, -grip, grip)
	turn = lerpf(turn, spin, 1.0 - exp(-(20.0 if match_ and ball else 12.0) * dt)) if steer > 0.0 else turn * exp(-12.0 * dt); facing = wrapf(facing + (turn * dt if state not in ["kick", "thigh", "chest", "head", "nod", "volley", "bike", "rise"] and not state.begins_with("gk") else 0.0), -PI, PI)
	pos += Vector3(sin(facing), 0, cos(facing)) * go; _feel()
