// A lamp: a bright face (COLOR.a 1) and the light that spills round it, added to what is behind.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
void fragment() { float d = max(1.0 - length(UV), 0.0); ALBEDO = COLOR.rgb * (COLOR.a > 0.5 ? 1.0 : d * d * d * 2.2); }
