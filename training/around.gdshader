shader_type spatial;
// The walls of the photograph.
render_mode cull_front, unshaded, shadows_disabled;
#include "res://pano.gdshaderinc"
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { ALBEDO = around(at); }
