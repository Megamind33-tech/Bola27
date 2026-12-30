extends Node3D
## One footballer (Microsoft Rocketbox body, MIT) moved by recorded walking, jogging, sprinting and kicking.
const Talent := preload("res://scripts/talent.gd")
const Reel := preload("res://scripts/reel.gd")
const Gear := preload("res://scripts/gear.gd")
const Faces := preload("res://scripts/faces.gd")
const DIR := "res://assets/athlete/"
static var info: Dictionary
static var gaits: Dictionary    ## one stride pair each of different real runners, art/gaits.py
static var _steps: PackedFloat32Array
const Fixture := preload("res://scripts/fixture.gd")
const SIZE := 0.965            ## art/limbs.py gave him longer legs; this keeps his height
static var _mats := {}
var body: Skeleton3D
var shade: MeshInstance3D
var tree: AnimationTree
var _rig: Node3D
var _act: AnimationNodeAnimation
var _head: MeshInstance3D
var _face := 0
var _cut := false              ## skin fade instead of the head's own hairstyle
var _groomed := false
var _extra: Array[MeshInstance3D] = []
var _parts: Array[MeshInstance3D] = []

func _init() -> void:
	if info.is_empty(): info = (load(DIR + "athlete.json") as JSON).data; gaits = (load(DIR + "gaits.json") as JSON).data; _steps = FileAccess.get_file_as_bytes(DIR + "gaits.bin").to_float32_array()
	_rig = (load(DIR + "athlete.glb") as PackedScene).instantiate(); add_child(_rig)
	var anim: AnimationPlayer = _rig.find_children("*", "AnimationPlayer", true, false)[0]; body = _rig.find_children("*", "Skeleton3D", true, false)[0]
	for m: MeshInstance3D in _rig.find_children("*", "MeshInstance3D", true, false):
		m.extra_cull_margin = 1.0; m.layers = 2; _parts.append(m)
		if m.name == "Shade": shade = m
	for n in ["walk", "jog", "run", "idle", "idle2"]: anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	_join_fingers(); _motion(anim); Reel.ready(body)

## idle <-> (walk, jog, sprint matched step for step), then kick, stop or celebration on top.
func _motion(anim: AnimationPlayer) -> void:
	var b := AnimationNodeBlendTree.new(); var clip := func(n: String) -> AnimationNodeAnimation:
		var a := AnimationNodeAnimation.new(); a.animation = n; return a
	var space := AnimationNodeBlendSpace1D.new(); space.min_space = 0.0; space.max_space = 9.0; space.sync = true
	for n in ["walk", "jog", "run"]: space.add_blend_point(clip.call(n), info.stride[n].stride / info.stride[n].time, -1, n)
	b.add_node("gait", space); b.add_node("gait_at", AnimationNodeTimeSeek.new()); b.add_node("idle", clip.call("idle")); b.add_node("idle_at", AnimationNodeTimeSeek.new()); b.add_node("going", AnimationNodeBlend2.new())
	_act = clip.call("kick"); b.add_node("act", _act); b.add_node("act_at", AnimationNodeTimeSeek.new()); b.add_node("acting", AnimationNodeBlend2.new())
	b.connect_node("gait_at", 0, "gait"); b.connect_node("idle_at", 0, "idle"); b.connect_node("going", 0, "idle_at"); b.connect_node("going", 1, "gait_at")
	b.connect_node("act_at", 0, "act"); b.connect_node("acting", 0, "going"); b.connect_node("acting", 1, "act_at"); b.connect_node("output", 0, "acting")
	tree = AnimationTree.new(); tree.tree_root = b; tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; anim.get_parent().add_child(tree); tree.anim_player = tree.get_path_to(anim); tree.root_node = NodePath(".."); tree.active = true

var side := 0                  ## 0 home, attacking +x; 1 away
var slot := 0                  ## 0 is the goalkeeper
var pname := ""
var number := 0
var stamina := 1.0
var can := {}                  ## abilities 0..100, see talent.gd
var style := ""
const FACES := [[3, 4, 1, 0, 7, 5, 2, 9, 4, 8, 6], [8, 6, 0, 10, 5, 4, 11, 3, 9, 7, 2]]
const DARKER := {8: 0.86} ## second use of a face gets its own skin tone
const FADED := [[3, 6, 8, 9], [1, 3, 4, 7, 8, 9]] ## slots with the fade, so no two teammates sharing a face share a haircut
const BOOTS := [Vector3(1.0, .28, .05), Vector3(.10, .10, .11), Vector3(.92, .94, .96), Vector3(.10, .42, .92), Vector3(.82, .95, .10)]
const MARKS := [Vector3(.93, .94, .92), Vector3(.93, .94, .95), Vector3(.02, .02, .025), Vector3(.93, .92, .90)]

## The kits: main, second, trim, sleeve, shorts, side stripe, pattern (see kit.gdshader). 0 home, 1 away, 2 and 3 the keepers, 4 referee, 5 and 6 warm-up bibs.
const SOCKS := [["#ffffff", "#04603f", 1.0], ["#16265e", "#ffffff", 0.0], ["#d9a210", "#1d1d20", 0.0], ["#a02038", "#ffffff", 0.0], ["#101116", "#57b0d2", 0.0], ["#ffffff", "#04603f", 1.0], ["#16265e", "#ffffff", 0.0]] ## sock, trim, bands
const GLOVES := [["#f4f6f4", "#1d1d20"], ["#d4f02a", "#16181c"]]
static func _legs(k: int) -> Dictionary: return {sock = Color(SOCKS[k][0]), sock_trim = Color(SOCKS[k][1]), rings = SOCKS[k][2]}
const KITS := [["#04603f", "#ffffff", "#ee6a1c", "#04603f", "#04603f", "#ffffff", 0], ["#16265e", "#16265e", "#ffffff", "#16265e", "#ffffff", "#16265e", 6], ["#d9a210", "#d9a210", "#1d1d20", "#d9a210", "#1d1d20", "#d9a210", 5], ["#a02038", "#a02038", "#ffffff", "#a02038", "#1a1820", "#a02038", 5], ["#57b0d2", "#57b0d2", "#101116", "#57b0d2", "#101116", "#101116", 5], ["#e6581a", "#e6581a", "#ffffff", "#04603f", "#04603f", "#ffffff", 5], ["#bdd622", "#bdd622", "#ffffff", "#16265e", "#ffffff", "#16265e", 5]]
## The referees wear what neither side wears (Law 5): light blue, black, or yellow, whichever is furthest from both.
static var ref_kit: Array = KITS[4]
static func choose_referee(worn: Array) -> void:
	var best := -1.0
	for c: Array in [["#57b0d2", "#1a1b20"], ["#1b1c22", "#1b1c22"], ["#dfe04a", "#1a1b20"], ["#d9486b", "#1a1b20"], ["#3f9d57", "#1a1b20"], ["#e8772e", "#1a1b20"], ["#7a4fb0", "#1a1b20"]]:
		var a := Color(c[0]); var near := 9.0
		for w: Color in worn: near = minf(near, Vector3(a.r - w.r, a.g - w.g, a.b - w.b).length())
		if c[0] == "#57b0d2": near += 0.12
		if near > best: best = near; ref_kit = KITS[4].duplicate(); ref_kit[0] = c[0]; ref_kit[1] = c[0]; ref_kit[3] = c[0]; ref_kit[4] = c[1]
## Which head a look wears. The scans with the afro (5) and the locks (1, 13) read as a second head sitting on the first, so those men have the fade.
static func wears(m: Dictionary) -> int:
	var v := int(m.look[0]); return v if not v in [1, 5, 13] else 17 if v == 5 or absi(hash(m.get("name", ""))) % 2 else 16
static func _kit(key: String, k: int, seed_: float, more := {}) -> ShaderMaterial:
	var c: Array = KITS[k] if k != 4 else ref_kit; var p := {folds_tex = _tex("kit_nor.png"), knit_tex = _tex("knit.png"), main = Color(c[0]), second = Color(c[1]), trim = Color(c[2]), sleeve = Color(c[3]), shorts = Color(c[4]), shorts_side = Color(c[5]), pattern = c[6], weave = [2, 3, 1, 1, 0, 0, 0][k], seed = seed_}; p.merge(more); return _mat(key, "kit", p)
static func _tex(n: String) -> Texture2D: return load(DIR + n)
static func _mat(key: String, shader: String, p: Dictionary) -> ShaderMaterial:
	if not _mats.has(key):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/" + shader + ".gdshader")
		for k in p: m.set_shader_parameter(k, p[k])
		_mats[key] = m
	return _mats[key]

## The referee and his two assistants wear their own kit and no number.
func dress_official(i: int) -> void:
	slot = 1 + i; side = 2; var face: int = [7, 2, 10][i]; var tone: Array = info.tones[face]; _face = face; _cut = false; scale = Vector3(0.98, 0.985 + i * 0.01, 0.98) * SIZE; calm_ = 1.0
	for m in _parts.duplicate():
		var name_ := String(m.name)
		if name_ == "Body": m.material_override = _mat("ref%d" % i, "athlete", {albedo_tex = _tex("body_4.jpg"), normal_tex = _tex("body_nor.jpg"), mask_tex = _tex("body_mask.png"), cloth_tex = _tex("cloth.png"), skin_tex = _tex("skin.png"), seed = 0.21 + i * 0.3, tone = Vector3(tone[0], tone[1], tone[2]), boot = BOOTS[1]}.merged(_legs(4)))
		elif name_ == "Kit": m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.material_override = _kit("rk%d" % i, 4, 0.21 + i * 0.3)
		elif name_ == "Head%d" % face: _head = m; _look("cut", 0.0); m.material_override = _mat("hr%d" % face, "face", {albedo_tex = _tex("head_%d.jpg" % face), normal_tex = _tex("head_%d_nor.jpg" % face), hair_tex = _tex("hair_%d.png" % face), skin_tex = _tex("skin.png"), deep = 1.0, cropped = 0.0, bare_tex = _tex("bare_%d.png" % face), dye = _dye()})
		elif name_ == "Lock%d" % face: m.material_override = _mat("l%d" % face, "lock", {albedo_tex = _tex("lock_%d.png" % face)})
		elif name_ != "Shade": _parts.erase(m); m.free()
	if _full(): _grow(); _flat(false)
	_clock = i * 3.1

## A substitute: training bib over his club's kit.
func dress_sub(s: int, i: int) -> void:
	slot = 1 + i; side = s; var face: int = [[10, 2, 7, 9, 8, 4], [0, 11, 4, 8, 3, 6]][s][i % 6]; var tone: Array = info.tones[face]; _face = face; _cut = false; var k := 0.97 + fmod(i * 0.618 + s * 0.4, 1.0) * 0.06; scale = Vector3(k, k, k) * SIZE; _own_gait(i * 5 + s * 3)
	for m in _parts.duplicate():
		var name_ := String(m.name)
		if name_ == "Body": m.material_override = _mat("sub%d_%d" % [s, i], "athlete", {albedo_tex = _tex("body_%d.jpg" % (5 + s)), normal_tex = _tex("body_nor.jpg"), mask_tex = _tex("body_mask.png"), cloth_tex = _tex("cloth.png"), skin_tex = _tex("skin.png"), seed = fmod(0.13 + i * 0.3, 1.0), tone = Vector3(tone[0], tone[1], tone[2]), boot = BOOTS[(i + s * 2) % 5]}.merged(_legs(5 + s)))
		elif name_ == "Kit": m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.material_override = _kit("sk%d_%d" % [s, i], 5 + s, fmod(0.13 + i * 0.3, 1.0))
		elif name_ == "Head%d" % face: _head = m; _look("cut", 0.0); m.material_override = _mat("hr%d" % face, "face", {albedo_tex = _tex("head_%d.jpg" % face), normal_tex = _tex("head_%d_nor.jpg" % face), hair_tex = _tex("hair_%d.png" % face), skin_tex = _tex("skin.png"), deep = 1.0, cropped = 0.0, bare_tex = _tex("bare_%d.png" % face), dye = _dye()})
		elif name_ == "Lock%d" % face: m.material_override = _mat("l%d" % face, "lock", {albedo_tex = _tex("lock_%d.png" % face)})
		elif name_ != "Shade": _parts.erase(m); m.free()
	_clock = i * 2.3; _idle = i * 1.1; phase = fmod(i * 0.37, 1.0)
	if _full(): _grow(); _flat(false)
	if (slot + side) % 3 == 0: calm_ = 1.0; _ready_ = 0.0 # his ready stance is the restless one, on his toes for the ball: waiting by the line he just stands

