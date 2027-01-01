// The shadow that goes along under somebody who walks. VERTEX: from his feet; COLOR.a: how dark.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
#include "res://folk_moves.gdshaderinc"
void vertex() { VERTEX += CUSTOM0.xyz + along(CUSTOM0.w, stroll(CUSTOM1)); }
void fragment() { ALBEDO = vec3(0.02, 0.02, 0.03); ALPHA = COLOR.a; }
