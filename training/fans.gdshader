// One spectator: an upright picture that turns to the camera. The vertex is his place, UV the corner of the picture, COLOR his number in the block (r, g) or a fixed picture (b), COLOR.a the row's shade.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 team : source_color = vec3(0.045, 0.105, 0.36);
uniform vec3 sun = vec3(0.0, 1.0, 0.0);
uniform float joy = 0.0;
varying vec2 at; varying flat vec2 cell; varying flat vec2 size; varying flat vec4 how; varying float high;
float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec2 id = floor(COLOR.rg * 255.0 + 0.5) + floor(MODEL_MATRIX[3].xz * 3.0); float a = h(id), b = h(id + 31.7), c = h(id + 73.1), e = h(id + 117.9);
	bool set = COLOR.b > 0.0; float n; float up = step(1.0 - joy * 0.85 - 0.03, b);
	if (set) { n = floor(COLOR.b * 255.0 + 0.5); up = step(63.5, n); }
	else { bool fan = c < 0.27; n = up > 0.5 ? (fan ? 64.0 + floor(a * 9.0) : 76.0 + floor(a * 17.0)) : (fan ? floor(a * 24.0) : 24.0 + floor(a * 40.0)); }
	bool gone = !set && e < 0.035;
	vec3 to = CAMERA_POSITION_WORLD - w; vec3 out_ = MODEL_MATRIX[2].xyz; if (!set && (dot(to, out_) > -4.0 || dot(to, to) < 900.0)) gone = true; // seen from behind, or in front of the camera
	 vec3 right = normalize(vec3(to.z, 0.0, -to.x)); size = up > 0.5 ? vec2(1.3, 2.6) : vec2(1.3); float tall = set ? 1.0 : 0.94 + 0.12 * a;
	if (!set) { w += right * (b - 0.5) * 0.16; w.y += (c - 0.5) * 0.10 + up * joy * 0.22 * abs(sin(TIME * (3.2 + e * 1.8) + a * 40.0)); }
	float turn = e > 0.5 && !set ? -1.0 : 1.0; w += (right * UV.x * turn * size.x + vec3(0.0, UV.y * size.y, 0.0)) * tall * (gone ? 0.0 : 1.0); high = UV.y * size.y;
	at = vec2(UV.x + 0.5, 1.0 - UV.y); cell = up > 0.5 ? vec2(mod(n - 64.0, 16.0), 2.0 + floor((n - 64.0) / 16.0)) : vec2(mod(n, 16.0), floor(n / 16.0)); size = up > 0.5 ? vec2(0.0625, 0.25) : vec2(0.0625, 0.125);
	vec3 face = normalize(-MODEL_MATRIX[2].xyz + vec3(0.0, 0.9, 0.0)); float lit = 0.50 + 0.62 * max(dot(face, sun), 0.0); how = vec4(!set && (up > 0.5 ? n < 75.5 : n < 23.5) ? 1.0 : 0.0, lit * COLOR.a * (set ? 1.0 : 0.42 + 0.42 * e), c, set ? 1.0 : 0.0);
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
}
void fragment() {
	vec4 t = texture(atlas, (cell + clamp(at, vec2(0.01), vec2(0.99))) * size, -0.6); if (t.a < 0.42) discard;
	vec3 c = t.rgb; float most = max(c.r, max(c.g, c.b)), least = min(c.r, min(c.g, c.b)); float cloth = how.x * smoothstep(0.14, 0.30, least) * (1.0 - smoothstep(0.12, 0.30, (most - least) / max(most, 0.01)));
	c = mix(c, (how.z < 0.20 ? team : vec3(0.42, 0.42, 0.40)) * most * 1.25, cloth);
	if (cell.x > 13.5 && cell.x < 14.5 && cell.y > 2.5 && high > 0.98 && high < 1.50 && c.r < c.b * 1.35 + 0.03) c = vec3(0.80, 0.22, 0.03) * (0.55 + 3.0 * most); // a steward in his bib
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.85);
	ALBEDO = c * how.y * (how.w > 0.5 ? 1.0 : mix(0.42, 1.0, smoothstep(0.15, 0.72, high))) * 1.05;
}
