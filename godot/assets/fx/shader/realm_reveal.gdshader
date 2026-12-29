shader_type canvas_item;
// Đột phá cảnh giới (ui/realm_reveal.gd): lớp cộng sáng quanh đệ tử — trận đồ dưới chân tự vẽ dần, cột sáng
// lúc phá cảnh, sóng xung kích trên mặt đất, quầng thân; Kết Đan thêm hào quang toả từ kim đan.
// Toạ độ px của khung, gốc ở chân đệ tử, y hướng xuống; chia cho s để mọi số đo theo người ở độ sâu giữa.
render_mode blend_add, unshaded;

uniform vec2 box = vec2(640.0, 560.0);
uniform vec2 foot = vec2(320.0, 450.0);
uniform float s = 1.0;
uniform float age = 0.0;
uniform float peak = 0.55; // lúc phá cảnh (khớp âm summon_*)
uniform float fade = 1.0;
uniform float power = 1.0;
uniform float flare = 1.0; // 0 khi bật "ít chớp sáng"
uniform bool golden = false;
uniform vec3 col : source_color = vec3(0.33, 1.0, 0.85);
uniform vec3 hot : source_color = vec3(0.86, 1.0, 0.96);
uniform float core_y = 118.0; // độ cao lõi đan so với chân (đơn vị chuẩn)

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float line(float d, float w) {
	return 1.0 - smoothstep(0.0, w, abs(d));
}

// Khoảng cách tới cạnh đa giác đều n cạnh, bán kính R, xoay rot.
float poly(float r, float a, float n, float R, float rot) {
	float k = TAU / n;
	float b = mod(a + rot, k) - k * 0.5;
	return r * cos(b) - R * cos(k * 0.5);
}

