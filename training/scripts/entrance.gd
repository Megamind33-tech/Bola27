class_name Entrance extends Control
## Before a match they show off, twelve pictures in thirteen seconds, every cut on the drum: eyes, step-overs at the lens, a ball smashed into it, a keeper at full stretch, a bicycle kick in slow motion, a shout, and the two best eye to eye. Countries walk out first. A touch ends it.
const CINEMA := 30.0 ## where on the clock of the intro it ends; it begins as much earlier as it is long
const BEAT := 60.0 / 140.0 ## of art/drums.py
const WALK := 0.24 ## how hard the stick is pushed for a walk
const JUGGLE := [["thigh", 0.60], ["thigh_m", 1.28], ["head", 2.02], ["thigh", 2.78]] ## with what, and when the ball is there
var main
var on := false
var shots := [] ## [what, side, who, seconds]
var long := 0.0
var tilt := 0.0
var _i := -1
var _us := {}
var _them := {}
var _line := ""
var final_ := false ## this is the match for the cup
var _cup: Node3D ## on its column, while it is shown
var _card := Control.new()
var _acc := 0.0 ## time of theirs that has not made a whole tick yet
var _n := 0 ## ticks of theirs since the picture began
var _slow := 1.0
var _plan := [] ## where the ball meets him: [tick, place]
var _cues := {} ## what he begins at which tick
var _walks := []
var _eyes := Vector3.ZERO
var _off := Vector3.ZERO ## the speed of a ball struck away
var _bang := -9.0 ## when something last hit the lens, or a hand, or a boot
var _lens := Vector3.ZERO
var _met := false

func build(m) -> void:
	main = m; set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; _card.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_card)
func _man(s: int, k: int) -> Runner: return main.fives.sides[s].men[k]
func call_(u: Dictionary, r: Dictionary, line: String) -> void:
	_us = u; _them = r; _line = line; var f: Fives = main.fives; var a: int = maxi(f.sides[0].men.find(main.man), 1) if main.man in f.sides[0].men else 3; var b := clampi(int(r.get("star", 3)), 1, 3); var c := a % 3 + 1; var d := b % 3 + 1; var e := d % 3 + 1
	shots = [["eyes", 0, a, 3], ["eyes", 1, b, 2], ["dribble", 0, c, 3], ["blast", 1, d, 3], ["juggle", 0, e0(a, c), 3], ["keeper", 1, 0, 2], ["star", 0, a, 6], ["dribble", 1, e, 2], ["bike", 0, a, 5], ["star", 1, b, 6], ["pose", 0, a, 2], ["pose", 1, b, 2], ["duel", 0, a, 4, b]]
	if main.place.tunnel: # a big place: they wait in the tunnel, and come out of it
		for k in [9, 7, 4]: shots.remove_at(k)
		shots = [["tunnel", 0, 0, 7], ["out", 0, 0, 5], ["walk", 0, 0, 7]] + shots
	if main.place.led.screens: shots.push_front(["show", 0, 0, 10] if main.ground() == "arena" else ["sky", 0, 0, 9] if main.ground() == "stadium" else ["screen", 0, 0, 8]) # first the house shows who plays
	shots.insert(1 if main.place.led.screens else 0, ["ar", 0, 0, 11])
	if shots[0][0] == "screen": shots.remove_at(0) # the same names twice would be too much
	final_ = Lift.last(main.menu.contest if main.menu.contest else f.contest) and prize() != ""
	if final_: # the cup itself is there, and both of them look at it before they look at each other
		var at := shots.size() - 1; for k in shots.size(): if shots[k][0] == "eyes": at = k; break
		shots.insert(at, ["cup", 0, a, 9, b])
	for q in shots: q[3] *= BEAT
	long = 0.0; for q in shots: long += q[3]
	on = true; _i = -1; f._drop(); f._t = CINEMA - long; _next(0) # the drums begin with the first picture of it, not behind the studio: Menu._begin, Show._to_the_court
func e0(a: int, c: int) -> int: return 6 - a - c # the third of us
var ar := Ar.new() ## what television puts into the ground
## The cup this match is about, as art/ar.py calls it.
func prize() -> String:
	var c = main.menu.contest if main.menu.contest else main.fives.contest; return "cup%d" % c.cup if c is Cup else ({"world": "world", "cont": "cont", "champ": "champ"}.get(c.kind, "")) if c is WorldCup else "league%d" % c.division if c is Season else "street" if c is League else ""
var _lit := 1.0
func _lamps(yes: bool) -> void: # under the lamps of the tunnel light comes from everywhere
	var k := 1.75 if yes else 1.0; main.place.env.ambient_light_energy *= k / _lit; _lit = k
