// Yêu thú — lớp hồn khí từng chiêu (port output/Yeu-Thu-v3.zip spirit.gdshader, nguyên công thức). skill 9 Tự Bạo, 10 Hồi Phục,
// 11 Huyết Trảo, 12 Huyết Lang Quang, 13 Vĩ Phong Quét, 14 Cửu Vĩ Hiệu Lệnh, 15 Địa Chấn, 16 Huyền Giáp. Toạ độ px demo: p = UV·extent − anchor.
// Cập nhật theo output/Dia-Chan-v3.zip: nhánh 15 (Địa Chấn) bụi cuộn theo sóng nứt; nhánh 14 che quanh đầu Hồ Vương.
shader_type canvas_item;
render_mode unshaded, blend_add;
uniform float t;
uniform int skill;
uniform vec2 anchor;
uniform vec2 extent;
float hash(vec2 v){
 vec3 p=fract(v.xyx*.1031);
 p+=dot(p,p.yzx+33.33);
 return fract((p.x+p.y)*p.z);
}
float noise(vec2 p){
 vec2 a=floor(p),b=fract(p);
 b=b*b*(3.-2.*b);
 return mix(mix(hash(a),hash(a+vec2(1,0)),b.x),mix(hash(a+vec2(0,1)),hash(a+1.),b.x),b.y);
}
float pulse(float a,float b,float c,float d){return smoothstep(a,b,t)*(1.-smoothstep(c,d,t));}
float glow(float x,float w){return exp(-abs(x)/w);}
void fragment(){
 vec2 p=UV*extent-anchor;
 float r=length(p);
 float n=noise(p*.035+vec2(t*3.,t*6.))*.7+noise(p*.094-t*9.)*.3;
 vec3 col=vec3(0.);
 if(skill==9){
  float f=smoothstep(-.02,.24,t);
  float rad=mix(19.,137.,sqrt(f));
  float fire=clamp(1.-length(p*vec2(1.,.91)+vec2(0.,f*29.))/rad+(n-.46)*.83,0.,1.);
  col=vec3(1.,.155,.016)*fire*2.+vec3(1.,.74,.18)*pow(fire,3.)*3.;
  col*=smoothstep(.0,.22,fire)*pulse(-.32,-.01,.12,.57);
  col+=vec3(1.,.69,.35)*glow(r,88.)*pulse(-.06,.01,.03,.16)*3.;
 }else if(skill==10){
  float x=clamp(round(p.x/174.),-1.,1.);
  vec2 q=p-vec2(x*174.,x*34.);
  float y=q.y+88.;
  float d=abs(q.x)-48.+n*15.;
  float v=glow(d,13.)+.39*glow(q.x,58.);
  float a=pulse(-.04,.12,.38,.66)*smoothstep(-102.,-36.,y)*smoothstep(-96.,-69.,-y);
  col=vec3(.09,1.,.56)*a*v*.78*(.5+n);
  vec2 leaf=vec2(q.x,y+8.+t*55.);
  float l=abs(leaf.x)+abs(leaf.y)*.56;
  col+=vec3(.73,1.,.44)*glow(l-10.,2.)*a;
 }else if(skill==11){
  vec2 q=vec2(.77*p.x+.64*p.y,.64*p.x-.77*p.y);
  float v=clamp((q.y+144.)/288.,0.,1.);
  float w=sin(v*3.14159);
  float d=abs(mod(q.x+23.-62.*v*v,46.)-23.);
  float mask=(1.-smoothstep(60.,69.,abs(q.x-62.*v*v)))*w;
  float front=smoothstep(-.13,.085,t)*1.25;
  float h=smoothstep(v,v+.09,front)*pulse(-.15,-.015,.16,.85);
  col=(vec3(1.,.015,.082)*glow(d,14.)*2.6+vec3(1.,.8,.45)*glow(d,4.))*h*mask*smoothstep(.0,.41,n+w-t*.88);
 }else if(skill==12){
  float charge=pulse(-1.4,-.04,.38,.87);
  float b=pulse(-.018,.046,.48,.89);
  float radius=charge*(40.+9.*n);
  col=vec3(1.,.055,.18)*charge*(glow(r-radius,9.)+glow(r,39.)*1.7)+vec3(1.,.7,.52)*glow(r,19.)*charge;
  if(p.x<0.){
   float jet=noise(vec2(p.x*.012+t*21.,p.y*.086))+.35*noise(vec2(p.x*.04+t*24.,p.y*.22));
   float w=(13.+min(-p.x*.064,21.))*b;
   float d=abs(p.y+3.*sin(p.x*.034+t*29.))-w*(.65+.65*jet);
   col+=.82*b*(vec3(1.,.025,.12)*(glow(d,23.)+1.-smoothstep(-9.,3.,d))+vec3(1.,.71,.61)*glow(p.y,w*.36+1.)*1.58);
  }
 }else if(skill==13){
  vec2 q=p*vec2(1.,2.6);
  float angle=atan(q.y,q.x);
  float sweep=mod(angle-3.14+t*9.+6.283,6.283);
  float feather=smoothstep(0.,.26,sweep)*(1.-smoothstep(.32,4.7,sweep));
  float d=length(q)-205.+18.*sin(angle*2.+t*10.)+n*12.;
  col=(vec3(.09,.97,.78)*glow(d,33.)+vec3(.84,1.,1.)*glow(d,7.))*feather*pulse(-.3,-.02,.34,.86)*1.75;
 }else if(skill==14){
  float f=pulse(-.7,-.08,.18,1.04);
  for(int i=0;i<9;i++){
   float j=float(i)-4.;
   float angle=j*.337+.09*sin(t*6.+j);
   vec2 q=vec2(dot(p,vec2(cos(angle),sin(angle))),dot(p,vec2(sin(angle),-cos(angle))));
   float v=clamp(q.y/(198.+43.*f+13.*cos(j)),0.,1.);
   float d=abs(q.x-27.*sin(v*4.+t*4.+j*.44)*v);
   float w=sin(v*3.14159)*v*53.*f;
   col+=vec3(.13,.88,.73)*glow(d-w,7.)*sin(v*3.14159)*f*(.44+n);
  }
  col*=smoothstep(25.,68.,length(p-vec2(-102.,-25.)));
 }else if(skill==15){
  float x=-p.x;
  float local=t-x*.00069;
  float roll=smoothstep(-.02,.16,local)*(1.-smoothstep(.18,1.13,local));
  float dust=glow(p.y+35.+47.*local,51.)*smoothstep(.26,.82,n);
  col=vec3(.85,.43,.18)*dust*roll*smoothstep(-72.,12.,x)*(1.-smoothstep(516.,651.,x));
  col+=vec3(1.,.48,.08)*glow(length(p*vec2(1.,1.6)),64.)*pulse(-.7,-.05,.03,.36);
 }else{
  vec2 q=p/vec2(167.,142.);
  float h=length(q);
  float fade=pulse(0.,.32,3.67,4.);
  float z=sqrt(max(0.,1.-h*h));
  vec2 uv=q/(.59+.41*z)*3.1;
  vec2 cell=vec2(1.73205,1.);
  vec2 a=mod(uv,cell)-cell*.5;
  vec2 b=mod(uv+cell*.5,cell)-cell*.5;
  vec2 hex=abs(dot(a,a)<dot(b,b)?a:b);
  float d=.5-max(hex.y,dot(hex,vec2(.866025,.5)));
  float ripple=glow(h-mod(t*1.24,1.66),.108);
  float mask=smoothstep(-1.02,-.98,-h)*smoothstep(-1.15,-.86,q.y+1.97*smoothstep(0.,.42,t)-1.95);
  col=vec3(.13,.55,1.)*(.09+.48*pow(h,4.)+glow(d,.034)*(.49+ripple)+.38*ripple)*mask;
  col+=vec3(.31,.81,1.)*glow(h-1.,.037)*(.57+n);
  col*=fade;
 }
 vec2 border=min(UV,1.-UV)*extent;
 float soft=smoothstep(0.,45.,min(border.x,border.y));
 if(skill==12 && UV.x<.5)soft=smoothstep(0.,44.,border.y);
 COLOR=vec4(col*soft,1.);
}