## The right fist turned so its knuckles point along `f` and its thumb side along `t` (his own space); `w` 0..1.
func _fist_to(f: Vector3, t: Vector3, w: float) -> void:
	var f0: Vector3 = Gear.knuckles(); var t0: Vector3 = Gear.thumb(); t0 = (t0 - f0 * t0.dot(f0)).normalized(); f = f.normalized(); t = (t - f * t.dot(f)).normalized()
	var turn := Basis(f, t, f.cross(t)) * Basis(f0, t0, f0.cross(t0)).transposed(); var fore := body.get_bone_global_pose(11).basis.get_rotation_quaternion()
	body.set_bone_pose_rotation(12, body.get_bone_pose_rotation(12).slerp((fore.inverse() * turn.get_rotation_quaternion()).normalized(), w))

## Right hand to the lips with the whistle, `w` 0..1: elbow low in front of the ribs, forearm up, fist under the nose with the thumb side up.
func to_lips(w: float, grip_at: Vector3) -> void:
	if w <= 0.01: return
	var lips := body.get_bone_global_pose(4) * Vector3(0, -0.002, 0.120); var chest := body.get_bone_global_pose(9).basis.get_rotation_quaternion(); var own_ := body.get_bone_global_pose(2).basis
	body.set_bone_pose_rotation(10, body.get_bone_pose_rotation(10).slerp((_arc(_rest(11), chest.inverse() * (own_ * Vector3(-0.34, -0.86, 0.30)))).normalized(), w))
	var from := body.get_bone_global_pose(12).origin
	for k in 4:
		var d := (body.get_bone_global_pose(12).origin - body.get_bone_global_pose(11).origin).normalized(); _fist_to(d * 0.95 + own_.x * 0.40, own_.y * 0.25 - own_.z * 0.95, w)
		_limb(10, from.lerp(lips - body.get_bone_global_pose(12).basis * grip_at, w))

## The assistant's flag, as in photographs of real ones: arm hanging, wrist tilted so the stick runs on towards the grass; `up` 1 lifts it over his
## head. The wrist only tilts towards the little finger, as a wrist can; the arm turns as one piece, so nothing is wrung.
func carry_flag(up: float) -> void:
	var own_ := Basis(body.get_bone_global_pose(2).basis.get_rotation_quaternion().slerp(Quaternion.IDENTITY, 0.6)); var s_ := clampf((own_.inverse() * (body.get_bone_global_pose(11).origin - body.get_bone_global_pose(10).origin).normalized()).z, -0.6, 0.6) * 0.45
	var low := Vector3(-0.24, -1.0, -0.14 + s_).normalized(); var low2 := Vector3(-0.08, -1.0, -0.06 + s_ * 1.2).normalized(); var out := Vector3(-1.0, 0.0, 0.10).normalized()
	var way := func(from: Vector3, to: Vector3) -> Vector3: return (from.slerp(out, up * 2.0) if up < 0.5 else out.slerp(to, up * 2.0 - 1.0)) # up through the side, never through his face
	var a: Vector3 = way.call(low, Vector3(-0.20, 1.0, -0.04).normalized()); var b: Vector3 = way.call(low2, Vector3(0.10, 1.0, -0.16).normalized())
	body.set_bone_pose_rotation(9, body.get_bone_pose_rotation(9) * Quaternion(Vector3.BACK, -0.30 * smoothstep(0.4, 1.0, up))) # the shoulder goes up with the arm
	var c := body.get_bone_global_pose(9).basis.get_rotation_quaternion(); var roll := Quaternion(_rest(11).normalized(), _roll * up)
	var q1 := (_arc(_rest(11), c.inverse() * (own_ * a)) * roll).normalized(); body.set_bone_pose_rotation(10, q1); var c2 := (c * q1).normalized(); body.set_bone_pose_rotation(11, _arc(_rest(12), c2.inverse() * (own_ * b)))
	body.set_bone_pose_rotation(12, Quaternion(Gear.thumb().cross(Gear.knuckles()).normalized(), lerpf(0.42, 0.62, up)))
const _roll := 0.6

## The card held straight up beside his head, `w` 0..1, out of whatever the arm was doing.
func raise_card(w: float) -> void:
	if w <= 0.01: return
	var was: Array[Quaternion] = []
	for b in [9, 10, 11, 12]: was.append(body.get_bone_pose_rotation(b))
	carry_flag(w); var k := smoothstep(0.0, 0.3, w)
	for i in 4: body.set_bone_pose_rotation(9 + i, was[i].slerp(body.get_bone_pose_rotation(9 + i), k))

## Something in his right hand: a flag or a card.
func give(m: Mesh, at: Vector3, turn: Vector3) -> MeshInstance3D:
	var h := BoneAttachment3D.new(); h.bone_name = "hand_R"; body.add_child(h); var x := MeshInstance3D.new(); x.mesh = m; x.position = at; x.rotation = turn; x.layers = 2; h.add_child(x); return x

func dress(s: int, i: int, n: String, num: int) -> void:
	side = s; slot = i; pname = n; number = num; Talent.give(self); var keeper := i == 0; var face: int = FACES[s][i]; var kit := s + 2 if keeper else s; var tone: Array = info.tones[face]; var deep := 0.82 if i > 7 else 1.0
	var tall := 1.05 if keeper else 0.965 + fmod(i * 0.618 + s * 0.3, 1.0) * 0.075; var wide := tall * (0.97 + fmod(i * 0.377 + s * 0.21, 1.0) * 0.08); scale = Vector3(wide, tall, wide) * SIZE; _own_gait(i * 5 + s * 7 + num)
	_face = face; _cut = i in FADED[s]
	for m in _parts.duplicate():
		var name_ := String(m.name)
		if name_ == "Body": m.material_override = _mat("b%d_%d" % [s, i], "athlete", {albedo_tex = _tex("body_%d.jpg" % kit), normal_tex = _tex("body_nor.jpg"), mask_tex = _tex("body_mask.png"), cloth_tex = _tex("cloth.png"), skin_tex = _tex("skin.png"), seed = fmod(i * 0.377 + s * 0.5, 1.0), mark_tex = _tex("mark_%d_%d.png" % [s, i]), mark_colour = MARKS[kit], tone = Vector3(tone[0], tone[1], tone[2]) * deep, boot = BOOTS[(i * 3 + s) % 5]}.merged(_legs(kit)).merged({gloved = float(keeper), glove = Color(GLOVES[s][0]), glove_trim = Color(GLOVES[s][1])}))
		elif name_ == "Kit": m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.material_override = _kit("k%d_%d" % [s, i], kit, fmod(i * 0.377 + s * 0.5, 1.0), {mark_tex = _tex("mark_%d_%d.png" % [s, i]), mark_colour = MARKS[kit], front_tex = _tex("front_%d.png" % kit), reach = 0.672 if keeper else 9.0})
		elif name_ == "Long" and keeper: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.material_override = _kit("w%d" % s, kit, 0.3)
		elif name_ == "Head%d" % face: _head = m; _look("cut", float(_cut)); m.material_override = _mat("h%d_%d" % [face, i], "face", {albedo_tex = _tex("head_%d.jpg" % face), normal_tex = _tex("head_%d_nor.jpg" % face), hair_tex = _tex(("fade_%d.png" if _cut else "hair_%d.png") % face), skin_tex = _tex("skin.png"), deep = deep, cropped = float(_cut), bare_tex = _tex("bare_%d.png" % face), dye = _dye()})
		elif name_ == "Lock%d" % face and not _cut: m.material_override = _mat("l%d" % face, "lock", {albedo_tex = _tex("lock_%d.png" % face)})
		elif name_ != "Shade": _parts.erase(m); m.free()
	_idle = fmod(i * 1.7 + s * 0.9, 1.0) * 10.0; _clock = _idle; _clip = (i * 3 + s) % CALM.size()
	_way = Vector3(sin(i * 2.4 + s) * 0.05, sin(i * 4.1 + s) * 0.06, sin(i * 1.3 + s * 2.0) * 0.02)

## His own frame. The cross-section of every limb and of the trunk is his: strong men are thick in the chest, shoulders and arms, quick men in the thigh, some carry it at the waist,
## some have thin shins. It is done in the skin (where the mesh hangs on each bone), so body, shirt, sleeves and shadow change together and no joint inherits it.
var _waist := 1.0
var _deep_chest := 1.0
func _build_him(h: int, strong: float, quick: float, tall: float, keeper: bool) -> void:
	var u := func(n: int) -> float: return float(absi(hash(h * 31 + n * 977)) % 1000) / 500.0 - 1.0 # -1..1, always the same for him
	var b := clampf((strong - 62.0) / 22.0, -1.0, 1.0); var q := clampf((quick - 68.0) / 20.0, -1.0, 1.0); var lank := clampf((tall - 1.0) / 0.06, -1.0, 1.0)
	_deep_chest = 1.0 + 0.075 * b - 0.03 * lank + 0.040 * u.call(1); _waist = 1.0 + 0.045 * b - 0.03 * q + 0.060 * u.call(2); var hips: float = lerpf(1.0, _waist, 0.5) + 0.015 * q + 0.02 * u.call(3)
	var arm: float = 1.0 + 0.15 * b - 0.06 * lank + 0.07 * u.call(4); var fore: float = 0.91 + 0.06 * b + 0.05 * u.call(5); var thigh: float = 1.0 + 0.06 * b + 0.07 * q - 0.05 * lank + 0.05 * u.call(6); var shin: float = 0.98 + 0.04 * b - 0.04 * lank + 0.09 * u.call(7)
	var k := {0: hips, 1: _waist, 2: _deep_chest, 3: 1.0 + 0.035 * b, 5: 1.0 + 0.04 * b, 6: arm, 7: fore, 8: 0.96, 13: thigh, 14: shin}
	if keeper: k[7] = lerpf(fore, 1.0, 0.5); k[8] = 1.0
	for i: int in [5, 6, 7, 8]: k[i + 4] = k[i]
	for i: int in [13, 14]: k[i + 4] = k[i]
	var old: Skin = _parts[0].skin; var skin := Skin.new()
	for i in old.get_bind_count():
		var n := old.get_bind_name(i); var at := body.find_bone(n); var pose := old.get_bind_pose(i); var g: float = k.get(at, 1.0)
		if g != 1.0:
			var along := Vector3.UP if at in [0, 1, 2, 3] else body.get_bone_rest(at + 1).origin.normalized() if at != 8 and at != 12 else body.get_bone_rest(at).origin.normalized(); var cut := Basis.IDENTITY
			for c in 3: var e := Vector3.ZERO; e[c] = 1.0; cut[c] = e * g + along * (along[c] * (1.0 - g))
			pose = Transform3D(cut, Vector3.ZERO) * pose
		if at >= 21: # a finger goes with the scaling of its hand
			var wrist_ := 8 if n.ends_with("L") else 12; var along := body.get_bone_rest(wrist_).origin.normalized(); var e_ := Basis.from_scale(Vector3.ONE * float(k.get(wrist_, 1.0))); var g_: float = k.get(wrist_, 1.0)
			for c in 3: var e := Vector3.ZERO; e[c] = 1.0; e_[c] = e * g_ + along * (along[c] * (1.0 - g_))
			var first := (at - 21) % 2 == 0; var root := at if first else at - 1; var from := _finger_rest[root - 21]; var knuckle := Transform3D(from.basis, e_ * from.origin); var mine := _finger_rest[at - 21] if first else from * _finger_rest[at - 21]; var here := Transform3D(mine.basis, e_ * mine.origin)
			body.set_bone_rest(at, knuckle if first else knuckle.affine_inverse() * here); body.set_bone_pose_position(at, body.get_bone_rest(at).origin)
			skin.add_named_bind(n, here.affine_inverse() * Transform3D(e_, Vector3.ZERO) * _hand_bind(old, wrist_)); continue
		skin.add_named_bind(n, pose)
	for m in _parts: m.skin = skin
	var broad: float = 1.0 + 0.06 * b + 0.045 * u.call(8); for i: int in [6, 10]: body.set_bone_pose_position(i, body.get_bone_rest(i).origin * Vector3(broad, 1.0, 1.0))

## Fingers. The file keeps their joints after the legs so that the first 21 bones are the engine's; here they are put on the hands.
## Two joints in each finger and thumb; x is the axis each closes about.
static var _finger_rest: Array[Transform3D] = [] ## knuckles from the wrist, middle joints from the knuckle, for a hand of the file's own size
func _join_fingers() -> void:
	if body.get_bone_count() < 41: return
	var fill := _finger_rest.is_empty()
	for i in range(21, 41):
		var on := (8 if body.get_bone_name(i).ends_with("L") else 12) if (i - 21) % 2 == 0 else i - 1
		if fill:
			var whole := body.get_bone_rest(0) * body.get_bone_rest(i)
			if on > 20: _finger_rest.append((body.get_bone_global_rest(8 if i < 31 else 12) * _finger_rest[i - 22]).affine_inverse() * whole)
			else: _finger_rest.append(body.get_bone_global_rest(on).affine_inverse() * whole)
	for i in range(21, 41):
		var on := (8 if i < 31 else 12) if (i - 21) % 2 == 0 else i - 1
		body.set_bone_parent(i, on); body.set_bone_rest(i, _finger_rest[i - 21]); body.reset_bone_pose(i)
