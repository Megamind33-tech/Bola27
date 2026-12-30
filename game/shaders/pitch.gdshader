shader_type spatial;
render_mode specular_disabled;
#include "colour.gdshaderinc"
#include "turf.gdshaderinc"
#include "sunshade.gdshaderinc"
uniform vec3 gain = vec3(1.0);
uniform sampler2D turf : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D stain_tex : filter_linear_mipmap;
uniform vec4 oval = vec4(0.0); // a running track: half length, half width, corner radius and breadth
uniform sampler2DArray surf : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float night = 0.0;
uniform vec3 track = vec3(0.30, 0.065, 0.035);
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
	c = mow(c, s, v) * vec3(1.85, 2.50, 0.92) * gain;
	float n = texture(stain_tex, p * 0.021).r * 0.6 + texture(stain_tex, p * 0.09).r * 0.4;
	c *= mix(0.74, 1.24, n);
	c = mix(c, vec3(0.50, 0.53, 0.45) * mix(1.0, a.g / far.g, 0.7), markings(p, ax) * mix(0.50, 0.78, n)); // worn chalk, grass shows through
	// plain artificial grass between the lines and the boards; the warm-up strip lies behind the boards (crew.gd)
	vec2 q = abs(w.xz - vec2(0.0, 34.0)) - vec2(52.5, 34.0); float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0); float wd = max(aa, 0.004);
	float mat = smoothstep(1.75 - wd, 1.75 + wd, d);
	if (mat > 0.0) { float grit = texture(stain_tex, p * 3.1).r * 0.5 + texture(stain_tex, p * 0.7).r * 0.5; c = mix(c, vec3(0.022, 0.060, 0.016) * mix(0.8, 1.2, grit) * gain.y, mat); }
	// past the track the ground is paved, as in any stadium: no meadow
	float paved = smoothstep(4.45 - wd, 4.45 + wd, d);
	if (paved > 0.0) { float grit = texture(stain_tex, p * 0.35).r * 0.5 + texture(stain_tex, p * 2.3).r * 0.5; vec2 slab = abs(fract(p / 1.2) - 0.5); float joint = smoothstep(0.5 - 0.008 - aa, 0.5, max(slab.x, slab.y)) * (1.0 - smoothstep(0.05, 0.2, aa)); c = mix(c, vec3(0.040, 0.042, 0.045) * mix(0.75, 1.25, grit) * gain.x * (1.0 - 0.35 * joint), paved); }
	if (oval.w > 0.0) {
		vec2 o = abs(w.xz - vec2(0.0, 34.0)) - oval.xy + oval.z; float t = -(length(max(o, vec2(0.0))) + min(max(o.x, o.y), 0.0) - oval.z); // metres in from its outer edge
		float in_ = smoothstep(oval.w - wd, oval.w + wd, t); float grit = texture(stain_tex, p * 0.8).r * 0.5 + texture(stain_tex, p * 4.0).r * 0.5; float lane = 1.0 - smoothstep(0.03, 0.05 + aa, abs(fract(t / 1.22 + 0.5) - 0.5) * 1.22);
		vec3 run = mix(track * 0.42, vec3(0.45), lane * 0.75 * min(1.0, 0.06 / aa)) * mix(0.8, 1.2, grit) * gain.x; vec3 lawn = vec3(0.030, 0.075, 0.018) * mix(0.75, 1.25, grit) * gain.y;
		c = mix(c, mix(run, mix(c, lawn, smoothstep(4.45 - wd, 4.45 + wd, d)), in_), step(0.0, t) * smoothstep(3.0, 3.1, d));
	}
	float road = smoothstep(24.0, 24.4, d); if (road > 0.0) { // streets and car parks beyond the walls, paler with distance
		vec3 t = to_lin(texture(surf, vec3(p / 5.0, 5.0)).rgb) * mix(0.8, 1.25, texture(stain_tex, p * 0.011).r) * (night > 0.5 ? 0.35 : 0.85); float k = 1.0 - exp(-max(length(CAMERA_POSITION_WORLD - w) - 60.0, 0.0) * (night > 0.5 ? 0.0010 : 0.00085)); c = mix(c, mix(t, night > 0.5 ? vec3(0.030, 0.038, 0.060) : vec3(0.42, 0.52, 0.66), k), road); }
	ALBEDO = to_out(c * contact(w) * mix(0.30, 1.0, sunlit(w))); ROUGHNESS = 1.0;
}
