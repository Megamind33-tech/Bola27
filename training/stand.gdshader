// People in their seats, on one flat slope. UV: metres along the stand, rows up it. COLOR.r how much sun, COLOR.g the visitors' part.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform vec3 home : source_color = vec3(0.05, 0.16, 0.5);
uniform vec3 away : source_color = vec3(0.72, 0.05, 0.05);
uniform float joy = 0.0;
varying vec3 how;
void vertex() { how = COLOR.rgb; }
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1130)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
vec4 person(vec2 uv, float row, float high, vec2 dx, vec2 dy, float plain) {
	float x = uv.x / 0.52 + row * 0.37; vec2 seat = vec2(floor(x), row); float a = h(seat), b = h(seat + 71.3), c = h(seat + 13.7);
	float up = step(1.0 - joy * 0.8 - 0.012, b); float cell = up > 0.5 ? (c < 0.5 ? 0.0 : 12.0) : (c < 0.4 ? 8.0 : c < 0.7 ? 9.0 : c < 0.95 ? 10.0 : 15.0);
	float y = high - up * joy * 0.18 * abs(sin(TIME * (3.0 + c * 2.0) + a * 40.0)); vec2 q = vec2(0.5 + (fract(x) - 0.5) * 0.46, 1.0 - y / 2.4);
	vec4 t = textureGrad(atlas, (vec2(mod(cell, 8.0), floor(cell / 8.0)) + q) / vec2(8.0, 2.0), dx, dy); if (y < 0.0 || a > 0.97) t = vec4(0.0);
	vec3 team = how.g > 0.5 ? away : home; vec3 shirt = b < 0.34 ? team * (0.5 + 0.7 * c) + 0.02 : b < 0.50 ? vec3(0.50, 0.49, 0.46) * (0.6 + 0.5 * c) : b < 0.68 ? vec3(0.035, 0.037, 0.045) * (1.0 + 2.0 * c) : 0.03 + 0.42 * pow(fract(vec3(a, b, c) * vec3(17.13, 31.7, 13.3)), vec3(2.0)); shirt = mix(shirt, team * 0.3 + 0.12, plain);
	vec3 skin = mix(vec3(0.10, 0.05, 0.03), vec3(0.50, 0.30, 0.20), mix(c, 0.4, plain));
	return vec4(shirt * t.r + skin * t.g + vec3(0.025, 0.025, 0.035) * t.b, t.a);
}
void fragment() {
	vec2 dx = dFdx(UV) * vec2(0.88, -0.283) / vec2(8.0, 2.0), dy = dFdy(UV) * vec2(0.88, -0.283) / vec2(8.0, 2.0); float plain = smoothstep(0.25, 0.9, fwidth(UV.x));
	float row = floor(UV.y), f = UV.y - row; float stair = smoothstep(0.42, 0.34, abs(mod(UV.x, 16.0) - 8.0));
	vec3 seat = mix(how.g > 0.5 ? vec3(0.12, 0.12, 0.13) : home * 0.25 + 0.015, vec3(0.05), step(0.6, f));
	vec4 back = person(UV, row, f * 0.68 + 0.12, dx, dy, plain), front = person(UV, row - 1.0, (f + 1.0) * 0.68 + 0.12, dx, dy, plain);
	vec3 c = mix(seat, back.rgb * mix(0.55, 1.0, f), back.a); c = mix(c, front.rgb, front.a); c = mix(c, vec3(0.17, 0.17, 0.175) * mix(0.75, 1.0, step(0.5, f)), stair);
	ALBEDO = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 0.55) * how.r * 2.0 + vec3(0.012, 0.015, 0.018);
}