func _hand_bind(old: Skin, h: int) -> Transform3D:
	for i in old.get_bind_count(): if old.get_bind_name(i) == body.get_bone_name(h): return old.get_bind_pose(i)
	return Transform3D.IDENTITY

## How each hand is held: 0 as it hangs, 1 a fist, -1 flat and spread. Nobody runs with a hand made of wood: the fingers close as the arm comes
## through, open as it goes back, and fall half shut when he stands. The little finger leads and the first finger lags.
var _curl := Vector2.ZERO
var _curled := Vector2(9, 9)
var _shut := false              ## his right hand is closed on a flag or a whistle, see gear.gd
const LAG := [0.72, 0.90, 1.0, 1.08, 0.55]
func _hands(dt: float) -> void:
	if _finger_rest.is_empty(): return
	var run := smoothstep(1.5, 6.0, pace); var own := sin(float(number) * 2.4 + slot) * 0.12
	for s in 2:
		var swing := sin(phase * TAU + s * PI); var want := lerpf(0.10 + 0.10 * sin(_idle * 0.55 + s * 1.9 + slot), 0.52 + 0.14 * swing, run) + own
		if holding or throwing > 0.0 or _hug > 0.5: want = -0.62
		elif busy and slot == 0: want = -0.95
		elif slot == 0 and side < 2 and _ready_ > 0.4 and pace < 3.0: want = -0.55
		elif busy: want = 0.30 + own if s == 0 else -0.25 + own # the arm that balances a kick is open
		elif cheering: want = 1.0 if (number + s) % 3 else -0.6
		elif _mix > 0.6 and body.get_bone_pose_position(0).y < 0.6: want = -0.8 # he puts his hands down flat
		_curl[s] = want if dt <= 0.0 else lerpf(_curl[s], want, 1.0 - exp(-11.0 * dt))
		if absf(_curl[s] - _curled[s]) < 0.03 or s == 1 and _shut: continue
		_curled[s] = _curl[s]; var c := _curl[s]
		for f in 5:
			var b := 21 + s * 10 + f * 2; var k: float = LAG[f]; var bend := Vector2(c * 0.85, c * 0.95) if c > 0.0 else Vector2(c * 0.10, c * 0.80); var spread := 0.0 if c > 0.0 or f == 4 else c * (float(f) - 1.4) * 0.11 * (1.0 if s == 0 else -1.0)
			if f == 4: bend = Vector2(c * 0.45, c * 0.70) if c > 0.0 else Vector2(c * 0.30, 0.0)
			body.set_bone_pose_rotation(b, _finger_rest[b - 21].basis.get_rotation_quaternion() * Quaternion(Vector3.BACK, spread) * Quaternion(Vector3.RIGHT, bend.x * k)); body.set_bone_pose_rotation(b + 1, _finger_rest[b - 20].basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, bend.y * k))

## The men who were recorded run low. A footballer runs tall: the standing knee gives fifteen to twenty degrees and no more, so the hips come up and the legs reach.
var _tall := 0.0
func _run_tall(dt := 0.016) -> void:
	var w := smoothstep(1.4, 2.8, _gait) * _going * (1.0 - smoothstep(0.0, 1.0, _acting)) * (0.4 if _back else 1.0); var up := 0.030
	for t in [13, 17]: # the hips ride on the leg that carries him: it gives a little under his weight, it does not squat
		var hip := body.get_bone_global_pose(t).origin; var knee := body.get_bone_global_pose(t + 1).origin; var foot := body.get_bone_global_pose(t + 2).origin
		var bears := 1.0 - smoothstep(0.10, 0.17, foot.y); var whole := (hip.distance_to(knee) + knee.distance_to(foot)) * 0.984; var flat_ := Vector2(hip.x - foot.x, hip.z - foot.z).length_squared()
		up = maxf(up, (sqrt(maxf(whole * whole - flat_, 0.01)) - (hip.y - foot.y)) * bears * 0.85)
	_tall = lerpf(_tall, clampf(up, 0.0, 0.085), 1.0 - exp(-16.0 * clampf(dt, 0.0, 0.1))) if dt > 0.0 else 0.030; up = _tall * w
	if up < 0.002 or cheering: return
	var l := body.get_bone_global_pose(15).origin; var r := body.get_bone_global_pose(19).origin; _nudge(Vector3(0, up, 0)); _leg(13, l); _leg(17, r)

## A man of the real squad list: his number, height, build, head, and his own way of moving.
func dress_man(s: int, i: int, m: Dictionary, k: Dictionary, mark: Texture2D, front: Texture2D) -> void:
	side = s; slot = i; man = m; pname = Fixture.surname(m.name).to_upper(); number = int(m.num); var keeper: bool = m.pos == "GK"; var face := wears(m) % 12; var h := absi(hash(m.name)); _cut = wears(m) >= 12; _face = face
	can = {}; for q: Array in [["pace", "Top speed"], ["stamina", "Stamina"], ["passing", "Short pass"], ["shooting", "Shot power"], ["dribbling", "Dribbling"], ["tackling", "Tackling"], ["strength", "Strength"]]: can[q[0]] = float(m.can.get(q[1], 25))
	var tall := float(m.cm) / 181.0; var wide := pow(tall, 0.75) * (0.97 + clampf((can.strength - 45.0) / 50.0, 0.0, 1.0) * 0.045 + float(h % 7 - 3) * 0.004); scale = Vector3(wide, tall, wide) * SIZE; _own_gait(h % 997)
	body.set_bone_pose_scale(4, Vector3(1.0 + float(h / 7 % 9 - 4) * 0.009, 1.0 + float(h / 63 % 9 - 4) * 0.009, 1.0 + float(h / 567 % 5 - 2) * 0.010)); var tone: Array = info.tones[face]; var deep: float = m.look[1] if wears(m) == int(m.look[0]) else maxf(0.85, m.look[1]); var key := "%d_%d" % [s, i]; var ink := Color(k.mark).srgb_to_linear()
	for q in _parts.duplicate():
		var name_ := String(q.name)
		if name_ == "Body": q.material_override = _mat("b" + key, "athlete", {albedo_tex = _tex("body_1.jpg"), normal_tex = _tex("body_nor.jpg"), mask_tex = _tex("body_mask.png"), cloth_tex = _tex("cloth.png"), skin_tex = _tex("skin.png"), seed = fmod(h * 0.377, 1.0), under = k.main, tone = Vector3(tone[0] * deep, tone[1] * pow(deep, 1.22), tone[2] * pow(deep, 1.42)), boot = BOOTS[h % 5], sock = k.sock, sock_trim = k.sock_trim, rings = k.rings, gloved = float(keeper), glove = Color(GLOVES[s][0]), glove_trim = Color(GLOVES[s][1])})
		elif name_ == "Kit" or name_ == "Long" and keeper:
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var p := {folds_tex = _tex("kit_nor.png"), knit_tex = _tex("knit.png"), main = k.main, second = k.second, trim = k.trim, sleeve = k.sleeve, shorts = k.shorts, shorts_side = k.side, pattern = k.pattern, weave = k.weave, seed = fmod(h * 0.377, 1.0)}
			if name_ == "Kit": p.merge({mark_tex = mark, mark_colour = Vector3(ink.r, ink.g, ink.b), front_tex = front, reach = 0.672 if keeper else 9.0})
			q.material_override = _mat(("k" if name_ == "Kit" else "w") + key, "kit", p)
		elif name_ == "Head%d" % face:
			_head = q; q.mesh = Faces.own(face, q.mesh, h); _look("cut", float(_cut)); var own_ := Faces.skin(h, face, deep * float(tone[1]) < 0.62 or face in [1, 4, 5], int(m.get("age", 25)))
			q.material_override = _mat("h%d_%s_%d" % [face, key, h % 9973], "face", own_.merged({albedo_tex = _tex("head_%d.jpg" % face), normal_tex = _tex("head_%d_nor.jpg" % face), hair_tex = _tex(("fade_%d.png" if _cut else "hair_%d.png") % face), skin_tex = _tex("skin.png"), deep = deep, cropped = float(_cut), bare_tex = _tex("bare_%d.png" % face), dye = _dye()}))
		elif name_ == "Lock%d" % face and not _cut: q.material_override = _mat("l%d" % face, "lock", {albedo_tex = _tex("lock_%d.png" % face)})
		elif name_ != "Shade": _parts.erase(q); q.free()
	if is_instance_valid(_locks): _locks.queue_free(); _locks = null
	if _full(): _grow(); _flat(false)
	_build_him(h, can.strength, can.pace, tall, keeper)
	_idle = fmod(h * 0.17, 1.0) * 10.0; _clock = _idle; _clip = h % CALM.size(); _way = Vector3(sin(h * 2.4) * 0.05, sin(h * 4.1) * 0.06, sin(h * 1.3) * 0.02)
var man := {}

static var _grown := {}
var _locks: BoneAttachment3D
func _flat(on: bool) -> void: ## the simple hair cards seen from afar
	for m in _parts:
		if String(m.name).begins_with("Lock"): m.visible = on
## Fuller hair keeps its strands at every distance: the simple cards leave a plate on the crown that looks like a second head.
func _full() -> bool: return _face in [6, 7, 11] and not _cut
func _grow() -> void: ## straight hair: locks of strands rooted in the scalp (art/hair.py)
	var key := "locks_%d_%d" % [_face, int(_cut)]
	if not _grown.has(key):
		_grown[key] = load(DIR + key + ".res")
	if is_instance_valid(_locks): return
	_locks = BoneAttachment3D.new(); body.add_child(_locks); _locks.bone_name = "head"; var m := MeshInstance3D.new(); m.mesh = _grown[key]; m.layers = _head.layers; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.material_override = _mat("s%s_%d" % [key, absi(hash(man.get("name", ""))) % 9973], "locks", {strand_tex = _tex("strands.png"), dye = _dye()}); _locks.add_child(m)

## Close-ups only: hair, and full sweat.
func groom(on: bool) -> void:
	if on == _groomed: return
	_groomed = on; var tight := _face in [4, 5] or _face == 1; var base: ShaderMaterial = _head.material_override; base.next_pass = null; var strands := not (_face in [1, 4, 5]); base.set_shader_parameter("close", float(on and not strands))
	if is_instance_valid(_locks) and not _full(): _locks.queue_free(); _locks = null
	if not on:
		_flat(not _full())
		for k in LOOKS: _look(k, 0.0); _mood[k] = 0.0
		return
	if strands: _grow(); _flat(false); return
	var last := base
	for k in 16:
		var m := _mat("c%d_%s_%d_%d" % [_face, _cut, k, absi(hash(man.get("name", ""))) % 9973], "crop", {albedo_tex = _tex("head_%d.jpg" % _face), hair_tex = _tex(("fade_%d.png" if _cut else "hair_%d.png") % _face), skin_tex = _tex("skin.png"), layer = (k + 1) / 16.0, reach = (0.006 if tight else 0.012) if _cut else 0.007 if _face == 1 else 0.015 if tight else 0.010, curl = 1.0 if tight else 0.0, fading = float(_cut), dye = _dye()})
		m.render_priority = 101 + k; last.next_pass = m; last = m

const LOOKS := ["shout", "smile", "strain", "breathe", "blink"]
var _mood := {shout = 0.0, smile = 0.0, strain = 0.0, breathe = 0.0, blink = 0.0}
var _since := 0.0              ## seconds the celebration has run
var _blink := 2.0
func _look(shape: String, v: float) -> void:
	var i := _head.find_blend_shape_by_name(shape)
	if i >= 0: _head.set_blend_shape_value(i, v)

## Face follows the moment, for the player seen close up: strain in a strike, open-mouthed breath when running hard, a shout then a grin after scoring.
func feel(dt: float) -> void:
	if not _groomed: return
	_since = _since + dt if cheering else 0.0; _blink -= dt; if _blink < -0.16: _blink = 1.6 + fmod(_idle * 7.31, 3.2)
	var want := {shout = 0.0, smile = 0.0, strain = 0.0, breathe = 0.0, blink = 0.0}
	if cheering:
		var yell := smoothstep(0.05, 0.3, _since) * (1.0 - smoothstep(1.7, 2.3, _since)); want.shout = yell * (0.88 + 0.12 * sin(_since * 17.0)); want.smile = smoothstep(1.8, 2.5, _since)
	elif busy: want.strain = 0.85
	elif pace > 3.0: want.breathe = smoothstep(3.0, 7.5, pace) * (0.65 + 0.35 * sin(phase * TAU)); want.strain = smoothstep(7.0, 8.5, pace) * 0.25
	for k in LOOKS: _mood[k] = move_toward(_mood[k], want[k], dt * (9.0 if want[k] > _mood[k] else 4.5)); _look(k, _mood[k])
	if _blink < 0.0: _look("blink", (1.0 - absf(_blink + 0.08) / 0.08) * (1.0 - 0.6 * _mood.shout))

