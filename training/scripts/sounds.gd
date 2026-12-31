class_name Sounds extends Node
## What his weight sounds like: every landing boot, and the ball when it is struck. All made by art (assets/sound), none recorded.
var _steps: Array = []; var _strikes: Array = []; var _out: Array = []; var _next := 0; var _luck := RandomNumberGenerator.new(); var _was := {}
func _ready() -> void:
	for i in 4: _steps.append(load("res://assets/sound/step%d.wav" % i))
	for i in 2: _strikes.append(load("res://assets/sound/strike%d.wav" % i))
	for i in 8: var p := AudioStreamPlayer.new(); add_child(p); _out.append(p)
## A match: the crowd all the time, a roar, the referee.
var _voices := {}
func _voice(n: String, loud: float) -> AudioStreamPlayer:
	if not _voices.has(n): var p := AudioStreamPlayer.new(); p.stream = load("res://assets/sound/%s.ogg" % n); add_child(p); _voices[n] = p
	_voices[n].volume_db = loud; return _voices[n]
func crowd() -> void: var p := _voice("crowd", -16.0); (p.stream as AudioStreamOggVorbis).loop = true; p.play()
func roar() -> void: _voice("roar", -5.0).play()
func whistle(times: int) -> void:
	for i in times: _voice("whistle", -11.0).play(); await get_tree().create_timer(0.55).timeout
func hear(man: Runner) -> void:
	man.step_down.connect(func(_f: int, hard: float): play(_steps[_luck.randi() % 4], lerpf(-24.0, -9.0, sqrt(hard)) + (man.mind.mass - 76.0) * 0.15, _luck.randf_range(0.92, 1.08) * lerpf(1.08, 0.94, hard), man.global_position))
func play(s: AudioStream, loud: float, high: float, at: Vector3) -> void:
	var c := get_viewport().get_camera_3d(); var far := c.global_position.distance_to(at) if c else 8.0; var p: AudioStreamPlayer = _out[_next]; _next = (_next + 1) % _out.size(); p.stream = s; p.pitch_scale = high; p.volume_db = loud - 20.0 * log(maxf(far, 6.0) / 6.0) / log(10.0) * 0.7; p.play()
## A ball that suddenly goes quicker or another way has been struck.
func watch(balls: Array) -> void:
	for b in balls:
		var v: Vector3 = b.vel; var hit: float = (v - _was.get(b, v)).length(); _was[b] = v
		if hit > 1.5 and v.length() > 1.0: play(_strikes[_luck.randi() % 2], lerpf(-20.0, -2.0, clampf(hit / 22.0, 0.0, 1.0)), _luck.randf_range(0.95, 1.05), b.global_position)
