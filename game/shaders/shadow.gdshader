// Floodlight shadow: the caster flattened along the light onto the turf. Stencil keeps overlaps from doubling.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
stencil_mode read, write, compare_not_equal, 1;
#include "sunshade.gdshaderinc"
varying vec3 at;
uniform vec3 to_light = vec3(0.2, 0.9, 0.4);
uniform float dark = 0.5;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float h = max(w.y - 0.012, 0.0);
	w -= to_light / to_light.y * h; w.y = 0.014; at = w; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment() { ALBEDO = vec3(0.0); ALPHA = dark * sunlit(at); }
