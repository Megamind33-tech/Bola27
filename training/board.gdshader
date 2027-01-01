// The lit boards round the pitch: one advertisement after another, all changing together; before a match the names of the two sides run along them, after a goal the word. From close by one sees the lamps.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D ads : source_color, filter_linear_mipmap, repeat_enable; // 16 rows
uniform sampler2D team : source_color, filter_linear_mipmap, repeat_enable; // 4 rows: us, them, our goal, theirs
uniform int mode = 0; uniform int which = 0; uniform float age = 0.0; uniform float gain = 0.9; uniform int friend_ = -1;
vec3 row(sampler2D t, float n, float r, vec2 q, vec2 dx, vec2 dy) { vec2 k = vec2(1.0, 1.0 / n); return textureGrad(t, vec2(q.x, (r + q.y) * k.y), dx * k, dy * k).rgb; }
float firm(float i) { float r = mod(i, 16.0); return friend_ >= 0 && mod(i, 4.0) < 0.5 ? float(friend_) : r; }
void fragment() {
	vec2 dx = dFdx(UV), dy = dFdy(UV); vec2 q = vec2(dx.x * dy.y - dx.y * dy.x < 0.0 ? floor(UV.x) + 1.0 - fract(UV.x) : UV.x, clamp(UV.y, 0.03, 0.97)); vec3 c; // from behind it reads the right way round too
	if (mode == 0) { float n = floor(TIME / 9.0), k = smoothstep(0.93, 1.0, fract(TIME / 9.0)), i = floor(q.x) * 3.0 + n; c = row(ads, 16.0, firm(q.y > k ? i : i + 1.0), q, dx, dy); c += vec3(0.5) * exp(-abs(q.y - k) * 40.0) * step(0.001, k) * step(k, 0.999); }
	else if (mode == 1) { q.x += age * 0.22; c = row(team, 4.0, mod(floor(q.x), 2.0), q, dx, dy); }
	else { q.x += age * 0.65; c = row(team, 4.0, 2.0 + float(which), q, dx, dy) * (0.8 + 0.45 * step(0.5, fract(age * 3.0)) * exp(-age * 0.6)); }
	vec2 p = UV * vec2(394.0, 59.0); vec2 w = vec2(length(vec2(dx.x, dy.x)) * 394.0, length(vec2(dx.y, dy.y)) * 59.0); float d = length(fract(p) - 0.5);
	ALBEDO = c * gain * mix(0.35 + 1.25 * smoothstep(0.55, 0.25, d), 1.0, clamp(max(w.x, w.y) * 1.6, 0.0, 1.0));
}
