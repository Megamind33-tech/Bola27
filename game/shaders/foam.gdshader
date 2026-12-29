// Referee's vanishing spray: laid down in a second, then it breaks up and is gone.
shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;
uniform float drawn = 0.0;
uniform float gone = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() { float b = n(vec2(UV.x * 34.0, UV.y * 4.0)) * 0.6 + n(vec2(UV.x * 90.0, UV.y * 9.0)) * 0.4; float e = smoothstep(0.0, 0.3, UV.y) * smoothstep(1.0, 0.7, UV.y); ALBEDO = vec3(0.93, 0.95, 0.96); ALPHA = smoothstep(0.20, 0.45, b * (0.5 + e) - gone) * step(UV.x, drawn * 5.0) * 0.92; }
