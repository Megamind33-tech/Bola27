// What a person of the crowd does, read from a texture of recorded movements (art/folk.py). Pictures of each movement, and where they begin:
uniform highp sampler2D moves : filter_nearest, repeat_disable;
uniform float clock = 0.0;
uniform int wide = 1000; // columns of one person; the last two are his head
const int MANY[8] = int[8](8, 8, 20, 24, 8, 20, 4, 12);
const int FROM[8] = int[8](0, 8, 16, 36, 60, 68, 88, 92);
void rows(int move, float t, out int a, out int b, out float f) {
	int n = MANY[move]; float s;
	if (move == 5) { s = fract(t) * float(n); a = min(int(s), n - 1); b = a + 1 == n ? 0 : a + 1; } // walking goes round
	else { s = abs(fract(t) * 2.0 - 1.0) * float(n - 1); a = int(s); b = min(a + 1, n - 1); } // the others there and back again
	f = s - floor(s); a += FROM[move]; b += FROM[move];
}
vec3 turned(vec4 q, vec3 v) { return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v); }
// at: his column and first row. stiff: it is part of his head, at v, looking n.
void take(int move, float t, ivec2 at, bool stiff, vec3 v, vec3 m, out vec3 p, out vec3 n) {
	int a, b; float f; rows(move, t, a, b, f);
	if (stiff) {
		vec3 o = mix(texelFetch(moves, ivec2(at.x, at.y + a), 0).xyz, texelFetch(moves, ivec2(at.x, at.y + b), 0).xyz, f); vec4 x = texelFetch(moves, ivec2(at.x + 1, at.y + a), 0), y = texelFetch(moves, ivec2(at.x + 1, at.y + b), 0); x = normalize(mix(x, dot(x, y) < 0.0 ? -y : y, f));
		p = turned(x, v) + o; n = turned(x, m); return;
	}
	vec4 x = texelFetch(moves, ivec2(at.x, at.y + a), 0); p = mix(x.xyz, texelFetch(moves, ivec2(at.x, at.y + b), 0).xyz, f);
	vec2 o = vec2(floor(x.w / 45.0), mod(x.w, 45.0)) / 22.0 - 1.0; n = vec3(o.x, 1.0 - abs(o.x) - abs(o.y), o.y); if (n.y < 0.0) n.xz = (1.0 - abs(n.zx)) * sign(n.xz); n = normalize(n);
}
// Somebody who walks past, out on one side and back on the other, half a round at each end. road: how long his way is (and behind the point a tenth of the half between the two sides), how far he gets with two steps, how fast he goes, how far along he was.
// -> where he is on it, how far to the side, how far he has come, and how far he has turned.
vec4 stroll(vec4 road) {
	float d = floor(road.x), h = fract(road.x) * 10.0, b = h * PI, s = road.w + road.z * clock, u = mod(s, 2.0 * (d + b));
	if (u < d) return vec4(u, h, s, 0.0);
	u -= d; if (u < b) return vec4(d + h * sin(u / h), h * cos(u / h), s, -u / h);
	u -= b; if (u < d) return vec4(d - u, -h, s, -PI);
	u -= d; return vec4(-h * sin(u / h), -h * cos(u / h), s, -PI - u / h);
}
vec3 along(float way, vec4 s) { return vec3(sin(way), 0.0, cos(way)) * s.x + vec3(cos(way), 0.0, -sin(way)) * s.y; }
