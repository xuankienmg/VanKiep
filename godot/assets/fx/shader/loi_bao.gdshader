// Lôi tu — quầng giông theo màu chiêu quanh đích + mây, cột sáng khi sét giáng (port output/Loi-Tu-Godot-v1
// storm.gdshader). Phủ ColorRect cỡ sân; px demo = px sân / m; center = tâm đích (demo 755,366), cloud_at = mây.
shader_type canvas_item;
render_mode unshaded,blend_add;
uniform vec2 size = vec2(900.,380.);
uniform vec3 hue : source_color;
uniform float energy;
uniform float t;
uniform float flash;
uniform vec2 center;
uniform vec2 cloud_at;
uniform float m = .34;
uniform float gain = 1.;
void fragment(){
 vec2 p=UV*size;
 vec2 q=(p-center)/m;
 float d=length(q);
 float ys=366.+q.y;
 float shaft=exp(-abs(q.x)*.017)*smoothstep(60.,142.,ys)*(1.-smoothstep(408.,482.,ys));
 vec3 c=hue*energy*(.21*exp(-d*.005)+.18*exp(-length((p-cloud_at)/m)*.006));
 c+=flash*hue*(shaft*.48+.37*exp(-d*.009));
 COLOR=vec4(c*gain,1.);
}
