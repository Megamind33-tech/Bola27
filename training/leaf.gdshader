// Leaves, railings and fences: pictures with holes, moved a little by the wind. UV2: how much it moves, when.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://pano.gdshaderinc"
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 haze : source_color = vec3(0.7); uniform float thick = 0.002; uniform float clock = 0.0;
varying vec3 tint; varying float far; varying float near;
void vertex() { vec3 c = CUSTOM0.rgb; tint = c * c * 2.0; float t = clock * 1.3 + UV2.y; VERTEX += vec3(sin(t) + 0.5 * sin(t * 2.7 + VERTEX.y), 0.35 * sin(t * 1.9), cos(t * 0.8 + VERTEX.x)) * UV2.x; near = lamps((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz); far = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); }
void fragment() { vec4 t = texture(atlas, UV); if (t.a < 0.42) discard; ALBEDO = plain(daylight(mix(haze, t.rgb * tint, exp(-max(far - 30.0, 0.0) * thick)), near)); }
