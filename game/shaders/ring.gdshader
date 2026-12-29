// The controlled man's ring lies on the grass, so boots and legs, his and everyone's, cover it.
shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;
void fragment() { float r = length(UV - 0.5) * 2.0; float w = max(fwidth(r), 0.02); ALBEDO = vec3(1.0, 0.80, 0.16); ALPHA = 0.95 * smoothstep(0.76 - w, 0.80, r) * (1.0 - smoothstep(0.98 - w, 0.98, r)); }
