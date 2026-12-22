shader_type canvas_item;
global uniform float vk_fx_k;
uniform int tier = 1;
uniform vec4 tint : source_color;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge = max(abs(p.x), abs(p.y));
	float angle = atan(p.y, p.x + 0.00001);
	float t = TIME * 3.141593;
	float rim = smoothstep(0.76, 1.0, edge);
	float light = 0.20 * (1.0 - smoothstep(0.0, 1.0, length(p)));
	if (tier == 2) {
		light += rim * (0.36 + 0.26 * sin(t));
	} else if (tier == 3) {
		float trail = pow(max(0.0, cos(angle - t)), 6.0);
		float sparks = pow(max(0.0, cos(7.0 * angle + t)), 24.0);
		light += rim * (0.2 + trail + sparks * 0.55);
	} else if (tier == 4) {
		float flame = sin(13.0 * angle - t * 2.0 + sin(5.0 * angle + t));
		light += smoothstep(0.68 + 0.12 * flame, 1.0, edge) * (0.7 + 0.22 * flame);
	}
	COLOR = vec4(mix(tint.rgb, vec3(1.0, 0.90, 0.65), 0.45 * light), clamp(light * vk_fx_k, 0.0, 1.0));
}
