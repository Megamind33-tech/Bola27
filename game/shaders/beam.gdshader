// Night haze under each bank of lamps. A soft additive sheet, brightest at the lamp.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "colour.gdshaderinc"
uniform float power = 0.055;
void fragment() {
	float x = abs(UV.x - 0.5) * 2.0; float w = mix(0.22, 1.0, UV.y); float side = 1.0 - smoothstep(0.15, 1.0, x / w);
	float f = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = to_out(vec3(0.72, 0.84, 1.0) * power * side * side * pow(1.0 - UV.y, 1.6) * smoothstep(0.0, 0.03, UV.y) * smoothstep(0.05, 0.45, f)); ALPHA = 1.0;
}
