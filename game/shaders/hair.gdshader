// Short curled hair with a skin fade, grown as thin shells.
shader_type spatial;
render_mode cull_back, specular_disabled;
#include "colour.gdshaderinc"
uniform vec3 colour : source_color = vec3(0.075, 0.055, 0.045);
varying vec3 root; varying vec3 k;
float hash(vec3 p) { p = fract(p * vec3(0.1031, 0.1130, 0.1370)); p += dot(p, p.yzx + 33.33); return fract((p.x + p.y) * p.z); }
void vertex() { root = vec3(UV.x, UV2.x * 4.0, UV.y) * 0.25; k = COLOR.rgb; }
void fragment() {
	vec3 p = root * 560.0; vec3 c = floor(p); float best = 9.0; float id = 0.0;
	for (int i = 0; i < 8; i++) { vec3 o = vec3(float(i & 1), float((i >> 1) & 1), float((i >> 2) & 1)); vec3 q = c + o; float h = hash(q); vec3 d = q + (vec3(h, fract(h * 17.3), fract(h * 41.7)) - 0.5) * 0.7 - p; float l = dot(d, d); if (l < best) { best = l; id = h; } }
	float curl = hash(floor(root * 130.0) + 7.0);
	float tall = (0.55 + 0.45 * id) * mix(1.0, 0.72 + 0.28 * curl, k.b);
	float solid = step(id * 0.9, k.g * 1.15);
	float r = 0.62 * (1.0 - k.r * 0.55);
	float far = clamp(length(fwidth(p)) * 1.6 - 0.4, 0.0, 1.0);
	best = mix(best, 0.0, far); tall = mix(tall, 0.8, far); solid = mix(solid, step(0.55, k.g), step(0.5, far));
	if (k.r > tall || best > r * r * 1.7 || solid < 0.5) discard;
	ALBEDO = to_out(to_lin(colour) * mix(0.35, 1.5, k.r) * (0.75 + 0.5 * id)); ROUGHNESS = 0.8;
}
