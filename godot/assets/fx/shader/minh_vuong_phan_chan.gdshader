shader_type canvas_item;
render_mode unshaded, blend_add;
global uniform float vk_fx_k;
uniform float age;

float glow(float d, float w) { return exp(-abs(d) / w); }

void fragment() {
	vec2 p = UV * vec2(1120., 480.) - vec2(560., 240.); // tâm khung = chân Thể tu
	float t = clamp(age / .66, 0., 1.);
	float w = length(p * vec2(1., 2.38));
	float ring = w - 162. - 335. * (1. - pow(1. - t, 3.));
	vec3 c = vec3(1., .54, .11) * (glow(ring, 22.) + glow(ring + 46., 5.) + glow(w, 205.));
	c += vec3(1., .95, .65) * (glow(ring, 4.) + glow(p.y, 4.) * glow(p.x, 284.));
	float edge = 1. - smoothstep(.89, 1., max(abs(p.x) / 560., abs(p.y) / 240.));
	COLOR = vec4(c * .68 * edge * (1. - smoothstep(.13, .74, age)) * vk_fx_k, 1.);
}
