shader_type canvas_item;
// Ghi vào viewport kiểu premultiplied: viewport lưu đúng màu, khi dán lên sân chỉ nhân alpha một lần, nên lớp ánh
// tràn làm sáng được cát. Nét trận nhân sẵn alpha để giữ độ sáng như bản trước (2026-12-19).
render_mode unshaded,blend_premul_alpha;
uniform vec4 tint : source_color;
uniform float age;
uniform float strength;
uniform int mode;
// Mặt đất (2026-12-19): khung vẽ rộng gấp ext lần vòng trận để ánh trận lan ra cát; ground = 0 là ấn trên trời (không đất).
uniform float ext = 1.0;
uniform float ground = 0.0;
// scar > 0: trận vừa tắt, chỉ còn vết khắc cháy trên đất, mờ dần theo scar (1 → 0).
uniform float scar = 0.0;

float line(float d,float w){return exp(-abs(d)/w);}
float box(vec2 p,vec2 b){vec2 q=abs(p)-b;return length(max(q,vec2(0.)))+min(max(q.x,q.y),0.);}
vec2 fold(float angle,float r,float count){
 float k=mod(angle+PI/count,TAU/count)-PI/count;
 return vec2(abs(sin(k)),cos(k))*r;
}
float leaf(vec2 p,float width,float size){
 float h=abs(p.y)/size;
 return max(h-1.,abs(p.x)/width-(1.-h*h)*(.84-.25*h))*width;
}
float gem(vec2 p,vec2 s){return (abs(p.x)/s.x+abs(p.y)/s.y-1.)*min(s.x,s.y);}
vec4 sigil(vec2 p,float aa){

 float r=length(p), a=atan(p.y,p.x+.0001), t=age;
 bool bloom=mode==2||mode==3||mode==8||mode==12;
 bool prison=mode==4||mode==5||mode==7||mode==10;
 bool ward=mode==6||mode==9||mode==13;
 float b=a+(prison?0.:.13*t);
 float u=a-t*.19;
 float beat=fract(t*2.);
 float sweep=pow(.5+.5*cos(3.*b-2.4*t),9.);
 vec3 hue=tint.rgb;
 vec3 metal=vec3(1.,.71,.29);
 vec3 pearl=vec3(1.,.965,.78);
 vec3 core=mix(hue,vec3(1.),.45);
 vec2 s=fold(b,r,8.);
 vec2 corner=fold(b+PI/8.,r,8.);
 vec2 pet=fold(u,r,bloom?12.:8.);
 vec2 alt=fold(u+PI/(bloom?12.:8.),r,bloom?12.:8.);
 // Three inlaid rings, interrupted by eight jewel settings.
 float orbit=line(r-.873,aa)+.7*line(r-.893,.004)+.54*line(r-.637,aa);
 float ticks=pow(.5+.5*cos(a*128.+t*4.),6.)*line(r-.839,.014);
 float rail=line(r-.803,.004)+.7*line(r-.668,.004);
 float bars=0.;
 float sector=mod(floor((b+PI/8.)/(PI/4.))+8.,8.);
 for(int i=0;i<3;i++){
  float broken=mod(floor(sector/exp2(float(i))),2.);
  float cut=box(s-vec2(0.,.697+.037*float(i)),vec2(.086,.009));
  bars+=1.-smoothstep(-aa,aa,max(cut,broken*.019-s.x));
 }
 // Cloud scrolls curl in toward each trigram.
 vec2 q=s-vec2(.181,.716);
 float curl=length(q)-.042;
 float scroll=line(curl,aa)*smoothstep(-.04,.02,q.y+q.x);
 scroll+=line(length(q-vec2(.012,.003))-.02,.004)*smoothstep(-.02,.01,q.x-q.y);
 scroll+=line(q.y+.036-.025*sin(q.x*45.),.004)*(1.-smoothstep(.025,.073,abs(q.x+.03)));
 float frame=gem(corner-vec2(0.,.838),vec2(.074,.144));
 float setting=gem(corner-vec2(0.,.838),vec2(.036,.071));
 float rim=line(frame,aa)+line(setting,aa);
 float jewel=1.-smoothstep(-.02,.0,setting);
 float star=line(corner.x,.005)*line(corner.y-.844,.093)+line(corner.y-.845,.005)*line(corner.x,.049);
 float design=0.,accent=0.,flow=0.;
 if(mode==15 || mode==16){
  vec2 blade=fold(a-t*.33,r,8.);
  float y=blade.y-.22;
  float edge=max(blade.x-min(.032,y*.26),y-.30);
  design=line(edge,aa)+.3*line(edge,.029);
  accent=line(box(blade-vec2(0.,.53),vec2(.084,.011)),aa)+line(blade.x,.005)*line(blade.y-.41,.16);
  if(mode==16) accent+=line(fold(a+t*.22,r,8.).y-.586,aa);
  flow=line(r-.62*fract(t/.3),.018)*sin(PI*fract(t/.3));
 }else if(bloom){
  float petal=leaf(pet-vec2(0.,.393),.093,.247);
  float back=leaf(alt-vec2(0.,.366),.085,.193);
  design=line(petal,aa)+.64*line(back,aa)+.27*line(petal,.025);
  accent=line(leaf(pet-vec2(0.,.405),.048,.155),aa)+line(pet.x,.004)*line(pet.y-.44,.086);
  flow=line(r-.62*beat,.019)*sin(PI*beat);
  if(mode==3) flow+=.7*line(r-.615*(1.-beat),.014)*sin(PI*beat);
 }else if(prison){
  float oct=fold(a,r,8.).y;
  design=line(oct-.561,aa)+line(oct-.511,aa);
  design+=line(gem(s-vec2(0.,.395),vec2(.107,.195)),aa);
  accent=line(gem(s-vec2(0.,.414),vec2(.059,.095)),aa)+line(corner.x,aa)*line(r-.445,.085);
  flow=pow(.5+.5*cos(8.*a),7.)*line(r-.545,.064)*(.55+.45*cos(5.*t));
 }else if(ward){
  design=line(fold(u,r,6.).y-.505,aa)+line(fold(u+PI/6.,r,6.).y-.505,aa);
  accent=line(leaf(fold(u,r,6.)-vec2(0.,.36),.14,.193),aa);
  flow=line(r-.57,.04)*pow(.5+.5*cos(6.*u),4.);
 }else if(mode==1){
  float spiral=cos(6.*a-15.*r-6.*t);
  design=line(spiral-.45,.16)*line(r-.403,.19);
  accent=line(spiral+.8,.14)*line(r-.39,.19);
  flow=line(r-.62*(1.-beat),.027)*sin(PI*beat);
 }else{
  design=line(fold(u,r,4.).y-.433,aa)+line(fold(u+PI/4.,r,4.).y-.433,aa);
  design+=line(gem(pet-vec2(0.,.44),vec2(.096,.155)),aa);
  accent=line(pet.x,aa)*line(r-.43,.075)+line(r-.34,aa);
  flow=line(r-beat*.63,.02)*sin(PI*beat);
 }
 float eye=line(r-.18,aa)+.7*line(r-.15,aa)+line(gem(alt-vec2(0.,.179),vec2(.03,.079)),aa);
 float inner=line(r,.14)+.67*eye;
 float details=bars+scroll+accent*.7+rim;
 float energy=orbit+.8*rail+1.04*design+.74*inner+.66*flow+ticks;
 float halo=.56*line(r-.87,.052)+.3*line(r-.64,.063)+.4*line(frame,.028)+.28*line(r-.35,.26);
 float light=clamp(energy+details+halo,0.,1.);
 vec3 c=hue*halo*.63+mix(core,hue,.33)*energy*(1.+.52*sweep);
 c+=mix(metal,pearl,.4+.35*sweep)*details+pearl*(jewel*.7+star*(.4+sweep));
 c+=hue*line(r-.887,.026)*sweep;
 return vec4(c,light*(1.-smoothstep(.97,1.,r)));
}

