// Yêu thú — vệt đòn đánh thường tại chỗ trúng (port output/Yeu-Thu-v3.zip impact.gdshader, nguyên công thức; giữ từ V2).
// kind 0 Yêu Lang · 1 Phong Hồ · 2 Thạch Quy · 3 Hắc Nha · 4 Bạo Thi · 5 Yêu Vu · 6 Lang Vương · 7 Hồ Vương · 8 Huyền Quy; quad 360 px demo.
shader_type canvas_item;
render_mode unshaded;
uniform float age;
uniform int kind;
uniform vec4 tint : source_color;
uniform float power;
float hash(vec2 p){return fract(sin(dot(p,vec2(73.2,149.8)))*43758.54);}
float fog(vec2 p){
 vec2 i=floor(p),f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
 vec2 p=(UV-.5)*360.;
 float r=length(p);
 float n=fog(p*.046+vec2(age*6.,age*3.))*.68+fog(p*.122-age*8.)*.32;
 float a=atan(p.y,p.x);
 float z=clamp(age*3.,0.,1.);
 float d=200.;
 float light=0.;
 vec3 col=tint.rgb;
 float opacity=0.;
 if(kind==0||kind==6){
  float size=kind==6? .89:.65;
  vec2 q=p/size;
  for(int j=-1;j<=1;j++){
   float x=float(j);
   float h=44.+15.*abs(x);
   float v=(57.+max(0.,-age)*325.-abs(q.y)-x*x*7.)/h;
   float edge=abs(q.x-x*28.+v*v*14.-v*6.)-(1.-v)*10.;
   d=min(d,max(edge,max(-v,v-1.)*h));
  }
  d=min(d,abs(length(vec2(q.x*.81,q.y))-58.-max(0.,-age)*325.)-5.+abs(q.x)*.115);
  d+=4.*(n-.5);
 }else if(kind==1||kind==7){
  vec2 q=p/vec2(1.,.6);
  float theta=atan(q.y,q.x);
  float m=max(0.,cos(theta-3.05-age*7.));
  d=abs(length(q)-72.-9.*sin(theta*2.+age*8.))-m*19.+n*5.;
  d=max(d,8.-m*30.);
  if(kind==7)d=min(d,abs(length(q)-105.-12.*sin(theta*3.-age*7.))-m*11.+n*3.);
 }else if(kind==2||kind==8){
  float radius=20.+z*103.;
  vec2 q=p/vec2(1.,.35);
  d=abs(length(q)-radius)-8.+n*9.;
  opacity=smoothstep(.25,.72,n)*max(0.,1.-length(q)/(radius*1.5));
  col=mix(vec3(.42,.21,.09),col,.6);
 }else if(kind==4){
  vec2 q=vec2(.68*p.x+.73*p.y,.73*p.x-.68*p.y);
  float v=(q.y+81.)/162.;
  for(int j=-1;j<=1;j++){
   float x=float(j);
   d=min(d,abs(q.x-x*22.-v*v*46.+26.)-9.*sin(v*3.14)+n*5.);
  }
  d=max(d,abs(q.y)-80.);
 }else if(kind==3){
  vec2 q=p;
  q.y+=q.x*.17;
  float v=(q.x+39.)/94.;
  d=max(abs(q.y)-(13.+sin(q.x*.6)*3.)*sin(v*3.14),abs(q.x-8.)-47.);
  d=min(d,abs(q.y)*1.4+abs(q.x)*.12-7.);
 }else{
  vec2 q=p;
  q.y+=sin(q.x*.082+age*21.)*q.x*.19;
  d=length(vec2(q.x*.6,q.y))-25.+n*19.-q.x*.28;
  d=max(d,q.x-65.+24.*n);
 }
 float core=1.-smoothstep(-5.,1.,d);
 float edge=exp(-abs(d)*.45);
 float blaze=exp(-max(d,0.)*.094);
 float hot=exp(-r*.034)*(kind==3||kind==5?.42:.64);
 light=core*.48+edge*.79+hot;
 if(kind==3||kind==5)light*=.71;
 col=col*(.46+.75*n+blaze*.43)+vec3(1.,.89,.68)*light*light;
 opacity=max(opacity,clamp(core+blaze*.54+hot,0.,1.));
 COLOR=vec4(col,opacity*power);
}

