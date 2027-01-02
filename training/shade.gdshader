shader_type spatial;
// The shadow on the ground: the same body again, laid flat along the sunlight. The stencil lets every spot darken only once.
// Under lamps he throws four, one from every mast: Men.outline then holds him four times, and COLOR.r says which is whose. The further the mast, the longer and the paler.
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never, skip_vertex_transform;
stencil_mode read, write, compare_not_equal, 1;
uniform vec3 sun = vec3(0.0, -1.0, 0.0);
uniform float dark = 0.36;
uniform vec3 mast = vec3(0.0);
varying float much;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; much = dark;
	if (mast.y > 0.0 && COLOR.r < 0.9) {
		int k = int(COLOR.r * 4.0 + 0.5); vec3 foot = MODEL_MATRIX[3].xyz; foot.y = 0.0; float all = 0.0; float mine = 0.0;
		for (int i = 0; i < 4; i++) { vec3 m = mast * vec3(i % 2 == 0 ? 1.0 : -1.0, 1.0, i < 2 ? 1.0 : -1.0); float l = length(m - foot); float e = m.y / (l * l * l); all += e; if (i == k) mine = e; }
		vec3 c = mast * vec3(k % 2 == 0 ? 1.0 : -1.0, 1.0, k < 2 ? 1.0 : -1.0); float h = clamp(w.y, 0.0, mast.y * 0.6); vec3 to = (w - c) * (c.y / (c.y - h)); w = vec3(c.x + to.x, 0.0, c.z + to.z); much = min(0.72 * mine / all, 0.42) * (1.0 - smoothstep(2.5, 7.0, length(w - foot)));
	} else { w += sun * (max(w.y, 0.0) / -sun.y); w.y = 0.0; }
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz * 0.997; }
void fragment() { ALBEDO = vec3(0.004, 0.010, 0.012); ALPHA = much; }
