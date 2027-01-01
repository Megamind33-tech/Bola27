// The shadow that goes along under somebody who walks. VERTEX: from his feet; COLOR.a: how dark.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
uniform float clock = 0.0;
vec3 stroll(vec4 road, float way) { float u = mod(road.w + road.z * clock, 2.0 * road.x); return vec3(sin(way), 0.0, cos(way)) * (u < road.x ? u : 2.0 * road.x - u); }
void vertex() { VERTEX += CUSTOM0.xyz + stroll(CUSTOM1, CUSTOM0.w); }
void fragment() { ALBEDO = vec3(0.02, 0.02, 0.03); ALPHA = COLOR.a; }
