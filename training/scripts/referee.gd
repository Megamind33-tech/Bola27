class_name Referee extends RefCounted
## The man in black: keeps up with the ball without getting in its way, comes to where a foul was, and shows the card.
var game
var man: Runner
var card := MeshInstance3D.new()
var who: Runner ## who is being booked
var red := false
var _t := 0.0
var _up := 0.0
var _side := 1.0
var _walks := false

func _init(g) -> void:
	game = g; man = Runner.new(); man.light = true; man.face = 22; man.looks = "referee"; man._off_beat = true; g.add_child(man); g.sounds.hear(man); man.watch = g.ball
	var q := BoxMesh.new(); q.size = Vector3(0.075, 0.105, 0.004); card.mesh = q; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; card.material_override = m; card.visible = false; g.add_child(card); man.skel.skeleton_updated.connect(_in_hand)
## Only once his arm has been put where it goes is it known where his fingers are.
func _in_hand() -> void:
	if card.visible: var t := man.skel.global_transform; var a := t * man.skel.get_bone_global_pose(man.skel.find_bone("Bip01 R Hand")).origin; var b := t * man.skel.get_bone_global_pose(man.skel.find_bone("Bip01 R Finger2")).origin; card.global_position = b + (b - a).normalized() * 0.09

func place(p: Vector3) -> void: man.pace = 0.0; man.want = Vector2.ZERO; man.sprint = false; man.position = p; man.facing = atan2(-p.x, -p.z); man.mind._go("idle", 0.2)
func book(r: Runner, off: bool) -> void: who = r; red = off; r.meets = man; man.meets = r; _t = 0.0; _up = 0.0; (card.material_override as StandardMaterial3D).albedo_color = Color(0.85, 0.05, 0.04) if off else Color(0.98, 0.83, 0.04)
func busy() -> bool: return who != null
func showing() -> bool: return who != null and _up > 0.0

func tick(dt: float) -> void:
	var at := _place(); var eyes: Vector3 = game.ball.spot
	if who:
		_t += dt; eyes = who.position; var to := man.position - who.position; to.y = 0.0; at = who.position + to.normalized() * 1.7
		if _up > 0.0 or to.length() < 3.0 and man.pace < 1.0 and _sees(eyes) < 0.5 and who.state in Match.READY or _t > 7.0: _up += dt; at = man.position
		if _up > 2.4: who.meets = null; man.meets = null; who = null; game.shown()
	var arm := who != null and _up > 0.25 and _up < 2.1; man.grab.REACH = 150.0 if arm else 44.0; man.grab.hands = [0.0, 1.0 if arm else 0.0]
	var f := Vector3(sin(man.facing), 0, cos(man.facing)); var right := f.cross(Vector3.UP)
	if arm: man.grab.at = man.position + right * 0.22 + f * 0.16 + Vector3.UP * 2.22
	card.visible = who != null and _up > 0.45 and _up < 2.1
	if card.visible: card.rotation.y = man.facing
	var d := Vector2(at.x - man.position.x, at.z - man.position.z); var l := d.length(); man.want = Vector2.ZERO; man.sprint = false
	if _walks and l < 0.8: _walks = false
	elif not _walks and l > (0.6 if who else 2.5): _walks = true
	if _walks: man.want = d / l * clampf(0.25 + l * 0.07, 0.3, 1.0); man.sprint = l > 14.0
	elif _sees(eyes) > (0.3 if man.state == "turn" else 0.6): man.want = Vector2(eyes.x - man.position.x, eyes.z - man.position.z).normalized() * 0.2
	man.easy = game.ball.spot.distance_squared_to(man.position) > 60.0 and who == null; man.step(dt)

func _sees(p: Vector3) -> float: return absf(wrapf(atan2(p.x - man.position.x, p.z - man.position.z) - man.facing, -PI, PI))

## Behind the play and to one side of it, never on the line of a pass.
func _place() -> Vector3:
	var b: Vector3 = game.ball.spot; var way: float = game.sides[maxi(game.last, 0)].dir
	if game._set.get("kind", "") in ["free", "penalty"]: return Vector3(clampf(b.x + way * (3.0 if game._set.kind == "free" else 1.0), -48.0, 48.0), 0, b.z + (8.0 if b.z < 0.0 else -8.0))
	if game._set.get("kind", "") == "corner": return Vector3(signf(b.x) * 37.0, 0, -signf(b.z) * 6.0)
	if absf(b.z) > 5.0: _side = -signf(b.z)
	var p := Vector3(clampf(b.x * 0.86 - way * 8.0, -38.0, 38.0), 0, clampf(b.z * 0.6 + _side * 9.0, -24.0, 24.0)); var o := p - b; o.y = 0.0
	return p if o.length() > 7.0 else b + o.normalized() * 7.0
