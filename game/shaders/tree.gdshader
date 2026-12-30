// Trees beyond the walls: photographs of real models on a card that faces the pitch. Custom data: which one, how light, turned round.
shader_type spatial;
render_mode unshaded, cull_disabled, alpha_to_coverage;
#include "colour.gdshaderinc"
uniform sampler2D pic : filter_linear_mipmap, repeat_disable;
uniform float night = 0.0;
varying flat vec4 q; varying float high;
void vertex() { q = INSTANCE_CUSTOM; high = VERTEX.y; UV.x = (q.x + mix(0.004, 0.996, q.z > 0.5 ? 1.0 - UV.x : UV.x)) / 3.0; VERTEX.x += sin(TIME * 0.9 + q.y * 40.0) * 0.006 * high * high; }
void fragment() {
	vec4 a = texture(pic, UV); vec3 c = srgb_lin(a.rgb) * q.y * mix(0.55, 1.15, high);
	c *= night > 0.5 ? vec3(0.10, 0.085, 0.06) * mix(1.8, 0.5, high) : vec3(0.78, 0.76, 0.66);
	ALBEDO = to_out(c); ALPHA = clamp((a.a - 0.45) / max(fwidth(a.a), 0.1) + 0.5, 0.0, 1.0); ALPHA_SCISSOR_THRESHOLD = 0.4;
}
