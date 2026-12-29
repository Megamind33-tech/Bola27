// Pre-rendered fan cards. Atlas: R shirt light, G skin light, B hair and trousers light, A coverage.
shader_type spatial;
render_mode unshaded, cull_disabled, alpha_to_coverage;
#include "colour.gdshaderinc"
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform float level = 1.0;
uniform float lively = 1.0;
varying flat vec3 light; varying flat vec4 who; varying float high;
void vertex() {
	light = INSTANCE_CUSTOM.rgb * level; who = COLOR; high = VERTEX.y / 2.4;
	float seed = fract(INSTANCE_CUSTOM.a * 7.31);
	float cell = floor(INSTANCE_CUSTOM.a * 16.0);
	bool flip = seed > 0.5;
	vec2 u = UV; if (flip) u.x = 1.0 - u.x;
	UV = (vec2(mod(cell, 8.0), floor(cell / 8.0)) + vec2(mix(0.02, 0.98, u.x), u.y)) / vec2(8.0, 2.0);
	float t = TIME * (2.2 + seed * 1.6) + seed * 40.0;
	VERTEX.x += sin(t) * 0.035 * high * lively; VERTEX.y += abs(sin(t * 0.9)) * 0.05 * high * lively * step(0.35, seed);
}
void fragment() {
	vec4 a = texture(atlas, UV);
	vec3 hair = mix(vec3(0.012, 0.008, 0.006), vec3(0.09, 0.045, 0.016), step(0.7, fract(who.a * 13.0)));
	vec3 legs = mix(vec3(0.016, 0.022, 0.042), vec3(0.05, 0.05, 0.052), step(0.5, fract(who.a * 29.0)));
	vec3 skin = mix(vec3(0.075, 0.034, 0.018), vec3(0.50, 0.29, 0.19), pow(fract(who.a * 5.0), 1.3));
	vec3 low = mix(legs, hair, step(0.48, high));
	vec3 c = mix(vec3(dot(who.rgb, vec3(0.25, 0.65, 0.10))), who.rgb, 0.80) * 0.85 * a.r + skin * a.g + low * a.b;
	ALBEDO = to_out(c * light * mix(0.35, 1.0, smoothstep(0.15, 0.6, high)));
	ALPHA = clamp((a.a - 0.5) / max(fwidth(a.a), 0.08) + 0.5, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.35;
}