func leave() -> void:
	_lamps(false); ar.clear(); _gone(); on = false; _dark(1.0, -1.0); main.sounds.air.behind(0.0); if main.place.tunnel: main.place.tunnel.open = false
	for m in main.fives.men: m.visible = true; if m.mood: m.mood.mirror = null; m.mood.set_ = null
	main.cam.fov = 34.0; _bang = -9.0
	_i = -1; tilt = 0.0; main.fives.ball.visible = true; main.sounds.drums(false); _wipe(); queue_redraw()
func _gone() -> void:
	if _cup: _cup.queue_free(); _cup = null
## The three things he does best.
func _best(r: Runner) -> Array:
	var c: Array = r.get_meta("figures", []); var w: Array = Club.TELLS[0 if c.size() == 4 else 1]; var o := []; for i in mini(c.size(), w.size()): o.append([w[i], float(c[i])])
	o.sort_custom(func(x, y): return x[1] > y[1]); return o.slice(0, 3)
func _wipe() -> void: for c in _card.get_children(): _card.remove_child(c); c.queue_free()
func _from(i: int) -> float:
	var t := CINEMA - long; for k in i: t += shots[k][3]
	return t
func _put(r: Runner, p: Vector3, way: float) -> void: r.touch.reset(); r.ball = null; r.want = Vector2.ZERO; r.sprint = false; r.pace = 0.0; r.mind._go("idle", 0.0); r.position = p; r.facing = way; r.mind.t = fmod(r.face * 0.77, 2.5); r._left = 0.0; r.step(0.0, false)

