shader_type canvas_item;
render_mode unshaded, blend_disabled; // ghi alpha thẳng vào SubViewport, ink_forest.gd vẽ đè lên tranh
// Nước chảy cho thác trong tranh nền ink.png. Toạ độ p = px của tranh gốc 2244×926, gốc ở (860, 200).
uniform sampler2D painting : filter_linear, repeat_disable;
uniform vec4 region; // vùng tranh (uv): x, y, rộng, cao
uniform float t;

const vec2 PAINT = vec2(2244.0, 926.0);
const vec2 ORG = vec2(860.0, 200.0);
const vec3 FOAM = vec3(1.0, 0.985, 0.94);
const vec3 SHADE = vec3(0.46, 0.57, 0.52);

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.13);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float seg(float y, vec2 a, vec2 b) { // x trên đoạn a→b (x, y) tại độ cao y
	return mix(a.x, b.x, clamp((y - a.y) / (b.y - a.y), 0.0, 1.0));
}

float left_edge(float y) {
	return y < 50.0 ? seg(y, vec2(52.0, 36.0), vec2(61.0, 50.0)) : seg(y, vec2(62.0, 50.0), vec2(68.0, 135.0));
}

float right_edge(float y) {
	return y < 52.0 ? seg(y, vec2(54.0, 36.0), vec2(87.0, 52.0))
		: (y < 72.0 ? seg(y, vec2(87.0, 52.0), vec2(92.0, 72.0)) : seg(y, vec2(92.0, 72.0), vec2(101.0, 135.0)));
}

// Tia nước rơi: s = ngang dòng (số tia), q = quãng rơi. Hai lớp khác tốc độ cho đỡ đều.
float streaks(float s, float q) {
	float a = noise(vec2(s, q * 7.0 - t * 3.4));
	float b = noise(vec2(s * 1.9 + 17.0, q * 11.0 - t * 5.2));
	return a * 0.6 + b * 0.4;
}

void fragment() {
	vec2 uv = region.xy + UV * region.zw;
	vec2 p = uv * PAINT - ORG;
	vec3 src = texture(painting, uv).rgb;
	float wet = smoothstep(0.62, 0.84, src.r); // chỗ tranh đã vẽ nước (sáng) so với đá xanh

	// dòng chính
	float l = left_edge(p.y);
	float r = right_edge(p.y);
	float s = (p.x - l) / max(r - l, 1.0);
	float body = smoothstep(-1.0, 1.5, p.x - l) * smoothstep(-1.0, 1.5, r - p.x)
		* smoothstep(36.0, 42.0, p.y) * (1.0 - smoothstep(118.0, 136.0, p.y));
	float q = pow(max(p.y - 34.0, 0.0) / 100.0, 0.72); // càng xuống tia càng dài và nhanh
	float n = streaks(s * 8.0, q);

	// nhánh nhỏ bên phải
	float cx = p.y < 92.0 ? seg(p.y, vec2(97.0, 84.0), vec2(103.0, 92.0)) : seg(p.y, vec2(103.0, 92.0), vec2(109.0, 110.0));
	float side = (1.0 - smoothstep(2.0, 4.5, abs(p.x - cx))) * smoothstep(84.0, 88.0, p.y) * (1.0 - smoothstep(116.0, 130.0, p.y));
	float ns = streaks((p.x - cx) * 0.4 + 40.0, q);

	// suối trên đỉnh chảy ngang tới mép thác
	float top = (1.0 - smoothstep(1.5, 4.0, abs(p.y - 27.0 - (p.x - 38.0) * 0.32)))
		* smoothstep(34.0, 38.0, p.x) * (1.0 - smoothstep(62.0, 67.0, p.x)) * wet;
	float nt = noise(vec2(p.x * 0.22 - t * 2.6, p.y * 0.5 + 9.0));

	float m = max(body, max(side, top));
	float f = body >= side ? n : ns;
	f = top > max(body, side) ? nt : f;
	float light = smoothstep(0.52, 0.74, f);
	float dark = 1.0 - smoothstep(0.24, 0.46, f);
	float a_light = light * mix(0.42, 0.95, wet) * m;
	float a_dark = dark * wet * 0.62 * m;

	// hơi nước ở chân thác, bốc lên và toả ra hai bên
	vec2 d = (p - vec2(86.0, 131.0)) / vec2(30.0, 13.0);
	float puff = noise(vec2(p.x * 0.11 + sin(t * 0.5) * 0.6, p.y * 0.15 + t * 1.1));
	float spray = (1.0 - smoothstep(0.15, 1.0, length(d))) * smoothstep(0.25, 0.8, puff) * 0.8;

	float white = max(a_light, spray);
	float a = max(white, a_dark);
	COLOR = vec4(mix(SHADE, FOAM, white / max(white + a_dark, 0.001)), a);
}
