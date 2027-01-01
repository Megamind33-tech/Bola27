class_name Air extends Node
## What is heard around a match. Beside a street court people talk, a town goes by, children play; they fall quiet when something is on, and groan, shout and clap. In the big places the house follows the match: louder the nearer the ball is to a goal and the later and closer it is, singing when its side does well, quiet when it is beaten, whistling at the referee.
## It only looks at the match (`fives.stats`, where the ball is), so nothing in the match has to know of it.
const TOWN := {"roof": {"city": -13.0, "talk": -13.0}, "beach": {"sea": -19.0, "talk": -16.0, "some": ["wave0", "wave1", "gull0", "gull1", "gull2", "wave0", "kids"]}, "estate": {"talk": -12.0, "city": -23.0, "birds": -25.0, "some": ["kids", "dog", "kids"]}, "school": {"talk": -12.0, "some": ["kids"]}, "field": {"birds": -20.0, "talk": -21.0, "city": -27.0}}
const LOOPS := ["calm", "up", "song", "talk", "city", "birds", "sea", "rain"]
const LOUD := {"kids": -15.0, "dog": -24.0, "wave0": -13.0, "wave1": -14.0, "gull0": -22.0, "gull1": -21.0, "gull2": -20.0}
var heat := 0.0 ## how much is on, 0 .. 1
var heard: Array = [] ## what was played last, for the checks
var _on := {} ## the loops: their players
var _to := {} ## how loud each ought to be
var _shots: Array = []; var _next := 0
var _here := ""; var _big := false; var _luck := RandomNumberGenerator.new()
var _sing := 0.0; var _rest := 14.0; var _some := 6.0; var _was := {}; var _shot := [9.0, 9.0]; var _run := 0; var _quiet := 0.0; var _deaf := 0.0; var _deaf_to := 0.0; var _said := 9.0
var _wall := AudioEffectLowPassFilter.new(); var _room := AudioEffectReverb.new()

func _ready() -> void:
	_luck.seed = 77
	for n in ["Air", "Ball"]: if AudioServer.get_bus_index(n) < 0: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, n); AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var a := AudioServer.get_bus_index("Air"); var b := AudioServer.get_bus_index("Ball")
	if AudioServer.get_bus_effect_count(a) == 0: AudioServer.add_bus_effect(a, _wall); AudioServer.add_bus_effect(b, _room)
	else: _wall = AudioServer.get_bus_effect(a, 0); _room = AudioServer.get_bus_effect(b, 0)
	AudioServer.set_bus_effect_enabled(a, 0, false); AudioServer.set_bus_effect_enabled(b, 0, false)
	for i in 6: var p := AudioStreamPlayer.new(); p.bus = "Air"; add_child(p); _shots.append(p)
## To a place, or away from it ("").
func at(here: String, big: bool, closed: bool, wet := false) -> void:
	_here = here; _big = big; heat = 0.0; _sing = 0.0; _rest = 9.0; _was = {}; _to = {}; _deaf_to = 0.0; _quiet = 0.0
	var b := AudioServer.get_bus_index("Ball"); AudioServer.set_bus_effect_enabled(b, 0, closed); _room.room_size = 0.85 if big else 0.68; _room.damping = 0.55; _room.wet = 0.10 if big else 0.16; _room.dry = 1.0; _room.hipass = 0.15
	if here == "":
		for p: AudioStreamPlayer in _on.values() + _shots: p.stop()
		return
	if big: _to = {"calm": -12.0}
	else: for k in TOWN.get(here, {}): if k != "some": _to[k] = TOWN[here][k]
	if wet and not closed: _to.rain = -15.0; _to.erase("birds")
	for k in _to: _loop(k).volume_db = _to[k] - 12.0
## They wait under the stand: what is outside comes through the concrete.
func behind(k: float) -> void: _deaf_to = k
func once(n: String, loud: float, high := 1.0) -> void:
	if _here == "": return
	var p: AudioStreamPlayer = _shots[_next]; _next = (_next + 1) % _shots.size(); p.stream = load("res://assets/sound/%s.ogg" % n); p.volume_db = loud; p.pitch_scale = high * _luck.randf_range(0.97, 1.03); p.play(); heard.append(n); if heard.size() > 60: heard.pop_front()
func _loop(n: String) -> AudioStreamPlayer:
	if not _on.has(n): var p := AudioStreamPlayer.new(); p.stream = load("res://assets/sound/%s.ogg" % n); (p.stream as AudioStreamOggVorbis).loop = true; p.volume_db = -60.0; p.bus = "Air"; add_child(p); _on[n] = p
	var q: AudioStreamPlayer = _on[n]; if not q.playing: q.play(_luck.randf() * q.stream.get_length() if n != "song" else 0.0)
	return q
func _process(dt: float) -> void:
	if _here == "": return
	if _deaf != _deaf_to:
		_deaf = move_toward(_deaf, _deaf_to, dt * (0.55 if _deaf_to < _deaf else 4.0)); _wall.cutoff_hz = 480.0 * pow(38.0, 1.0 - _deaf); _wall.resonance = 0.3; AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Air"), 0, _deaf > 0.0)
	for k: String in LOOPS:
		var want: float = _to.get(k, -70.0)
		if want <= -45.0 and not _on.has(k): continue
		var p: AudioStreamPlayer = _on.get(k); if want > -45.0: p = _loop(k)
		p.volume_db = move_toward(p.volume_db, want, dt * (22.0 if want > p.volume_db else 9.0)); if want <= -45.0 and p.volume_db < -44.0 and p.playing: p.stop()
	if _big: return
	_some -= dt; var few: Array = TOWN.get(_here, {}).get("some", [])
	if _some < 0.0 and few: _some = _luck.randf_range(5.0, 11.0) if _here == "beach" else _luck.randf_range(14.0, 34.0); var n: String = few[_luck.randi() % few.size()]; once(n, LOUD.get(n, -18.0))