func _next(i: int) -> void:
	ar.clear(); _gone(); _i = i; _n = 0; _acc = 0.0; _slow = 1.0; _plan = []; _cues = {}; _walks = []; _off = Vector3.ZERO; _met = false; var q: Array = shots[i]; var f: Fives = main.fives; var b: Ball = f.ball; var r := _man(q[1], q[2]); var n := 0
	b.put(Vector3(0, 0, -30)); b.held = true; b.visible = false; f.mark.visible = false; var back := 0
	for m in f.men:
		_put(m, Vector3(-9.0 + 2.1 * back, 0, -8.5), 0.0); back += 1
		if m.mood == null: m.mood = Mood.new(m)
		m.mood.mirror = null; m.mood.set_ = null; m.visible = m == r and not q[0] in ["show", "screen", "sky", "ar"] or q[0] in ["walk", "duel", "tunnel", "out"] or q[0] == "pose" and f.team[m] == q[1] # a trick is shown alone
	_dark(1.0, -1.0); match q[0]:
		"show":
			_dark(0.0, 0.0)
			if main.place.fans: main.place.fans.joy = 0.6
		"screen": main.place.led.sides()
		"ar": ar.meet(_us, _them, "THE FINAL" if final_ else _line, prize()); main.sounds.roar(-5.0)
		"star":
			_put(r, Vector3(0, 0, -1.0), 0.0); r.mood.mirror = Vector3(0, 1.5, 4.0); _cues[30] = (func(): r.mind._enter(["warm_joy_pump", "warm_joy_wide", "warm_joy_up"][(r.face + 1) % 3], 0.25, 0.25))
			ar.star(r.position, r.number, Names.said(main.fives.named(r)), Club.bright((_us if q[1] == 0 else _them).shirt), _best(r))
		"sky":
			main.place.blaze.rest(); main.place.blaze.flares(0, 5, 20.0); main.place.blaze.flares(1, 5, 20.0); main.place.blaze.show_(2.2, -1, 0.24)
			for k in 4: main.place.blaze.shell(Vector3([-11.0, 9.0, -1.0, 17.0][k], [47.0, 52.0, 42.0, 45.0][k], -34.0), [3, 0, 1, 0][k], Blaze.HUES[[2, 0, 1, 4][k]], [15.0, 17.0, 12.0, 14.0][k], [1.75, 1.35, 1.0, 0.55][k])
		"tunnel", "out", "walk":
			var z: float = main.place.tunnel.mouth - {"tunnel": 4.6, "out": 5.4, "walk": 0.6}[q[0]]; main.place.tunnel.open = q[0] != "tunnel"; if q[0] == "walk": main.place.tunnel.now(true)
			for s in 2: for k in 4:
				var m := _man(s, 3 - k); _put(m, Vector3((-0.78 if s == 0 else 0.78) + 0.07 * sin(k * 2.3 + s), 0, z - 1.25 * k), 0.0)
				if q[0] != "tunnel": _walks.append(m)
				m.mood.mirror = Vector3(0, 1.62, 3.0) if q[0] == "tunnel" else null; if q[0] == "tunnel": m.mind.still = -6.0; m.mood.set_ = Vector4(0.35 * float(k % 2), 0, 0, 0.9)
			_lamps(q[0] in ["tunnel", "out"])
			main.sounds.air.behind({"tunnel": 1.0, "out": 0.72, "walk": 0.0}[q[0]])
			if q[0] == "walk": main.sounds.roar(-1.0); main.sounds.air.greet(); main.place.blaze.jets(q[3] + 0.8, false); if main.ground() == "arena": main.place.blaze.flares(0, 4, 14.0); main.place.blaze.flares(1, 4, 14.0)
		"dribble":
			_put(r, Vector3(0, 0, -6.0), 0.0); b.visible = true; b.put(Vector3(0.1, 0, -5.4)); r.ball = b; r.want = Vector2(0, 0.62); for k in 50: r._left = 0.0; r.step(Mover.TICK, false)
			_cues[1] = (func(): _over(r, b, q[1]))
			_cues[10] = (func(): r.touch.trick()) # and the other foot round it too
		"juggle":
			_put(r, Vector3(0, 0, -2.0), 0.0); b.visible = true
			for c in JUGGLE: var hit: float = Mover.clips[c[0]].hit; var lead := minf(hit, 0.56); _cues[roundi((c[1] - lead) / Mover.TICK)] = (func(): r.mind._enter(c[0], 0.0 if hit <= lead else 0.0, 0.2, hit / lead))
			_rehearse(r, JUGGLE)
		"cup":
			_cup = Lift.shown(prize()); main.add_child(_cup); _cup.position = Vector3(0, 0, 0.3); var o := _man(1, q[4]); _put(r, Vector3(-0.92, 0, -0.55), 0.62); _put(o, Vector3(0.92, 0, -0.55), -0.62); var z := 0
			for m in f.men:
				if m == r or m == o: continue
				_put(m, Vector3((-1.9 - 0.75 * (z % 3)) * (1.0 if f.team[m] == 0 else -1.0), 0, -1.7 - 0.25 * (z % 3)), 0.5 if f.team[m] == 0 else -0.5); z += 1
			for m in f.men: m.visible = true; m.mind.still = -6.0; m.mood.mirror = Vector3(0, 1.25, 0.3); m.mood.set_ = Vector4(0.15, 0, 0, 0.8)
			main.sounds.roar(0.0); if main.place.blaze: main.place.blaze.jets(q[3] + 0.5, true); main.place.blaze.flares(0, 8, 24.0); main.place.blaze.flares(1, 8, 24.0)
			if main.place.fans: main.place.fans.joy = 1.0; main.place.fans.woe = 1.0
		"eyes":
			if main.place.tunnel: main.place.tunnel.now(false)
			_put(r, Vector3(0, 0, 0), 0.0); r.mood.set_ = Vector4(0.0, 0, 0, 1.0); r.mood.now = Vector4(0.9, 0, 0, 0.6); r.mood._next = 9.0; r.mood.mirror = Vector3(0, 1.66, 1.2)
		"scream": _put(r, Vector3(0, 0, 0), 0.0); r.mood.set_ = Vector4(0, 1.05, 0, 0.5); r.mood.now = Vector4(0, 0.1, 0, 0.5); r.mood._next = 9.0; r.mood.mirror = Vector3(0, 1.5, 1.6); _cues[1] = (func(): r.mind._enter("warm_joy_pump", 0.3, 0.1))
		"blast": _put(r, Vector3(0.45, 0, -3.2), 0.0); b.visible = true; r.mood.mirror = Vector3(0, 0.6, 4.0); _cues[6] = (func(): r.mind._enter("kick_hard", 0.12, 0.12, 1.0)); _rehearse(r, [["kick_hard", Mover.clips.kick_hard.hit + 0.1]], 0.12)
		"keeper": _put(r, Vector3(0, 0, -1.2), 0.0); b.visible = true; r.mood.set_ = Vector4(0, 0.35, 0, 1); _cues[1] = (func(): r.mind._enter("gk_leap", 0.25, 0.1, 1.0))
		"bike":
			_put(r, Vector3(0, 0, -1.5), PI + 0.25); b.visible = true; var hit: float = Mover.clips.bike.hit; _cues[6] = (func(): r.mind._enter("bike", 0.0, 0.25, 1.0)); _rehearse(r, [["bike", hit + 0.1]])
		"pose":
			_put(r, Vector3(0, 0, -1.0), 0.0); var k := 0
			for m in f.sides[q[1]].men: if m != r: _put(m, Vector3([-1.25, 1.25, -2.3][k], 0, -2.3 - 0.35 * k), [0.25, -0.25, 0.3][k]); k += 1
			_cues[3] = (func(): r.mind._enter(["warm_joy_pump", "warm_joy_wide", "warm_joy_up"][(r.face + q[1]) % 3], 0.25, 0.25))
			for m in f.sides[q[1]].men: if m != r and m != f.sides[q[1]].men[0]: _cues[20 + 9 * m.get_meta("seat")] = (func(): m.mind._enter("warm_joy_pump" if (m.face + q[1]) % 2 == 0 else "warm_joy_wide", 0.2, 0.3))
			if main.place.folk: main.place.folk.joy = 1.0; main.place.folk.woe = 1.0
			if main.place.fans: main.place.fans.joy = 0.8; main.place.fans.woe = 0.8
		"duel":
			_put(r, Vector3(-0.60, 0, 0.9), PI / 2); _put(_man(1, q[4]), Vector3(0.60, 0, 0.9), -PI / 2); b.visible = true; b.put(Vector3(0, 0, 0.9)); var z := 0
			for m in f.men: if m != r and m != _man(1, q[4]): _put(m, Vector3((-2.2 - 1.3 * (z % 3)) if f.team[m] == 0 else (2.2 + 1.3 * (z % 3)), 0, -1.6 - 0.5 * (z % 3)), 0.5 if f.team[m] == 0 else -0.5); z += 1
			if main.place.fans: main.sounds.roar(-6.0)
	_write(q)
