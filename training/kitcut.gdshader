// A shirt laid flat, for choosing a pattern.
shader_type canvas_item;
#include "res://design.gdshaderinc"
uniform int design = 0;
uniform vec3 shirt = vec3(0.2);
uniform vec3 second = vec3(0.9);
uniform vec3 trim = vec3(1.0);
void fragment() {
	vec2 p = UV; float e = max(fwidth(p.x), fwidth(p.y)) * 0.8; float x = abs(p.x - 0.5); vec2 m = vec2((p.x - 0.5) * 0.72, 1.47 - (p.y - 0.06) * 0.62);
	float body = smoothstep(e, -e, x - 0.262 - 0.012 * p.y) * smoothstep(-e, e, p.y - 0.07 - x * 0.24) * smoothstep(e, -e, p.y - 0.95);
	vec2 a = vec2(x - 0.24, p.y - 0.12); float along = a.x * 0.62 + a.y * 0.78; float across = a.x * 0.78 - a.y * 0.62; float arm = smoothstep(e, -e, along - 0.30) * smoothstep(-e, e, along + 0.02) * smoothstep(e, -e, across - 0.045 - 0.0) * smoothstep(-e, e, across + 0.135);
	float neck = length(vec2(x, (p.y - 0.055) * 1.25)); float o = max(body, arm) * smoothstep(-e, e, neck - 0.105); float sleeve = arm * (1.0 - smoothstep(e, -e, x - 0.245));
	vec3 c = mix(shirt, second, dye(design, m, false, sleeve, max(fwidth(m.x), 0.001))); c = mix(c, trim, max(smoothstep(e, -e, neck - 0.135), sleeve * smoothstep(-e, e, along - 0.268)));
	c *= 1.06 - 0.22 * smoothstep(0.10, 0.27, x) * (1.0 - sleeve) - 0.10 * sleeve + 0.05 * sin(p.x * 23.0 + p.y * 9.0) * smoothstep(0.4, 0.9, p.y); COLOR = vec4(c, o * COLOR.a);
}
