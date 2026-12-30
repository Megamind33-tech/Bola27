class_name Pal extends RefCounted
## What a man does without a thumb to lead him: offers himself for a pass, takes it, looks up, and plays it back.
var me: Runner
var other: Runner
var _wait := 0.6
var _spot = null
var _had := false

func _init(a: Runner, b: Runner) -> void: me = a; other = b

static func _flat(v: Vector3) -> Vector2: return Vector2(v.x, v.z)

func tick(dt: float, loose: Ball) -> void:
	if me.state == "warm": return
	var to := _flat(other.position - me.position); var tc := me.touch
	if me.ball and tc.mine():
		if not _had: _had = true; _wait = randf_range(0.25, 0.9)
		if tc.asked != "" or me.state == "kick": me.want = Vector2.ZERO; return
		_wait -= dt; var off := absf(wrapf(atan2(to.x, to.y) - me.facing, -PI, PI))
		if off > 0.8: me.want = to.normalized() * 0.4; return # brings it round first
		me.want = Vector2.ZERO
		if _wait <= 0.0 and (to.length() > 8.0 or _wait < -3.0) and (other.state in ["idle", "rest"] and other.pace < 0.3 or _wait < -4.0) and other.state != "warm": tc.ask("side", randf_range(0.1, 0.5), other)
		return
	if _had: # he has just passed it: now and then he moves to a new place
		_had = false; if to.length() < 9.5 or randf() < 0.35: _spot = _open(11.5)
	me.mind.still = 0.0 # no idling while they play
	me.want = Vector2.ZERO
	if me.ball or me.state == "kick": return
	if loose: # nobody has it: whoever is nearer goes
		var d := _flat(loose.spot + loose.vel * 0.5 - me.position); me.want = d.normalized() * clampf(d.length() * 0.35, 0.4, 0.9); return
	if other.touch.passed == me or other.touch.asked != "" and other.touch.to == me: _spot = null; return # it is coming: stand ready
	if _spot == null and (to.length() > 16.0 or to.length() < 8.0): _spot = _open(11.0)
	if _spot != null:
		var d := _flat(_spot - me.position); if d.length() < 1.0: _spot = null; return
		me.want = d.normalized() * clampf(d.length() * 0.3, 0.35, 0.7); return
	if absf(wrapf(atan2(to.x, to.y) - me.facing, -PI, PI)) > (0.35 if me.state == "turn" else 0.9): me.want = to.normalized() * 0.2 # faces him

func _open(far: float) -> Vector3:
	var from := _flat(me.position - other.position); from = from.normalized().rotated(randf_range(-0.45, 0.45)) * clampf(far + randf_range(-2.0, 2.0), 8.5, 13.0); var p := other.position + Vector3(from.x, 0, from.y)
	return Vector3(clampf(p.x, -44, 37), 0, clampf(p.z, -27, 27))
