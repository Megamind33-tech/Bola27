shader_type spatial;
// The lines are thin strips laid on the ground, so that the ground itself need not look for them. UV.x = metres from the middle of the line.
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never, skip_vertex_transform;
uniform vec3 ink = vec3(0.72, 0.73, 0.70);
uniform sampler2D wear : filter_linear_mipmap, repeat_enable, hint_default_black;
varying vec2 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; vec4 p = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); p.xyz *= 0.998; VERTEX = p.xyz; } // a touch nearer, so that it never flickers against the ground
void fragment() { float f = max(fwidth(UV.x), 0.004); ALBEDO = ink; ALPHA = (1.0 - smoothstep(0.05 - f, 0.05 + f, abs(UV.x))) * 0.88 * min(1.0, 0.2 / f) * (1.0 - 0.7 * smoothstep(0.35, 0.9, texture(wear, at * 0.17).r)); }
