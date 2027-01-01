class_name Town extends Node3D
## What stands round a street court, built by art/town.py: houses, towers, trees, cars, or the hall. Everything solid is one mesh for each of four directions, the leaves another; its light was worked out beforehand.
const LIST := {
	"estate": {"floor": Vector2(32, 21), "sun": Vector2(2.45, 46), "haze": Color(0.70, 0.77, 0.84), "thick": 0.0012},
	"roof": {"floor": Vector2(30.35, 17.85), "sun": Vector2(2.25, 19), "haze": Color(0.66, 0.53, 0.52), "thick": 0.0019},
	"beach": {"floor": Vector2(90, 60), "sun": Vector2(2.4, 48), "haze": Color(0.66, 0.79, 0.90), "thick": 0.0010, "sea": -36.0},
	"school": {"floor": Vector2(29.6, 18.8), "sun": Vector2(0, 60), "haze": Color(0.8, 0.8, 0.8), "thick": 0.0},
}
var _sides := [] ## [mesh, which way out]
var _t := 0.0
var _moving := [] ## what wind and waves move

func _init(where: String) -> void:
	var p: Dictionary = LIST[where]; var f := FileAccess.open("res://assets/town/%s.bin" % where, FileAccess.READ); var wall := ShaderMaterial.new(); wall.shader = load("res://town.gdshader"); var leaf := ShaderMaterial.new(); leaf.shader = load("res://leaf.gdshader")
	wall.set_shader_parameter("surfaces", Pic.of("res://assets/town/surfaces.jpg")); wall.set_shader_parameter("light", Pic.of("res://assets/town/%s.png" % where)); leaf.set_shader_parameter("atlas", Pic.of("res://assets/town/leaves.png")); _moving.append(leaf)
	for m: ShaderMaterial in [wall, leaf]: m.set_shader_parameter("haze", p.haze); m.set_shader_parameter("thick", p.thick)
	for i in 8:
		var n := f.get_32(); var t := f.get_32()
		if n == 0: continue
		var r := []; r.resize(Mesh.ARRAY_MAX); r[Mesh.ARRAY_VERTEX] = f.get_buffer(n * 12).to_vector3_array(); r[Mesh.ARRAY_TEX_UV] = f.get_buffer(n * 8).to_vector2_array(); r[Mesh.ARRAY_TEX_UV2] = f.get_buffer(n * 8).to_vector2_array()
		var raw := f.get_buffer(n * 4); r[Mesh.ARRAY_CUSTOM0] = raw; r[Mesh.ARRAY_INDEX] = f.get_buffer(t * 4).to_int32_array(); var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); _sides.append([_put(mesh, wall if i < 4 else leaf), Vector2(0, -1).rotated(PI / 2 * (i % 4))])
	if where == "school": return
	if Cars.ROADS.has(where): var up := deg_to_rad(p.sun.y); cars = Cars.new(where, Vector3(sin(p.sun.x) * cos(up), sin(up), -cos(p.sun.x) * cos(up)), p.haze, p.thick); add_child(cars)
	var ball := SphereMesh.new(); ball.radius = 1500.0; ball.height = 3000.0; ball.radial_segments = 32; ball.rings = 16; ball.flip_faces = true; var air := ShaderMaterial.new(); air.shader = load("res://sky.gdshader"); air.set_shader_parameter("photo", Pic.of("res://assets/town/%s_sky.jpg" % where)); air.set_shader_parameter("haze", p.haze); _put(ball, air); _sky = air
	if p.has("sea"):
		var sea := PlaneMesh.new(); sea.size = Vector2(2600, 1300); sea.center_offset = Vector3(0, 0.03, p.sea - 650.0); var water := ShaderMaterial.new(); water.shader = load("res://sea.gdshader"); water.set_shader_parameter("noise", Pic.of("res://assets/places/wear.jpg")); water.set_shader_parameter("shore", p.sea); water.set_shader_parameter("haze", p.haze); _put(sea, water); _moving.append(water)
var cars: Cars
var _sky: ShaderMaterial
func sun(az: float) -> void: if _sky: _sky.set_shader_parameter("sun", az)
func _put(m: Mesh, mt: Material) -> MeshInstance3D: var q := MeshInstance3D.new(); q.mesh = m; q.material_override = mt; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(q); return q
func _process(dt: float) -> void: _t += dt; for m: ShaderMaterial in _moving: m.set_shader_parameter("clock", _t)
