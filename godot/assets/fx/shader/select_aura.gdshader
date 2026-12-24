shader_type canvas_item;
// Đệ tử đang chọn: vũng sáng mềm dưới chân, vành linh khí dày chỗ đậm chỗ nhạt chạy vòng quanh, màn khí mỏng bốc lên ở
// nửa sau. Render vào SubViewport (battle_view._sel_glow) rồi vẽ sau lưng đệ tử. Đơn vị = bán kính vành; gốc = bàn chân.
render_mode unshaded, blend_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.85, 0.5);
uniform float t = 0.0;
uniform float born = 9.0; // giây từ lúc chọn
uniform vec4 box = vec4(-1.9, -2.3, 3.8, 3.1); // vùng vẽ: x, y, rộng, cao
const float SQUASH = 0.3; // elip dẹt như bóng chân

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = box.xy + UV * box.zw;
	float grow = 1.0 - pow(1.0 - clamp(born / 0.32, 0.0, 1.0), 3.0);
	vec2 q = vec2(p.x, p.y / SQUASH) / mix(0.55, 1.0, grow);
	float r = length(q);
	vec2 dir = q / max(r, 0.001);
	// linh khí chạy quanh vành (hai lớp ngược chiều)
	float ca = cos(t * 0.7);
	float sa = sin(t * 0.7);
	float flow = noise(mat2(vec2(ca, sa), vec2(-sa, ca)) * dir * 1.7 + 5.0) * 0.65 + noise(mat2(vec2(ca, -sa), vec2(sa, ca)) * dir * 4.0) * 0.35;
	flow = smoothstep(0.25, 0.75, flow);
	float edge = r - 1.0 - 0.05 * (noise(dir * 3.0 + t * 0.5) - 0.5);
	float band = edge * edge;
	float core = exp(-band / 0.02) * mix(0.35, 1.0, flow); // thân vành dày, không đoạn nào tắt hẳn
	float hot = exp(-band / 0.004) * flow; // lõi sáng trắng mảnh ở giữa, thân vành giữ màu linh căn
	float halo = exp(-abs(edge) / (edge > 0.0 ? 0.26 : 0.22)) * mix(0.3, 1.0, flow);
	float pool = 0.2 * exp(-r * r * 1.6); // ánh sáng hắt xuống đất
	// sóng toả ra một lần lúc vừa chọn
	float w = born / 0.6;
	float wave = w < 1.0 ? exp(-pow((r - 1.0 - 0.75 * w) / 0.07, 2.0)) * (1.0 - w) * 0.8 : 0.0;
	// màn khí: mọc từ nửa sau của vành, lay động, tan dần khi lên cao
	float x = clamp(p.x, -0.999, 0.999);
	float back = -sqrt(1.0 - x * x) * SQUASH;
	float h = back - p.y;
	float strands = noise(vec2(p.x * 5.0 + 0.5 * sin(t * 0.8 + p.y * 2.0), p.y * 1.1 + t * 0.9)) * 0.6 + noise(vec2(p.x * 12.0, p.y * 1.6 + t * 1.5)) * 0.4;
	float veil = smoothstep(-0.02, 0.05, h) * exp(-max(h, 0.0) * 1.3) * smoothstep(0.3, 0.72, strands) * smoothstep(1.0, 0.8, abs(p.x)) * 0.95;
	float light = (core * 0.95 + halo * 0.5 + pool + wave + veil) * grow;
	// nền sân sáng màu: viền tối rất nhẹ quanh vành để ánh sáng nổi lên
	float shade = 0.2 * exp(-pow((r - 1.02) / 0.34, 2.0)) * grow;
	float a = 1.0 - exp(-light * 1.5);
	vec3 col = mix(tint, vec3(1.0, 0.985, 0.94), clamp(hot * 0.85 + wave * 0.4, 0.0, 1.0));
	vec2 m = min(UV, 1.0 - UV);
	float fade = smoothstep(0.0, 0.08, min(m.x, m.y));
	float out_a = a + shade * (1.0 - a);
	COLOR = vec4(mix(vec3(0.1, 0.06, 0.03), col, a / max(out_a, 0.001)), out_a * fade);
}
