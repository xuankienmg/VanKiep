shader_type canvas_item;
// Ánh sáng của vòng Bát Quái (ui/bat_quai_dial.gd): một lớp cộng sáng, sáng tắt dần theo khoảng cách tới vành / đường
// trúng / cung, lõi nóng gần trắng, cường độ lay động nhẹ như linh khí. Toạ độ tính từ tâm vòng, đơn vị px của vòng.
render_mode blend_add, unshaded;

uniform float half_size = 172.0;
uniform float t = 0.0; // giờ của vòng (dừng khi bàn khoá)
uniform float power = 1.0; // giảm khi bật "ít chớp sáng"
uniform float ring_r = 112.0;
uniform vec3 gold : source_color = vec3(1.0, 0.72, 0.34);
uniform float sweep = -1.0; // góc đầu vệt sáng lúc quay; < 0 = tắt
uniform vec4 orbit = vec4(0.0); // màu + độ sáng vành Tụ Linh / Liên Hoàn
const int MAX_LINES = 12;
uniform int line_n = 0;
uniform vec4 line_a[MAX_LINES]; // đoạn thẳng: đầu, cuối — cung: bán kính, góc giữa, nửa góc, 0
uniform vec4 line_c[MAX_LINES]; // màu; a = 1 cung tròn, 0 đoạn thẳng
const int MAX_HALOS = 18;
uniform int halo_n = 0;
uniform vec4 halo_a[MAX_HALOS]; // x, y, bán kính, độ sáng
uniform vec4 halo_c[MAX_HALOS];

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// Sáng quanh một nét: lõi hẹp + quầng rộng tắt dần
vec2 falloff(float d, float core, float wide) {
	return vec2(exp(-d * d / (core * core)), 1.0 / (1.0 + d * d / (wide * wide)) * exp(-d / (wide * 4.0)));
}

float ang_dist(float a, float b) {
	return abs(mod(a - b + PI, TAU) - PI);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * half_size;
	float r = length(p);
	vec2 dir = p / max(r, 0.001);
	float ang = atan(p.y, p.x);
	// linh khí chạy dọc vành: chỗ đậm chỗ nhạt, trôi chậm
	float flow = noise(dir * 2.6 + vec2(t * 0.16, -t * 0.11)) * 0.65 + noise(dir * 7.0 - vec2(t * 0.23, t * 0.19)) * 0.35;
	flow = mix(0.25, 1.35, smoothstep(0.2, 0.85, flow));
	vec3 light = vec3(0.0);
	vec4 rings = vec4(ring_r + 36.0, ring_r + 21.0, ring_r, ring_r - 24.0);
	vec4 gain = vec4(0.26, 0.09, 0.1, 0.04);
	for (int i = 0; i < 4; i++) {
		vec2 f = falloff(abs(r - rings[i]), 1.3, 3.2);
		light += gold * (f.x * 0.55 + f.y) * gain[i] * flow;
	}
	// linh quang chạy dọc trận đồ (hai hình vuông lồng nhau, đỉnh ở giữa hai cung, cách tâm ring_r + 19)
	if (r > 86.0 && r < ring_r + 21.0) {
		for (int i = 0; i < 8; i++) {
			float na = radians(22.5 + 45.0 * float(i));
			vec2 n = vec2(cos(na), sin(na));
			float d = abs(dot(p, n) - (ring_r + 19.0) * 0.70711);
			float along = dot(p, vec2(-n.y, n.x));
			float run = pow(0.5 + 0.5 * sin(along * 0.034 - t * 1.5 + float(i) * PI * 0.5), 6.0);
			vec2 f = falloff(d, 1.2, 3.4);
			light += gold * (f.x * 0.5 + f.y * 0.6) * (0.03 + 0.85 * run);
		}
	}
	// lõi tâm: sáng dịu, không có mép
	light += gold * 0.05 * exp(-r * r / 1500.0) * (0.85 + 0.15 * sin(t * 1.3));

	if (sweep >= 0.0) { // vệt sáng lúc quay: đầu sáng, đuôi mờ dần
		float tail = mod(sweep - ang, TAU);
		float d = abs(r - ring_r);
		light += mix(gold, vec3(1.0, 0.95, 0.85), exp(-tail * 5.0)) * exp(-tail * 1.7) * dot(falloff(d, 1.6, 5.0), vec2(1.3, 0.9));
		float tail2 = mod(ang + sweep * 1.3, TAU);
		light += gold * exp(-tail2 * 2.6) * dot(falloff(abs(r - ring_r + 24.0), 1.1, 3.0), vec2(0.8, 0.5));
	}
	if (orbit.a > 0.0) {
		light += orbit.rgb * orbit.a * flow * dot(falloff(abs(r - ring_r - 33.0), 1.6, 6.0), vec2(0.7, 0.9));
	}
	for (int i = 0; i < line_n; i++) {
		vec4 q = line_a[i];
		float d;
		float along;
		if (line_c[i].a > 0.5) {
			float da = ang_dist(ang, q.y);
			vec2 tip = vec2(cos(q.y + q.z), sin(q.y + q.z)) * q.x;
			vec2 tip2 = vec2(cos(q.y - q.z), sin(q.y - q.z)) * q.x;
			d = da < q.z ? abs(r - q.x) : min(length(p - tip), length(p - tip2));
			along = ang * q.x;
		} else {
			vec2 ba = q.zw - q.xy;
			float h = clamp(dot(p - q.xy, ba) / max(dot(ba, ba), 0.001), 0.0, 1.0);
			d = length(p - q.xy - ba * h);
			along = h * length(ba);
		}
		float run = 0.72 + 0.56 * noise(vec2(along * 0.045 - t * 2.4, float(i) * 7.0));
		vec2 f = falloff(d, 1.7, 5.5);
		light += line_c[i].rgb * f.y * 1.25 * run + mix(line_c[i].rgb, vec3(1.0), 0.75) * f.x * 1.2;
	}
	for (int i = 0; i < halo_n; i++) {
		vec4 q = halo_a[i];
		vec2 v = p - q.xy;
		float d = length(v) - q.z;
		float wisp = 0.7 + 0.6 * noise(normalize(v + 0.001) * 2.2 + vec2(t * 0.7, float(i) * 3.1));
		float outer = exp(-max(d, 0.0) / (q.z * 0.2)) + 0.3 * exp(-max(d, 0.0) / (q.z * 0.6));
		light += halo_c[i].rgb * q.w * wisp * outer * smoothstep(-3.0, 0.0, d);
	}
	light *= power * smoothstep(half_size, half_size - 14.0, max(abs(p.x), abs(p.y)));
	COLOR = vec4(1.0 - exp(-light * 1.25), 1.0); // nén mềm: chỗ chồng sáng ngả trắng thay vì bệt màu
}
