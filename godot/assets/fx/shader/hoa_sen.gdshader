shader_type canvas_item;
render_mode blend_disabled; // ghi alpha thẳng vào SubViewport trong suốt
// Hoa sen cảnh giới (battle_view._realm_pips): lưới GRID × GRID ô, mỗi ô một đệ tử.
// cells[i] = (nấc nở 1 búp → 2 búp hé → 3 hé nở → 4 nở rộ → 5 ánh vàng → 6 vàng đậm → 7 cánh tím; pha riêng; 1 = có vẽ; 0). Mỗi ô rộng 128 đơn vị, gốc hoa ở BASE.

const int GRID = 5;
const vec2 BASE = vec2(64.0, 112.0);
const vec3 INK = vec3(0.17, 0.11, 0.09); // viền ngoài, cùng nâu mực với viền nhân vật
const vec3 LINE = vec3(0.46, 0.18, 0.21); // nét giữa các cánh

uniform vec4 cells[25];
uniform float t = 0.0;
uniform float aa = 1.0; // nửa bề rộng mép mềm, theo đơn vị ô

void over(inout vec4 dst, vec3 rgb, float a) {
	a = clamp(a, 0.0, 1.0);
	float oa = a + dst.a * (1.0 - a);
	dst.rgb = (rgb * a + dst.rgb * dst.a * (1.0 - a)) / max(oa, 1e-4);
	dst.a = oa;
}

float cover(float d) { // d > 0: bên trong
	return smoothstep(-aa, aa, d);
}

struct Petal {
	float ang; // nghiêng (+ = phải)
	float ln; // dài
	float wd; // nửa rộng
	float bend; // ngọn cong
	float seed; // mép lượn riêng
	float gold; // 0..1 ngọn và mép ánh vàng (nấc 5)
};

// Trả (d, y, v): d khoảng cách tới mép (> 0 bên trong), y 0 gốc → 1 ngọn, v −1..1 ngang cánh.
vec3 shape(vec2 p, Petal k) {
	if (k.ln < 4.0) {
		return vec3(-99.0, 0.0, 0.0);
	}
	vec2 v = p - BASE;
	float y = (v.x * sin(k.ang) - v.y * cos(k.ang)) / k.ln;
	float yc = clamp(y, 1e-4, 1.0 - 1e-4);
	float u = v.x * cos(k.ang) + v.y * sin(k.ang) - k.bend * yc * yc;
	float w = 0.035 * sin(yc * 9.0 + k.seed) + 0.02 * sin(yc * 17.0 + k.seed * 2.3); // hai mép không đối xứng
	float h = k.wd * pow(yc, 0.58) * pow(1.0 - yc, 0.98) * 2.72 * (1.0 + (u > 0.0 ? w : -w));
	float d = (h - abs(u)) * 0.88;
	if (y > 1.0) {
		d = -length(vec2(u * 1.25, (y - 1.0) * k.ln * 1.25));
	} else if (y < 0.0) {
		d = -length(vec2(u, y * k.ln));
	}
	return vec3(d, y, clamp(u / max(h, 0.5), -1.0, 1.0));
}

// Tô một cánh theo nét vẽ nhân vật: viền mực, ba mảng sáng tối dứt khoát, vài nét gân bút.
// inner: 0 = thấy lưng cánh (lồi), 1 = thấy lòng cánh (lõm, trầm hơn). sil gom khoảng cách tới mép cả bông để viền ngoài.
void petal(inout vec4 dst, inout float sil, vec2 p, Petal k, float inner) {
	vec3 q = shape(p, k);
	sil = max(sil, q.x);
	if (q.x < -4.0) {
		return;
	}
	float y = clamp(q.y, 0.0, 1.0);
	float v = q.z;
	const vec3 pale = vec3(0.98, 0.91, 0.84); // ngà như vải áo nhân vật
	const vec3 pink = vec3(0.95, 0.62, 0.65);
	const vec3 deep = vec3(0.82, 0.32, 0.41);
	float s = y + 0.14 * v * v;
	vec3 col = mix(pale, pink, smoothstep(0.32, 0.70, s));
	col = mix(col, deep, smoothstep(0.76, 1.02, s) * 0.85);
	col = mix(col, vec3(0.97, 0.78, 0.40), k.gold * smoothstep(0.55, 0.92, s) * 0.9);
	// mảng tối bên phải, mảng sáng bên trái; mép mảng gợn như nét cọ
	float side = v * cos(k.ang) + 0.45 * sin(k.ang) + 0.10 * sin(y * 9.0 + k.seed);
	col *= mix(vec3(1.0), vec3(0.86, 0.74, 0.76), smoothstep(0.22, 0.34, side));
	col = mix(col, vec3(1.0, 0.95, 0.88), 0.45 * smoothstep(-0.38, -0.50, side) * smoothstep(-0.86, -0.74, side) * smoothstep(0.15, 0.3, y) * smoothstep(0.9, 0.7, y) * (1.0 - inner));
	col *= mix(1.0, 0.94, inner);
	// gân: sống giữa và hai nét ngắn, thuôn hai đầu
	float w = sin(PI * clamp((y - 0.18) / 0.62, 0.0, 1.0));
	float h = k.wd * 0.9;
	float vein = smoothstep(1.5, 0.5, abs(v) * h) + 0.7 * smoothstep(1.3, 0.4, abs(abs(v) - 0.5) * h) * smoothstep(0.75, 0.55, y);
	col = mix(col, vec3(0.50, 0.20, 0.24), clamp(vein, 0.0, 1.0) * w * 0.30);
	over(dst, LINE, cover(q.x + 1.5) * 0.9 * smoothstep(3.0, 8.0, k.ln));
	over(dst, col, cover(q.x));
}

