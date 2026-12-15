// Viên đan bay (port Dan-Su-Godot-v1 pill), hue = màu chiêu.
shader_type canvas_item;
render_mode unshaded,blend_add;
uniform float t;
uniform float gain;
uniform vec3 hue : source_color;
void fragment(){
 vec2 p=UV*2.-1.;
 float r=length(p);
 float d=length(p-vec2(-.16,-.16));
 float a=atan(p.y,p.x+.001);
 float marble=sin(a*3.+r*14.+t*8.);
 vec3 c=hue*(.69*exp(-3.6*r)+.42*exp(-abs(r-.34)*29.));
 c+=hue*(.57+.19*marble)*(1.-smoothstep(.29,.34,r));
 c+=vec3(1.,.96,.71)*(exp(-d*9.)+exp(-abs(r-.3)*55.)*.63);
 float arc=r-.47-.086*cos(2.*a+t*5.);
 c+=hue*exp(-abs(arc)*56.)*(.58+.41*cos(3.*a-t*6.));
 COLOR=vec4(c,gain*(1.-smoothstep(.76,.99,r)));
}
