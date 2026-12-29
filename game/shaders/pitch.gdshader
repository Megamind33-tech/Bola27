shader_type spatial;
render_mode specular_disabled;
#include "colour.gdshaderinc"
#include "turf.gdshaderinc"
#include "sunshade.gdshaderinc"
uniform vec3 gain = vec3(1.0);
uniform sampler2D turf : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D stain_tex : filter_linear_mipmap;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = w.xz; vec2 ax = abs(dFdx(p)) + abs(dFdy(p)); float aa = max(length(dFdx(p)), length(dFdy(p)));
	vec3 v = normalize(CAMERA_POSITION_WORLD - w);
	float s = stripe(p, aa);
	vec3 a = to_lin(texture(turf, p).rgb);
	vec3 b = to_lin(texture(turf, mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * p * 0.37).rgb);
	vec3 far = to_lin(textureLod(turf, vec2(0.5), 10.0).rgb);
	vec3 c = a * mix(vec3(1.0), b / far, 0.45);
	c = mow(c, s, v) * vec3(1.45, 1.95, 1.10) * gain;
	float n = texture(stain_tex, p * 0.021).r * 0.6 + texture(stain_tex, p * 0.09).r * 0.4;
	c *= mix(0.74, 1.24, n);
	c = mix(c, vec3(0.50, 0.53, 0.45) * mix(1.0, a.g / far.g, 0.7), markings(p, ax) * mix(0.50, 0.78, n)); // worn chalk, grass shows through
	ALBEDO = to_out(c * contact(w) * mix(0.30, 1.0, sunlit(w))); ROUGHNESS = 1.0;
}
