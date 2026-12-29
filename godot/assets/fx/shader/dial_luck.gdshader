shader_type canvas_item;
// Khí vận trên Thái Cực giữa bàn chiêu mộ (ui/bat_quai_dial.gd, lớp _core): mỗi lần trượt một nửa sáng lên, đủ hai nửa là
// lần chiêu mộ sau chắc trúng. Hình khớp tranh dial_taiji.png: bán kính 37,5 px của vòng, ô nướng 344 px.
render_mode unshaded;

uniform float yang = 0.0; // độ sáng nửa có đầu ở trên (sáng trước)
uniform float yin = 0.0; // độ sáng nửa còn lại
uniform float t = 0.0;
uniform float power = 1.0; // giảm khi bật "ít chớp sáng"
uniform vec3 yang_col : source_color = vec3(1.0, 0.76, 0.30);
uniform vec3 yin_col : source_color = vec3(0.10, 0.46, 0.68);
const float R = 37.5;

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec2 p = (UV - 0.5) * 344.0;
	float d = length(p);
	float up = length(p - vec2(0.0, -R * 0.5));
	float dn = length(p - vec2(0.0, R * 0.5));
	// khoảng cách có dấu tới đường chữ S: âm = nửa dương
	float side = p.x > 0.0 ? -1.0 : 1.0;
	float s = side;
	if (up < R * 0.5) { s = -1.0; }
	if (dn < R * 0.5) { s = 1.0; }
	// chỉ đường chữ S: cung trên ở bên trái, cung dưới ở bên phải; ngoài cung thì đo tới đầu mút
	float edge = min(d, min(length(p - vec2(0.0, -R)), length(p - vec2(0.0, R))));
	if (p.x < 0.0) { edge = min(edge, abs(up - R * 0.5)); }
	if (p.x > 0.0) { edge = min(edge, abs(dn - R * 0.5)); }
	float is_yang = smoothstep(-0.7, 0.7, -s * edge);
	// mắt cá: mang màu nửa kia
	float eye_up = 1.0 - smoothstep(5.0, 6.2, up);
	float eye_dn = 1.0 - smoothstep(5.0, 6.2, dn);
	float both = yang * yin;
	float beat = 0.5 + 0.5 * sin(t * 4.0);
	float breath = 0.86 + 0.08 * sin(t * 2.2) + 0.14 * both * beat * power;
	float body = mix(0.72, 1.0, smoothstep(R * 0.3, R * 0.9, d)); // giữa dịu hơn để biểu tượng môn vẫn đọc được
	float line = 1.0 - smoothstep(0.7, 1.7, edge);
	float inside = 1.0 - smoothstep(R - 0.8, R + 0.4, d);
	float ky = is_yang * (1.0 - eye_up) * yang;
	float kn = (1.0 - is_yang) * (1.0 - eye_dn) * yin;
	vec3 col = base.rgb;
	col = mix(col, yang_col * body * breath, ky * 0.94);
	col = mix(col, yin_col * body * breath, kn * 0.94);
	// mắt cá: nửa sáng có mắt tối viền rõ, đủ đôi thì mắt mang màu nửa kia
	vec3 ink = vec3(0.07, 0.035, 0.015);
	col = mix(col, mix(ink, yin_col, yin), eye_up * yang);
	col = mix(col, mix(ink, yang_col, yang), eye_dn * yin);
	float rim = max((1.0 - smoothstep(0.5, 1.4, abs(up - 6.2))) * yang, (1.0 - smoothstep(0.5, 1.4, abs(dn - 6.2))) * yin);
	col = mix(col, ink, max(line * max(yang, yin), rim) * inside * 0.92); // nét mực chia hai nửa
	// quầng ngoài: theo màu nửa gần nhất, đủ đôi thì cả vòng cùng toả
	float lit = mix(yin, yang, smoothstep(-8.0, 8.0, p.x));
	vec3 hc = mix(yin_col, yang_col, smoothstep(-14.0, 14.0, p.x));
	float halo = exp(-max(d - R, 0.0) / 6.0) * (1.0 - inside) * (0.35 * lit + 0.45 * both * (0.6 + 0.4 * beat)) * power;
	float a = max(base.a, halo);
	COLOR = vec4(mix(hc, col, base.a), a);
}