func _dye() -> Vector3:
	if _face == 1 or not man.is_empty() and float(man.look[1]) < 0.62: return Vector3(.017, .014, .012)
	var h: Array = info.hair[_face]; var v := Vector3(h[0], h[1], h[2]) * (1.4 if _face == 4 else 1.4 if _face == 5 else 0.95); v = v / (1.0 + 3.0 * v.y); return v if man.is_empty() else v * Faces.hair(absi(hash(man.name)), _face, false)

func eyes() -> Vector3: return body.global_transform * body.get_bone_global_pose(body.find_bone("head")) * Vector3(0, 0.085, 0.07)

## One flattened copy of a low-detail body per floodlight direction.
func light_from(dirs: Array) -> void:
	for m in _extra: m.queue_free()
	_extra.clear()
	for d in dirs:
		var m := shade
		if d != dirs[0]: m = shade.duplicate(); shade.get_parent().add_child(m); m.skeleton = shade.skeleton; _extra.append(m)
		var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/shadow.gdshader"); sm.set_shader_parameter("to_light", d[0]); sm.set_shader_parameter("dark", d[1]); m.material_override = sm; m.sorting_offset = -5.0; m.extra_cull_margin = 4.0

# ---- movement on the pitch
var pace := 0.0                 ## m/s
var facing := Vector3(1, 0, 0)
var busy := false               ## straining: a long kick, header, dive or slide
var phase := 0.0                ## 0..1 through one stride pair; the right foot is furthest ahead at 0.10
var _t := 0.0
var _idle := 0.0
var _going := 0.0
var _acting := 0.0
var _yaw := 0.0
var _turn := 0.0                ## rad/s
var _lean := Vector2.ZERO
var _gait := 1.35

func turn_to(d: Vector3, k: float) -> void:
	if d.length() < 0.01: return
	var a := lerp_angle(atan2(facing.x, facing.z), atan2(d.x, d.z), k); facing = Vector3(sin(a), 0, cos(a)); rotation.y = a

var kind := "kick"
func _root(t: float) -> Vector3:
	var p: Array = info.moves[kind].root; var x := clampf(t * 60.0, 0.0, p.size() - 1.001); var a: Array = p[int(x)]; var b: Array = p[int(x) + 1]; var k := x - int(x)
	return Vector3(lerpf(a[0], b[0], k), 0, lerpf(a[1], b[1], k))

## How he alone runs: the stride of one real runner at a run, of another at a sprint, laid over the common one.
const RUNNERS := ["09_01", "35_24", "16_45", "38_03", "128_02", "104_53", "02_03", "77_10", "16_35", "127_03"]
const SPRINTERS := ["143_01", "141_03"]
var _runner := "09_01"
var _sprinter := "143_01"
var _arms := Vector3.ZERO       ## elbows out, elbows bent, swing: radians on top of the recording
func _own_gait(k: int) -> void: _arms = Vector3(float((k * 5) % 7 - 2) * 0.045, float((k * 3) % 9 - 5) * 0.085, float((k * 11) % 5 - 2) * 0.07); _way_of_back = float((k * 7) % 5) - 1.5; _zest = Vector4(0.80 + 0.09 * ((k * 5) % 6), 0.65 + 0.12 * ((k * 7) % 6), 0.75 + 0.11 * ((k * 3) % 6), 0.0); _runner = RUNNERS[k % RUNNERS.size()]; _sprinter = SPRINTERS[(k * 3 + k / 5) % SPRINTERS.size()]
func _runs() -> Vector2: ## how much of the runner, then of the sprinter over that
	return Vector2(smoothstep(1.9, 3.2, _gait) * 0.85, _sprints * 0.88)
func _lay_gait(n: String, w: float, up := 1.0) -> void: ## `up`: chest and arms take less of it, they stay his own
	if w < 0.01: return
	var c := int(gaits.n); var x := phase * c; var a := (int(gaits.styles[n].at) + int(x) % c) * 87; var b := (int(gaits.styles[n].at) + (int(x) + 1) % c) * 87; var k := x - floorf(x)
	body.set_bone_pose_position(0, body.get_bone_pose_position(0).lerp(Vector3(_steps[a], _steps[a + 1], _steps[a + 2]).lerp(Vector3(_steps[b], _steps[b + 1], _steps[b + 2]), k), w))
	for i in 21:
		var o := 3 + Reel.of(i) * 4; var p := a + o; var q := b + o
		body.set_bone_pose_rotation(i, body.get_bone_pose_rotation(i).slerp(Quaternion(_steps[p], _steps[p + 1], _steps[p + 2], _steps[p + 3]).slerp(Quaternion(_steps[q], _steps[q + 1], _steps[q + 2], _steps[q + 3]), k).normalized(), w * (up if i > 1 and i < 13 else 1.0)))
## The recorded men ran fast but did not sprint. Flat out a footballer's thigh comes up to some 65 degrees, his knee folds to about 117 and the arms drive
## with the legs (professionals over 30 m, measured with inertial sensors: hip 195 to 100 degrees, knee 169 to 63). Only the leg in the air is lifted, so the boots still land where the recording put them.
static var _tops := {}          ## for each recording: when each thigh is highest, as a part of the stride
var _zest := Vector4(1, 1, 1, 0) ## his own: knee lift, heel kick, arm drive, and degrees of lean
static func _top_of(n: String) -> Vector2:
	if not _tops.has(n):
		var c := int(gaits.n); var best := Vector2(-9, -9); var at := Vector2.ZERO
		for f in c:
			var o := (int(gaits.styles[n].at) + f) * 87 + 3; var hip := _step_q(o + Reel.of(0) * 4)
			for k in 2:
				var d := hip * _step_q(o + Reel.of(13 + k * 4) * 4) * Vector3.DOWN; var up := atan2(d.z, -d.y)
				if up > best[k]: best[k] = up; at[k] = float(f) / c
		_tops[n] = at
	return _tops[n]
static func _step_q(o: int) -> Quaternion: return Quaternion(_steps[o], _steps[o + 1], _steps[o + 2], _steps[o + 3])
static func _bump(x: float, wide: float) -> float: var d := absf(wrapf(x, -0.5, 0.5)) / wide; return 0.5 + 0.5 * cos(PI * d) if d < 1.0 else 0.0
func _drive(w: float) -> void:
	if w < 0.01: return
	var top := _top_of(_sprinter)
	for k in 2:
		var t := 13 + k * 4; var x := phase - top[k]
		_bend(t, Vector3.RIGHT, -0.50 * _zest.x * w * _bump(x + 0.02, 0.21))
		_bend(t + 1, Vector3.RIGHT, (0.62 * _zest.y * _bump(x + 0.14, 0.18) + 0.45 * _bump(x + 0.01, 0.16)) * w)
		var c := 6 + k * 4; var swing := cos((phase - top[1 - k]) * TAU) # the arm goes with the other leg: up to the chin in front, the elbow high behind
		_bend(c, Vector3.RIGHT, (-0.34 * swing + 0.10) * _zest.z * w)
		var ua := body.get_bone_global_pose(c); var el := body.get_bone_global_pose(c + 1); var ha := body.get_bone_global_pose(c + 2); var u1 := (el.origin - ua.origin).normalized(); var u2 := (ha.origin - el.origin).normalized(); var ax := u1.cross(u2)
		if ax.length() > 0.15: _bend(c + 1, ax.normalized(), clampf(deg_to_rad(88.0 + 16.0 * swing) - u1.angle_to(u2), -0.7, 0.7) * w * 0.8)
func _span(v: float) -> float: ## his own stride at this speed, in his own size
	var w := _runs(); var s := stride(v / SIZE) * SIZE * 1.08 # longer legs than the recorded men
	for x: Array in [[_runner, w.x], [_sprinter, w.y]]: var g: Dictionary = gaits.styles[x[0]]; s = lerpf(s, g.grip * SIZE, x[1])
	return s

## Metres covered by one stride pair at this speed, from the recordings.
static func stride(v: float) -> float:
	var g: Dictionary = info.stride; var w: float = g.walk.stride / g.walk.time; var j: float = g.jog.stride / g.jog.time; var r: float = g.run.stride / g.run.time
	if v < j: return lerpf(g.walk.stride, g.jog.stride, clampf((v - w) / (j - w), 0, 1))
	return lerpf(g.jog.stride, g.run.stride, (v - j) / (r - j)) if v < r else g.run.stride * (1.0 + (v - r) * 0.03)

## How he carries himself: one easy curve from hips to head, instead of a round back with the neck bent up out of it. What the recording does
## around its own average is kept, so he still breathes and bounces. Angles are degrees forward of upright for spine, chest, neck and head.
var _sprints := 0.0
var _off_he_goes := false
var _sag := PackedFloat32Array([0, 0, 0, 0])
var _held_ := 0.0
var _twist_mean := 0.0
const NECK := 0.86              ## of its recorded length: the scans' necks are long
func _pitch(b: int) -> float:
	if b == 4: var f := body.get_bone_global_pose(4).basis.z.normalized(); return -asin(clampf(f.y, -1.0, 1.0))
	var d := body.get_bone_global_pose(b + 1 if b < 4 else 4).origin - body.get_bone_global_pose(b).origin; return atan2(d.z, d.y)
func _bend(b: int, axis: Vector3, a: float) -> void:
	var up := body.get_bone_global_pose(body.get_bone_parent(b)).basis.get_rotation_quaternion(); body.set_bone_pose_rotation(b, (up.inverse() * Quaternion(axis, a) * up * body.get_bone_pose_rotation(b)).normalized())
func _carriage(dt: float) -> void:
	var w := 1.0 - smoothstep(0.0, 1.0, _acting); body.set_bone_pose_position(4, body.get_bone_rest(4).origin * NECK)
	if w <= 0.01 or cheering: return
	var fast := smoothstep(2.0, 7.8, _gait) * _going * (-0.2 if _back else 1.0); var ready_ := (1.0 - _going) * _ready_ * 0.7; var lean := 2.0 + 9.0 * fast + 7.0 * ready_ + _way_of_back
	var want := [lean, lean + 1.5, lean * 0.75 + 13.0 + 6.0 * down_, 1.0 + 6.0 * ready_ + 20.0 * down_]
	for i in 4:
		var b := i + 1; var is_ := _pitch(b); _sag[i] = is_ if dt <= 0.0 or absf(_sag[i] - is_) > 0.9 else lerpf(_sag[i], is_, 1.0 - exp(-3.0 * dt)); _bend(b, Vector3.RIGHT, (deg_to_rad(want[i]) - _sag[i]) * w)
	# chest and shoulders turn against the hips with every stride, the eyes stay ahead
	var z := body.get_bone_global_pose(2).basis.z; var y := atan2(z.x, z.z); _twist_mean = lerpf(_twist_mean, y, 1.0 - exp(-3.0 * maxf(dt, 0.0))); var more := clampf((y - _twist_mean) * 0.7, -0.16, 0.16) * _going * w; _bend(1, Vector3.UP, more * 0.5); _bend(2, Vector3.UP, more * 0.5); _bend(3, Vector3.UP, -more)
	var run_ := _going * w * smoothstep(1.6, 3.0, _gait)
	if run_ > 0.02:
		for k in 2: # no two men carry their arms alike: how far the elbows stand out, how much they are bent, how wide they swing
			var s_ := 1.0 if k == 0 else -1.0; var c := 6 + k * 4; _bend(c, Vector3.BACK, _arms.x * s_ * run_)
			var up_ := body.get_bone_global_pose(c); var el := body.get_bone_global_pose(c + 1); var ha := body.get_bone_global_pose(c + 2); var u1 := (el.origin - up_.origin).normalized(); var u2 := (ha.origin - el.origin).normalized(); var ax := u1.cross(u2)
			if ax.length() > 0.2: _bend(c + 1, ax.normalized(), clampf(_arms.y, -0.9 * asin(clampf(ax.length(), 0.0, 1.0)), 0.5) * run_)
			_bend(c, Vector3.RIGHT, sin((phase + (0.5 if k else 0.0)) * TAU) * _arms.z * run_)
	for k in 2: # the collarbones lift a little: muscle runs from neck to shoulder, it does not drop away
		var s_ := 1.0 if k == 0 else -1.0; _bend(5 + k * 4, Vector3.BACK, 0.02 * s_ * w); _bend(6 + k * 4, Vector3.BACK, -0.02 * s_ * w)
