// Printed advertisements: on the boards of a street court, on the stands beside it. COLOR = the light on them.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D ads : source_color, filter_linear_mipmap; uniform sampler2D dirt : source_color, filter_linear_mipmap, repeat_enable;
void fragment() { vec3 d = texture(dirt, VERTEX.xy * 0.02 + UV * vec2(1.0, 8.0)).rgb; ALBEDO = texture(ads, UV).rgb * COLOR.rgb * mix(0.72, 1.0, clamp(d.g * 1.15, 0.0, 1.0)); }
