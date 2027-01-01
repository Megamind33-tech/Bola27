// The lit boards round the pitch: one advertisement after another, all changing together.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D ads : source_color, filter_linear_mipmap, repeat_enable;
void fragment() {
	float n = floor(TIME / 9.0), k = smoothstep(0.93, 1.0, fract(TIME / 9.0)); float i = floor(UV.x);
	float a = mod(i * 2.0 + n, 6.0), b = mod(i * 2.0 + n + 1.0, 6.0); vec2 q = vec2(UV.x, clamp(UV.y, 0.02, 0.98)); vec2 dx = dFdx(UV) * vec2(1.0, 0.1667), dy = dFdy(UV) * vec2(1.0, 0.1667);
	ALBEDO = (q.y > k ? textureGrad(ads, vec2(q.x, (a + q.y) / 6.0), dx, dy) : textureGrad(ads, vec2(q.x, (b + q.y) / 6.0), dx, dy)).rgb * 0.85;
}
