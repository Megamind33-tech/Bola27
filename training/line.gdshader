shader_type spatial;
// The white lines are thin strips laid on the grass, so that the grass itself need not look for them. UV.x = metres from the middle of the line.
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never, skip_vertex_transform;
void vertex() { vec4 p = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); p.xyz *= 0.998; VERTEX = p.xyz; } // a touch nearer, so that it never flickers against the grass
void fragment() { float f = max(fwidth(UV.x), 0.004); ALBEDO = vec3(0.72, 0.73, 0.70); ALPHA = (1.0 - smoothstep(0.06 - f, 0.06 + f, abs(UV.x))) * 0.85 * min(1.0, 0.2 / f); }