var down_ := 0.0                ## he has just let one in: head and shoulders drop
var _way_of_back := 0.0         ## some run tall, some bent forward: degrees

var _cloth: ShaderMaterial
var _wear: ShaderMaterial
func _pose(dt: float) -> void:
	_idle = fposmod(_idle + dt, 660.0); feel(dt)
	if _cloth == null:
		for m in _parts:
			if m.name == "Body": _cloth = m.material_override
			elif m.name == "Kit": _wear = m.material_override
	if _cloth: for m in [_cloth, _wear]: m.set_shader_parameter("beat", phase); m.set_shader_parameter("flow", clampf(pace / 7.5, 0.0, 1.0))
	tree.set("parameters/gait/blend_position", _gait); tree.set("parameters/gait_at/seek_request", phase); tree.set("parameters/idle_at/seek_request", fposmod(_idle, 11.0)); tree.set("parameters/going/blend_amount", _going)
	tree.set("parameters/act_at/seek_request", clampf(_t, 0.0, info.moves[kind].len - 0.02 if info.moves.has(kind) else 4.9)); tree.set("parameters/acting/blend_amount", smoothstep(0.0, 1.0, _acting)); tree.advance(0.0)
	if _gait > 5.6: _off_he_goes = true
	elif _gait < 5.1: _off_he_goes = false
	_sprints = move_toward(_sprints, float(_off_he_goes), dt * 3.5) # he changes from run to sprint and back; nobody runs halfway between the two
	var runs := _runs() * _going * (1.0 - smoothstep(0.0, 1.0, _acting)); _lay_gait(_runner, runs.x); _lay_gait(_sprinter, runs.y, 0.6); _drive(_sprints * _going * (1.0 - smoothstep(0.0, 1.0, _acting)) * smoothstep(5.4, 8.0, _gait) * (0.0 if _back else 1.0))
	var tilt := smoothstep(3.0, 7.8, _gait) * _going * (1.0 - _acting) * (-0.4 if _back else 1.0) # the faster, the further forward he runs
	for x: Array in []: body.set_bone_pose_rotation(x[0], (body.get_bone_pose_rotation(x[0]) * Quaternion(Vector3.RIGHT, x[1] * tilt)).normalized())
	if not cheering: _stand(dt); _run_tall(dt)
	_carriage(dt); _hands(dt)
	if cheering: for i in [3, 4]: var q := body.get_bone_pose_rotation(i); var a := q.get_angle(); body.set_bone_pose_rotation(i, Quaternion.IDENTITY.slerp(q, minf(1.0, 0.20 / maxf(a, 0.001)))) # chin up, but the neck stays in the collar

## Standing is recorded too: men breathing, looking about and shifting their weight, and a ready crouch near the ball. No two run the same clip in step.
const CALM := ["calm0", "calm1", "calm3", "calm2", "calm6", "calm0", "calm5", "calm1", "calm4", "calm3"]
const KEEN := ["ready0", "ready2", "ready1"]
var alert := 0.5               ## 1 on his toes near the ball, 0 at rest
var calm_ := 0.0               ## 1 never crouches
var resting := false           ## play is dead
var _ready_ := 0.5
var _clock := 0.0
var _clip := 0
var _way := Vector3.ZERO        ## how he alone carries himself
func _stand(dt: float) -> void:
	var w := (1.0 - _going) * (1.0 - _acting); _ready_ = move_toward(_ready_, alert * (1.0 - calm_) * (0.35 if resting else 1.0), dt * 1.3); _clock += dt
	if _clock >= Reel.seconds(CALM[_clip]): _clock = 0.0; _clip = (_clip + 1 + number % 3) % CALM.size(); if w > 0.5: _ease(0.5)
	if w < 0.01: return
	var k := smoothstep(0.15, 0.75, _ready_)
	if k < 0.99: Reel.lay(body, CALM[_clip], _clock, w)
	if k > 0.01: Reel.lay(body, ("keeper%d" % (side % 2)) if slot == 0 and side < 2 else KEEN[(slot + side) % 3], _idle * 1.0 + slot * 0.37, w * k)

func move(want: Vector3, dt: float) -> void: ## runs by himself, or celebrates
	if cheering:
		if kind != "cheer": position += Basis(Vector3.UP, rotation.y) * (_root(_t + dt) - _root(_t))
		want = Vector3.ZERO; _acting = move_toward(_acting, 1.0, dt / 0.25 + dt / 0.24)
	var before := pace; pace = move_toward(pace, want.length(), 10.0 * dt); turn_to(want, 1.0 - exp(-8.0 * dt)); settle(before, dt)

func settle(before: float, dt: float) -> void: ## feet follow the ground covered; the body leans into turns and sprints
	position += facing * pace * dt
	if dt > 0.0:
		var k := 1.0 - exp(-9.0 * dt); _turn = lerpf(_turn, clampf(angle_difference(_yaw, rotation.y) / dt, -9.0, 9.0), k)
		_lean = _lean.lerp(Vector2(clampf(_turn * pace / 9.8, -0.34, 0.34), clampf((pace - before) / dt / 9.8, -0.22, 0.20) * 0.55), 1.0 - exp(-7.0 * dt)); _gait = lerpf(_gait, maxf(pace, 1.35), 1.0 - exp(-12.0 * dt))
	_yaw = rotation.y; var step := maxf(pace, minf(absf(_turn) * 0.30, 1.1)) # turning on the spot takes small steps
	_going = move_toward(_going, clampf(step / 0.9, 0.0, 1.0), dt * 5.0); phase = fposmod(phase + step / _span(maxf(step, 1.0)) * dt, 1.0); _acting = move_toward(_acting, 0.0, dt / 0.24)
	if _acting > 0.0: _t += dt
	_rig.rotation = Vector3(_lean.y, 0, -_lean.x); _pose(dt)
	if not cheering: _ankles(); _ground(); _tread(dt, pace > 0.8 and _acting < 0.2)
	_off_the_shirt()
	if pace < 0.05 and not cheering and _acting <= 0.0: _plant(dt)
	else: _planted.clear()

## Standing still, each boot stays where it is on the grass while his weight shifts over it. When the recorded stance has moved away
## from under him he lifts that foot and sets it down there, one foot at a time.
const STEP := 0.32             ## seconds a small step takes
var _planted: Array[Dictionary] = []
func _plant(dt: float) -> void:
	var here := body.global_transform; var fresh := _planted.is_empty(); var want: Array[Transform3D] = []
	for i in 2:
		var g := here * body.get_bone_global_pose(15 + i * 4); g.basis = g.basis.orthonormalized(); want.append(g)
		if fresh: _planted.append({at = g.origin, turn = g.basis.get_rotation_quaternion(), from = g.origin, from_turn = g.basis.get_rotation_quaternion(), t = -1.0, set = false})
	if not fresh and _planted[0].at.distance_to(want[0].origin) > 1.0: _planted.clear(); return # he was moved while out of sight
	for i in 2:
		var f := _planted[i]; var turn := want[i].basis.get_rotation_quaternion(); var gap: Vector3 = want[i].origin - f.at
		if f.t < 0.0 and _planted[1 - i].t < 0.0 and _going < 0.02 and ((not f.set and absf(gap.y) > 0.035) or Vector2(gap.x, gap.z).length() > (0.15 if f.set else 0.05) or (f.turn as Quaternion).angle_to(turn) > (0.70 if f.set else 0.30)): f.t = 0.0; f.from = f.at; f.from_turn = f.turn
		if f.t >= 0.0:
			f.t += dt / STEP; var k := smoothstep(0.0, 1.0, f.t); f.at = (f.from as Vector3).lerp(want[i].origin, k) + Vector3(0, 0.05 * sin(PI * clampf(f.t, 0.0, 1.0)), 0); f.turn = (f.from_turn as Quaternion).slerp(turn, k)
			if f.t >= 1.0: f.t = -1.0; f.set = f.at.y < 0.13 # down flat: now he stays there
		_leg(13 + i * 4, here.affine_inverse() * (f.at as Vector3))
		var shin := (here.basis.orthonormalized() * body.get_bone_global_pose(14 + i * 4).basis.orthonormalized()).get_rotation_quaternion(); body.set_bone_pose_rotation(15 + i * 4, (shin.inverse() * (f.turn as Quaternion)).normalized())

# ---- moved by the match engine
var _mix := 0.0                 ## 1 the engine's own pose, 0 our recorded running
func bones() -> PackedFloat32Array:
	var a := PackedFloat32Array()
	for i in 21: var o := _rest(i); a.append_array([o.x, o.y, o.z])
	return a

## `a` from `o` on holds this man: see engine/bridge/match_api.h. The engine says where he is and what he does; running, sidestepping and standing
## come from recorded men, and strikes, tackles and saves from the engine's own recordings with our arms, hands and eyes laid over them.
func follow(a: PackedFloat32Array, o: int, dt: float, eye := Vector3.INF) -> void:
	if cheering: move(Vector3.ZERO, dt); return
	if a[o] < 0.5: return # sent off
	var kind_ := int(a[o + 5]); busy = kind_ in [5, 6, 7, 8, 9, 13]
	var go := Vector3(a[o + 3], 0, -a[o + 4]); var to := Vector3(a[o + 1], 0, 34.0 - a[o + 2]); var cut := (position - aside - _glide_).distance_to(to) > 1.5; _glide(go, dt, cut or kind_ in [7, 9, 10] or a[o + 10] > 1.5); position = to + _glide_
	var hips := Quaternion(a[o + 16], a[o + 17], a[o + 18], a[o + 19]); var ahead := hips * Vector3.BACK; ahead.y = 0.0
	if kind_ == 20: ahead = Vector3(a[o + 100], 0, -a[o + 101])
	if ahead.length() > 0.35: facing = ahead.normalized(); _swing_round(atan2(facing.x, facing.z), dt, cut)
	var before := pace; pace = go.length()
	holding = a[o + 10] > 1.5; var hands := holding # the ball is in his arms
	var down := kind_ <= 1 and a[o + 14] < 0.80 # on the grass, or getting up from it: the whole of that recording is his
	var own := 0.0 if kind_ <= 1 and not hands and not down else 1.0; var top := own
	if kind_ in [4, 5, 6, 8] and a[o + 8] >= 0.0 and a[o + 6] > a[o + 8] + 34.0 and a[o + 14] > 0.85 and not hands: own = 0.0; top = 0.0; _ease(0.28) # the ball is gone and so is the swing: he does not stand there with his arms out
	if kind_ == 2 and pace > 2.0: top = 0.30 # running with the ball the legs find it, the rest of him just runs
	if cut: _mix = own; _top = top
	elif own > 0.5 and _mix < 0.5 and dt > 0.0: _ease(0.16)
	_mix = move_toward(_mix, own, dt * (9.0 if own > _mix else 5.0)); _top = move_toward(_top, top, dt * 6.0)
	# the hips turn towards where he is going, the chest stays on the play; going backwards the stride runs in reverse
	var off_ := angle_difference(rotation.y, atan2(go.x, go.z)) if pace > 0.3 else 0.0
	if _back and absf(off_) < 1.45: _back = false
	elif not _back and absf(off_) > 1.85: _back = true
	var hip_turn := clampf(wrapf(off_ + PI, -PI, PI) if _back else off_, -1.25, 1.25)
	if dt > 0.0:
		var k := 1.0 - exp(-9.0 * dt); _turn = lerpf(_turn, clampf(angle_difference(_yaw, rotation.y) / dt, -9.0, 9.0), k); _gait = lerpf(_gait, maxf(pace, 1.35), 1.0 - exp(-12.0 * dt)); _twist = move_toward(_twist, lerpf(_twist, hip_turn, 1.0 - exp(-10.0 * dt)), dt * 4.5)
		var push := (go - _went) / dt / 9.8 if not cut else Vector3.ZERO; push = Quaternion(Vector3.UP, -rotation.y) * push.limit_length(0.5)
		_lean = _lean.lerp(Vector2(clampf(push.x, -0.30, 0.30), clampf(push.z * 0.6, -0.16, 0.14)) * (1.0 - _mix), 1.0 - exp(-7.0 * dt))
	_went = go; _yaw = rotation.y; var step := maxf(pace, minf(absf(_turn) * 0.30, 1.1)); _going = move_toward(_going, clampf(step / 0.9, 0.0, 1.0), dt * 5.0); _rig.rotation = Vector3(_lean.y, 0, -_lean.x)
	if _mix < 0.99: phase = fposmod(phase + (-1.0 if _back else 1.0) * step / _span(maxf(step, 1.0)) * dt, 1.0)
	if later and not cut and not holding: _owed += dt; return # his turn is the next picture
	dt += _owed; _owed = 0.0
	if not seen and not cut: _stale = true; return # nobody is looking: he moves, but his joints can wait
	if _stale or cut: _stale = false; _left = 0.0; _was.clear(); _shown.clear()
	_acting = 0.0; _pose(dt)
	var tw := _twist * _going
	if absf(tw) > 0.02:
		body.set_bone_pose_rotation(0, Quaternion(Vector3.UP, tw) * body.get_bone_pose_rotation(0)); var back := Quaternion(Vector3.UP, -tw * 0.5)
		body.set_bone_pose_rotation(1, back * body.get_bone_pose_rotation(1)); body.set_bone_pose_rotation(2, back * body.get_bone_pose_rotation(2))
	body.set_bone_pose_rotation(2, body.get_bone_pose_rotation(2) * Quaternion.from_euler(_way))
	if _mix > 0.0:
		var w := smoothstep(0.0, 1.0, _mix); var u := smoothstep(0.0, 1.0, minf(_mix, _top)); var home := Quaternion(Vector3.UP, rotation.y).inverse()
		var off := home * Vector3(a[o + 13], 0, -a[o + 15]); var hip := Vector3(off.x, (a[o + 14] - 0.09) * 0.922 + 0.102, off.z)
		body.set_bone_pose_position(0, body.get_bone_pose_position(0).lerp(hip, w)); body.set_bone_pose_rotation(0, body.get_bone_pose_rotation(0).slerp((home * hips).normalized(), w))
		for i in range(1, 21):
			var j := o + 16 + i * 4; var m := u if i < 13 else w
			if i == 8 or i == 12: m *= 0.45 # the engine's men have no wrists
			body.set_bone_pose_rotation(i, body.get_bone_pose_rotation(i).slerp(Quaternion(a[j], a[j + 1], a[j + 2], a[j + 3]), m))
		if hip.y < 0.65 or minf(body.get_bone_global_pose(15).origin.y, body.get_bone_global_pose(19).origin.y) < 0.05: _on_grass(w)
		if _mix > 0.99 and pace > 0.8: # carry the engine's step on into ours
			var gap := (body.get_bone_global_pose(19).origin.z - body.get_bone_global_pose(15).origin.z) / 0.75; var c := acos(clampf(gap, -1.0, 1.0)) / TAU; phase = fposmod(0.10 + (c if gap < _gap else -c), 1.0); _gap = gap
	if thrower or throwing > 0.0: _throw_in(a, o, kind_, dt)
	if kind_ == 20: # step-overs as a footballer was recorded making them; the ball rolls along inside the circles his feet draw
		if _did != 20: _ease(0.14)
		Reel.lay(body, "over" if a[o + 7] < 1.5 else "overL", a[o + 6] / 30.0, 1.0)
	if eye != Vector3.INF: _watch(eye, dt, 0.0 if kind_ in [7, 9, 12, 13] or hands or throwing > 0.0 else 0.55 if _mix > 0.5 else 0.85)
	_soften(a[o + 6] < _frame or kind_ != _did, dt); _frame = a[o + 6]; _did = kind_
	_touch(a, o, kind_, eye, dt); _ankles(); _ground(); _tread(dt, pace > 0.5 and not cut and not down and kind_ in [0, 1, 2, 3, 4, 5, 6, 8] and a[o + 14] > 0.75 and _air < 0.02); _muscle(dt, cut); _ankles(); _off_the_shirt()
	var low := minf(body.get_bone_global_pose(15).origin.y, body.get_bone_global_pose(19).origin.y); if low < 0.0: _nudge(Vector3(0, -low, 0)) # whatever the joints allowed, no boot ends up under the grass

