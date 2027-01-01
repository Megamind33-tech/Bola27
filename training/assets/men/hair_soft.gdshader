// The thin ends of the locks, which the cut-out of hair.gdshader leaves out: blended over what is behind them.
shader_type spatial;
render_mode cull_disabled, specular_disabled, blend_mix, depth_draw_never, shadows_disabled;
uniform sampler2DArray locks : source_color, filter_linear_mipmap, repeat_disable;
uniform float head = 0.0;
uniform float sunlit = 1.0;
uniform vec3 dye = vec3(1.0);
void fragment() { vec4 c = texture(locks, vec3(UV, head)); ALBEDO = c.rgb * dye * mix(0.62, 1.1, sunlit); ALPHA = smoothstep(0.02, 0.5, c.a); ROUGHNESS = 0.8; NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.45)); }
