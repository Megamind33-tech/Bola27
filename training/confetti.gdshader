// Paper in the colours of the winners: two cannons beside them, and then it rains for as long as they celebrate. The whole way of every piece is known from its four random numbers; it stays where it has fallen.
shader_type spatial;
render_mode cull_disabled, shadows_disabled, specular_disabled;
uniform float clock = -1.0; // seconds since the cannons
uniform float top = 9.0;
varying vec3 ink; varying float lit;
mat3 about(vec3 a, float w) { float c = cos(w), s = sin(w), d = 1.0 - c; return mat3(vec3(d * a.x * a.x + c, d * a.x * a.y + s * a.z, d * a.x * a.z - s * a.y), vec3(d * a.x * a.y - s * a.z, d * a.y * a.y + c, d * a.y * a.z + s * a.x), vec3(d * a.x * a.z + s * a.y, d * a.y * a.z - s * a.x, d * a.z * a.z + c)); }
void vertex() {
	vec4 q = INSTANCE_CUSTOM; float t = clock; vec3 p; ink = COLOR.rgb; float fall = 0.75 + 0.55 * q.z;
	if (q.w < 1.0) { // out of a cannon
		float s = q.x < 0.5 ? -1.0 : 1.0; float a = fract(q.x * 7.13); t -= 0.25 * q.y * q.y; vec3 v = vec3(-s * (1.0 + 6.0 * a), 15.0 + 11.0 * q.y, -1.0 + 7.0 * (fract(q.z * 5.7) - 0.45)); float k = 2.3; float g = (1.0 - exp(-k * max(t, 0.0))) / k;
		p = vec3(s * 3.6, 0.3, -1.6) + v * g; p.y -= fall * max(t - 0.35, 0.0) * (1.0 - exp(-max(t, 0.0) * 1.5));
	} else { // from under the roof
		float w = q.w - 1.0; t -= 0.9 + 1.0 * q.z; float way = top + 0.5; float n = fract(t * fall / way + w * 0.9); p = vec3((q.x - 0.5) * 17.0, way * (1.0 - n), (q.y - 0.62) * 15.0); if (t * fall < way * (1.0 - w * 0.9) * 0.0 || t < w * 5.0) t = -1.0;
	}
	float down = step(0.02, p.y); p.x += 0.32 * sin(t * (1.6 + q.z) + q.x * 40.0) * down; p.z += 0.28 * cos(t * (1.3 + q.y) + q.y * 50.0) * down; p.y = max(p.y, 0.012 + 0.01 * q.z);
	vec3 ax = normalize(vec3(q.x - 0.5, q.y - 0.5, q.z - 0.5) + 0.001); mat3 r = down > 0.5 ? about(ax, t * (5.0 + 6.0 * q.z) + q.x * 20.0) : mat3(vec3(cos(q.x * 9.0), 0.0, sin(q.x * 9.0)), vec3(-sin(q.x * 9.0), 0.03, cos(q.x * 9.0)), vec3(0.0, 1.0, 0.0));
	VERTEX = r * (VERTEX * (0.8 + 0.5 * q.y)) + p; NORMAL = r * vec3(0.0, 0.0, 1.0); lit = 0.62 + 0.5 * abs(NORMAL.y); if (t <= 0.0 || clock < 0.0) VERTEX = vec3(0.0, -50.0, 0.0);
}
void fragment() { ALBEDO = ink * lit; EMISSION = ink * 0.22 * lit; ROUGHNESS = 0.8; }
