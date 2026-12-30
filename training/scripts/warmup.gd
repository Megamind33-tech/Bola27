class_name Warmup extends Node3D
## A warm-up between cones: he jogs to the next cone, turns to face the sun, does one exercise there, and goes on.
const LIST := [["warm_jog", "Jog on the spot", 2], ["warm_arms", "Arm circles", 3], ["warm_twist", "Side twists", 1], ["warm_reach", "Reach up and bend", 0], ["warm_knees", "Knee to elbow", 1], ["warm_cross", "Cross toe touches", 0], ["warm_squat", "Squats", 0], ["warm_legs", "Leg swings", 1], ["warm_shuffle", "Side steps", 0], ["warm_jacks", "Star jumps", 3]]
var man: Runner
var on := false
var next := 0 ## the exercise he does next, or is doing
var spots := PackedVector3Array()
var _rest := 0.0
var _doing := false
var _cone := 0

func _ready() -> void:
	var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.95, 0.32, 0.05); mt.roughness = 0.6; var c := CylinderMesh.new(); c.bottom_radius = 0.1; c.top_radius = 0.018; c.height = 0.3; c.radial_segments = 14; c.rings = 1; c.material = mt; var f := BoxMesh.new(); f.size = Vector3(0.27, 0.02, 0.27); f.material = mt
	for p: Vector3 in [Vector3(8, 0, 3.5), Vector3(8, 0, -3.5), Vector3(16, 0, -3.5), Vector3(16, 0, 3.5)]:
		spots.append(p); var n := Node3D.new(); n.position = p; add_child(n)
		for m: Mesh in [c, f]: var i := MeshInstance3D.new(); i.mesh = m; i.position.y = 0.16 if m == c else 0.01; n.add_child(i)

func start(who: Runner) -> void:
	man = who; on = true; _doing = false; _rest = 0.0; var best := 1e9
	for i in spots.size(): if spots[i].distance_to(man.position) < best: best = spots[i].distance_to(man.position); _cone = i

func stop() -> void:
	on = false; _doing = false; if man.state == "warm": man.mind._go("idle", 0.7)

## What he is doing now, for the screen.
func title() -> String: return LIST[next][1] if on else ""

func skip() -> void:
	next = (next + 1) % LIST.size(); if _doing: man.mind.warm(LIST[next][0], LIST[next][2])

func tick(dt: float) -> void:
	if not on: return
	man.sprint = false; var mid := Vector3(12, 0, 0); var place := spots[_cone] + (mid - spots[_cone]).normalized() * 1.1 # a step inside the cone
	if _doing:
		man.want = Vector2.ZERO; if man.state == "warm": return
		_doing = false; next = (next + 1) % LIST.size(); _cone = (_cone + 1) % spots.size(); _rest = 0.7
	if _rest > 0.0: _rest -= dt; man.want = Vector2.ZERO; return
	var d := place - man.position; d.y = 0.0
	if d.length() > (0.9 if man.pace < 1.0 else 1.3) and man.state != "run_stop": man.want = Vector2(d.x, d.z).normalized() * clampf(d.length() * 0.3, 0.35, 0.75); return
	man.want = Vector2.ZERO
	if man.pace > 0.05 or man.state != "idle" and man.state != "rest": return
	var to := Vector3(0.35, 0, 1); var off := absf(wrapf(atan2(to.x, to.z) - man.facing, -PI, PI))
	if off > 0.9: man.want = Vector2(to.x, to.z).normalized() * 0.2; return # turns round on the spot
	_doing = true; man.mind.warm(LIST[next][0], LIST[next][2])
