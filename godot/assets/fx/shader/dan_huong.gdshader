// Khói hương tím Nhuyễn Cân Tán (port Dan-Su-Godot-v1 perfume).
shader_type canvas_item;
render_mode unshaded;
uniform float t;
uniform float gain;
float hash(vec2 p){return fract(sin(dot(p,vec2(41.1,289.7)))*4632.71);}
float noise(vec2 p){
 vec2 i=floor(p); vec2 u=fract(p);u=u*u*(3.-2.*u);
 return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+1.),u.x),u.y);
}
float mist(vec2 p){return noise(p)*.55+noise(2.13*p)*.27+noise(4.7*p)*.13+noise(9.6*p)*.05;}
void fragment(){
 vec2 p=UV*2.-1.;
 float r=length(p);
 vec2 z=p*vec2(3.1,2.7);
 float a=mist(z+vec2(.42,-.33)*t);
 float b=mist(z*1.17+vec2(a*2.-t*.39,t*.6+a*2.8));
 float n=mix(a,b,.73);
 float mask=(1.-smoothstep(.34,1.,r+.23*(a-.5)))*smoothstep(.17,.71,n);
 vec3 c=mix(vec3(.18,.026,.38),vec3(.87,.4,.93),smoothstep(.23,.77,n));
 c+=vec3(.37,.17,.33)*exp(-abs(n-.62)*43.);
 COLOR=vec4(c,mask*gain*.73);
}
