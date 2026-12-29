shader_type spatial;
render_mode unshaded;
uniform sampler2D ads : source_color, filter_linear_mipmap_anisotropic;
uniform float power = 1.5;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { ALBEDO = texture(ads, vec2(w.x / 8.0 + TIME * 0.06, clamp((10.86 - w.y) / 0.76, 0.02, 0.98))).rgb * power; }
