shader_type canvas_item;
render_mode unshaded;

uniform float t;
uniform float wind = 1.0;
uniform int style = 0;

void fragment() {
	// Tóc và tay áo ở bên trái. Giữ nguyên mặt, pháp khí và chân.
	vec2 p = UV * 256.0;
	float back = 1.0 - smoothstep(48.0, 122.0, p.x);
	float hair = back * smoothstep(20.0, 53.0, p.y) * (1.0 - smoothstep(86.0, 111.0, p.y));
	float silk = back * smoothstep(101.0, 143.0, p.y) * (1.0 - smoothstep(185.0, 224.0, p.y));
	float ribbon = smoothstep(181.0, 226.0, p.x) * (1.0 - smoothstep(20.0, 52.0, abs(p.y - 183.0)));
	float phase = t * 2.65 + p.x * 0.032;
	vec2 sway = hair * vec2(1.1 * cos(phase), 1.8 * sin(phase));
	sway += silk * vec2(1.5 * sin(phase - 0.8), 1.2 * cos(phase - 0.8));
	sway.y += ribbon * 1.5 * sin(t * 2.4 - p.x * 0.04);
	if (style == 1) {
		// Ngự Thú: bờm áo, đuôi áo và tua chuông. Neo đầu thú và bàn tay.
		float fur = back * smoothstep(93.0, 132.0, p.y) * (1.0 - smoothstep(185.0, 227.0, p.y));
		float tassel = smoothstep(187.0, 207.0, p.x) * smoothstep(99.0, 126.0, p.y) * (1.0 - smoothstep(134.0, 153.0, p.y));
		sway = vec2(1.4 * cos(phase), 1.9 * sin(phase)) * fur;
		sway.x += 1.6 * tassel * sin(3.6 * t);
		sway.y += 1.2 * hair * cos(phase);
	} else if (style == 2) {
		// Khôi Lỗi: hai dải khăn bay lệch pha, tay máy và dây giữ nguyên.
		float scarf = back * smoothstep(80.0, 110.0, p.y) * (1.0 - smoothstep(166.0, 189.0, p.y));
		float hem = back * smoothstep(175.0, 204.0, p.y) * (1.0 - smoothstep(220.0, 243.0, p.y));
		sway = scarf * vec2(1.4 * cos(phase), 2.3 * sin(phase + p.y * 0.046));
		sway.x += 1.3 * hem * sin(phase - 0.9);
	}
	COLOR = texture(TEXTURE, UV + wind * sway / 256.0);
}
