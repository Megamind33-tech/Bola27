// Real grass blades around the lens. They shrink into the pitch texture with distance.
shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "colour.gdshaderinc"
#include "turf.gdshaderinc"
#include "sunshade.gdshaderinc"
uniform vec3 gain = vec3(1.0);
uniform float reach = 5.0;
uniform vec3 eye = vec3(0.0);
varying vec3 w; varying float t; varying float q;
void vertex() {
	vec3 base = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = distance(base.xz, eye.xz); float k = 1.0 - smoothstep(reach * 0.25, reach, d);
	vec2 off = base.xz - ball_pos.xz; float r = length(off);
	float press = (1.0 - smoothstep(0.05, 0.125, r)) * (1.0 - smoothstep(0.112, 0.16, ball_pos.y));
	VERTEX.y *= k * (1.0 - 0.75 * press); w = base; t = UV.y; q = UV.x;
	NORMAL = normalize(NORMAL * 0.18 + vec3(0.0, 1.0, 0.0));
}
void fragment() {
	vec3 c = mix(vec3(0.034, 0.090, 0.012), vec3(0.100, 0.180, 0.030), q);
	c = mix(c, vec3(0.17, 0.18, 0.06), step(0.95, q) * 0.5);
	c *= mix(0.30, 1.30, t * t);
	c = mow(c, stripe(w.xz, 0.01), normalize(CAMERA_POSITION_WORLD - w)) * vec3(0.92, 1.12, 0.9) * gain;
	c = mix(c, vec3(0.55, 0.57, 0.50) * mix(0.45, 1.0, t), step(0.5, markings(w.xz, vec2(0.004))));
	ALBEDO = to_out(c * contact(w) * mix(0.30, 1.0, sunlit(w))); ROUGHNESS = 1.0; BACKLIGHT = c * 0.35;
}
