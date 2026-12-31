shader_type spatial;
// The hard court and the grass round it in one cheap pass, like grass.gdshader: worn paint on concrete.
render_mode cull_back, unshaded, shadows_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 half = vec2(20.0, 10.0);
uniform vec2 area = vec2(6.0, 1.5); // how far from the posts, half the goal
varying vec2 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	float fine = dot(texture(tex, at * 0.9, -0.5).rgb, vec3(0.57, 1.14, 0.19)); float wide = dot(texture(tex, at * 0.047).rgb, vec3(0.66, 1.32, 0.22)); float mid = dot(texture(tex, at.yx * 0.17 + 0.3).rgb, vec3(0.6, 1.2, 0.2));
	vec2 a = abs(at); float edge = max(fwidth(a.x) + fwidth(a.y), 0.01);
	float in_ = smoothstep(edge, -edge, max(a.x - half.x, a.y - half.y)); float box = smoothstep(edge, -edge, length(vec2(half.x - a.x, max(a.y - area.y, 0.0))) - area.x);
	float ring = smoothstep(edge, -edge, length(at) - 3.0); float pave = step(max(a.x - half.x, a.y - half.y), 3.5);
	vec3 paint = mix(vec3(0.120, 0.255, 0.245), vec3(0.400, 0.235, 0.080), max(box, ring)); float worn = smoothstep(0.50, 0.95, mid * 0.6 + wide * 0.55) * 0.5;
	vec3 stone = vec3(0.33, 0.31, 0.28); vec3 c = mix(stone * 0.62, mix(paint, stone, worn), in_) * (0.80 + 0.22 * min(fine, 1.2) + 0.16 * min(wide, 1.2));
	vec3 g = mix(vec3(0.112, 0.186, 0.026), vec3(0.196, 0.292, 0.050), min(fine, 1.0)) * (0.72 + 0.56 * min(wide, 1.0)) * vec3(1.24, 1.08, 1.35);
	ALBEDO = mix(g, c, pave);
}
