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
	// warm-up track: two rubber lanes round the grass
	vec2 q = abs(w.xz - vec2(0.0, 34.0)) - vec2(52.5, 34.0); float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0); float wd = max(aa, 0.004);
	float on = smoothstep(1.75 - wd, 1.75 + wd, d) * (1.0 - smoothstep(4.15 - wd, 4.15 + wd, d));
	if (on > 0.0) {
		float grit = texture(stain_tex, p * 3.1).r * 0.6 + texture(stain_tex, p * 0.7).r * 0.4; vec3 rubber = vec3(0.135, 0.030, 0.019) * mix(0.72, 1.28, grit) * gain.x * 0.62;
		float line = 0.0; for (int i = 0; i < 3; i++) { float o = abs(d - (1.80 + float(i) * 1.15)); line = max(line, 1.0 - smoothstep(0.025, 0.025 + wd, o)); }
		c = mix(c, mix(rubber, vec3(0.42), line * 0.75), on);
	}
	// past the track the ground is paved, as in any stadium: no meadow
	float paved = smoothstep(4.45 - wd, 4.45 + wd, d);
	if (paved > 0.0) { float grit = texture(stain_tex, p * 0.35).r * 0.5 + texture(stain_tex, p * 2.3).r * 0.5; vec2 slab = abs(fract(p / 1.2) - 0.5); float joint = smoothstep(0.5 - 0.008 - aa, 0.5, max(slab.x, slab.y)) * (1.0 - smoothstep(0.05, 0.2, aa)); c = mix(c, vec3(0.040, 0.042, 0.045) * mix(0.75, 1.25, grit) * gain.x * (1.0 - 0.35 * joint), paved); }
	ALBEDO = to_out(c * contact(w) * mix(0.30, 1.0, sunlit(w))); ROUGHNESS = 1.0;
}
