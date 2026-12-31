// A club's emblem: the badge, its ground in two colours, a rim of metal, and the sign on it with its own outline and light. From distances, so it is sharp at any size.
shader_type canvas_item;
uniform sampler2D signs : filter_linear_mipmap, repeat_disable;
uniform int shape = 0; // 11 = no badge, only the sign
uniform int field = 0;
uniform int sign_ = 0;
uniform vec3 a = vec3(0.1, 0.2, 0.5);
uniform vec3 b = vec3(0.9);
uniform vec3 c = vec3(1.0);
uniform vec3 rim = vec3(0.95, 0.75, 0.2);
uniform vec3 at = vec3(0.5, 0.5, 0.7); // where the sign is, and how large
float cell(vec2 p, int n, int ch) { p = clamp(p, 0.004, 0.996); return (texture(signs, (vec2(float(n % 8), float(n / 8)) + p) / vec2(8.0, 7.0))[ch] - 0.5) * 0.15; } // in widths of a cell
float edge(float d, float at_, float e) { return smoothstep(at_ - e, at_ + e, d); }
void fragment() {
	vec2 p = UV; float e = max(fwidth(p.x), fwidth(p.y)) * 0.75 + 0.0006; float o = 0.0; vec3 q = vec3(0.0); vec3 dark = a * 0.16 + vec3(0.008, 0.01, 0.018); bool free = shape == 11;
	if (!free) {
		float d = cell(p, shape, 2); vec2 g = vec2(cell(p + vec2(0.012, 0.0), shape, 2) - cell(p - vec2(0.012, 0.0), shape, 2), cell(p + vec2(0.0, 0.012), shape, 2) - cell(p - vec2(0.0, 0.012), shape, 2)) / 0.024;
		vec2 m = p - 0.5; float w = 0.0;
		if (field == 1) w = edge(m.x, 0.0, e); else if (field == 2) w = abs(edge(m.x, 0.0, e) - edge(p.y, 0.47, e)); else if (field == 3) w = edge(abs(fract(m.x / 0.21 + 0.25) - 0.5) * 0.21, 0.0525, e);
		else if (field == 4) w = edge(abs(fract(m.y / 0.21) - 0.5) * 0.21, 0.0525, e); else if (field == 5) w = 1.0 - edge(abs(m.x + m.y) * 0.707, 0.11, e); else if (field == 6) w = 1.0 - edge(abs(p.y - 0.74 + abs(m.x) * 0.75), 0.085, e);
		else if (field == 7) w = 1.0 - edge(min(abs(m.x), abs(p.y - 0.42)), 0.055, e); else if (field == 8) { float t = fract(atan(m.x, -m.y) / 6.2832 * 12.0); w = edge(abs(t - 0.5), 0.25, e / max(length(m), 0.02) * 1.9); } else if (field == 9) { vec2 k = fract(p * 4.0) - 0.5; w = edge(k.x * k.y, 0.0, e * 1.5); }
		else if (field == 10) w = edge(p.y, 0.34, e);
		q = mix(a, b, w) * (1.12 - 0.42 * p.y); q *= 1.0 - 0.30 * smoothstep(0.060, 0.030, d); q += 0.05 * smoothstep(0.35, -0.2, length(p - vec2(0.36, 0.2)));
		float metal = 0.5 + 0.5 * dot(normalize(g + 1e-5), normalize(vec2(0.55, 0.85))) * (d > 0.0245 ? 1.0 : -1.0); vec3 r = rim * (0.55 + 0.75 * metal) + 0.12 * pow(metal, 6.0);
		q = mix(dark, q, edge(d, 0.038, e)); q = mix(r, q, edge(d, 0.034, e)); q = mix(dark, q, edge(d, 0.013, e)); o = edge(d, 0.0, e);
	}
	vec2 s = (p - at.xy) / at.z + 0.5; if (all(greaterThan(s, vec2(0.0))) && all(lessThan(s, vec2(1.0)))) {
		float big = at.z; float whole = cell(s, sign_, 1) * big; float ink = cell(s, sign_, 0) * big; float in_ = free ? 1.0 : edge(cell(p, shape, 2), 0.036, e);
		if (free) { float z = edge(whole, -0.040, e); q = rim * (1.1 - 0.4 * p.y); o = z; }
		q = mix(q, dark, edge(whole, -0.016, e) * in_); q = mix(q, mix(c, a, 0.72) * 0.55, edge(whole, 0.0, e) * in_);
		vec2 g = vec2(cell(s + vec2(0.012, 0.0), sign_, 0) - cell(s - vec2(0.012, 0.0), sign_, 0), cell(s + vec2(0.0, 0.012), sign_, 0) - cell(s - vec2(0.0, 0.012), sign_, 0)) / 0.024; float lit = dot(g, vec2(0.45, 0.9)) * (1.0 - smoothstep(0.0, 0.020 * big, ink));
		q = mix(q, c * (1.10 - 0.34 * s.y) * (1.0 + 0.35 * lit) + 0.10 * max(lit, 0.0), edge(ink, 0.0, e) * in_);
	}
	COLOR = vec4(clamp(q, 0.0, 1.0), o * COLOR.a);
}