float stage5(float a, float b, float c, float d, float e, float o) { // o = 0..4 ứng với nấc 1..5
	if (o < 1.0) { return mix(a, b, o); }
	if (o < 2.0) { return mix(b, c, o - 1.0); }
	if (o < 3.0) { return mix(c, d, o - 2.0); }
	return mix(d, e, o - 3.0);
}

void pair(inout vec4 dst, inout float sil, vec2 p, float ang, float ln, float wd, float bend, float seed, float inner, float gold) {
	petal(dst, sil, p, Petal(-ang, ln, wd, bend, seed, gold), inner);
	petal(dst, sil, p, Petal(ang, ln * 0.98, wd, -bend, seed + 2.4, gold), inner);
}

// Hoa sen nhìn ngang: lớp cánh sau → hai bên → đài nhuỵ → lớp cánh trước (ngắn dần vì ngả về phía người xem).
void lotus(inout vec4 dst, inout float sil, vec2 p, float o, float br) {
	float au = clamp(o - 3.0, 0.0, 1.0);
	pair(dst, sil, p, mix(1.1, 1.50, au) + br, 55.0 * au, 14.0 * au, 9.0, 0.8, 0.9, au); // vành cánh ngoài cùng, chỉ nấc 5
	petal(dst, sil, p, Petal(0.0, stage5(84.0, 85.0, 86.0, 84.0, 88.0, o), 21.0, 0.0, 0.9, au), 0.9);
	pair(dst, sil, p, stage5(0.04, 0.50, 0.74, 1.18, 1.20, o) + br * 1.4, stage5(72.0, 66.0, 70.0, 60.0, 61.0, o), stage5(17.0, 17.0, 18.0, 17.0, 17.0, o), stage5(0.0, -8.0, 5.0, 11.0, 11.0, o), 3.3, 0.9, au);
	pair(dst, sil, p, stage5(0.03, 0.10, 0.24, 0.42, 0.42, o) + br * 0.6, stage5(82.0, 83.0, 84.0, 80.0, 83.0, o), 20.0, stage5(0.0, 1.0, 3.0, 4.0, 4.0, o), 1.7, 0.9, au);
	pair(dst, sil, p, stage5(0.05, 0.16, 0.52, 0.82, 0.84, o) + br, stage5(78.0, 79.0, 78.0, 71.0, 73.0, o), stage5(19.0, 19.0, 20.0, 19.0, 19.0, o), stage5(0.0, 3.0, 5.0, 9.0, 9.0, o), 5.2, 0.8, au);
	float m = clamp(o - 2.0, 0.0, 1.0);
	if (m > 0.01) { // đài và nhuỵ vàng
		vec2 q = p - BASE + vec2(0.0, 45.0);
		float a = atan(q.y, q.x);
		float len = length(q * vec2(1.0, 1.5));
		float ray = 0.5 + 0.5 * sin(a * 26.0);
		float st = (19.0 + 3.0 * au + 3.0 * sin(a * 9.0)) * m - len;
		over(dst, mix(vec3(0.62, 0.36, 0.12), vec3(0.93, 0.74, 0.34), ray * smoothstep(20.0, 8.0, len) + 0.2 + 0.4 * au), cover(st) * (0.55 + 0.45 * ray));
		over(dst, LINE, cover(12.6 * m - length((q + vec2(0.0, 2.0)) * vec2(1.0, 1.6))));
		float pod = 10.5 * m - length((q + vec2(0.0, 2.0)) * vec2(1.0, 1.7));
		over(dst, mix(mix(vec3(0.50, 0.54, 0.26), vec3(0.78, 0.80, 0.48), smoothstep(5.0, -5.0, q.y)), vec3(1.0, 0.95, 0.66), au * 0.7), cover(pod));
	}
	pair(dst, sil, p, stage5(0.09, 0.13, 0.36, 0.90, 0.92, o) + br, stage5(80.0, 76.0, 62.0, 44.0, 44.0, o), stage5(20.0, 20.0, 20.0, 17.0, 17.0, o), stage5(-4.0, 1.0, 3.0, 8.0, 8.0, o), 2.6, 0.1, au);
	pair(dst, sil, p, stage5(0.05, 0.08, 0.15, 0.40, 0.42, o) + br * 0.5, stage5(86.0, 82.0, 64.0, 42.0, 41.0, o), stage5(20.0, 20.0, 21.0, 18.0, 18.0, o), stage5(-3.0, -2.0, 0.0, 3.0, 3.0, o), 6.1, 0.0, au);
	petal(dst, sil, p, Petal(0.02, stage5(90.0, 86.0, 66.0, 38.0, 36.0, o), stage5(21.0, 22.0, 22.0, 18.0, 18.0, o), 0.0, 0.4, au), 0.0);
}

