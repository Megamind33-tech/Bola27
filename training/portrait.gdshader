// A man's picture in the shirt of any team: he was photographed in blue, and only what is blue is dyed.
shader_type canvas_item;
uniform vec3 shirt = vec3(0.13, 0.27, 0.66);
uniform bool dyed = false;
void fragment() { vec4 c = COLOR; if (dyed) { float k = smoothstep(0.03, 0.13, c.b - max(c.r, c.g)); vec3 n = shirt * clamp(c.b / 0.62, 0.0, 1.35); COLOR = vec4(mix(c.rgb, n, k), c.a); } }
