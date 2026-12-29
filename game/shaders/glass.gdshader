shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
#include "colour.gdshaderinc"
uniform vec3 tint = vec3(0.30, 0.38, 0.42);
uniform float base_alpha = 0.16;
void fragment() { float f = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 4.0); ALBEDO = to_out(mix(tint * 0.5, vec3(0.62, 0.72, 0.85), f)); ALPHA = mix(base_alpha, 0.7, f); }