## Every step of a match.
func follow(f: Fives, dt: float) -> void:
	if _here == "": return
	_said += dt; for i in 2: _shot[i] += dt
	var on: bool = f.phase == "play"; var at_ := f.ball.spot; var way: float = f.sides[f.last].dir; var near := clampf((at_.x * way + 3.0) / (Fives.L - 2.0), 0.0, 1.0); var less: int = f.sides[0].score - f.sides[1].score; var end := clampf((f.clock / (Fives.HALF * 2.0) - 0.72) / 0.25, 0.0, 1.0)
	var want := 0.12 + near * near * (0.62 if f.last == 0 else 0.34) + (end * 0.26 if absi(less) <= 1 else 0.0) + (0.25 if f.golden else 0.0) - (0.16 if less <= -2 else 0.0)
	if _shot[0] < 1.0 or _shot[1] < 1.0: want = 1.0
	if not on: want = 0.16
	_quiet = maxf(_quiet - dt, 0.0); if _quiet > 0.0: want = minf(want, 0.05)
	want = clampf(want, 0.0, 1.0); heat = lerpf(heat, want, 1.0 - exp(-dt * (2.6 if want > heat else 0.45)))
	if on: _watch(f, at_)
	else: _was = {}
	if not _big:
		var t: Dictionary = TOWN.get(_here, {}); if t.has("talk"): _to.talk = float(t.talk) - 7.0 * smoothstep(0.45, 0.95, heat) + (2.0 if not on else 0.0)
		return
	_to.calm = lerpf(-15.0, -9.5, heat) - (4.0 if _quiet > 0.0 else 0.0); _to.up = lerpf(-34.0, -7.0, pow(heat, 0.55)) if heat > 0.05 else -50.0
	_rest -= dt; _sing -= dt
	if _rest < 0.0 and _sing < 0.0: # they sing for a while, more often when it goes well
		_sing = _luck.randf_range(18.0, 34.0); _rest = _sing + (_luck.randf_range(8.0, 16.0) if less > 0 else _luck.randf_range(16.0, 30.0) if less == 0 else _luck.randf_range(30.0, 50.0))
	_to.song = (-11.0 + 2.0 * clampf(less, -1, 1)) if _sing > 0.0 and _quiet <= 0.0 else -60.0
func _watch(f: Fives, p: Vector3) -> void:
	var now := {"s": f.stats.shots.duplicate(), "k": f.stats.saves.duplicate(), "w": f.stats.won.duplicate(), "g": f.stats.good.duplicate()}; var w := _was; _was = now
	if w.is_empty(): _run = 0; return
	for i in 2:
		if now.s[i] > w.s[i]: _shot[i] = 0.0
		if now.k[i] > w.k[i] and _shot[1 - i] < 2.5: _shot[1 - i] = 9.0; _saved(i)
		if _shot[i] < 1.6 and p.x * f.sides[i].dir > Fives.L - 0.5 and absf(p.z) < Goal.W + 2.2 and absf(p.z) > Goal.W: _shot[i] = 9.0; _wide(i)
	if now.w[1] > w.w[1]: _run = 0
	_run += now.g[0] - w.g[0]; if _run >= 6: _run = 0; _clap(-9.0)
	if now.w[0] > w.w[0] and _luck.randf() < 0.3: _clap(-13.0)
func _ohh(loud: float) -> void: if _said > 1.5: _said = 0.0; once("ooh" if _big else "ohh", loud)
func _clap(loud: float) -> void: once("claps" if _big else "few", loud if _big else loud + 1.0)
func _saved(i: int) -> void:
	if i == 1: _ohh(-5.0)
	else: _ohh(-10.0); _clap(-6.0)
func _wide(i: int) -> void: _ohh(-4.0 if i == 0 else -9.0)
func goal(i: int) -> void:
	if _big:
		if i == 0: once("roar", -2.0); once("claps", -7.0); _sing = 26.0; _rest = 40.0; _quiet = 0.0; heat = 1.0
		else: once("groan", -5.0); once("theirs", -6.0); _sing = 0.0; _rest = 18.0; _quiet = 7.0; heat = 0.1
	elif i == 0: once("yay", -5.0); once("few", -7.0)
	else: once("ohh", -7.0, 0.94); once("yay", -15.0, 1.05)
## A shot of his that few can do, or a dribble that fills them with joy.
func wow(i: int) -> void:
	if i == 0: heat = 1.0; once("claps" if _big else "few", -8.0)
func foul(by: int) -> void:
	if by == 1: once("boo" if _big else "ohh", -7.0 if _big else -12.0)
	elif _big: once("ooh", -16.0, 0.92)
func half() -> void: _clap(-5.0)
func over(a: int, b: int) -> void:
	if a > b: once("roar" if _big else "yay", -1.0 if _big else -4.0); once("claps" if _big else "few", -4.0); _sing = 40.0; _rest = 60.0
	elif a < b: once("groan" if _big else "ohh", -8.0); once("theirs", -5.0) if _big else once("few", -10.0); _sing = 0.0; _quiet = 20.0
	else: _clap(-4.0)
