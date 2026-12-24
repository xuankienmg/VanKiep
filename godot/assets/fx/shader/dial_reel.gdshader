shader_type canvas_item;
// Trống cuộn trong một cung của vòng Bát Quái (ui/dial_reel.gd): cắt theo hình tròn, tối dần ở hai mép trên/dưới.
uniform vec2 center = vec2(29.0);
uniform float radius = 27.0;
varying vec2 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 p = local - center;
	COLOR.a *= 1.0 - smoothstep(radius - 0.8, radius, length(p));
	COLOR.a *= 1.0 - 0.85 * smoothstep(0.4, 1.0, abs(p.y) / radius);
}