## The engine turns a man on the spot in a tenth of a second. He has weight: the turn gathers pace, runs at 550 degrees a second at the most and settles.
var _spin := 0.0
func _swing_round(to: float, dt: float, cut: bool) -> void:
	var left := angle_difference(rotation.y, to)
	if cut or dt <= 0.0: rotation.y = to; _spin = 0.0; return
	_spin = move_toward(_spin, clampf(left * 13.0, -9.6, 9.6), dt * 130.0); rotation.y += _spin * dt

## The last word on every picture: no joint turns quicker than a footballer's can, whatever the recordings, the ball and the grass ask of it together.
const QUICK := [9.6, 4.6, 4.6, 6.0, 6.5, 8.0, 19.0, 24.0, 22.0, 8.0, 19.0, 24.0, 22.0, 19.0, 26.0, 22.0, 22.0, 19.0, 26.0, 22.0, 22.0] ## radians a second, bone by bone
var _shown: Array[Quaternion] = []
var _sat := 0.0
func _muscle(dt: float, cut: bool) -> void:
	var fresh := _shown.size() != 21 or cut or dt <= 0.0 or dt > 0.2
	if fresh: _shown.resize(21)
	var home := Quaternion(Vector3.UP, rotation.y)
	for i in 21:
		var q := body.get_bone_pose_rotation(i)
		if i == 0: q = home * q
		if not fresh:
			var gap := _shown[i].angle_to(q); var most: float = QUICK[i] * dt
			if gap > most: q = _shown[i].slerp(q, most / gap); body.set_bone_pose_rotation(i, q if i > 0 else home.inverse() * q)
		_shown[i] = q
	var at := body.get_bone_pose_position(0); var rise := (at.y - _sat) * float(not fresh); var give := (2.5 if at.y > 0.62 and _air <= 0.0 else 4.2) * dt
	if absf(rise) > give: _nudge(Vector3(0, signf(rise) * give - rise, 0)); _sat += signf(rise) * give; _ground() # nor does he drop or shoot up: the knees take it
	else: _sat = at.y

## A throw-in as a footballer was recorded taking one: he picks the ball up, brings it over his head, waits for a man to come short, takes it back
## behind his head and throws it with both hands. The moment it leaves his hands is the engine's.
const LEAVES := 5.95           ## seconds into the recording, both hands let go
var thrower := false           ## it is his throw
var throwing := 0.0
var _threw := 0.0
func _throw_in(a: PackedFloat32Array, o: int, kind_: int, dt: float) -> void:
	if throwing <= 0.0: throwing = 0.01; _threw = 1.0; _was.clear(); _hug = 1.0
	elif kind_ == 4 and a[o + 8] >= 0.0 and throwing < LEAVES + 0.6:
		var to := LEAVES + (a[o + 6] - a[o + 8]) * (0.02 if a[o + 6] < a[o + 8] else 0.01)
		if throwing < LEAVES - 0.8: _ease(0.16)
		throwing = to
	elif thrower and holding: # up in 1.4 s, then he looks for a man
		throwing += dt * 1.15; if throwing > 4.9: throwing -= 1.6; _ease(0.5)
	elif throwing < LEAVES: throwing = 0.0; return
	else: throwing += dt
	if throwing > LEAVES + 0.45: _threw = move_toward(_threw, 0.0, dt / 0.35)
	if _threw <= 0.0: throwing = 0.0; return
	Reel.lay(body, "throw", minf(throwing, Reel.seconds("throw") * 0.5 - 0.05) * 2.0, smoothstep(0.0, 1.0, _threw))

## Where one recording hands over to the next the engine may stop a man dead, or send him off at a run, between two pictures. He is drawn going on
## as he was and catching up within a quarter of a second, a few centimetres off at the most.
var _glide_ := Vector3.ZERO
var _glide_v := Vector3.ZERO
func _glide(go: Vector3, dt: float, off: bool) -> void:
	if dt <= 0.0 or dt > 0.1: _glide_ = Vector3.ZERO; _glide_v = Vector3.ZERO; return
	var d := go - _went; var most := 11.0 * dt
	if not off and d.length() > most and d.length() < 6.0: _glide_v -= d - d.limit_length(most)
	_glide_v += (-_glide_v * 22.0 - _glide_ * 121.0) * minf(dt, 0.033); _glide_ = (_glide_ + _glide_v * dt).limit_length(0.18)

var aside := Vector3.ZERO       ## where he makes room for another man, see main.gd
var seen := true               ## on screen
var _stale := false
var later := false              ## a slow phone poses the men away from the ball every other picture
var _owed := 0.0
var _top := 0.0                ## as _mix, for the chest and arms
var _twist := 0.0
var _back := false
var _went := Vector3.ZERO
var _frame := 0.0
var _did := 0

## Eyes on the ball: the neck and head turn as far as a neck can, the shoulders a little.
var _gaze := Vector2.ZERO
func _watch(eye: Vector3, dt: float, w: float) -> void:
	var chest := body.get_bone_global_pose(2).basis.get_rotation_quaternion(); var at := body.global_transform.affine_inverse() * eye - body.get_bone_global_pose(4).origin - Vector3(0, 0.08, 0); var d := chest.inverse() * at.normalized()
	var yaw := atan2(d.x, d.z); var reach := 1.0 - smoothstep(1.9, 2.5, absf(yaw)); var want := Vector2(clampf(yaw, -1.10, 1.10), clampf(-asin(clampf(d.y, -1.0, 1.0)), -0.45, 0.70)) * reach * w
	_gaze = _gaze.lerp(want, 1.0 - exp(-7.0 * dt)) if dt > 0.0 else want
	if w <= 0.0 and _gaze.length() < 0.02: return
	var k := clampf(_gaze.length() * 3.0, 0.0, 1.0) * reach
	body.set_bone_pose_rotation(3, body.get_bone_pose_rotation(3).slerp(Quaternion.from_euler(Vector3(_gaze.y * 0.35, _gaze.x * 0.35, 0)), k * 0.8)); body.set_bone_pose_rotation(4, body.get_bone_pose_rotation(4).slerp(Quaternion.from_euler(Vector3(_gaze.y * 0.65, _gaze.x * 0.6, 0)), k * 0.9))

## No joint ever snaps. When a new move begins, what is left of the old one drains away over a moment, longer when he is getting off the ground.
var _was: Array[Quaternion] = []
var _rest_of: Array[Quaternion] = []
var _hip_was := Vector3.ZERO
var _hip_rest := Vector3.ZERO
var _left := 0.0
var _long := 0.2
var _due := 0.0
var _pace_of: Array[Vector3] = [] ## how fast each joint is turning, radians a second
var _go_of: Array[Vector3] = []
static func _turn_by(v: Vector3) -> Quaternion: var l := v.length(); return Quaternion(v / l, l) if l > 0.0001 else Quaternion.IDENTITY
static func _short(q: Quaternion) -> Quaternion: return -q if q.w < 0.0 else q
func _ease(t: float) -> void: _due = maxf(_due, t)
func _soften(fresh: bool, dt: float) -> void:
	var now: Array[Quaternion] = []; now.resize(21); for i in 21: now[i] = body.get_bone_pose_rotation(i)
	var home := Quaternion(Vector3.UP, rotation.y); now[0] = home * now[0] # the hips as the pitch sees them, so a sudden turn of the whole man is eased too
	var hip := body.get_bone_pose_position(0); var raw: Array[Quaternion] = now.duplicate(); var raw_hip := hip.y
	if _was.size() == 21 and _raw.size() == 21 and dt > 0.0:
		var gap := 0.0; for i in [0, 2, 6, 7, 10, 11, 13, 14, 17, 18]: gap = maxf(gap, _raw[i].angle_to(raw[i]))
		var rise := absf(raw_hip - _raw_hip); var jump := (gap > 0.42 and gap > _step * 2.2 + 0.1) or (rise > 0.05 and rise > _climb * 2.2 + 0.02) # fast is not a jump: only what breaks off from the motion before it
		_step = gap; _climb = rise
		if _due > 0.0 or (fresh and gap > 0.10) or jump:
			_long = maxf(maxf(_due, 0.14), clampf(gap * 0.22, 0.0, 0.30)); if _hip_was.y < 0.55 and hip.y > _hip_was.y + 0.03: _long = 0.60
			_left = 1.0; _hip_rest = _hip_was - hip; _rest_of.resize(21); _go_of.resize(21)
			for i in 21: # each limb goes on as it was going: were it handed over at rest, the legs would stop under a running man
				var on := _pace_of[i] * (1.0 if i > 12 else 0.6 if i > 5 and i != 9 else 0.0) if _pace_of.size() == 21 else Vector3.ZERO; _rest_of[i] = _short((_turn_by(on * dt) * _was[i]) * now[i].inverse()); _go_of[i] = (on * 0.75).limit_length(0.55 / _long)
		_due = 0.0; _left = maxf(_left - dt / _long, 0.0)
		if _left > 0.0:
			var k := _left * _left * (3.0 - 2.0 * _left); var run := (1.0 - _left) * _left * _left * _long
			for i in 21: now[i] = (_turn_by(_go_of[i] * run) * Quaternion.IDENTITY.slerp(_rest_of[i], k) * now[i]).normalized(); body.set_bone_pose_rotation(i, now[i] if i > 0 else home.inverse() * now[0])
			hip += _hip_rest * k; body.set_bone_pose_position(0, hip)
			if hip.y < 0.6: _on_grass(); hip = body.get_bone_pose_position(0)
	if _was.size() == 21 and dt > 0.0:
		_pace_of.resize(21); for i in 21: var d := _short(now[i] * _was[i].inverse()); var l := d.get_angle(); _pace_of[i] = (d.get_axis() * (l / dt)).limit_length(16.0) if l > 0.0005 else Vector3.ZERO
	else: _pace_of.clear()
	_was = now; _hip_was = hip; _raw = raw; _raw_hip = raw_hip
