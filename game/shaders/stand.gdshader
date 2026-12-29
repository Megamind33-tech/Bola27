// Stand surfaces. All light is path-traced offline into the second UV set.
shader_type spatial;
render_mode unshaded, cull_disabled;
#include "colour.gdshaderinc"
uniform sampler2D lightmap : filter_linear_mipmap, repeat_disable;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D stain_tex : filter_linear_mipmap;
uniform vec3 tint = vec3(1.0);
uniform float metres = 2.0;
uniform float stain = 0.0;
uniform float level = 1.0;
uniform float gloss = 0.0;
uniform vec3 sky_reflect = vec3(0.3, 0.4, 0.55);
uniform float painted = 0.0; // 1 when tint and gloss come from vertex colour
varying vec3 wpos; varying vec4 paint;
void vertex() { paint = mix(vec4(1.0, 1.0, 1.0, 0.0), COLOR, painted); wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 l = texture(lightmap, UV2).rgb; l = l * l * 4.0;
	vec3 a = to_lin(texture(albedo_tex, UV / metres).rgb) * tint * paint.rgb; float shine = gloss + paint.a;
	vec3 n = texture(normal_tex, UV / metres).xyz * 2.0 - 1.0;
	float detail = 1.0 + 0.55 * (n.x * 0.6 + n.y * 0.7) * (1.0 - step(stain, 0.001));
	float s = texture(stain_tex, vec2(wpos.x * 0.11 + wpos.z * 0.05, wpos.y * 0.02 + wpos.z * 0.04)).r;
	a *= mix(1.0, mix(0.62, 1.12, s), stain);
	float f = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 5.0);
	ALBEDO = to_out(a * l * detail * level + sky_reflect * shine * (0.04 + 0.6 * f));
}
