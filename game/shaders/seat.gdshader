// One draw per bay. Paint in instance colour, baked light in instance custom data.
shader_type spatial;
render_mode unshaded, cull_disabled;
#include "colour.gdshaderinc"
uniform float level = 1.0;
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
varying vec3 light; varying float h; varying vec3 wn;
void vertex() {
	light = INSTANCE_CUSTOM.rgb * level; h = VERTEX.y;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 n = normalize(wn) * (FRONT_FACING ? 1.0 : -1.0);
	float d = 0.42 + 0.62 * max(dot(n, sun_dir), 0.0) + 0.16 * n.y;
	float ao = mix(0.30, 1.0, smoothstep(0.25, 0.80, h));
	float f = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 5.0);
	ALBEDO = to_out(COLOR.rgb * light * d * ao + light * (0.012 + 0.10 * f) * ao);
}