## A step-over from here, with the ball where it belongs for it.
func _over(r: Runner, b: Ball, with: int) -> void: r.touch.foot = with; b.put(r.touch._middle(r.mind)); b.held = true; r.touch.next = "step"; r.touch._next_side = 1.0; r.touch._begin(r.mind, b)
## The whole of it once in his head: where will the ball have to be, and when?
func _rehearse(r: Runner, what: Array, start := 0.0) -> void:
	var m: Mover = r.mind.copy(); var at := {}; for c in what: at[roundi((c[1] - start) / Mover.TICK)] = c[0]
	for n in 200:
		if what.size() > 1:
			for c in what: var hit: float = Mover.clips[c[0]].hit; var lead := minf(hit, 0.56); if n == roundi((c[1] - lead) / Mover.TICK): m._enter(c[0], 0.0, 0.2, hit / lead)
		elif n == 6: m._enter(what[0][0], start, 0.25 if start == 0.0 else 0.12, 1.0)
		if what.size() == 1: # the clip may run quicker than the clock: the ball is there when his own movement has come to the touch
			if m.t >= Mover.clips[what[0][0]].hit and n > 6 and _plan.is_empty(): at = {n: what[0][0]}
			elif n > 6: at = {}
		if at.has(n): var a: Array = Mover.clips[at[n]].spot; _plan.append([n, m.pos + Basis(Vector3.UP, m.facing) * Vector3(a[0], 0, a[2] + (0.08 if at[n] == "bike" else 0.0)) + Vector3(0, a[1], 0)]) # the ball lies on his boot, not a finger's breadth behind it
		m.tick()

func _fly(n: float) -> Vector3: # a ball that goes from one touch to the next as thrown balls do
	var g := 9.8; var q: Array = _plan[0]; if shots[_i][0] == "blast": var from := Vector3(q[1].x, Ball.R, q[1].z); return from.lerp(_lens, clampf((n - q[0]) * Mover.TICK / 0.30, 0.0, 1.0)) + Vector3(0, 0.5, 0) * sin(PI * clampf((n - q[0]) * Mover.TICK / 0.30, 0.0, 1.0))
	var w := Basis(Vector3.UP, 0.0)
	if n <= q[0]: var t: float = (q[0] - n) * Mover.TICK; return q[1] + w * Vector3(0.5 * t, (2.2 if shots[_i][0] == "bike" else 0.6) * t - 0.5 * g * t * t * (0.0 if shots[_i][0] == "bike" else 1.0) + (1.5 * t * t if shots[_i][0] == "bike" else 3.4 * t), 0.7 * t)
	for k in _plan.size() - 1:
		var a: Array = _plan[k]; var b: Array = _plan[k + 1]
		if n <= b[0]: var long_: float = (b[0] - a[0]) * Mover.TICK; var t: float = (n - a[0]) * Mover.TICK; var v: Vector3 = ((b[1] as Vector3) - a[1]) / long_; v.y += 0.5 * g * long_; return a[1] + v * t + Vector3(0, -0.5 * g * t * t, 0)
	var z: Array = _plan[-1]; var t: float = (n - z[0]) * Mover.TICK
	return z[1] + (Vector3(1.6, 2.2, 15.0) * t if shots[_i][0] == "bike" else Vector3(0.1, 3.0, 0.3) * t) + Vector3(0, -0.5 * g * t * t, 0)