void fragment() {
	vec2 p = (UV * box - foot) / s;
	float charge = smoothstep(0.0, peak, age);
	float release = smoothstep(peak, peak + 0.8, age);
	float burst = smoothstep(peak - 0.04, peak + 0.08, age) * (1.0 - smoothstep(peak + 0.08, peak + 0.7, age));
	vec3 c = vec3(0.0);
	vec3 h = vec3(0.0);

	// --- trận đồ dưới chân: vành kép, vạch phù văn, bát giác sao, tự vẽ dần theo vòng ---
	vec2 q = vec2(p.x, p.y / 0.32);
	float r = length(q);
	float a = atan(q.y, q.x);
	float spin = age * (golden ? -0.5 : 0.55);
	float frac_a = fract((a + PI * 0.5) / TAU);
	float drawn = smoothstep(frac_a - 0.06, frac_a, charge * 1.25);
	float grow = 1.0 + 0.22 * release;
	float R0 = 70.0 * grow;
	float R1 = 60.0 * grow;
	float R2 = 36.0 * grow;
	float arr = line(r - R0, 1.8) + line(r - R1, 1.2) * 0.8 + line(r - R2, 1.2) * 0.7;
	float band = smoothstep(R1 + 1.5, R1 + 3.0, r) * (1.0 - smoothstep(R0 - 3.0, R0 - 1.5, r));
	float cell = (a + spin) * 40.0 / TAU;
	float glyph = step(0.45, hash(vec2(floor(cell), golden ? 7.0 : 3.0)));
	float tick = pow(max(0.0, cos(cell * TAU)), 18.0);
	float dash = step(0.25, fract(cell)) * step(fract(cell), 0.75) * line(r - (R0 + R1) * 0.5, 1.0);
	arr += band * (tick * 0.9 + dash * glyph * 0.8);
	float star = min(abs(poly(r, a, 4.0, R1 - 3.0, spin)), abs(poly(r, a, 4.0, R1 - 3.0, spin + PI * 0.25)));
	arr += (1.0 - smoothstep(0.0, 1.3, star)) * step(r, R1) * 0.75;
	if (golden) {
		float tri = abs(poly(r, a, 3.0, R2 - 2.0, -spin * 2.0));
		arr += (1.0 - smoothstep(0.0, 1.2, tri)) * step(r, R2) * 0.8;
	}
	float shimmer = 0.8 + 0.2 * sin(age * 13.0 + a * 5.0);
	float arr_k = charge * (1.0 - 0.55 * release) * drawn * shimmer;
	c += col * arr * arr_k * 0.95;
	h += hot * line(r - R0, 0.7) * arr_k * 0.5;
	c += col * exp(-r / 32.0) * 0.35 * charge * (1.0 - 0.5 * release); // nền trận sáng nhẹ

	// --- sóng xung kích trên mặt đất (hai lớp) ---
	for (int i = 0; i < 2; i++) {
		float t0 = peak + float(i) * 0.12;
		float sw = clamp((age - t0) / 0.75, 0.0, 1.0);
		float e = 1.0 - pow(1.0 - sw, 3.0);
		float rad = 40.0 + 230.0 * e;
		float wk = step(t0, age) * (1.0 - sw) * (i == 0 ? 1.0 : 0.55);
		c += col * exp(-abs(r - rad) / (4.0 + 16.0 * e)) * wk * 0.9;
		h += hot * line(r - rad, 2.0 + 3.0 * e) * wk * 0.6;
	}

	// --- cột sáng thẳng trời ---
	float up = -p.y;
	float W = 5.0 + 24.0 * burst + 3.0 * charge;
	float vert = smoothstep(-14.0, 6.0, up) * (1.0 - smoothstep(170.0, 470.0, up));
	float streak = noise(vec2(p.x * 0.09, (up + age * 520.0) * 0.012));
	streak = 0.55 + 0.75 * streak * streak;
	float pil = 0.14 * charge * (1.0 - release) + 1.25 * burst * mix(0.6, 1.0, flare)
		+ 0.2 * release * (1.0 - smoothstep(peak + 0.7, peak + 1.3, age));
	c += col * exp(-abs(p.x) / W) * vert * streak * pil;
	h += hot * exp(-abs(p.x) / (W * 0.22)) * vert * pil * 0.6;

	// --- quầng quanh thân ---
	float body = length(vec2(p.x / 30.0, (p.y + 58.0) / 62.0));
	c += col * exp(-body * 2.2) * (0.25 * charge + 0.5 * release * fade);

	// --- Kết Đan: hào quang toả từ lõi đan, xoay ngược chiều lúc tụ ---
	if (golden) {
		vec2 d = p - vec2(0.0, -core_y);
		float rr = length(d);
		float ang = atan(d.y, d.x);
		float turn = age < peak ? -age * 1.2 : age * 0.45;
		float rays = pow(0.5 + 0.5 * cos(ang * 12.0 + turn + sin(ang * 5.0 + age) * 0.6), 7.0);
		rays += 0.5 * pow(0.5 + 0.5 * cos(ang * 31.0 - turn * 1.6), 14.0);
		float rk = 0.2 * charge * (1.0 - release) + 0.75 * burst * mix(0.55, 1.0, flare) + 0.16 * release;
		c += col * rays * exp(-rr / 70.0) * rk;
		c += col * exp(-rr / 28.0) * (0.45 * charge + 0.4 * burst) * (1.0 - 0.6 * release);
		h += hot * exp(-rr / 11.0) * charge * (1.0 - release);
	}

	// Sương cuộn lên và ánh phản chiếu dọc mặt sân.
	vec2 flow = p * 0.034 + vec2(0.0, age * 1.5);
	float swirl = noise(flow + noise(flow * 0.7 - age));
	float mist = smoothstep(0.34, 0.95, swirl * 0.72 + noise(flow * 3.4) * 0.28);
	vec2 local = (p + vec2(0.0, 26.0)) / vec2(110.0, 40.0);
	float reflection = exp(-dot(p / vec2(96.0, 15.0), p / vec2(96.0, 15.0)));
	c += col * charge * (0.44 * mist * exp(-dot(local, local)) + reflection * (0.22 + 0.2 * swirl));

	vec2 e = min(UV, 1.0 - UV);
	float edge = smoothstep(0.0, 0.12, e.x) * smoothstep(0.0, 0.08, e.y);
	// Giữ rõ đường nét nhân vật trong cột sáng.
	float silhouette = 1.0 - smoothstep(0.6, 1.65, body);
	vec3 o = (c + h) * power * fade * edge * mix(0.82, 0.13, silhouette);
	COLOR = vec4(o, 1.0);
}
