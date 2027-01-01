class_name Sounds extends Node
## The ball when it is struck, the net, the whistle, the place. No footsteps: the owner did not want them. All made by art (assets/sound), none recorded.
var _strikes: Array = []; var _out: Array = []; var _next := 0; var _luck := RandomNumberGenerator.new(); var _was := {}
func _ready() -> void:
	for i in 2: _strikes.append(load("res://assets/sound/strike%d.wav" % i))
	for i in 8: var p := AudioStreamPlayer.new(); add_child(p); _out.append(p)
## A match: the referee.
var _voices := {}
func _voice(n: String, loud: float) -> AudioStreamPlayer:
	if not _voices.has(n): var p := AudioStreamPlayer.new(); p.stream = load("res://assets/sound/%s.ogg" % n); add_child(p); _voices[n] = p
	_voices[n].volume_db = loud; return _voices[n]
## The sea, while they play beside it.
func sea(on: bool) -> void:
	var v := _voice("sea", -19.0); (v.stream as AudioStreamOggVorbis).loop = true
	if on and not v.playing: v.play()
	elif not on: v.stop()
## The people, where there are any: a murmur all the time, a roar when something happens.
func crowd(on: bool) -> void:
	var v := _voice("crowd", -17.0); (v.stream as AudioStreamOggVorbis).loop = true
	if on and not v.playing: v.play()
	elif not on: v.stop()
func drums(on: bool) -> void:
	var v := _voice("drums", -9.0)
	if on: v.play()
	else: v.stop()
func roar(loud: float) -> void:
	var v := _voice("roar", loud - 5.0); if loud > -1.0 or not v.playing: v.play()
func whistle(times: int) -> void:
	for i in times: _voice("whistle", -11.0).play(); await get_tree().create_timer(0.55).timeout
## A goal: the ball in the net, and the phone shakes in his hand when it is his own.
func goal(at: Vector3, his: bool) -> void:
	if _net == null: _net = load("res://assets/sound/net.wav")
	play(_net, 2.0, _luck.randf_range(0.96, 1.04), at); if his and OS.has_feature("mobile") and not AudioServer.is_bus_mute(0): Input.vibrate_handheld(120)
var _net: AudioStream
## A page is touched.
func tap() -> void: play(_strikes[0], -20.0, 2.2, get_viewport().get_camera_3d().global_position)
func play(s: AudioStream, loud: float, high: float, at: Vector3) -> void:
	var c := get_viewport().get_camera_3d(); var far := c.global_position.distance_to(at) if c else 8.0; var p: AudioStreamPlayer = _out[_next]; _next = (_next + 1) % _out.size(); p.stream = s; p.pitch_scale = high; p.volume_db = loud - 20.0 * log(maxf(far, 6.0) / 6.0) / log(10.0) * 0.7; p.play()
## A ball that suddenly goes quicker or another way has been struck.
func watch(balls: Array) -> void:
	for b in balls:
		var v: Vector3 = b.vel; var hit: float = (v - _was.get(b, v)).length(); _was[b] = v
		if hit > 1.5 and v.length() > 1.0: play(_strikes[_luck.randi() % 2], lerpf(-20.0, -2.0, clampf(hit / 22.0, 0.0, 1.0)), _luck.randf_range(0.95, 1.05), b.global_position)
