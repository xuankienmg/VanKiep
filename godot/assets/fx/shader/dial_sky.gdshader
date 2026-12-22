shader_type canvas_item;
// Nền vũ trụ sau vòng Bát Quái chuyển động từ một ảnh tĩnh (bg_vu_tru.png): thiên hà và dải vàng xoáy chậm, tinh vân
// cuộn, mây trôi, sao lấp lánh, sương vờn chân núi; núi đứng yên. Ảnh trôi theo dòng chảy bằng hai pha lệch nửa chu kì
// hoà vào nhau nên chạy mãi không giật, không méo dần.
render_mode unshaded;

uniform float speed = 1.0; // 0 = đứng yên
const float CYCLE = 11.0; // giây một chu kì trôi
const float ASPECT = 1184.0 / 1328.0;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.13);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.1 + 7.3) * 0.3 + noise(p * 4.3 + 3.1) * 0.15;
}

// Quãng trôi trong một chu kì tại điểm p (đơn vị: chiều cao ảnh)
vec2 flow_at(vec2 p) {
	vec2 g = p - vec2(0.9 * ASPECT, 0.128); // tâm thiên hà tím
	vec2 v = vec2(-g.y, g.x) * 0.55 * (1.0 - smoothstep(0.06, 0.2, length(g)));
	vec2 w = p - vec2(0.58 * ASPECT, 0.035); // dải xoáy vàng
	v += vec2(-w.y, w.x * 0.25) * 0.6 * (1.0 - smoothstep(0.05, 0.24, length(w * vec2(0.8, 1.6))));
	// tinh vân hai bên: cuộn theo nhiễu, không có hướng chung
	float e = 0.02;
	vec2 q = p * 5.0;
	float n = noise(q);
	vec2 curl = vec2(noise(q + vec2(0.0, e)) - n, n - noise(q + vec2(e, 0.0))) / e;
	v += curl * 0.016 * (1.0 - smoothstep(0.62, 0.74, p.y));
	// mây bên phải: trôi sang trái và bốc nhẹ; tắt trước vùng núi
	float cloud = smoothstep(0.56, 0.68, p.y) * (1.0 - smoothstep(0.8, 0.86, p.y));
	v += (vec2(-0.034, -0.008) + curl * 0.008) * cloud;
	return v;
}

void fragment() {
	vec2 p = vec2(UV.x * ASPECT, UV.y);
	float t = TIME * speed;
	vec2 v = flow_at(p) / vec2(ASPECT, 1.0);
	float ph = t / CYCLE + noise(p * 3.0) * 0.6; // lệch pha theo chỗ để không thấy cả nền cùng nhịp
	float a = fract(ph);
	float b = fract(ph + 0.5);
	vec3 col = mix(texture(TEXTURE, UV - v * (a - 0.5)).rgb, texture(TEXTURE, UV - v * (b - 0.5)).rgb, abs(a * 2.0 - 1.0));
	float lum = dot(col, vec3(0.3, 0.5, 0.2));
	float sky = 1.0 - smoothstep(0.66, 0.78, UV.y);
	// sao lấp lánh: chỉ đốm nhỏ sáng hơn hẳn xung quanh (không nhấp nháy cả mảng tinh vân), pha đổi mượt theo chỗ
	vec2 o = vec2(0.0045 / ASPECT, 0.0045);
	vec2 u = UV - v * (abs(a - 0.5) < abs(b - 0.5) ? a - 0.5 : b - 0.5);
	vec3 around = (texture(TEXTURE, u + o).rgb + texture(TEXTURE, u - o).rgb + texture(TEXTURE, u + vec2(o.x, -o.y)).rgb + texture(TEXTURE, u + vec2(-o.x, o.y)).rgb) * 0.25;
	float star = smoothstep(0.07, 0.3, lum - dot(around, vec3(0.3, 0.5, 0.2)));
	col += max(col - around, vec3(0.0)) * sky * star * 0.9 * sin(t * 2.1 + 24.0 * noise(p * 14.0)); // mờ nhất là bằng nền quanh nó
	// tinh vân sáng tối chậm như thở
	col *= 1.0 + sky * 0.45 * (fbm(p * 3.2 + vec2(t * 0.05, -t * 0.035)) - 0.47);
	// sương trôi ở chân núi
	float mist = smoothstep(0.38, 0.75, fbm(vec2(p.x * 3.2 - t * 0.05, p.y * 9.0 + t * 0.02)));
	col += vec3(0.3, 0.4, 0.62) * mist * 0.34 * smoothstep(0.82, 0.95, UV.y);
	COLOR = vec4(col, 1.0);
}
