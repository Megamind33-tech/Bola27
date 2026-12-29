// Lens star on each floodlight. Faces the camera and keeps a steady size on screen.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "colour.gdshaderinc"
uniform float size = 0.062;
uniform vec3 aim = vec3(0.0, -0.45, 0.9);
varying float k;
void vertex() {
	vec4 c = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	vec3 to = normalize(CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz); k = smoothstep(-0.1, 0.75, dot(to, normalize(mat3(MODEL_MATRIX) * aim)));
	float s = -c.z * size * (0.75 + 0.5 * INSTANCE_CUSTOM.r); c.xy += VERTEX.xy * s; c.z += 0.4;
	POSITION = PROJECTION_MATRIX * c;
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0; float r = length(p); float a = 0.26; mat2 m = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))); vec2 q = abs(m * p); vec2 d = abs(m * mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * p);
	float core = exp(-r * r * 90.0) * 2.2; float halo = exp(-r * 5.5) * 0.20;
	float ray = exp(-min(q.x, q.y) * 85.0) * exp(-r * 4.2) + 0.45 * exp(-min(d.x, d.y) * 110.0) * exp(-r * 6.5);
	ALBEDO = to_out(vec3(0.93, 0.97, 1.0) * (core + halo + ray) * k * (1.0 - smoothstep(0.75, 1.0, r))); ALPHA = 1.0;
}
