shader_type canvas_item;
// Hiệu ứng phẩm cấp của ô túi trữ vật (nền giấy sáng), vẽ dưới tranh cổ vật.
// 1 Linh khí: ánh màu tĩnh · 2: thở sáng · 3: vệt sáng chạy quanh viền + lấp lánh · 4: lửa bốc từ đáy.
uniform int tier = 1;
uniform vec4 tint : source_color;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge = max(abs(p.x), abs(p.y));
	float rim = smoothstep(0.45, 1.0, edge);
	float line = smoothstep(0.90, 0.95, edge);
	float low = smoothstep(0.35, 1.0, UV.y); // màu đọng dưới đáy ô
	float a = 0.12 + 0.30 * rim + 0.28 * low;
	float hot = 0.0; // phần ngả sáng trắng
	if (tier == 1) {
		a += 0.35 * line;
	} else if (tier == 2) {
		float breath = 0.5 + 0.5 * sin(TIME * 2.4);
		a += (0.10 + 0.32 * breath) * rim + 0.5 * line;
		hot = 0.25 * breath * line;
	} else if (tier == 3) {
		float trail = pow(abs(cos(atan(p.y, p.x + 0.00001) - TIME * 1.3)), 14.0); // hai vệt đối nhau
		a += 0.15 * rim + 0.55 * line + 0.6 * trail * smoothstep(0.55, 0.95, edge);
		hot = trail * smoothstep(0.62, 0.95, edge);
		vec2 cell = floor(UV * 6.0);
		vec2 q = abs(fract(UV * 6.0) - 0.5);
		float tw = pow(max(0.0, sin(TIME * 1.7 + hash(cell) * 40.0)), 12.0) * step(0.55, hash(cell + 7.0));
		float glint = smoothstep(0.055, 0.0, q.x * q.y * 6.0 + max(q.x, q.y) * 0.12) * tw;
		a += glint;
		hot = max(hot, glint);
	} else if (tier == 4) {
		float n = noise(vec2(UV.x * 6.0, UV.y * 3.0 + TIME * 1.8)) * 0.6 + noise(vec2(UV.x * 13.0, UV.y * 6.0 + TIME * 3.0)) * 0.4;
		float heat = (UV.y - 0.30) * 1.5 + (n - 0.5) * 1.1; // nóng dần về đáy, ngọn lửa liếm lên
		float flame = smoothstep(0.15, 0.75, heat);
		a = 0.12 + 0.30 * rim + 0.6 * line + 0.75 * flame;
		hot = 0.75 * smoothstep(0.75, 1.35, heat);
	}
	vec3 deep = tint.rgb * 0.92;
	COLOR = vec4(mix(deep, vec3(1.0, 0.95, 0.72), clamp(hot, 0.0, 1.0)), clamp(a, 0.0, 0.95));
}
