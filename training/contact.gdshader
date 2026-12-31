shader_type spatial;
// Where a boot or a body comes close to the ground less light gets under it. One soft spot; COLOR.a = how dark.
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;
varying float much;
void vertex() { much = COLOR.a; VERTEX = VERTEX; }
void fragment() { vec2 p = UV * 2.0 - 1.0; float r = clamp(1.0 - dot(p, p), 0.0, 1.0); ALBEDO = vec3(0.004, 0.008, 0.010); ALPHA = much * r * r; }