## One sixtieth of a second of it, in place of the game's own.
func beat(shown: bool) -> void:
	var f: Fives = main.fives; var t: float = f._t; var i := 0; for k in shots.size(): if t >= _from(k): i = k
	if i != _i: _next(i)
	if t > CINEMA - Tv.LONG * Tv.HID and not main.tv.busy(): main.tv.wipe(Ui.GOLD)
	var q: Array = shots[i]; var r := _man(q[1], q[2]); _slow = _speed(q[0]); _acc += Mover.TICK * _slow
	while _acc >= Mover.TICK - 0.00001:
		_acc -= Mover.TICK; if _cues.has(_n): (_cues[_n] as Callable).call()
		for m in f.men:
			if m in _walks: m.want = Vector2(clampf(((-0.78 if f.team[m] == 0 else 0.78) - m.position.x) * 0.2, -0.05, 0.05), WALK)
			m._left = 0.0; m.step(Mover.TICK, false); m._fair -= Mover.TICK
		_n += 1
	for m in f.men: m._left = maxf(_acc, 0.0); m._fair += Mover.TICK * _slow; m.step(0.0, shown); if main.place.tunnel: m.shine(main.place.sunlit(m.position))
	var b: Ball = f.ball; var part := clampf(_acc / Mover.TICK, 0.0, 1.0)
	if q[0] == "keeper":
		var hand := Vector3.ZERO; for k in ["Bip01 L Hand", "Bip01 R Hand"]: hand += r.skel.global_transform * r.skel.get_bone_global_pose(r.skel.find_bone(k)).origin * 0.5
		var u := clampf((_n + part) / 30.0, 0.0, 1.0)
		if u < 1.0: b.position = Vector3(-1.1, 0.9, 5.2).lerp(hand + Vector3(0, 0.10, 0.10), u); _off = b.position
		else:
			if not _met: _met = true; _bang = t
			var w := (_n + part - 30.0) * Mover.TICK; b.position = _off + Vector3(2.4, 4.5, 2.5) * w + Vector3(0, -4.9 * w * w, 0)
		b.rotate_x(0.3)
	elif _plan:
		b.visible = not _met; b.spot = _fly(_n + part); b._was = b.spot; b.vel = Vector3.ZERO; b.position = b.spot; b.rotate_x(0.16 * _slow)
		if q[0] in ["blast", "bike"] and _off == Vector3.ZERO and _n >= _plan[0][0]: _off = Vector3.ONE; _bang = t
		if q[0] == "blast" and not _met and _n + part >= _plan[0][0] + 18.0: _met = true; _bang = t; b.visible = false
	elif r.ball == b: b.show_at(part)
	elif q[0] in ["eyes", "scream"]: b.position = Vector3(-0.3 if q[0] == "scream" else 0.25, 1.45, 3.0) # unseen: where they look
	elif q[0] in ["walk", "out", "tunnel"]: b.position = Vector3(0, 1.2, _man(0, 3).position.z + 9.0)
	elif q[0] == "pose": b.position = Vector3(0.4, 1.2, 5.0)
func _speed(k: String) -> float: # his time against ours
	if k == "bike": var d := absf(_n - _plan[0][0] - 2.0) if _plan else 99.0; return lerpf(0.22, 1.25, smoothstep(4.0, 20.0, d))
	if k == "blast": var d: float = _n - _plan[0][0]; return 0.3 if d > -5.0 and d < 3.0 else 1.5 if d < 0.0 else 1.0
	if k == "keeper": return 0.35 if absf(_n - 30.0) < 7.0 else 1.25
	if k == "dribble": return 0.55 if _n > 22 and _n < 36 else 1.45
	return 1.35 if k == "pose" else 1.15 if k == "juggle" else 1.0
## The house lights go down and the projectors come on.
func _dark(k: float, at: float) -> void: var e := lerpf(0.13, 1.0, k); main.place.env.tonemap_exposure = e; main.place.led.glow(lerpf(0.75, 1.0, k) / e); main.place.led.beam(at)
func film(cam: Camera3D) -> Vector3: # where the camera is, and what it looks at; it is whipped in from the side, held by hand, and it feels every blow
	var i := maxi(_i, 0); var t: float = main.fives._t; var aim := _film(cam, i, t); var s := t - _from(i); var side := 1.0 if i % 2 == 0 else -1.0; var away := aim - cam.position; var far := away.length()
	var whip: float = (0.75 * exp(-s / 0.045) if i > 0 else 0.0) * side - 0.55 * side * pow(clampf((s - shots[i][3] + 0.09) / 0.09, 0.0, 1.0), 2.0) * float(i < shots.size() - 1); var blow := 0.055 * exp(-maxf(t - _bang, 0.0) * 8.0) if t >= _bang else 0.0; _lens = cam.position
	var hand := Vector2(sin(t * 7.1) + 0.6 * sin(t * 12.7 + 1.0), sin(t * 8.3 + 2.0) + 0.5 * sin(t * 15.1)) * 0.0035 + Vector2(sin(t * 83.0), cos(t * 97.0)) * blow; cam.fov = clampf(cam.fov * (1.0 - 0.9 * blow), 8.0, 75.0); tilt += blow * sin(t * 71.0)
	return cam.position + (Basis(Vector3.UP, whip + hand.x) * away).normalized() * far + Vector3(0, hand.y * far, 0)
