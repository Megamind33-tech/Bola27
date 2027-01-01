// The sea: two swells of noise for the small waves, the sky in it where one looks along it, and foam that runs up the sand.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://pano.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 haze : source_color = vec3(0.7); uniform float shore = -36.0; uniform float clock = 0.0;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = at.xz; float run = sin(clock * 0.55 + p.x * 0.05) * 1.4 + sin(clock * 0.37 + p.x * 0.11 + 2.0) * 0.8; float out_ = shore - p.y - 2.2 - run; float big = texture(noise, p * vec2(0.011, 0.02) + vec2(0.0, clock * 0.006)).r;
	float a = texture(noise, p * vec2(0.030, 0.075) + vec2(clock * 0.010, clock * 0.022)).r, b = texture(noise, p * vec2(0.071, 0.15) + vec2(-clock * 0.014, clock * 0.030)).r; float w = (a + b) - 1.0; float far = length(at - CAMERA_POSITION_WORLD); float look = clamp((CAMERA_POSITION_WORLD.y - at.y) / far, 0.0, 1.0);
	float deep = smoothstep(0.0, 70.0, out_); vec3 c = mix(vec3(0.16, 0.42, 0.42), vec3(0.015, 0.13, 0.24), deep); c *= 0.85 + w * 0.5 * (1.0 - smoothstep(60.0, 300.0, far)); float f = pow(1.0 - look, 5.0); c = mix(c, vec3(0.42, 0.60, 0.78), clamp(f * 0.62 + w * 0.16, 0.0, 0.8));
	float crest = fract(out_ / 11.0 + big * 0.55 - clock * 0.045); float foam = smoothstep(0.90, 0.985, crest) * (1.0 - smoothstep(0.985, 1.0, crest)) * smoothstep(36.0, 3.0, out_) * smoothstep(0.30, 0.62, a * 0.7 + b * 0.4); foam = max(foam, smoothstep(1.1, 0.0, out_) * smoothstep(0.25, 0.6, b + 0.25)); c = mix(c, vec3(0.86, 0.90, 0.92), foam * 0.9);
	ALBEDO = seen(mix(haze, c, exp(-max(far - 60.0, 0.0) * 0.0011))); ALPHA = smoothstep(-0.25, 0.5, out_) * mix(0.55, 1.0, smoothstep(0.0, 9.0, out_));
}
