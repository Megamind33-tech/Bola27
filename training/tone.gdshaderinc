// People are of all colours, and how many are brown goes by where they come from. `tan`: that share of those on the left, on the right, and of nobody's people.
uniform vec3 tan = vec3(0.35);
// 1 = as photographed, less = how much of the light his skin gives back
float brown(float share, float a) { return fract(a * 91.7) < share ? mix(0.15, 0.36, fract(a * 5.31)) : 1.0; }
// skin is warm: much more red than green, and more green than blue
vec3 skinned(vec3 c, float b) {
	if (b > 0.99) return c;
	float is = smoothstep(1.08, 1.28, c.r / max(c.g, 0.003)) * smoothstep(0.98, 1.12, c.g / max(c.b, 0.003)) * smoothstep(0.04, 0.14, c.r); return mix(c, c * b * vec3(1.06, 0.90, 0.82) + vec3(0.006, 0.003, 0.002), is);
}
