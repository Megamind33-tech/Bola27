// What television puts into the ground before a match: metal that mirrors a studio, letters with depth, a cloth that waves. It rises out of the floor behind a bright edge. Light comes from nowhere but itself, as on television.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform int kind = 0; // 0 metal (vertex colours), 1 letters and plates, 2 flag, 3 a plate cut out of a picture
uniform vec3 face : source_color = vec3(1.0);
uniform vec3 side : source_color = vec3(0.2);
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 part = vec4(0.0, 0.0, 1.0, 1.0);
uniform float rise = 99.0; // what is above this height in the world is not there yet
uniform float gain = 1.0;
uniform float shine = -1.0; // a light that runs over it, across
varying vec3 at; varying vec3 flat_; varying float fold;
float sheet(vec2 p, float t) { float k = smoothstep(0.0, 0.35, p.x); return k * (0.16 * sin(p.x * 7.5 - t * 4.2 + p.y * 1.3) + 0.07 * sin(p.x * 15.0 - t * 6.9 - p.y * 2.9)); }
void vertex() {
	flat_ = NORMAL;
	if (kind == 2) { vec2 p = UV; float e = 0.01; float h = sheet(p, TIME), dx = (sheet(p + vec2(e, 0.0), TIME) - h) / e, dy = (sheet(p + vec2(0.0, e), TIME) - h) / e; VERTEX.z += h; VERTEX.y -= 0.10 * p.x * p.x; NORMAL = normalize(vec3(-dx * 0.30, dy * 0.34, 1.0)); fold = dx; }
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
vec3 studio(vec3 r, float rough) { // a dark room with two long lamps, a window and a light floor
	float y = r.y, a = atan(r.x, r.z); float s = mix(0.035, 0.30, rough);
	vec3 c = mix(vec3(0.10, 0.12, 0.17), vec3(0.52, 0.56, 0.64), smoothstep(-0.25, 0.9, y));
	c = mix(c, vec3(0.26, 0.23, 0.20), smoothstep(-0.05, -0.6, y));
	c += vec3(2.5, 2.4, 2.2) * smoothstep(0.30 + s, 0.30 - s, abs(a - 0.85)) * smoothstep(-0.35 - s, -0.15 + s, y) * smoothstep(0.95, 0.75 - s, y);
	c += vec3(1.2, 1.45, 1.9) * smoothstep(0.16 + s, 0.16 - s, abs(a + 1.25)) * smoothstep(-0.55 - s, -0.3 + s, y);
	c += vec3(1.3, 1.1, 0.8) * smoothstep(0.84 - s, 0.90 + s, y);
	return c * (1.0 - 0.25 * rough);
}
void fragment() {
	float over = rise - at.y; if (over < 0.0) discard;
	vec3 n = normalize(NORMAL); vec3 w = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz; vec3 v = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz; vec3 r = reflect(-v, w); float rim = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0); vec3 c; float a = 1.0;
	if (kind == 0) { bool wood = COLOR.r < 0.06; c = wood ? vec3(0.018, 0.013, 0.011) + studio(r, 0.25) * (0.03 + 0.25 * rim) : COLOR.rgb * studio(r, clamp(COLOR.a * 1.2, 0.0, 1.0)) + rim * 0.20; }
	else if (kind == 1) { bool front = abs(flat_.z) > 0.7; c = front ? face * (0.80 + 0.32 * studio(r, 0.9).g) : side * (0.35 + 0.85 * studio(r, 0.5)); }
	else if (kind == 2) { c = texture(tex, mix(part.xy, part.zw, UV)).rgb; float l = clamp(0.86 + 0.30 * w.x + 0.16 * w.y, 0.35, 1.25); c *= l; c += vec3(0.05) * smoothstep(0.5, 1.2, abs(fold)); float weave = 0.97 + 0.03 * sin(UV.x * 900.0) * sin(UV.y * 700.0); c *= weave; }
	else { vec4 t = texture(tex, mix(part.xy, part.zw, UV)); if (t.a < 0.5) discard; c = COLOR.r > 0.5 ? t.rgb * (0.85 + 0.25 * studio(r, 0.8).g) : side * (0.45 + 0.7 * COLOR.g); }
	float d = at.x * 0.9 + at.y * 0.5 - shine; c += vec3(0.55) * exp(-d * d * 6.0) * step(-50.0, shine);
	c *= gain; c += vec3(1.3, 1.6, 2.0) * exp(-over * 9.0) * step(rise, 50.0);
	ALBEDO = c;
}
