// Cloth on a stick, beating in the wind.
shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "colour.gdshaderinc"
uniform vec3 one : source_color;
uniform vec3 two : source_color;
uniform float width = 0.4;
uniform bool checks = false;
instance uniform float at = 0.0;
varying float fold;
void vertex() { float k = VERTEX.x / width; float t = TIME * 6.5 + at; fold = cos(k * 7.0 - t); VERTEX.z += sin(k * 7.0 - t) * 0.055 * k + sin(k * 3.0 - t * 0.6) * 0.03 * k; VERTEX.y -= k * k * 0.05; }
void fragment() { vec2 c = floor(UV * vec2(4.0, 3.0)); vec3 a = checks ? (mod(c.x + c.y, 2.0) < 0.5 ? one : two) : (UV.x + UV.y > 1.0 ? one : two); ALBEDO = to_out(to_lin(a) * (0.80 + 0.18 * fold)); ROUGHNESS = 1.0; }
