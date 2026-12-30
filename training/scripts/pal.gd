class_name Pal extends RefCounted
## What a man does without a thumb to lead him: offers himself for a pass, takes it, looks up, and plays it back.
var me: Runner
var other: Runner
var _wait := 0.6
var _spot = null
var _had := false
var _high := false ## the last one came to him through the air
var _tried := false
var _showed := false
var _first := false ## he has already decided what to do with the ball that is coming

func _init(a: Runner, b: Runner) -> void: me = a; other = b

static func _flat(v: Vector3) -> Vector2: return Vector2(v.x, v.z)

func tick(dt: float, loose: Ball) -> void:
	if me.state == "warm": return
	var to := _flat(other.position - me.position); var tc := me.touch
	if me.ball and tc.mine():
		if not _had: _had = true; _tried = false; _showed = randf() > 0.25 + 0.25 * tc.style; _wait = randf_range(0.15, 0.7)
		if tc.asked != "" or me.state == "kick": me.want = Vector2.ZERO; return
		if tc.next != "" or me.state in ["step", "roll"]: return
		_wait -= dt; var off := absf(wrapf(atan2(to.x, to.y) - me.facing, -PI, PI))
		if off > 1.1 and tc.style == Touch.FLAIR and not _tried: # some do not bring it round: they just play it
			if _wait > 0.0: me.want = Vector2(sin(me.facing), cos(me.facing)) * 0.4; return
			_tried = true; if _waits() and to.length() > 6.0 and to.length() < 13.0 and other.state != "warm" and randf() < 0.6: me.want = Vector2.ZERO; tc.ask("side", randf_range(0.1, 0.4), other, true); return
		if off > 0.8: me.want = to.normalized() * 0.4; return # brings it round first
		me.want = Vector2.ZERO
		if not _showed and _wait > 0.0 and to.length() > 7.0: # some like to show what they can do first
			_showed = true; var side := randf(); me.want = Vector2(sin(me.facing), cos(me.facing)).rotated(0.0 if side < 0.5 else (1.3 if side < 0.75 else -1.3)) * 0.4; tc.trick(); return
		if _wait <= 0.0 and (to.length() > 8.0 or _wait < -3.0) and (_waits() or _wait < -4.0) and other.state != "warm": tc.ask("lob" if to.length() > 9.0 and randf() < (0.8 if _high else 0.3) else "side", randf_range(0.1, 0.5), other); _high = false # he answers a high ball with a high ball
		return
	if _had: # he has just passed it: now and then he moves to a new place
		_had = false; if to.length() < 8.5 or randf() < 0.25: _spot = _open(11.5)
	me.mind.still = 0.0 # no idling while they play
	me.want = Vector2.ZERO
	if tc.coming and tc.trap > -99 and not _first: _first = true; if randf() < 0.75 and _waits() and to.length() > 7.5: tc.ask("side", randf_range(0.1, 0.5), other) # knows already: controls it and plays it straight back
	if not tc.coming: _first = false
	elif tc.high: _high = true
	if me.ball or me.state == "kick": return
	if loose: # nobody has it: whoever is nearer goes
		var d := _flat(loose.spot + loose.vel * 0.5 - me.position); me.want = d.normalized() * clampf(d.length() * 0.35, 0.4, 0.9); return
	if other.touch.passed == me or other.touch.asked != "" and other.touch.to == me: _spot = null; _turn(to); return # it is coming: stand ready
	if _spot == null and (to.length() > 16.0 or to.length() < 8.0): _spot = _open(11.0)
	if _spot != null:
		var d := _flat(_spot - me.position); if d.length() < 1.0: _spot = null; return
		me.want = d.normalized() * clampf(d.length() * 0.3, 0.35, 0.7); return
	_turn(to)

## The other man stands and looks this way.
func _waits() -> bool: var d := _flat(me.position - other.position); return other.state in ["idle", "rest"] and other.pace < 0.3 and absf(wrapf(atan2(d.x, d.y) - other.facing, -PI, PI)) < 0.9

func _turn(to: Vector2) -> void: # faces him
	if absf(wrapf(atan2(to.x, to.y) - me.facing, -PI, PI)) > (0.35 if me.state == "turn" else 0.7): me.want = to.normalized() * 0.2

## A new place, off to one side: he does not turn his back on the game.
func _open(far: float) -> Vector3:
	var from := _flat(me.position - other.position); from = from.normalized().rotated(randf_range(0.35, 0.65) * (1.0 if randf() < 0.5 else -1.0)) * clampf(far + randf_range(-2.0, 2.0), 8.5, 13.0); var p := other.position + Vector3(from.x, 0, from.y)
	return Vector3(clampf(p.x, -44, 37), 0, clampf(p.z, -27, 27))
