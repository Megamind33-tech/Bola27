// Long-lens close-up: what lies well behind the player goes soft, bright lamps open into discs. Used for portrait shots only.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform float focus = 3.0;
uniform float size = 0.022;
void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 0.0, 1.0); }
float far_of(vec2 uv, mat4 inv) { vec4 v = inv * vec4(vec3(uv, texture(depth, uv).r) * 2.0 - 1.0, 1.0); return -v.z / v.w; }
void fragment() {
	float z = far_of(SCREEN_UV, INV_PROJECTION_MATRIX); float soft = smoothstep(focus + 0.8, focus + 6.0, z); if (soft <= 0.0) discard;
	vec3 sum = vec3(0.0); float t = 0.0; vec2 asp = vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0);
	float spin = fract(52.9829 * fract(dot(FRAGCOORD.xy, vec2(0.0671, 0.00584)))) * 6.283;
	for (int i = 0; i < 40; i++) { float r = sqrt((float(i) + 0.5) / 40.0); float a = float(i) * 2.39996 + spin; vec2 uv = SCREEN_UV + vec2(cos(a), sin(a)) * r * size * soft * asp;
		float k = step(focus + 0.8, far_of(uv, INV_PROJECTION_MATRIX)); vec3 c = texture(screen, uv).rgb; k *= 1.0 + 2.5 * pow(max(c.r, max(c.g, c.b)), 6.0); sum += c * k; t += k; }
	ALBEDO = t > 0.0 ? sum / t : texture(screen, SCREEN_UV).rgb;
}