func _film(cam: Camera3D, i: int, t: float) -> Vector3:
	var q: Array = shots[i]; var u := clampf((t - _from(i)) / q[3], 0.0, 1.0); var e := 1.0 - pow(1.0 - u, 3.0); var r := _man(q[1], q[2]); var p := r.position; var side := 1.0 if q[1] == 0 else -1.0; tilt = 0.0; var h := r.skel.global_transform * r.skel.get_bone_global_pose(r.skel.find_bone("Bip01 Head")).origin + Vector3(0, 0.055, 0)
	match q[0]:
		"show": var s := t - _from(i); _dark(clampf((s - q[3] + 0.25) / 0.25, 0.0, 1.0), s); cam.fov = lerpf(62, 50, u); var a := lerpf(-0.45, 0.25, u); cam.position = Vector3(sin(a) * 19.0, lerpf(15.0, 9.5, u), cos(a) * lerpf(19.0, 16.5, u)); return Vector3(0, 0, -0.5)
		"sky": cam.fov = lerpf(74, 66, u); cam.position = Vector3(lerpf(-5.0, 3.0, u), lerpf(1.2, 2.6, u), 11.0); tilt = lerpf(0.05, -0.03, u); return Vector3(lerpf(-2.0, 1.0, u), lerpf(14.0, 19.5, e), -14.0)
		"ar": cam.fov = lerpf(58, 46, e); var a := lerpf(-0.62, 0.20, e) + 0.10 * u; var far := lerpf(10.0, 12.4, e); cam.position = Vector3(sin(a) * far, lerpf(0.6, 1.9, u), -1.0 + cos(a) * far); tilt = lerpf(-0.10, 0.0, e); return Vector3(0, lerpf(2.5, 2.25, u), -1.0)
		"cup": cam.fov = lerpf(44, 30, e); var a := lerpf(-0.75, 0.12, e); var far := lerpf(4.2, 4.9, u); cam.position = Vector3(sin(a) * far, lerpf(0.55, 1.15, u), 0.3 + cos(a) * far); return Vector3(0, lerpf(1.15, 1.10, u), 0.1)
		"star": cam.fov = lerpf(50, 40, e); var a := lerpf(0.55, -0.12, e) * side; cam.position = Vector3(p.x + 0.15 + sin(a) * 5.3, lerpf(0.55, 1.15, u), p.z + cos(a) * 5.3); tilt = 0.08 * side * (1.0 - e); return p + Vector3(0.15, 1.38, 0)
		"screen":
			var g: Array = main.place.led.screens[0]; var on_: Vector3 = g[0]; var way: Vector3 = g[1]; var high := float(g[2].y); cam.fov = lerpf(34, 52, e); var back := lerpf(high * 1.25, high * 3.6, u * u * (3.0 - 2.0 * u)); var aside := way.cross(Vector3.UP) * lerpf(0.5, -1.3, u) * high
			cam.position = on_ + way * back + aside + Vector3(0, lerpf(-0.10, 0.45 if on_.y < 9.0 else -1.6, u) * high, 0); tilt = lerpf(0.06, 0.0, u); return on_ + Vector3(0, lerpf(0.0, -0.28, u) * high, 0)
		"tunnel": cam.fov = lerpf(44, 38, u); var z: float = _man(0, 3).position.z; tilt = lerpf(0.05, 0.0, u); cam.position = Vector3(lerpf(0.55, -0.10, u), lerpf(1.25, 1.52, u), z + lerpf(3.6, 1.9, u)); return Vector3(lerpf(0.0, 0.06, u), 1.46, z - 1.6)
		"out": cam.fov = 48; var z: float = _man(0, 0).position.z; cam.position = Vector3(lerpf(-0.25, 0.1, u), lerpf(2.05, 1.85, u), z - lerpf(2.3, 1.7, u)); return Vector3(0, 1.45, z + 6.0)
		"walk": cam.fov = 40; var z: float = maxf(_man(0, 3).position.z, _man(1, 3).position.z); cam.position = Vector3(lerpf(2.5, 0.5, u), lerpf(0.30, 0.95, u), z + lerpf(6.0, 3.4, u)); return Vector3(0, lerpf(1.7, 1.35, u), z - 1.0)
		"eyes": cam.fov = lerpf(40, 15.5, e) - 1.5 * u; tilt = 0.16 * side * (1.0 - 0.6 * u); cam.position = h + Vector3(side * 0.30, -0.07, 1.25); return h + Vector3(-side * 0.05, lerpf(-0.03, 0.005, e), 0)
		"scream": cam.fov = lerpf(62, 40, e) + 5.0 * u; tilt = -0.20 * side; cam.position = h + Vector3(-side * 0.35, -0.42, 1.12); return h + Vector3(side * 0.02, -0.05, 0)
		"dribble": cam.fov = lerpf(64, 50, e); tilt = 0.20 * side * (1.0 - u); cam.position = Vector3(p.x + side * lerpf(1.4, 0.2, u), lerpf(0.45, 0.70, u), p.z + lerpf(2.9, 2.4, u)); return p + Vector3(0, lerpf(0.55, 0.85, u), 0)
		"blast": cam.fov = 60; tilt = -0.16 * side; cam.position = Vector3(lerpf(1.1, 0.5, e), 0.32, lerpf(1.2, 0.4, u)); return Vector3(0.35, 0.85, -3.0)
		"keeper": cam.fov = lerpf(52, 44, u); tilt = 0.22; cam.position = Vector3(lerpf(-1.5, -0.9, u), 0.25, 2.2); return Vector3(p.x, 1.35, p.z)
		"juggle": cam.fov = 48; tilt = 0.12 * side; var a := lerpf(-1.3, 0.9, u) * side; cam.position = Vector3(p.x + sin(a) * 2.8, lerpf(0.3, 1.0, u), p.z + cos(a) * 2.8); return Vector3(p.x, 1.10, p.z)
		"bike": cam.fov = lerpf(46, 36, e); tilt = lerpf(-0.24, 0.12, u); var a := lerpf(0.95, 0.25, e); cam.position = Vector3(sin(a) * 4.2, lerpf(0.2, 0.55, u), -1.2 + cos(a) * 4.4); return Vector3(0.1, lerpf(1.0, 1.12, u), -1.2)
		"pose": cam.fov = lerpf(66, 46, e); tilt = -0.15 * side * (1.0 - u); cam.position = Vector3(side * lerpf(1.3, 0.2, e), lerpf(0.18, 0.6, e), lerpf(3.4, 2.3, e)); return Vector3(p.x, lerpf(0.95, 1.2, e), p.z)
	var a := lerpf(0.75, -0.12, e); var far := lerpf(3.4, 2.0, u); cam.fov = lerpf(52, 31, e); tilt = 0.10 * (1.0 - e); cam.position = Vector3(sin(a) * far, lerpf(0.5, 1.45, e), 0.9 + cos(a) * far); return Vector3(0, lerpf(1.1, 1.52, e), 0.9)

