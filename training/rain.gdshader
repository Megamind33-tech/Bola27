// Rain: each drop a thin streak at its own place in a box round where the camera looks, falling and starting again at the top. COLOR: its place and its own moment.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, skip_vertex_transform, fog_disabled;
varying float seen_;
void vertex() {
	vec3 eye = CAMERA_POSITION_WORLD, ahead = -(INV_VIEW_MATRIX[2].xyz), room = vec3(26.0, 11.0, 26.0), mid = eye + ahead * 12.0; float fast = 8.5 + 2.0 * COLOR.a;
	vec3 p = COLOR.rgb * room; p.y -= TIME * fast; p.x += TIME * 0.8; p = mod(p - mid, room) - room * 0.5 + mid; if (p.y < 0.0) p.y = -5.0;
	vec3 fall = normalize(vec3(0.8, -fast, 0.0)), side = normalize(cross(fall, p - eye)); float d = length(p - eye);
	p += side * UV.x * max(0.0035, d * 0.0007) - fall * UV.y * 0.34; seen_ = smoothstep(1.0, 3.0, d) * smoothstep(26.0, 14.0, d); VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
}
void fragment() { ALBEDO = vec3(0.80, 0.85, 0.92); ALPHA = 0.30 * seen_ * (1.0 - UV.y * 0.7); }
