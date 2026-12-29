// Locks of hair for close-ups: light runs along the strands, roots sit in shade, every lock has its own tone.
shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, specular_disabled;
#include "colour.gdshaderinc"
#include "sunshade.gdshaderinc"
uniform sampler2D strand_tex : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 dye = vec3(0.02);
varying vec3 w; varying vec3 along; varying float shade; varying float open;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; along = normalize((MODELVIEW_MATRIX * vec4(TANGENT, 0.0)).xyz); shade = COLOR.r; open = COLOR.g; }
void fragment() {
	vec4 t = texture(strand_tex, UV); ALPHA = clamp(t.a * 1.5, 0.0, 1.0) * smoothstep(0.0, 0.10, UV.y); 
	vec3 a = max(dye, vec3(0.010, 0.008, 0.007)); a *= mix(0.60, 1.30, shade) * (0.45 + 1.15 * t.r); a = mix(a, a * vec3(1.06, 1.0, 0.93), UV.y * 0.8); a = mix(vec3(dot(a, vec3(0.3, 0.6, 0.1))), a, 0.72); // tips are bleached a little by the sun
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = to_out(a * mix(0.30, 1.0, open) * mix(0.42, 1.0, sunlit(w))); ROUGHNESS = 1.0; SPECULAR = 0.0; AO = mix(0.4, 0.95, open);
}
void light() {
	float nl = clamp(dot(NORMAL, LIGHT) * 0.65 + 0.35, 0.0, 1.0); float at = mix(1.0, ATTENUATION, 0.7) / PI; DIFFUSE_LIGHT += nl * at * LIGHT_COLOR;
	vec3 h = normalize(VIEW + LIGHT); float th = dot(normalize(along + NORMAL * (0.10 + (shade - 0.5) * 0.25)), h); float s = sqrt(max(1.0 - th * th, 0.0));
	SPECULAR_LIGHT += (pow(s, 60.0) * 0.030 + pow(s, 14.0) * 0.014 * (0.4 + shade)) * open * nl * at * LIGHT_COLOR;
}