var _raw: Array[Quaternion] = []
var _raw_hip := 0.0
var _step := 0.0
var _climb := 0.0
var _gap := 0.0

var cheering := false
func cheer(on: bool, how := "") -> void:
	if on == cheering: return
	cheering = on; kind = ["cheer", "cheer_arms", "cheer_leap", "cheer_knees"][(slot + number) % 4] if on and how == "" else how if on else "kick"; _act.animation = kind; _t = 0.0; _acting = 0.0

const BASE := {h = Vector3(0, 0.895, 0), r = Vector3.ZERO, c = Vector3.ZERO, n = Vector3.ZERO, tl = Vector3(.08, -1, .02), sl = Vector3(.02, -1, -.06), tr = Vector3(-.08, -1, .02), sr = Vector3(-.02, -1, -.06), al = Vector3(.35, -1, .05), fl = Vector3(.15, -.9, .5), ar = Vector3(-.35, -1, .05), fr = Vector3(-.15, -.9, .5), flat = 1.0, w = 1.0} ## a man standing straight


func _arc(a: Vector3, b: Vector3) -> Quaternion: return Quaternion(a.normalized(), b.normalized()) if a.normalized().dot(b.normalized()) > -0.999 else Quaternion(Vector3.RIGHT, PI)
## The collar bone and shoulder blade carry about a third of every raised arm, or the shoulder caves in.
func _shrug(dir: Vector3, c: int) -> Quaternion:
	var q := _arc(_rest(c + 2), dir); var a := q.get_angle(); if a > PI: a = TAU - a; q = -q
	return Quaternion(q.get_axis().normalized(), clampf((a - 0.45) * 0.40, 0.0, 0.62)) if a > 0.46 else Quaternion.IDENTITY
func _rest(i: int) -> Vector3: return body.get_bone_rest(i).origin
static func _turned(e: Vector3) -> Quaternion: return Quaternion.from_euler(e)

## Puts a keyed pose on the skeleton, blended by `w` over whatever the recordings gave.
func wear(p: Dictionary, w: float) -> void:
	if w <= 0.0: return
	var g: Array[Quaternion] = []; g.resize(21); var h := _turned(p.r); var base: Vector3 = BASE.h
	g[0] = h; g[1] = h * _turned(p.c * 0.45); g[2] = h * _turned(p.c); g[3] = g[2] * _turned(p.get("n", Vector3.ZERO) * 0.5); g[4] = g[2] * _turned(p.get("n", Vector3.ZERO))
	var hips: Vector3 = p.h
	for s in 2: # arms
		var c := 5 + s * 4; var ua: Vector3 = p.get("al" if s == 0 else "ar", BASE.al if s == 0 else BASE.ar); var la: Vector3 = p.get("fl" if s == 0 else "fr", BASE.fl if s == 0 else BASE.fr)
		g[c] = g[2] * _shrug(ua, c); g[c + 1] = g[c] * _arc(_rest(c + 2), g[c].inverse() * (g[2] * ua)); g[c + 2] = g[c + 1] * _arc(_rest(c + 3), g[c + 1].inverse() * (g[2] * la)); g[c + 3] = g[c + 2]
	var legs: Array = p.get("feet", [])
	for s in 2:
		var t := 13 + s * 4; var th: Vector3 = p.get("tl" if s == 0 else "tr", BASE.tl); var sh: Vector3 = p.get("sl" if s == 0 else "sr", BASE.sl)
		if legs.is_empty(): th = h * th; sh = h * sh
		else: # reach the planted foot: law of cosines, knee forward
			var root := hips + h * _rest(t); var d: Vector3 = legs[s] - root; var a := _rest(t + 1).length(); var b := _rest(t + 2).length(); var l := clampf(d.length(), 0.3, a + b - 0.004); var u := d.normalized(); var x := (a * a - b * b + l * l) / (2.0 * l); var pole := (Vector3((1.0 if s == 0 else -1.0) * 0.28, 0, 1) - u * u.dot(Vector3((1.0 if s == 0 else -1.0) * 0.28, 0, 1))).normalized(); th = u * x + pole * sqrt(maxf(a * a - x * x, 0.0)); sh = u * l - th
		g[t] = h * _arc(_rest(t + 1), h.inverse() * th); g[t + 1] = g[t] * _arc(_rest(t + 2), g[t].inverse() * sh); g[t + 2] = g[t + 1].slerp(_turned(Vector3(0, h.get_euler().y + (0.25 if s == 0 else -0.25), 0)), p.get("flat", 1.0)); g[t + 3] = g[t + 2]
	if legs.is_empty() and p.get("lift", 0.0) >= 0.0 and not p.has("held"): # rest the lowest part on the grass
		var low := INF; var spots := {0: 0.13}; var pos := {0: hips}
		for s in 2: var t := 13 + s * 4; pos[t] = hips + h * _rest(t); pos[t + 1] = pos[t] + g[t] * _rest(t + 1); pos[t + 2] = pos[t + 1] + g[t + 1] * _rest(t + 2); pos[t + 3] = pos[t + 2] + g[t + 2] * _rest(t + 3); spots[t + 1] = 0.07; spots[t + 2] = 0.10; spots[t + 3] = 0.02
		for i in spots: low = minf(low, pos[i].y - spots[i])
		hips.y += p.get("lift", 0.0) - low
	body.set_bone_pose_position(0, body.get_bone_pose_position(0).lerp(hips, w))
	var made: Array[Quaternion] = []; made.resize(21); made[0] = body.get_bone_pose_rotation(0).slerp(g[0], w); body.set_bone_pose_rotation(0, made[0])
	for i in range(1, 21):
		var up := body.get_bone_parent(i); var was := made[up] * body.get_bone_pose_rotation(i); made[i] = was.slerp(g[i], w); body.set_bone_pose_rotation(i, made[up].inverse() * made[i])

## The last word on every pose: nothing of him is ever under the grass. A body that is low is lifted, a leg that is low bends at the knee, toes tip up.
const SOLE := 0.088             ## ankle above the grass with the boot flat
## How deep a point is in the shirt (measured on the garment, with the thickness of a hand), as the way out of it. The trunk is an oval round the spine, fuller in front than behind.
func _in_shirt(at: Vector3, room: float) -> Vector3:
	var a := body.get_bone_global_pose(0); var b := body.get_bone_global_pose(1); var c := body.get_bone_global_pose(2); var f := b if (at - b.origin).dot(c.origin - b.origin) > 0.0 else a
	var top: float = f.affine_inverse().basis.y.dot(at - f.origin) if f == a else (at - b.origin).dot((c.origin - b.origin).normalized()); if top < -0.20 or top > 0.36: return Vector3.ZERO
	var q := f.basis.orthonormalized(); var d := q.inverse() * (at - f.origin); d.y = 0.0; var fat := maxf(1.0, _waist if f == a else maxf(_waist, _deep_chest)); var wide := (0.198 if f == a else 0.180 + 0.02 * absf(top)) * fat + room; var deep := (0.145 if d.z > 0.0 else 0.110) * fat + room
	var e := Vector2(d.x / wide, d.z / deep); var l := e.length(); if l >= 1.0: return Vector3.ZERO
	if l < 0.05: e = Vector2(0.0, 1.0); l = 1.0; d = Vector3(0, 0, 0.0)
	var edge := Vector3(e.x / l * wide, 0, e.y / l * deep); return q * (edge - d)
func _off_the_shirt() -> void:
	for c: int in [6, 10]:
		for go in 3:
			var elbow := body.get_bone_global_pose(c + 1).origin; var h := body.get_bone_global_pose(c + 2); var palm := h.basis.get_rotation_quaternion() * _rest(c + 2).normalized(); var out := Vector3.ZERO
			for p: Array in [[h.origin + palm * 0.13, 0.026], [h.origin + palm * 0.06, 0.036], [h.origin, 0.036], [h.origin.lerp(elbow, 0.35), 0.042]]:
				var v := _in_shirt(p[0], p[1]); if v.length() > out.length(): out = v
			if out.length() < 0.002: break
			_limb(c, h.origin + out * 1.1)
## An ankle is a hinge with a little play: toes up 45 degrees with the shin over a planted boot, stretched 54, turned 29, rolled over 22. What the leg asks beyond that the foot does not do.
func _ankles() -> void:
	for t in [15, 19]:
		var e := body.get_bone_pose_rotation(t).get_euler(EULER_ORDER_YXZ)
		if absf(e.y) > 1.6 and absf(e.z) > 1.6: e = Vector3(signf(e.x) * PI - e.x, e.y - signf(e.y) * PI, e.z - signf(e.z) * PI) # the same turn, said the short way
		var c := Vector3(clampf(e.x, -0.78, 0.94), clampf(e.y, -0.50, 0.50), clampf(e.z, -0.38, 0.38))
		if not c.is_equal_approx(e): body.set_bone_pose_rotation(t, Basis.from_euler(c, EULER_ORDER_YXZ).get_rotation_quaternion())
func _ground() -> void:
	if _ids.is_empty(): for n: String in FLESH: _ids[body.find_bone(n)] = FLESH[n]
	var low := 0.0
	for i: int in _ids: if i not in [14, 15, 18, 19]: low = minf(low, body.get_bone_global_pose(i).origin.y - _ids[i])
	if low < 0.0: _nudge(Vector3(0, -low, 0))
	for t in [13, 17]:
		var knee := body.get_bone_global_pose(t + 1).origin; var ankle := body.get_bone_global_pose(t + 2).origin; var toe := body.get_bone_global_pose(t + 3).origin
		var least := SOLE if ankle.y - toe.y > -0.03 else 0.055 # flat or on his toes, or lying on his heel
		if knee.y < 0.07: _nudge(Vector3(0, 0.07 - knee.y, 0)); ankle = body.get_bone_global_pose(t + 2).origin
		if ankle.y < least: _leg(t, Vector3(ankle.x, least, ankle.z)); toe = body.get_bone_global_pose(t + 3).origin
		if toe.y < 0.022:
			ankle = body.get_bone_global_pose(t + 2).origin; var d := toe - ankle; var l := d.length(); var y := clampf(0.022 - ankle.y, -l, l); var f := Vector3(d.x, 0, d.z); f = f.normalized() if f.length() > 0.01 else Vector3(0, 0, 1)
			var q := body.get_bone_global_pose(t + 2).basis.get_rotation_quaternion(); var up := body.get_bone_global_pose(t + 1).basis.get_rotation_quaternion(); body.set_bone_pose_rotation(t + 2, (up.inverse() * _arc(d, f * sqrt(maxf(l * l - y * y, 0.0)) + Vector3(0, y, 0)) * q).normalized())
	for s in 2: # hands and elbows rest on the grass, not in it
		var c := 5 + s * 4; var h := body.get_bone_global_pose(c + 3).origin
		if h.y < 0.035: _limb(c + 1, Vector3(h.x, 0.035, h.z))

var holding := false            ## he has the ball in his hands
var grip := Vector3.ZERO        ## middle of his two palms, where the ball is drawn while he holds it
var _hug := 0.0

