// Kiếm tu — trận ấn tròn (Lưu Tinh: ấn trời/đất, Đại Canh: kiếm trận) (port output/Kiem-Tu-Godot-v1 seal.gdshader).
shader_type canvas_item;
render_mode unshaded,blend_add;
uniform float t;
uniform float strength;
uniform vec3 hue : source_color;
uniform float rotation_phase;
uniform bool array_mode;
float g(float d,float w){return exp(-abs(d)/w);}
void fragment(){
 vec2 v=(UV-.5)*2.;
 float r=length(v);
 float a=atan(v.y,v.x+.0001)+rotation_phase;
 float ticks=pow(.5+.5*cos(a*64.),9.);
 float outer=g(r-.89,.006)+.44*g(r-.87,.004)+.23*g(r-.89,.04);
 float glyphs=step(.76,r)*step(r,.84)*ticks*(.54+.41*cos(a*8.));
 float inner=g(r-.735,.005)+.23*g(r-.7,.025);
 float petal=g(r-.531-.14*cos(a*8.),.006);
 float knot=g(r-.54-.14*cos(a*8.+2.3),.004);
 float arc=pow(.5+.5*sin(a*4.-t*2.),6.);
 float rays=g(r-.58,.27)*pow(.5+.5*cos(a*8.),45.);
 vec3 c=hue*(outer+inner*.7+glyphs+arc*g(r-.86,.011)+.15*g(r-.64,.29));
 if(array_mode)c+=hue*(petal*.62+knot*.58+.45*rays+.53*g(r-.32,.005));
 else c+=hue*(.58*rays+.6*g(r-.35,.008));
 COLOR=vec4(c,strength*(1.-smoothstep(.92,1.,r)));
}
