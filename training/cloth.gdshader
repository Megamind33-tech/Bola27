// Banners on the rail. UV.x across one banner, UV.y down it, COLOR.r which one, COLOR.g light.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
void vertex() { VERTEX.xz += vec2(sin(TIME * 1.7 + VERTEX.x + VERTEX.z)) * 0.02 * UV.y; }
void fragment() { float n = floor(COLOR.r * 8.0); ALBEDO = texture(tex, vec2(UV.x, (n + clamp(UV.y, 0.03, 0.97)) / 8.0)).rgb * COLOR.g; }
