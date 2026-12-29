uniform vec3 ball_pos = vec3(0.0, 0.11, 2.2);
// Pitch markings in metres. Touchline at z=0, far touchline at z=68, halfway line at x=0.
float bar(float d, float half_w, float aa) { float h = max(half_w, aa * 0.5); return (1.0 - smoothstep(h - aa * 0.5, h + aa * 0.5, abs(d))) * half_w / h; }
// aa holds the metres covered by one pixel along x and z, so lines stay crisp at grazing angles.
float markings(vec2 p, vec2 aa) {
	aa = max(aa, vec2(0.004)); vec2 q = vec2(abs(p.x), abs(p.y - 34.0)); float both = max(aa.x, aa.y);
	float m = max(bar(q.y - 33.94, 0.06, aa.y), max(bar(p.x, 0.06, aa.x), bar(q.x - 52.44, 0.06, aa.x)));
	vec2 c = p - vec2(0.0, 34.0); float r = length(c); float ra = dot(abs(c) / max(r, 0.01), aa);
	m = max(m, max(bar(r - 9.15, 0.06, ra), 1.0 - smoothstep(0.11, 0.11 + both, r)));
	m = max(m, bar(q.x - 36.0, 0.06, aa.x) * step(q.y, 20.16)); m = max(m, bar(q.y - 20.16, 0.06, aa.y) * step(36.0, q.x));
	m = max(m, bar(q.x - 47.0, 0.06, aa.x) * step(q.y, 9.16)); m = max(m, bar(q.y - 9.16, 0.06, aa.y) * step(47.0, q.x));
	m = max(m, 1.0 - smoothstep(0.11, 0.11 + both, length(q - vec2(41.5, 0.0))));
	vec2 k = q - vec2(41.5, 0.0); float kr = length(k); m = max(m, bar(kr - 9.15, 0.06, dot(abs(k) / max(kr, 0.01), aa)) * step(q.x, 36.0));
	k = q - vec2(52.5, 34.0); kr = length(k); m = max(m, bar(kr - 1.0, 0.06, dot(abs(k) / max(kr, 0.01), aa)));
	return m * step(q.x, 52.5 + aa.x) * step(q.y, 34.0 + aa.y);
}
float stripe(vec2 p, float aa) { float t = fract(p.x / 10.5); float w = aa / 10.5 + 0.004; return smoothstep(0.5 - w, 0.5 + w, t) - smoothstep(1.0 - w, 1.0, t) + 1.0 - smoothstep(0.0, w, t); }
float contact(vec3 w) { float d = length(w.xz - ball_pos.xz); float hgt = max(ball_pos.y - 0.11, 0.0); return 1.0 - 0.72 * (1.0 - smoothstep(0.02, 0.17 + hgt, d)) * exp(-hgt * 7.0); }
// Blades lean toward or away from the viewer in alternate stripes.
vec3 mow(vec3 c, float s, vec3 v) {
	float lean = mix(-1.0, 1.0, s) * v.z * (1.0 - v.y * 0.6);
	c *= 1.12 - 0.24 * lean;
	return mix(c, c * vec3(1.16, 1.05, 0.92), clamp(-lean, 0.0, 1.0) * 0.5);
}
