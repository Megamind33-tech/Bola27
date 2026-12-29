// Day matches: which points the stand roofs leave in shade. sun_dir.xyz points at the sun, w is 1 by day.
global uniform vec4 sun_dir;
float sunlit(vec3 w) {
	if (sun_dir.w < 0.5) return 1.0;
	vec2 p = w.xz + sun_dir.xz / sun_dir.y * max(27.0 - w.y, 0.0); vec2 q = vec2(abs(p.x), abs(p.y - 34.0)); float e = 0.35;
	float a = smoothstep(42.0 - e, 42.0 + e, q.y) * (1.0 - smoothstep(71.0, 71.6, q.y)) * (1.0 - smoothstep(52.3 - e, 52.3 + e, q.x));
	float b = smoothstep(63.5 - e, 63.5 + e, q.x) * (1.0 - smoothstep(92.5, 93.1, q.x)) * (1.0 - smoothstep(36.3 - e, 36.3 + e, q.y));
	float ga = smoothstep(0.30, 0.42, abs(fract(p.x / 4.0) - 0.5)) * (1.0 - smoothstep(46.5, 48.0, q.y)); // light through the clear front sheets
	float gb = smoothstep(0.30, 0.42, abs(fract(p.y / 4.0) - 0.5)) * (1.0 - smoothstep(68.0, 69.5, q.x));
	return 1.0 - max(a * (1.0 - 0.75 * ga), b * (1.0 - 0.75 * gb));
}
