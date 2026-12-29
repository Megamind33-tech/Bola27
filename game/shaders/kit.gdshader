// Match fabric: printed colour, knit close up, soft sheen at grazing angles.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
#include "colour.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D knit_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 knit = vec2(14.0, 12.0);
uniform float weave = 0.35;
uniform float rough = 0.78;
uniform float sheen = 0.25;
varying float ao;
void vertex() { ao = COLOR.r; }
void fragment() {
	vec3 a = to_lin(texture(albedo_tex, UV).rgb);
	vec3 n = texture(knit_tex, UV * knit).xyz; float fade = clamp(1.0 - length(fwidth(UV * knit)) * 3.0, 0.0, 1.0);
	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), n, fade); NORMAL_MAP_DEPTH = weave;
	float k = mix(0.45, 1.0, ao);
	if (!FRONT_FACING) { k *= 0.35; NORMAL = -NORMAL; }
	float f = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	ALBEDO = to_out(a * k * (1.0 + sheen * f)); ROUGHNESS = rough; SPECULAR = 0.25; AO = ao;
}
