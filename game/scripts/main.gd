extends Node3D
const BallSim := preload("res://scripts/ball_sim.gd")
const Stage := preload("res://scripts/stage.gd")
const SPOT := Vector3(0, BallSim.REST_Y, 34)
const HERO := Vector3(0, BallSim.REST_Y, 2.2)
const VIEWS := ["Ball", "Strike", "Broadcast", "Touchline"]
var sim := BallSim.new()
var stage: Node3D
var ball: MeshInstance3D
var cam := Camera3D.new()
var view := ""
var idle := 0.0
var live := false
var path: Array[Vector2] = []
var t0 := 0
var buttons := {}
var hint := Label.new()
var dusk := Button.new()

func _ready() -> void:
	stage = Stage.new(); add_child(stage)
	ball = MeshInstance3D.new(); ball.mesh = stage.model("ball"); add_child(ball)
	var m: ShaderMaterial = stage.shader("ball", {albedo_tex = stage.tex("ball_col.png"), normal_tex = stage.tex("ball_nor.png"), orm_tex = stage.tex("ball_orm.png")})
	ball.material_override = m
	cam.keep_aspect = Camera3D.KEEP_WIDTH; cam.near = 0.03; cam.far = 400.0; add_child(cam); cam.make_current()
	_ui(); show_view("Ball")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="): _shots(a.trim_prefix("--shots="))

func _ui() -> void:
	var layer := CanvasLayer.new(); add_child(layer)
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 8); layer.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 32)
	var safe := DisplayServer.get_display_safe_area().position.x * 1600.0 / maxf(DisplayServer.window_get_size().x, 1.0) if OS.has_feature("mobile") else 0.0
	row.position.x = maxf(32.0, safe + 12.0)
	for v in VIEWS + [""]:
		var b := dusk if v == "" else Button.new(); b.text = v; b.toggle_mode = v != ""; b.custom_minimum_size = Vector2(150 if v else 190, 72); b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 26)
		for s in [["normal", Color(0.02, 0.05, 0.035, 0.72)], ["hover", Color(0.02, 0.05, 0.035, 0.72)], ["pressed", Color(0.94, 0.95, 0.92)], ["hover_pressed", Color(0.94, 0.95, 0.92)]]:
			var box := StyleBoxFlat.new(); box.bg_color = s[1]; box.set_corner_radius_all(6); b.add_theme_stylebox_override(s[0], box)
		b.add_theme_color_override("font_color", Color.WHITE)
		for c in ["font_pressed_color", "font_hover_pressed_color"]: b.add_theme_color_override(c, Color(0.02, 0.09, 0.055))
		row.add_child(b)
		if v: b.pressed.connect(show_view.bind(v)); buttons[v] = b
	dusk.pressed.connect(_swap_light)
	dusk.text = "Play by day"
	hint.text = "Swipe up to strike. Bend the swipe to curl it."; hint.add_theme_font_size_override("font_size", 28)
	hint.add_theme_constant_override("outline_size", 8); hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6)); layer.add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 40); hint.grow_horizontal = Control.GROW_DIRECTION_BOTH

func _swap_light() -> void:
	var was: bool = stage.night
	remove_child(stage); stage.queue_free()
	stage = Stage.new(); stage.night = not was; add_child(stage)
	dusk.text = "Play at night" if was else "Play by day"; show_view(view)

func show_view(v: String) -> void:
	view = v
	for k in buttons: buttons[k].set_pressed_no_signal(k == v)
	hint.visible = v == "Strike"
	_place(HERO if v in ["Ball", "Touchline"] else SPOT)
	cam.attributes = null
	match v:
		"Ball":
			_look(Vector3(-0.40, 0.15, 3.32), Vector3(0.03, 0.185, 2.2), 42)
			var a := CameraAttributesPractical.new(); a.dof_blur_far_enabled = true; a.dof_blur_far_distance = 1.6; a.dof_blur_far_transition = 7.0; a.dof_blur_amount = 0.06; cam.attributes = a
		"Broadcast": _look(Vector3(-9, 19, 80), Vector3(2, 6.0, 0), 31)
		"Touchline": _look(Vector3(-41, 1.65, 7), Vector3(4, 10.5, -15), 24)
		"Strike": _follow(1.0)
	stage.grow_blades(cam.position, 5.0)