func _write(q: Array) -> void:
	_wipe(); var s := size; var low := s.y - 214.0; var plain: bool = q[0] in ["show", "screen", "sky", "tunnel", "out", "ar", "star", "cup"]; var left: bool = q[1] == 0; var t := _us if left else _them; var paint := Club.bright(t.shirt) if t else Ui.NAVY
	if q[0] == "cup":
		var say := _line.split("·")[0].strip_edges(); var w := maxf(Ui.font("SemiBold").get_string_size(say, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x + 110.0, 520.0); var x := (s.x - w) / 2.0
		var p := Ui.bar(_card, Rect2(x, low + 10, w, 116), Ui.GOLD, Color(1.0, 0.66, 0.0), 26.0, 26.0); Ui.text(p, "THE FINAL", Rect2(0, -2, w, 118), 100, Ui.NAVY, "Bold", HORIZONTAL_ALIGNMENT_CENTER); p.set_meta("x", x); p.set_meta("way", -1.0)
		var d := Ui.bar(_card, Rect2(x - 12, low + 130, w, 52), Ui.NAVY, Ui.NAVY, 12.0, 12.0); Ui.text(d, say, Rect2(0, 0, w, 52), 34, Color.WHITE, "SemiBold", HORIZONTAL_ALIGNMENT_CENTER); d.set_meta("x", x - 12); d.set_meta("way", 1.0)
	elif plain: pass
	elif q[0] in ["walk", "duel"]:
		for k in 2:
			var o: Dictionary = [_us, _them][k]; var w := s.x / 2.0 - 110.0; var c := Club.bright(o.shirt).darkened(0.2); var al := HORIZONTAL_ALIGNMENT_RIGHT if k == 0 else HORIZONTAL_ALIGNMENT_LEFT; var p := Ui.bar(_card, Rect2(48 if k == 0 else s.x / 2.0 + 62, low + 30, w, 96), c if k == 0 else Ui.NAVY, Ui.NAVY if k == 0 else c, 26.0, 26.0); Menu._mark(p, o, Rect2(44 if k == 0 else w - 116, 22, 72, 52))
			Ui.text(p, main.fives.named(_man(k, q[2] if k == 0 else q[4])) if q[0] == "duel" else o.name, Rect2(130 if k == 0 else 72, 0, w - 202, 96), 62 if w > 560 else 46, Color.WHITE, "Bold", al); p.set_meta("x", p.position.x); p.set_meta("way", -1.0 if k == 0 else 1.0)
		var v := Ui.bar(_card, Rect2(s.x / 2.0 - 58, low + 16, 116, 124), Ui.GOLD, Color(1.0, 0.66, 0.0), 22.0, 22.0); Ui.text(v, "VS", Rect2(0, 0, 116, 124), 74, Ui.NAVY, "Bold", HORIZONTAL_ALIGNMENT_CENTER); v.set_meta("x", v.position.x); v.set_meta("way", 0.0)
	else:
		var n: String = main.fives.named(_man(q[1], q[2])); var w := maxf(Ui.font("Bold").get_string_size(Names.said(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 112).x + 90.0, 330.0); var x := 48.0 if left else s.x - 48.0 - w; var way := -1.0 if left else 1.0; var al := HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT
		var big := Ui.text(_card, str(_man(q[1], q[2]).number), Rect2(x if left else x + w - 420, low - 250, 420, 290), 300, Color(1, 1, 1, 0.16), "Bold", al); big.set_meta("x", big.position.x); big.set_meta("way", -way)
		var p := Ui.bar(_card, Rect2(x, low + 6, w, 124), paint.darkened(0.12), paint.darkened(0.45), 30.0, 30.0); Ui.text(p, n, Rect2(44, -4, w - 88, 128), 112, Color.WHITE, "Bold", al); p.set_meta("x", x); p.set_meta("way", way)
		var o := Ui.bar(_card, Rect2(x + (16 if left else w - 356), low + 122, 340, 42), Ui.GOLD, Color(1.0, 0.66, 0.0), 10.0, 10.0); Ui.text(o, t.name, Rect2(24, 0, 292, 42), 29, Ui.NAVY, "Bold", al); o.set_meta("x", o.position.x); o.set_meta("way", -way)
	if _i == 0: var h := Ui.bar(_card, Rect2(48, 84, 620, 54), Ui.RED, Color(0.55, 0.05, 0.10), 0.0, 16.0); Ui.text(h, _line, Rect2(20, 0, 580, 54), 31, Color.WHITE, "Bold"); h.set_meta("x", 48.0); h.set_meta("way", -1.0)
	var k := Ui.text(_card, "TOUCH TO SKIP", Rect2(s.x - 260, 10, 212, 36), 20, Color(1, 1, 1, 0.7), "SemiBold", HORIZONTAL_ALIGNMENT_RIGHT); k.set_meta("x", k.position.x); k.set_meta("way", 0.0)
func _process(_dt: float) -> void:
	visible = on and main.fives.on and main.fives.phase == "intro" and not main.menu.visible; if not visible or _i < 0: return
	queue_redraw(); var t: float = main.fives._t - _from(_i)
	for c: Control in _card.get_children(): var u := clampf((t - 0.03) / 0.13, 0.0, 1.0); u = 1.0 - pow(1.0 - u, 3.0); c.position.x = float(c.get_meta("x")) + float(c.get_meta("way")) * (900.0 * (1.0 - u) - 22.0 * t) # in with a slam, then it drifts
func _draw() -> void:
	var h := size.y * 0.06; draw_rect(Rect2(0, 0, size.x, h), Color.BLACK); draw_rect(Rect2(0, size.y - h, size.x, h), Color.BLACK)
	if _i < 0: return
	var t: float = main.fives._t - _from(_i); var hit: float = main.fives._t - _bang; var team := Club.bright((_us if shots[_i][1] == 0 else _them).shirt)
	if t < 0.10: draw_rect(Rect2(Vector2.ZERO, size), Color(Color.WHITE if _i % 3 else team, 0.85 * (1.0 - t / 0.10))) # a flash on every cut
	if t < 0.16: for k in 5: var y := size.y * fmod(0.137 * (k + 1) * (_i + 2) + 2.3 * t, 1.0); draw_rect(Rect2(size.x * (fmod(0.31 * k * (_i + 1), 1.0) - 0.3), y, size.x * 0.7, 3.0 + 9.0 * (k % 3)), Color(team if k % 2 else Ui.GOLD, 0.8 * (1.0 - t / 0.16)))
	if _met and hit >= 0.0 and hit < 0.16: draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.95 * (1.0 - hit / 0.16)))
	if shots[_i][0] in ["blast", "bike"] and hit >= 0.0 and hit < 0.4 or t < 0.18 and _i > 0: # the air tears
		var m := size * Vector2(0.5, 0.45); for k in 34: var a := k * 2.399 + floorf(main.fives._t * 24.0) * 0.7; var d := Vector2(cos(a), sin(a) * 0.62); var l := size.x * (0.34 + 0.13 * fmod(k * 0.618, 1.0)); draw_line(m + d * l, m + d * size.x * 0.8, Color(1, 1, 1, 0.20), 1.5 + 2.5 * fmod(k * 0.37, 1.0))
