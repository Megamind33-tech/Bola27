class_name Hero extends SubViewport
## One of the men as he is in the game, caught in the middle of a strike: the big figure of the first page. He is drawn once and then only shown.
const STRIKE := ["kick_hard", -0.12, 0.6]
var man: Runner
var ball := Ball.new()
var cam := Camera3D.new()
var _left := 0
var _at := 0.0
var _way := 0.0
var _drawn := 0
var key := ""

func _init() -> void:
	own_world_3d = true; transparent_bg = true; msaa_3d = Viewport.MSAA_4X; size = Vector2i(900, 1000); render_target_update_mode = SubViewport.UPDATE_DISABLED
func _ready() -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.80, 0.86, 1.0); e.ambient_light_energy = 0.42; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	for q in [[Vector3(-34, 42, 0), Color(1.0, 0.94, 0.86), 1.0, true], [Vector3(-14, -60, 0), Color(0.82, 0.90, 1.0), 0.28, false], [Vector3(-22, 160, 0), Color(1.0, 0.88, 0.76), 0.8, false]]:
		var l := DirectionalLight3D.new(); l.rotation_degrees = q[0]; l.light_color = q[1]; l.light_energy = q[2]; l.shadow_enabled = q[3]; l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; l.directional_shadow_max_distance = 8.0; l.shadow_blur = 2.0; l.shadow_opacity = 0.7; add_child(l)
	cam.fov = 19.0; add_child(cam); cam.current = true; add_child(ball)
	for q in Ground.KITS: if not Looks.KITS.has(q): Looks.KITS[q] = Ground.KITS[q]

## how: the recording, seconds from the touch, which way he stands to us.
func pose(club: Club, i: int, kit: Dictionary, how := STRIKE) -> void:
	var k: int = club.plays[i]; var can := club.can(k); show_(club, i, k, can if can.size() > 4 or i == 0 and can.size() > 3 else [80, 80, 80, 80, 80], kit, how)
## Any man: in which place, whose face, what he can do.
func show_(club: Club, i: int, k: int, can: Array, kit: Dictionary, how := STRIKE, like := {}) -> void:
	var now := "%s %s %s %s %s" % [i, k, kit, club.worn, how]
	if now == key and _left == 0: return
	key = now
	if man and (man.looks == "keeper1") != (i == 0): remove_child(man); man.queue_free(); man = null
	if man == null: man = Runner.new(); man.face = k; man.number = Club.NUMBER[i]; man.looks = "keeper1" if i == 0 else "home"; add_child(man)
	club.wear(man, i, k, can, kit, like); var c: Dictionary = Mover.clips[how[0]]; man.mind._enter(how[0], float(c.get("hit", 0.3)) + how[1] - 2.0 / 60, 0.0)
	_at = man.mind.t + 1.0 / 60; _way = how[2]; var at := man.mind.t
	for n in 24: man.mind.t = at + maxi(n - 22, 0) / 60.0; man.mind.pos = Vector3.ZERO; man.mind.facing = how[2]; man.position = Vector3.ZERO; man.rotation.y = how[2]; man.step(1.0 / 60)
	ball.visible = "kick" in how[0]; man.see(0); man.position = Vector3.ZERO; man.rotation.y = how[2]; _left = 14; render_target_update_mode = SubViewport.UPDATE_ALWAYS # the name on his chest is itself drawn first, that takes some pictures

func _process(_dt: float) -> void:
	if _left == 0 or Engine.get_frames_drawn() == _drawn: return # only pictures that were really drawn count
	man.mind.t = _at; man.mind.pos = Vector3.ZERO; man.mind.facing = _way; man.step(1.0 / 60); man.position = Vector3.ZERO; man.rotation.y = _way; _drawn = Engine.get_frames_drawn(); _left -= 1; var t := man.skel.global_transform; var toe := t * man.skel.get_bone_global_pose(man.skel.find_bone("Bip01 L Toe0")).origin; var hip := t * man.skel.get_bone_global_pose(man.skel.find_bone("Bip01 Pelvis")).origin; var y := man.rotation.y
	ball.position = toe + Vector3(sin(y), 0, cos(y)) * 0.02 - Vector3(cos(y), 0, -sin(y)) * 0.30; ball.position.y = Ball.R; cam.look_at_from_position(Vector3(hip.x + 0.10, 1.25, 6.0), Vector3(hip.x + 0.10, 0.90, hip.z))
	for m in man.skel.find_children("*", "MeshInstance3D", true, false): m.material_overlay = null; if m.name == "Shade": m.visible = false # his shadow would lie on nothing
	if _left == 0: render_target_update_mode = SubViewport.UPDATE_DISABLED