func _look(from: Vector3, to: Vector3, lens: float) -> void:
	cam.position = from; cam.look_at(to); cam.fov = rad_to_deg(2.0 * atan(18.0 / lens))

func _place(p: Vector3) -> void:
	sim = BallSim.new(); sim.pos = p; idle = 0.0; live = false
	var n := Vector3(0, 1.618, -1).normalized(); var d := (Vector3(-0.05, 0.19, 1.12)).normalized()
	sim.rot = Quaternion(d, 0.5) * Quaternion(n, d); _sync()

func _sync() -> void:
	ball.position = sim.pos; ball.quaternion = sim.rot; stage.track_ball(sim.pos)

func _follow(k: float) -> void:
	var want := Vector3(sim.pos.x * 0.8, 1.15 + sim.pos.y * 0.35, sim.pos.z + 3.6)
	cam.position = cam.position.lerp(want, k); cam.look_at(sim.pos + Vector3(0, 0.75 - 0.08 * minf(sim.pos.y, 6.0), -2)); cam.fov = 62

func _physics_process(dt: float) -> void:
	if not live: return
	sim.advance(dt)
	sim.collide_wall(-3.3, 1.0, 0.45); sim.collide_wall(-7.7, 2.0, 0.5)
	_sync()
	idle = idle + dt if sim.asleep() or sim.pos.z < -8.0 else 0.0
	if idle > 1.2: show_view(view)

func _process(dt: float) -> void:
	if view == "Strike": _follow(1.0 - exp(-5.0 * dt)); stage.grow_blades(cam.position, 5.0)

func _unhandled_input(e: InputEvent) -> void:
	if view != "Strike": return
	if e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.device == InputEvent.DEVICE_ID_EMULATION):
		if e.pressed: path = [e.position]; t0 = Time.get_ticks_msec()
		elif path.size() > 2: _swipe()
	elif (e is InputEventScreenDrag or e is InputEventMouseMotion) and not path.is_empty(): path.append(e.position)

func _swipe() -> void:
	var a := path[0]; var b := path[-1]; var mid := path[path.size() / 2]; path = []
	if a.y - b.y < 60.0: return
	var secs := maxf((Time.get_ticks_msec() - t0) / 1000.0, 0.06)
	var bow := (mid - a.lerp(b, 0.5)).dot((b - a).orthogonal().normalized())
	strike((b.x - a.x) / (a.y - b.y), clampf((b - a).length() / secs / 130.0, 9.0, 32.0), clampf((a.y - b.y) / 900.0, 0.08, 0.5), clampf(-bow / 60.0, -1.0, 1.0))

## side: sideways per metre forward. power: m/s. loft: 0 to 0.5. curl: -1 (right) to 1 (left).
func strike(side: float, power: float, loft: float, curl: float) -> void:
	sim.strike(Vector3(side, loft, -1).normalized() * power, Vector3(18, curl * 60.0, 0)); idle = 0.0; live = true

func _shots(dir: String) -> void:
	var day := "--day" in OS.get_cmdline_user_args()
	if day: _swap_light()
	for v in VIEWS:
		show_view(v)
		for i in 4: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(dir + ("/d_" if day else "/g_") + v + ".png")
		print(v, " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	show_view("Strike"); strike(0.10, 27.0, 0.36, 0.7)
	for i in 55: _physics_process(1.0 / 60.0); _process(1.0 / 60.0)
	set_physics_process(false); set_process(false)
	for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir + ("/d_" if day else "/g_") + "Flight.png")
	get_tree().quit()
