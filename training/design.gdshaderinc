// How much of the second colour a point of the shirt has. m: metres to the side of his middle, and above the ground; back: he is seen from behind; sleeve: 1 on the arms; e: half a point of the picture.
float far_(float v, float every) { return abs(fract(v / every) - 0.5) * every; }
float rough(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7)), dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7)), dot(i + vec2(1.0), vec2(127.1, 311.7)))) * 437.585); return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y); }
float dye(int design, vec2 m, bool back, float sleeve, float e) {
	float body = 1.0 - sleeve; float x = m.x; float y = m.y; float s = back ? -1.0 : 1.0;
	switch (design) {
		case 1: return smoothstep(-e, e, far_(x + 0.0325, 0.13) - 0.0325) * body;
		case 2: return smoothstep(-e, e, far_(y, 0.16) - 0.04) * body;
		case 3: return sleeve;
		case 4: return smoothstep(e, -e, abs((y - 1.2) - x * 1.15 * s) * 0.66 - 0.05) * body;
		case 5: return smoothstep(-e, e, x * s);
		case 6: { float a = smoothstep(-e, e, x * s); float b = smoothstep(-e, e, y - 1.2); return a * b + (1.0 - a) * (1.0 - b); }
		case 7: return smoothstep(e + 0.001, -e + 0.001, 0.0225 - far_(x + 0.0225, 0.045) - 0.0018) * body * clamp(0.0045 / max(e, 0.0045), 0.25, 1.0);
		case 8: return smoothstep(e, -e, abs(y - 1.235) - 0.052);
		case 9: return smoothstep(e, -e, abs(x) - 0.055) * body;
		case 10: return smoothstep(e, -e, abs(y - 1.17 - abs(x) * 0.62) * 0.85 - 0.04) * body;
		case 11: { float a = smoothstep(-e, e, far_(x + 0.0275, 0.11) - 0.0275); float b = smoothstep(-e, e, far_(y, 0.11) - 0.0275); return a * (1.0 - b) + b * (1.0 - a); }
		case 12: return smoothstep(1.30, 0.98, y) * body + sleeve * 0.0;
		case 13: return smoothstep(-e, e, far_((x * s + y) * 0.7071, 0.12) - 0.03) * body;
		case 14: { float n = rough(vec2(x, y) * 15.0 + 3.0) * 0.65 + rough(vec2(x, y) * 34.0) * 0.35; return smoothstep(-0.02, 0.02, n - 0.52) * 0.85; }
		case 15: return smoothstep(-e, e, far_(y + abs(far_(x, 0.12) - 0.03) * 0.8, 0.15) - 0.05) * body;
		case 16: return smoothstep(e, -e, abs(far_(x + 0.05, 0.10)) + abs(far_(y, 0.17)) * 0.6 - 0.0385) * body;
		case 17: return smoothstep(-e, e, y - 1.345 + 0.10 * (0.2 - abs(x)));
		case 18: { float n = (rough(vec2(x * 7.0 + y * 5.0, (y - x * 0.7 * s) * 60.0)) - 0.5) * 0.10; return smoothstep(-0.004, 0.004, 0.075 + n - abs(y - 1.16 - x * 0.7 * s)) * body; }
		case 19: { float k = y - 1.18; float c = x * s - k * 0.34 + (k > 0.05 ? -0.045 : k < -0.05 ? 0.045 : 0.0) * 1.0; return max(smoothstep(e, -e, abs(c) - 0.045), smoothstep(e, -e, max(abs(k * 1.0) - 0.055, abs(x * s - k * 0.34) - 0.095))) * body; }
	}
	return 0.0;
}
