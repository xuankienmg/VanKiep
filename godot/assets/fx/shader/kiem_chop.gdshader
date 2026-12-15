// Kiếm tu — chớp trúng: vòng lan + tia + vệt chém theo angle (port output/Kiem-Tu-Godot-v1 flash.gdshader).
shader_type canvas_item;
render_mode unshaded,blend_add;
uniform float age;
uniform vec3 hue : source_color;
uniform float angle;
float g(float d,float w){return exp(-abs(d)/w);}
void fragment(){
 vec2 p=(UV-.5)*2.;
 float a=atan(p.y,p.x+.0001)-angle;
 float r=length(p);
 float q=1.-pow(1.-age,3.);
 float ring=g(r-.83*q,.016)+.31*g(r-.78*q,.07);
 float rays=pow(.5+.5*cos(a*13.+sin(8.*a)),20.);
 float flash=g(r,.19)+g(p.x*sin(angle)-p.y*cos(angle),.008)*g(r,.47);
 vec3 c=hue*(ring*.89+rays*g(r,.42)*1.55)+mix(hue,vec3(1.),.64)*flash*2.1;
 COLOR=vec4(c*.64,(1.-smoothstep(.76,.99,r))*pow(1.-age,1.7));
}

