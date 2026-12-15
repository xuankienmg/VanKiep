shader_type canvas_item;
uniform float age;
float hash(vec2 p){
 vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
 vec2 i=floor(p),u=fract(p);
 u=u*u*(3.-2.*u);
 return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+1.),u.x),u.y);
}
float cloud(vec2 p){
 float v=0.,w=.54;
 for(int i=0;i<7;i++){
  v+=w*noise(p);
  p=mat2(vec2(1.62,1.27),vec2(-1.27,1.62))*p+9.3;
  w*=.51;
 }
 return v;
}
void fragment(){
 vec2 p=(UV-vec2(.5,.135))*vec2(1.778,1.);
 float r=length(p*vec2(1.,1.68));
 float a=atan(p.y*1.68,p.x)+age*.15;
 vec2 q=vec2(cos(a),sin(a));
 float mist=cloud(p*4.+vec2(.06,-.09)*age);
 float sw=cloud(q*1.8+vec2(r*8.+mist*.7,r*4.));
 float rim=smoothstep(.24,.59,r)*(1.-smoothstep(.6,1.1,r));
 vec3 c=mix(vec3(.014,.031,.045),vec3(.21,.35,.36),sw*.66+rim*sw);
 c+=vec3(.29,.38,.37)*rim*pow(sw,3.);
 float fog=smoothstep(.56,1.09,p.y+mist*.55+abs(p.x)*.13);
 c=mix(c,vec3(.96,.97,.85),fog);
 c+=vec3(.55,.57,.21)*exp(-r*r*9.)+vec3(.47,.43,.18)*exp(-abs(p.x)*5.)*smoothstep(.0,.62,p.y);
 c+=.033*(hash(FRAGCOORD.xy)-.5);
 COLOR=vec4(c,1.);
}