void fragment() {
	vec2 g = UV * float(GRID);
	ivec2 c = clamp(ivec2(floor(g)), ivec2(0), ivec2(GRID - 1));
	vec4 s = cells[c.y * GRID + c.x];
	vec4 o = vec4(1.0, 0.94, 0.88, 0.0);
	if (s.z > 0.5) {
		vec2 p = fract(g) * 128.0;
		float sil = -99.0;
		float open = clamp(s.x - 1.0, 0.0, 6.0);
		float base = min(open, 4.0); // hình hoa chỉ có 5 nấc; nấc 6, 7 đổi màu
		float br = 0.03 * sin(t * 1.5 + s.y) * (0.3 + 0.35 * base); // cánh khép mở nhẹ
		lotus(o, sil, p, base, br);
		float deep = clamp(open - 4.0, 0.0, 1.0); // nấc 6: Kết Đan Viên Mãn, vàng đậm hơn
		float soul = clamp(open - 5.0, 0.0, 1.0); // nấc 7: Nguyên Anh, cánh tím ngọn vàng
		o.rgb = mix(o.rgb, o.rgb * vec3(1.10, 0.96, 0.62) + vec3(0.06, 0.03, 0.0), deep * 0.55);
		float lum = dot(o.rgb, vec3(0.299, 0.587, 0.114));
		float gilt = smoothstep(0.12, 0.42, min(o.r, o.g) - o.b); // phần vàng (nhuỵ, ngọn cánh) giữ nguyên
		o.rgb = mix(o.rgb, mix(vec3(0.30, 0.10, 0.58), vec3(0.94, 0.82, 1.0), lum), soul * (1.0 - gilt));
		vec4 halo = vec4(INK, 0.0);
		over(halo, INK, smoothstep(-4.0 - aa, -4.0 + aa, sil) * 0.92); // viền mực quanh cả bông
		float au = clamp(base - 3.0, 0.0, 1.0);
		if (au > 0.01) { // hào quang vàng thở nhẹ và đốm linh khí bay lên, từ nấc 5
			float l = length(p - vec2(64.0, 68.0));
			float ga = au * (0.55 + 0.10 * sin(t * 2.0 + s.y)) * smoothstep(63.0, 30.0, l);
			vec4 back = vec4(0.98, 0.80, 0.40, ga);
			over(back, halo.rgb, halo.a);
			halo = back;
			for (int i = 0; i < 4; i++) {
				float f = fract(t * 0.32 + float(i) * 0.25 + s.y);
				vec2 m = vec2(64.0 + (float(i) - 1.5) * 26.0 + 4.0 * sin(t * 1.3 + float(i) * 2.0), 92.0 - 80.0 * f);
				over(o, vec3(1.0, 0.95, 0.66), smoothstep(3.6, 1.0, length(p - m)) * sin(PI * f) * au);
			}
		}
		halo.rgb = mix(halo.rgb, vec3(0.74, 0.52, 1.0), soul * 0.8 * step(0.01, halo.a));
		over(halo, o.rgb, o.a);
		o = halo;
	}
	COLOR = o;
}
