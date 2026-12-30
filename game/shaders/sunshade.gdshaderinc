// Day matches: which points the stand roofs leave in shade. sun_dir.xyz points at the sun, w is 1 by day.
// The roof is a ring round the pitch: roof_line is the front row (half length, half width, corner radius) and the roof's height;
// roof_deep how far back it reaches over each side (z-, z+, x-, x+), 0 where there is none; roof_open how far behind the front row it begins, and 1 in y when the corners are open.
global uniform vec4 sun_dir;
global uniform vec4 roof_line;
global uniform vec4 roof_deep;
global uniform vec4 roof_open;
float sunlit(vec3 w) {
	if (sun_dir.w < 0.5) return 1.0;
	vec2 p = w.xz + sun_dir.xz / sun_dir.y * max(roof_line.w - w.y, 0.0) - vec2(0.0, 34.0); vec2 q = abs(p) - roof_line.xy + roof_line.z; const float e = 0.35;
	float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - roof_line.z;
	float deep = q.x > q.y ? (p.x < 0.0 ? roof_deep.z : roof_deep.w) : (p.y < 0.0 ? roof_deep.x : roof_deep.y);
	float clear = 1.0 - 0.45 * (1.0 - smoothstep(roof_open.x + 2.5, roof_open.x + 3.5, d)); // light comes through the front sheets
	float shut = 1.0 - roof_open.y * step(1.0, min(q.x, q.y));
	return 1.0 - smoothstep(roof_open.x - e, roof_open.x + e, d) * (1.0 - smoothstep(deep - e, deep + e, d)) * step(1.0, deep) * clear * shut;
}
