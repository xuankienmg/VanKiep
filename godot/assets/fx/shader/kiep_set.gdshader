// Thiên lôi độ kiếp (kiep_fx.gd): một ô vẽ trọn một tia — tia dẫn lao từ `from` xuống `to`, giáng, nháy lại rồi đứt thành đốm;
// tia nhánh rẽ khỏi thân; ground = 1 thì thêm chớp, vòng chấn động và sét bò trên đất. Toạ độ và cỡ theo px sân.
// Trộn premul: nền cát sáng, cộng sáng thuần thì màu tím bạc thành trắng.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
global uniform float vk_fx_k;
uniform vec2 size = vec2(300., 300.);
uniform vec2 from = vec2(150., 0.);
uniform vec2 to = vec2(150., 250.);
uniform vec3 hue : source_color = vec3(.65, .4, 1.);
uniform float age = 0.;
uniform float width = 4.;
uniform float seed = 0.;
uniform float ground = 1.;
uniform float calm = 0.; // 1 = giảm chớp: không nháy lại, chớp đất dịu
const float LEAD = .07; // giây tia dẫn chạm đích

float hash(float n) { return fract(sin(n * 127.1) * 43758.5453); }
// nhiễu gãy khúc (nội suy thẳng) cho sét có góc cạnh
float jag(float x, float k) { float i = floor(x); return mix(hash(i + k * 57.), hash(i + 1. + k * 57.), x - i) * 2. - 1.; }
float bend(float s, float len, float k, float amp) {
	float e = sqrt(max(sin(PI * clamp(s / len, 0., 1.)), 0.));
	return (jag(s / 44., k) * 17. + jag(s / 18., k + 3.) * 7. + jag(s / 6.5, k + 9.) * 2.2) * e * amp;
}
// khoảng cách tới sợi sét chạy dọc trục x dài len
float strand(vec2 q, float len, float k, float amp) {
	float o = bend(q.x, len, k, amp);
	float m = (bend(q.x + 1.5, len, k, amp) - o) / 1.5;
	return length(vec2((q.y - o) / sqrt(1. + m * m), max(max(-q.x, q.x - len), 0.)));
}
// x = lõi, y = sáng gần, z = quầng
vec3 arc_light(float d, float w) { return vec3(1. - smoothstep(w * .3, w * .75, d), exp(-d / (w * 1.1)), exp(-d / (w * 5.))); }

void fragment() {
	vec2 p = UV * size;
	vec2 ax = to - from;
	float len = max(length(ax), 1.);
	ax /= len;
	vec2 q = vec2(dot(p - from, ax), dot(p - from, vec2(-ax.y, ax.x)));
	float t = age - LEAD; // giây từ lúc giáng
	float k = seed + (calm > .5 ? 0. : floor(max(t, 0.) * 13.) * 5.); // mỗi lần nháy đổi dáng
	float amp = clamp(len / 170., .3, 1.25);
	float head = len * smoothstep(0., LEAD, age) + 2.;
	float power = t < 0. ? .6 : exp(-t * 5.5);
	if (calm < .5) {
		power += .75 * exp(-pow((t - .15) * 26., 2.)) + .4 * exp(-pow((t - .27) * 26., 2.));
	}
	power *= 1. - smoothstep(.4, .52, t);

	vec3 l = arc_light(strand(q, len, k, amp), width * (t < 0. ? .6 : 1.));
	l *= 1. - smoothstep(head - 5., head, q.x);
	// tia nhánh: rẽ khỏi thân, nhọn dần, chỉ hiện khi tia dẫn đã qua gốc nhánh
	for (int i = 0; i < 6; i++) {
		float f = float(i);
		float s0 = len * (.1 + .13 * f + .07 * hash(f + k));
		float side = mod(f + floor(seed), 2.) < 1. ? -1. : 1.;
		float an = side * mix(.35, .85, hash(f * 3. + k + 1.));
		float bl = len * mix(.15, .33, hash(f * 5. + k + 2.));
		vec2 b = q - vec2(s0, bend(s0, len, k, amp));
		b = vec2(b.x * cos(an) + b.y * sin(an), b.y * cos(an) - b.x * sin(an));
		float tip = 1. - clamp(b.x / bl, 0., 1.);
		l = max(l, arc_light(strand(b, bl, k + 11. + f, amp * .55), width * (.18 + .36 * tip)) * (.25 + .6 * tip) * step(s0, head));
	}
	// tàn: thân đứt thành từng đoạn
	l.xy *= mix(1., smoothstep(-.1, .35, jag(q.x / 9. + age * 20., k + 21.)), smoothstep(.2, .4, t));
	l *= power;

	if (ground > .5 && t > 0.) {
		vec2 g = (p - to) * vec2(1., 2.7); // mặt sân nhìn nghiêng
		float r = length(g);
		float a = atan(g.y, g.x);
		float reach = 78. * (1. - exp(-t * 11.));
		float die = 1. - smoothstep(.12, .5, t);
		l.yz += vec2(.55, .8) * exp(-abs(r - reach) / 3.5) * die * exp(-t * 4.); // vòng chấn động
		// sét bò: 9 nhánh toả từ chân, gãy khúc theo bán kính
		float arm = (a / TAU + .5) * 9. + jag(r / 11., k + 31.) * .34;
		float id = mod(floor(arm), 9.);
		float d = abs(fract(arm) - .5) * r * TAU / 9.;
		float far = reach * mix(.45, 1., hash(id + k + 41.));
		l += arc_light(d, 1.5) * vec3(.9, .8, .3) * (1. - smoothstep(far * .7, far, r)) * smoothstep(3., 12., r) * die * (.35 + .65 * power);
		// chớp chỗ chạm
		float fl = exp(-t * 9.) * (calm > .5 ? .35 : 1.);
		l += vec3(.9, .8, .7) * exp(-length((p - to) * vec2(1., 1.6)) / 17.) * fl;
	}
	l = clamp(l, 0., 1.);
	// tắt dần ở mép ô, không lộ cạnh
	vec2 m = smoothstep(vec2(0.), vec2(26., 8.), p) * smoothstep(vec2(0.), vec2(26., 14.), size - p);
	vec3 c = mix(hue * .62, hue, l.y) * (l.z * .42);
	c = mix(c, mix(hue, vec3(1.), .3), l.y * .8);
	c = mix(c, vec3(1.), l.x);
	float al = clamp(max(l.z * .42, max(l.y * .8, l.x)), 0., 1.);
	COLOR = vec4(c, al) * m.x * m.y * vk_fx_k;
}