// Lớp "over" thường: đặt (c, a) lên trên (dst).
vec4 over(vec4 dst,vec3 c,float a){
 float o=a+dst.a*(1.-a);
 return o<=.0001?vec4(0.):vec4((c*a+dst.rgb*dst.a*(1.-a))/o,o);
}

// Vết nứt theo 8 nan, mọc từ vành ra ngoài lúc trận mở.
float cracks(vec2 p,float grow){
 float r=length(p), a=atan(p.y,p.x+.0001);
 float k=floor((a+PI/8.+.2)/(PI/4.));
 float c0=k*PI/4.-.2;
 float j=.035*sin(r*31.+k*3.7)+.018*sin(r*83.+k*1.3);
 float d=abs(sin(a-c0-j/max(r,.2)))*r;
 float reach=.9+.34*grow*(.65+.35*fract(sin(k*12.9898)*43758.5));
 float on=smoothstep(.8,.9,r)*(1.-smoothstep(reach-.05,reach,r));
 float w=.006+.007*(1.-smoothstep(.9,reach,r));
 return on*exp(-d/w);
}

void fragment(){
 vec2 p=(UV*2.-1.)*ext;
 float r=length(p);
 float aa=clamp(fwidth(r)*.57,.003,.012);
 vec4 L=sigil(p,aa);
 float str=clamp(strength*1.52,0.,1.);
 vec4 o=vec4(0.);
 if(ground<.5){
  o=vec4(L.rgb*L.a,L.a);
 }else{
  vec3 hue=tint.rgb;
  vec3 glow=mix(hue,vec3(1.,.95,.8),.35);
  vec3 burnt=vec3(.13,.08,.04);
  // rãnh khắc: nét trận lệch lên trên một chút thành bờ tối của rãnh trên cát
  float G=sigil(p+vec2(0.,.028),aa).a;
  float groove=clamp(G*1.35,0.,1.)*(1.-clamp(L.a*1.2,0.,1.))*(1.-smoothstep(.95,1.,r));
  float crack=cracks(p,smoothstep(0.,.28,age));
  if(scar>0.){
   // vết cháy: vành sạm + rãnh + nứt, ánh than tắt dần
   float ring=.22*exp(-abs(r-.88)/.05)+.1*(1.-smoothstep(.5,.95,r));
   o=over(o,burnt,ring*scar);
   o=over(o,burnt,(groove*.75+crack*.6)*scar);
   o=over(o,mix(hue,vec3(1.,.55,.2),.4)*.5,L.a*.28*scar*scar);
  }else{
   // ánh trận tụ trên cát trong vòng và lan mềm ra ngoài vành
   float pool=.22*(1.-smoothstep(.55,.95,r));
   float spill=.45*exp(-max(r-.86,0.)/.2)*smoothstep(.6,.86,r)*(1.-smoothstep(ext*.8,ext,r));
   o=over(o,glow,max(pool,spill));
   o=over(o,burnt,groove*.62+crack*.7);
   // nứt sáng ánh trận từ bên dưới lúc mới mở
   o=over(o,glow,crack*.55*(1.-smoothstep(.2,1.4,age)));
   o=over(o,L.rgb*L.a,L.a);
  }
 }
 COLOR=vec4(o.rgb*str,o.a*str);
}
