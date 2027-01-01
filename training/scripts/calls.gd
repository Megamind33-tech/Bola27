class_name Calls extends Node
## What the men on the court shout to each other. Never words for their own sake: somebody is free and wants the ball, somebody sees what the man on the ball cannot see, somebody has been kicked. One at a time, short, from where he stands, and nobody says the same twice in a while.
## It only looks at the match, like Air.
const GAP := [2.6, 5.4] ## between two shouts while the ball is played, seconds
const TONGUE := {"es": "em_alex", "ar": "em_alex", "mx": "em_alex", "co": "em_alex", "py": "em_alex", "pt": "pm_alex", "br": "pm_alex", "ao": "pm_alex", "it": "im_nicola"}
const MEN := ["am_puck", "am_fenrir", "bm_daniel", "am_liam", "am_eric", "am_adam", "bm_lewis", "am_echo"]
const HIGH := [1.0, 0.94, 1.06, 0.89]
static var _all: Dictionary
static var _sound: AudioStream
var heard: Array = [] ## [when, side, seat, kind, words], for the checks
var _out: Array = []; var _ends := [0.0, 0.0]; var _last := {} ## line -> when it was heard
var _who := {} ## man -> [voice, how high]
var _t := 0.0; var _wait := 2.0; var _was := {}; var _after: Array = []; var _hold := 0.0; var _holder: Runner; var _phase := ""; var _man := {} ## man -> when he shouted last
var _luck := RandomNumberGenerator.new()
func _ready() -> void:
	_luck.randomize()
	for i in 2: var p := AudioStreamPlayer3D.new(); p.bus = "Ball"; p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED; p.panning_strength = 0.7; p.max_db = 6.0; add_child(p); _out.append(p)
static func all_() -> Dictionary:
	if _all.is_empty(): _all = JSON.parse_string(FileAccess.get_file_as_string("res://assets/call/calls.json")); _sound = load("res://assets/call/calls.ogg")
	return _all
## Two sides: everybody gets a voice of his own, and keeps it.
func meet(f: Fives) -> void:
	_who = {}; _last = {}; _man = {}; _after = []; _was = {}; _wait = 2.0; _holder = null; _phase = ""; all_(); var left := MEN.duplicate()
	for s in 2:
		var land: String = f.land() if s == 0 else str(f.rival.get("nation", "")); var own: String = TONGUE.get(land, "")
		for i in f.sides[s].men.size():
			if own: _who[f.sides[s].men[i]] = [own, HIGH[i]]; continue
			var k: int = absi(hash(f.named(f.sides[s].men[i]))) % left.size(); _who[f.sides[s].men[i]] = [left[k], 1.0 + 0.02 * (i - 1.5)]; left.remove_at(k)
func hush() -> void:
	for p in _out: p.stop()
	_after = []
func busy() -> bool: return _t < _ends[0] or _t < _ends[1]
## One man, one sort of thing to say. Returns false when there is nothing new to say, or somebody else is speaking.
func say(f: Fives, r: Runner, kind: String, loud := 0.0, over := false) -> bool:
	if not _who.has(r) or busy() and not over or _t - float(_man.get(r, -9.0)) < 1.2: return false
	var v: Array = _who[r]; var ls: Array = all_().get(v[0], {}).get(kind, []); var left := ls.filter(func(l): return _t - float(_last.get(l[0], -999.0)) > 38.0); if left.is_empty(): return false
	var l: Array = left[_luck.randi() % left.size()]; _last[l[0]] = _t; _man[r] = _t; var i := 0 if _t >= _ends[0] else 1; var p: AudioStreamPlayer3D = _out[i]; var c := get_viewport().get_camera_3d(); var far := c.global_position.distance_to(r.global_position) if c else 14.0
	p.stream = _sound; p.pitch_scale = v[1] * _luck.randf_range(0.985, 1.015); p.volume_db = loud + (-3.0 if f.team[r] == 0 else -6.5) - 20.0 * log(maxf(far, 8.0) / 8.0) / log(10.0) * 0.6; p.global_position = r.global_position + Vector3(0, 1.7, 0); p.play(l[1]); _ends[i] = _t + l[2] / p.pitch_scale + 0.05
	heard.append([snappedf(_t, 0.1), f.team[r], r.get_meta("seat"), kind, l[0]]); if heard.size() > 200: heard.pop_front()
	return true
func _process(dt: float) -> void:
	_t += dt
	for i in 2: if _t >= _ends[i] and _out[i].playing: _out[i].stop() # the next one in the file is not his
## In a while: after the whistle, when the ball has gone wide.
func soon(after: float, r: Runner, kind: String, loud := 0.0) -> void: _after.append([_t + after, r, kind, loud])
func _pick(f: Fives, side: int, but: Runner = null, at := Vector3.INF) -> Runner: # somebody of that side, rather one near it
	var o: Array = f.sides[side].men.filter(func(r): return r != but and r.visible and r.state != "rise"); if o.is_empty(): return null
	if at != Vector3.INF: o.sort_custom(func(a, b): return a.position.distance_squared_to(at) < b.position.distance_squared_to(at)); return o[0]
	return o[_luck.randi() % o.size()]
