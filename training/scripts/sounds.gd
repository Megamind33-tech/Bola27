class_name Sounds extends Node
## The ball when it is struck, the net, the whistle, the place. No footsteps: the owner did not want them. What is around a match: Air.
var _out: Array = []; var _next := 0; var _luck := RandomNumberGenerator.new(); var _was := {}
func _ready() -> void:
	for k: String in OF: _kinds[k] = range(OF[k][0]).map(func(i): return load("res://assets/sound/%s%d.wav" % [k, i]))
	add_child(air); add_child(calls); for i in 12: var p := AudioStreamPlayer.new(); p.bus = "Ball"; add_child(p); _out.append(p)
## A match: the referee.
var air := Air.new()
var calls := Calls.new()
var _voices := {}
static var _had := {}
## A recording, read once and kept: the first goal must not wait for the storage of a phone.
static func of(n: String) -> AudioStream:
	if not _had.has(n): _had[n] = load("res://assets/sound/%s.ogg" % n)
	return _had[n]
## All that a match can need, read behind the curtain.
static func ready_() -> void:
	for f in ResourceLoader.list_directory("res://assets/sound/"): if f.ends_with(".ogg"): of(f.get_basename())
func _voice(n: String, loud: float) -> AudioStreamPlayer:
	if not _voices.has(n): var p := AudioStreamPlayer.new(); p.stream = of(n); p.bus = "Ball" if n == "whistle" else "Air" if n == "roar" else "Master"; add_child(p); _voices[n] = p
	_voices[n].volume_db = loud; return _voices[n]
func drums(on: bool) -> void:
	var v := _voice("drums", -9.0)
	if on: v.play()
	else: v.stop()
func anthem(on: bool) -> void: # when a cup is lifted
	var v := _voice("anthem", -7.0)
	if on: v.play()
	elif v.playing: create_tween().tween_property(v, "volume_db", -50.0, 0.7); get_tree().create_timer(0.75).timeout.connect(func(): if v.volume_db < -45.0: v.stop())
func roar(loud: float) -> void:
	var v := _voice("roar", loud - 5.0); if loud > -1.0 or not v.playing: v.play()
func whistle(times: int) -> void:
	for i in times: _voice("whistle", -11.0).play(); await get_tree().create_timer(0.55).timeout
## A goal (the net is heard when the ball reaches it): the phone shakes in his hand when it is his own.
func goal(_at: Vector3, his: bool) -> void:
	if his and OS.has_feature("mobile") and not AudioServer.is_bus_mute(0): Input.vibrate_handheld(120)
## A page is touched.
func tap() -> void: play(_kinds.touch[0], -12.0, 1.9, get_viewport().get_camera_3d().global_position)
func play(s: AudioStream, loud: float, high: float, at: Vector3) -> void:
	var c := get_viewport().get_camera_3d(); var far := c.global_position.distance_to(at) if c else 8.0; var p: AudioStreamPlayer = _out[_next]; _next = (_next + 1) % _out.size(); p.stream = s; p.pitch_scale = high; p.volume_db = loud - 20.0 * log(maxf(far, 6.0) / 6.0) / log(10.0) * 0.7; p.play()
## What there is to hear: how many recordings, how loud when it is hardly touched and when it is hit hard, how hard that is (m/s), and how long before the same is heard again.
const OF := {"touch": [4, -17.0, -6.0, 5.0, 0.07], "boot": [4, -9.0, 2.0, 24.0, 0.07], "bounce": [3, -24.0, -4.0, 8.0, 0.08], "board": [3, -18.0, 2.0, 18.0, 0.1], "iron": [2, -14.0, 3.0, 20.0, 0.15],
	"cords": [3, -14.0, 4.0, 22.0, 0.6], "slide": [2, -8.0, -3.0, 6.0, 0.3], "glove": [3, -14.0, 1.0, 20.0, 0.12], "body": [2, -16.0, 0.0, 16.0, 0.15]}
var _kinds := {}
var _rest := {} ## when each may be heard again
var _clock := 0.0
var told := [] ## for the checks: [what, how hard]
func _sound(k: String, hard: float, at: Vector3) -> void:
	if _clock < _rest.get(k, 0.0): return
	var o: Array = OF[k]; _rest[k] = _clock + o[4]; var u := sqrt(clampf(hard / o[3], 0.0, 1.0)); var l: Array = _kinds[k]; var high := _luck.randf_range(0.94, 1.06) * lerpf(0.95, 1.05, u); told.append([k, hard]); if told.size() > 400: told.clear()
	var loud := lerpf(o[1], o[2], u); if k == "bounce" and Ball.ROLL > 1.0: loud -= 4.0; high *= 0.85 # grass and sand swallow it
	play(l[_luck.randi() % l.size()], loud, high, at)
## The ball tells what it has met: the ground, the boards, the iron, the net, a body, a glove. What else sends it another way is a boot.
func watch(balls: Array) -> void:
	_clock += Mover.TICK
	for b in balls:
		var v: Vector3 = b.vel; var w: Array = _was.get(b, [v, b.held]); var hit: float = (v - w[0]).length(); _was[b] = [v, b.held]
		if b.held:
			if not w[1]: _sound("glove", maxf((w[0] as Vector3).length(), 3.0), b.global_position)
			b.heard.clear(); continue
		if not b.heard.is_empty():
			var best := {}; for q: Array in b.heard: best[q[0]] = maxf(best.get(q[0], 0.0), q[1])
			for k: String in best: if best[k] > 0.9: _sound(k, best[k], b.global_position)
			b.heard.clear(); continue
		if hit > 4.5 and v.length() > 5.0: _sound("boot", hit, b.global_position)
		elif hit > 0.7 and b.visible: _sound("touch", hit, b.global_position)
var _down := {}
## Somebody goes down for the ball along the ground.
func slides(men: Array) -> void:
	for r in men:
		var on: bool = r.state == "slide" and r.mind.t > 0.18
		if on and not _down.get(r, false): _sound("slide", r.pace, r.position)
		_down[r] = on