## The limb the engine plays the ball with really meets it: around the moment of the touch the foot, the head or the hands are carried
## the last centimetres to the ball, and the whole man leans after them if they are still short. A ball in the hands is held by both palms.
var _air := 0.0                ## how far a jump has taken him off the grass
func _touch(a: PackedFloat32Array, o: int, kind_: int, eye: Vector3, dt: float) -> void:
	_air = 0.0
	_hug = 1.0 if holding and dt <= 0.0 else move_toward(_hug, float(holding), dt * (8.0 if holding else 5.0))
	if holding and eye != Vector3.INF: _hold(eye); return
	var part := int(a[o + 103]); var touch := a[o + 8]
	if touch < 0.0 or part == 0 or kind_ < 2 or kind_ > 13: return
	var left := (touch - a[o + 6]) * 0.01; var save := kind_ in [9, 10, 11] and part == 4; var early := 0.30 if save else 0.17; var late := 0.16 if save else 0.09
	var w := smoothstep(0.0, 1.0, 1.0 - left / early) if left > 0.0 else 1.0 - smoothstep(0.0, late, -left)
	if part == 4 and kind_ in [2, 3]: _cushion(left)
	if part == 3 and absf(left) < 0.30: # he goes up to a ball in the air and meets it at the top of the jump; the legs fold a little behind him
		var up := 1.0 - (left / 0.30) * (left / 0.30); var high := clampf(a[o + 102] - 0.04 - (body.get_bone_global_pose(4) * Vector3(0, 0.12, 0.06)).y, 0.0, 0.50) * up
		if high > 0.01:
			_nudge(Vector3(0, high, 0)); _air = high
			for t in [13, 17]: _bend(t, Vector3.RIGHT, 0.5 * high); _bend(t + 1, Vector3.RIGHT, (1.6 if t == 13 else 1.1) * high)
	if w <= 0.0: return
	var ball := body.global_transform.affine_inverse() * Vector3(a[o + 100], maxf(a[o + 102], 0.11), 34.0 - a[o + 101])
	if part <= 2:
		var t := 13 if part == 1 else 17; var ankle := body.get_bone_global_pose(t + 2).origin; var from := ankle - ball; var goal := ball + from.normalized() * minf(from.length(), 0.20); goal.y = maxf(goal.y, minf(ankle.y, 0.10))
		if ball.y > 0.42 and kind_ in [5, 6, 7, 8, 11]: # in the air he hits it with his laces: foot stretched, ball on top of the boot
			var q := body.get_bone_global_pose(t + 2).basis.get_rotation_quaternion(); var f := body.get_bone_global_pose(t + 3).origin - ankle; var long := f.length(); f = f.normalized(); var shin := (ankle - body.get_bone_global_pose(t + 1).origin).normalized()
			var turn := Quaternion.IDENTITY.slerp(_arc(f, (shin * 0.72 + f * 0.28).normalized()), w); var top := turn * q * Vector3.UP; body.set_bone_pose_rotation(t + 2, (body.get_bone_global_pose(t + 1).basis.get_rotation_quaternion().inverse() * turn * q).normalized())
			f = turn * f; top = (top - f * top.dot(f)).normalized(); goal = ball - f * long * 0.55 - top * 0.150
		var hip := body.get_bone_global_pose(t).origin; var span := _rest(t + 1).length() + _rest(t + 2).length() - 0.01; var short := (goal - hip).length() - span
		if short > 0.0: _nudge((goal - hip).normalized() * minf(short, 0.45) * w)
		_leg(t, ankle.lerp(goal, w))
	elif part == 3:
		var brow := body.get_bone_global_pose(4) * Vector3(0, 0.12, 0.06); var d := ball - brow; _nudge(d.normalized() * clampf(d.length() - 0.15, 0.0, 0.40) * w)
	elif save:
		var mid := (body.get_bone_global_pose(8).origin + body.get_bone_global_pose(12).origin) * 0.5; var d := ball - mid; var far := clampf(d.length() - 0.18, 0.0, 0.40)
		_nudge(d.normalized() * far * w * 0.8); _palms(ball, w, true)
	elif kind_ in [2, 3, 11]: # chest, belly or thigh
		var trunk := body.get_bone_global_pose(2) * Vector3(0, 0.05, 0.10); var d := ball - trunk; d.y *= 0.3; _nudge(d.normalized() * clampf(d.length() - 0.13, 0.0, 0.35) * w)

## Taking it on the chest: he leans back and opens his chest to the ball with his arms out for balance, then gives with it as it lands,
## shoulders coming round and knees bending, so it drops dead in front of him.
func _cushion(left: float) -> void:
	var out := smoothstep(0.40, 0.10, left) * (1.0 - smoothstep(0.0, -0.10, left)); var give := smoothstep(0.02, -0.10, left) * (1.0 - smoothstep(-0.22, -0.50, left))
	if out + give < 0.01: return
	for i in 2: body.set_bone_pose_rotation(1 + i, body.get_bone_pose_rotation(1 + i) * Quaternion(Vector3.RIGHT, -0.24 * out + 0.27 * give))
	body.set_bone_pose_rotation(3, body.get_bone_pose_rotation(3) * Quaternion(Vector3.RIGHT, 0.22 * out + 0.10 * give))
	for s in 2: # arms: wide and back, then forward and round
		var c := 6 + s * 4; var m := -1.0 if s == 0 else 1.0; body.set_bone_pose_rotation(c, body.get_bone_pose_rotation(c).slerp((_arc(_rest(c + 1), Vector3(-m * 0.85, -0.62, -0.30 * out + 0.25 * give))).normalized(), 0.65 * maxf(out, give)))
	var sink := 0.05 * give; var feet := [body.get_bone_global_pose(15).origin, body.get_bone_global_pose(19).origin]
	if sink > 0.004 and body.get_bone_pose_position(0).y > 0.7 and feet[0].y < 0.2 and feet[1].y < 0.2: _nudge(Vector3(0, -sink, -0.04 * give)); _leg(13, feet[0]); _leg(17, feet[1])

func _nudge(v: Vector3) -> void: body.set_bone_pose_position(0, body.get_bone_pose_position(0) + v)

## Two bones to a point, the joint between them kept on the side it already bends to.
func _limb(top: int, goal: Vector3) -> void:
	var g := body.get_bone_global_pose(top); var root := g.origin; var mid := body.get_bone_global_pose(top + 1).origin; var x := _rest(top + 1).length(); var y := _rest(top + 2).length(); var d := goal - root; var l := clampf(d.length(), absf(x - y) + 0.05, x + y - 0.004); var u := d.normalized()
	var pole := mid - root; pole -= u * u.dot(pole)
	if pole.length() < 0.01: pole = (Vector3(0, 0, 1) if top > 12 else Vector3(0, -1, -0.3)); pole -= u * u.dot(pole)
	var c := (x * x - y * y + l * l) / (2.0 * l); var first := u * c + pole.normalized() * sqrt(maxf(x * x - c * c, 0.0)); var second := u * l - first
	var up := body.get_bone_global_pose(body.get_bone_parent(top)).basis.get_rotation_quaternion(); var q0 := g.basis.get_rotation_quaternion(); var q1 := body.get_bone_global_pose(top + 1).basis.get_rotation_quaternion()
	var n0 := _arc(q0 * _rest(top + 1), first) * q0; var n1 := _arc(q1 * _rest(top + 2), second) * q1
	body.set_bone_pose_rotation(top, (up.inverse() * n0).normalized()); body.set_bone_pose_rotation(top + 1, (n0.inverse() * n1).normalized())

## A running boot that has come down stays where it came down until it lifts again: the leg gives, not the grass.
var _sole: Array[Dictionary] = [{on = false, at = Vector3.ZERO, off = Vector3.ZERO, was = Vector3.INF}, {on = false, at = Vector3.ZERO, off = Vector3.ZERO, was = Vector3.INF}]
func _tread(dt: float, able: bool) -> void:
	var here := body.global_transform; var back := here.affine_inverse()
	for i in 2:
		var h := _sole[i]; var t := 13 + i * 4; var toe := here * body.get_bone_global_pose(t + 3).origin; var was: Vector3 = h.was; h.was = toe
		if dt <= 0.0 or was == Vector3.INF or was.distance_to(toe) > 0.6: h.on = false; h.off = Vector3.ZERO; continue
		var v := (toe - was) / dt; var flat_ := Vector2(v.x, v.z).length()
		if h.on:
			var gap: Vector3 = h.at - toe; gap.y = 0.0
			if not able or toe.y > 0.060 or v.y > 0.9 or gap.length() > 0.26: h.on = false
			else: h.off = gap
		elif able and toe.y < 0.050 and absf(v.y) < 0.8 and flat_ < maxf(1.7, 0.35 + pace * 0.42): h.on = true; h.at = toe + h.off
		if not h.on: h.off = (h.off as Vector3) * exp(-14.0 * dt)
		var far := (h.off as Vector3).length()
		if far > 0.002: _leg(t, back * (here * body.get_bone_global_pose(t + 2).origin + (h.off as Vector3) + Vector3(0, 0.0 if h.on or toe.y > 0.10 else minf(far * 0.45, 0.07), 0))) # let go: he lifts it over, he does not drag it

func _leg(t: int, goal: Vector3) -> void:
	var foot := body.get_bone_global_pose(t + 2).basis.get_rotation_quaternion(); _limb(t, goal); body.set_bone_pose_rotation(t + 2, (body.get_bone_global_pose(t + 1).basis.get_rotation_quaternion().inverse() * foot).normalized())

## Both palms on the sides of a ball at `at` (his own space), fingers spread round the back of it.
func _palms(at: Vector3, w: float, reach := false) -> void:
	var chest := body.get_bone_global_pose(2); var out := at - chest.origin; var left := chest.basis.x.normalized(); var away := out.normalized(); left = (left - away * left.dot(away)).normalized()
	for s in 2:
		var c := 5 + s * 4; var side_ := left if s == 0 else -left; var hand := body.get_bone_global_pose(c + 3); var wrist := at + side_ * 0.115 - away * 0.085
		var k := w
		if reach and hand.origin.distance_to(wrist) > 0.75: k *= 0.25 # a one-handed save keeps the other arm for the landing
		_limb(c + 1, hand.origin.lerp(wrist, k)); var fingers := (away * 0.92 - side_ * 0.30).normalized(); var palm := -side_; palm = (palm - fingers * palm.dot(fingers)).normalized()
		var f0 := _rest(c + 3).normalized(); var n0 := Vector3(0, -1, 0); n0 = (n0 - f0 * n0.dot(f0)).normalized()
		var turn := Basis(fingers, palm, fingers.cross(palm)) * Basis(f0, n0, f0.cross(n0)).transposed(); var fore := body.get_bone_global_pose(c + 2).basis.get_rotation_quaternion()
		body.set_bone_pose_rotation(c + 3, body.get_bone_pose_rotation(c + 3).slerp((fore.inverse() * turn.get_rotation_quaternion()).normalized(), k))

func _hold(eye: Vector3) -> void:
	var at := body.global_transform.affine_inverse() * eye; var chest := body.get_bone_global_pose(2); var d := at - chest.origin; var l := d.length()
	at = chest.origin + d.normalized() * clampf(l, 0.30, 0.56)
	if throwing > 0.0: # where the recorded hands have it
		at = Vector3.ZERO
		for s in 2: at += body.get_bone_global_pose(8 + s * 4) * (_rest(8 + s * 4).normalized() * 0.07) * 0.5
	_palms(at, _hug)
	grip = Vector3.ZERO
	for s in 2: grip += body.get_bone_global_pose(8 + s * 4) * (_rest(8 + s * 4).normalized() * 0.085) * 0.5
	grip = body.global_transform * grip
const FLESH := {head = 0.115, uparm_L = 0.095, uparm_R = 0.095, chest = 0.12, hips = 0.13, thigh_L = 0.105, thigh_R = 0.105, shin_L = 0.062, shin_R = 0.062, foot_L = 0.055, foot_R = 0.055} ## half-thickness of the body round each joint
static var _ids := {}
## Nothing goes through the grass: the body rests on whatever is lowest, and an arm that would be under it slides out in front.
func _on_grass(k := 1.0) -> void:
	if _ids.is_empty(): for n: String in FLESH: _ids[body.find_bone(n)] = FLESH[n]
	var low := 0.0; for i: int in _ids: low = minf(low, body.get_bone_global_pose(i).origin.y - _ids[i])
	if low < 0.0: body.set_bone_pose_position(0, body.get_bone_pose_position(0) + Vector3(0, -low * k, 0))
	for s in 2:
		var c := 5 + s * 4; var a := body.get_bone_global_pose(c + 1).origin; var e := body.get_bone_global_pose(c + 2).origin; var h := body.get_bone_global_pose(c + 3).origin
		if e.y > 0.055 and h.y > 0.045: continue
		var d := e - a; var l := d.length(); var y := maxf(0.06 - a.y, d.y); var fl := Vector3(d.x, 0, d.z + 0.08); fl = fl.normalized() * sqrt(maxf(l * l - y * y, 0.0)); var ua := fl + Vector3(0, y, 0); var g := h - e; var ll := g.length(); var y2 := maxf(0.05 - (a.y + ua.y), g.y); var f2 := Vector3(g.x, 0, g.z + 0.05).normalized() * sqrt(maxf(ll * ll - y2 * y2, 0.0)); var la := f2 + Vector3(0, y2, 0)
		var q := body.get_bone_global_pose(c).basis.get_rotation_quaternion(); var q1 := q * _arc(_rest(c + 2), q.inverse() * ua); var q2 := q1 * _arc(_rest(c + 3), q1.inverse() * la); body.set_bone_pose_rotation(c + 1, q.inverse() * q1); body.set_bone_pose_rotation(c + 2, q1.inverse() * q2)

func low() -> bool: return body.get_bone_global_pose(0).origin.y < 0.55 ## down on the grass: a tackle, a fall, a save
func bone(n: String) -> Vector3: return body.global_transform * body.get_bone_global_pose(body.find_bone(n)).origin