func _open(f: Fives, r: Runner) -> float: # how far the nearest of the others is from him
	var d := 99.0
	for q in f.foes(r).men: d = minf(d, Fives.flat(q.position - r.position).length())
	return d

func follow(f: Fives, dt: float) -> void:
	if _who.is_empty(): return
	for q in _after.duplicate(): if _t >= q[0]: _after.erase(q); say(f, q[1], q[2], q[3])
	if f.phase != _phase:
		var old := _phase; _phase = f.phase
		if _phase == "play" and old in ["", "enter", "golden", "half"] and f.clock < 1.0: soon(0.5, _pick(f, 0), "start")
	if f.phase != "play" or f.waits or f.opening: _wait = maxf(_wait, 0.9); _holder = null; return
	_events(f)
	_wait -= dt; if f.holder != _holder: _holder = f.holder; _hold = 0.0
	_hold += dt; if _wait > 0.0 or busy(): return
	if _speak(f): _wait = _luck.randf_range(GAP[0], GAP[1])
	else: _wait = 0.3
func _events(f: Fives) -> void:
	var s: Dictionary = f.stats; var now := {"k": s.saves.duplicate(), "s": s.shots.duplicate(), "g": s.good.duplicate()}; var w := _was; _was = now; if w.is_empty(): return
	for i in 2:
		if now.k[i] > w.k[i]: soon(0.45, _pick(f, i, f.sides[i].men[0]), "save"); _wait = maxf(_wait, 1.8)
		elif now.s[i] > w.s[i]: _shots[i] = _t
		if _shots[i] > 0.0 and _t - _shots[i] > 1.3: _shots[i] = -1.0; if f.last != i or absf(f.ball.spot.x) > Fives.L - 1.0: soon(0.1, _pick(f, i, f._kicker), "miss"); _wait = maxf(_wait, 1.8)
		if now.g[i] > w.g[i] and _luck.randf() < 0.10: soon(0.25, _pick(f, i, f.holder), "good", -2.0)
var _shots := [-1.0, -1.0]
func _speak(f: Fives) -> bool:
	var h := f.holder; var b := f.ball.spot
	if h == null or not f.has(h): # nobody has it
		var k: Runner = null
		for i in 2: if absf(b.x + f.sides[i].dir * Fives.L) < 6.0 and f.last != i: k = f.sides[i].men[0]
		return k != null and _luck.randf() < 0.35 and say(f, k, "keep")
	var t: int = f.team[h]; var dir: float = f.sides[t].dir; var v := Fives.flat(h.mind.velocity()); var open := _open(f, h); var goal := Fives.flat(f.sides[t].goal.position - h.position).length()
	# the others: who goes to him, who has whom
	if _luck.randf() < (0.30 if t == 1 else 0.20):
		var d := _pick(f, 1 - t, null, h.position); if d == null: return false
		var c := _pick(f, 1 - t, d); return say(f, c, "press" if Fives.flat(d.position - h.position).length() > 2.2 else "mark")
	if h == f.sides[t].men[0]: var q := _free(f, h); return q != null and say(f, q, "call")
	# what he cannot see
	for r in f.sides[1 - t].men:
		var o := Fives.flat(r.position - h.position); var u := Fives.flat(r.mind.velocity()); if o.length() < 3.2 and o.length() > 0.9 and -o.dot(u) / o.length() > 1.5 and (v.length() < 0.8 or o.normalized().dot(v.normalized()) < 0.2): return say(f, _pick(f, t, h, h.position), "man")
	if goal < 10.0 and open > 1.7 and _luck.randf() < 0.55: return say(f, _pick(f, t, h), "shoot")
	if _hold < 0.9 and open > 4.0 and _luck.randf() < 0.5: return say(f, _pick(f, t, h, h.position), "time", -1.0)
	var q := _free(f, h); if q == null: return false
	var e := Fives.flat(q.position - h.position); var u := Fives.flat(q.mind.velocity())
	return say(f, q, "run" if u.x * dir > 3.0 and e.x * dir > 1.0 else "back" if e.x * dir < -2.0 and _luck.randf() < 0.45 else "wide" if absf(q.position.z) > Fives.B * 0.62 and _luck.randf() < 0.6 else "call")
func _free(f: Fives, h: Runner) -> Runner: # who stands best for a pass
	var best: Runner; var most := 1.6
	for r in f.of(h).men: if r != h and r != f.of(h).men[0] and r.visible: var d := _open(f, r) + _luck.randf() * 1.5; if d > most: most = d; best = r
	return best
## The thumb asks for the ball.
func ask(f: Fives, r: Runner) -> void: if f.phase == "play": if say(f, r, "call", 1.0, true): _wait = 2.5
func goal(f: Fives, side: int, hero: Runner) -> void:
	hush(); if hero and f.team[hero] == side: soon(0.35, hero, "goal", 1.0)
	soon(1.7, _pick(f, side, hero), "goal"); soon(5.5, _pick(f, 1 - side), "down", -1.0)
func foul(f: Fives, by: int) -> void: hush(); soon(0.5, _pick(f, 1 - by, null, f.ball.spot), "foul", 1.0); if _luck.randf() < 0.6: soon(1.9, _pick(f, by, null, f.ball.spot), "not"); _wait = 4.0
