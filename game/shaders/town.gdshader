// Streets round the ground: photographed fronts, one layer for each house. UV2: layer, and a number of its own.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "colour.gdshaderinc"
uniform sampler2DArray fronts : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float night = 0.0;
uniform vec3 to_sun = vec3(0.4, 0.7, 0.5);
uniform vec3 haze = vec3(0.42, 0.52, 0.66);
varying vec3 n; varying vec3 w; varying flat vec2 who;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = mat3(MODEL_MATRIX) * NORMAL; who = UV2; }
void fragment() {
	vec3 a = to_lin(texture(fronts, vec3(UV, who.x)).rgb); vec3 up = normalize(n); vec3 c;
	float ground = mix(0.45, 1.0, smoothstep(0.0, 6.0, w.y));
	if (night > 0.5) { // street lamps from below, and some of the windows lit
		c = a * (vec3(0.020, 0.024, 0.038) + vec3(0.16, 0.095, 0.045) * (1.0 - smoothstep(0.0, 11.0, w.y)));
		vec3 cell = floor(vec3(w.x, w.y, w.z) / vec3(2.6, 3.1, 2.6)); float on = step(0.72, fract(sin(dot(cell, vec3(12.9898, 78.233, 37.719)) + who.y) * 43758.5));
		c += vec3(1.0, 0.66, 0.34) * 0.42 * on * (1.0 - smoothstep(0.02, 0.07, dot(a, vec3(0.33)))) * step(abs(up.y), 0.3);
	} else c = a * (vec3(0.42, 0.50, 0.62) * (0.75 + 0.25 * up.y) * ground + vec3(1.75, 1.62, 1.42) * max(dot(up, to_sun), 0.0));
	float far = 1.0 - exp(-max(length(CAMERA_POSITION_WORLD - w) - 60.0, 0.0) * (night > 0.5 ? 0.0010 : 0.00085));
	ALBEDO = to_out(mix(c, haze, far));
}
