// Huyết Lang Quang v5 (output/Huyet-Lang-Quang-v5.zip, blood.gdshader): lõi tụ ở miệng + luồng phóng.
// Khung động: p = UV*extent - anchor (miệng ở gốc, luồng đi về −x); demo: extent 980×424, anchor 735,212.
// reach = chiều dài luồng (px demo, mờ ở cuối); touch = khoảng cách (px demo) từ miệng tới tối đa 4 đích (−1e5 = trống).
shader_type canvas_item;
render_mode unshaded;
uniform float age;
uniform vec2 extent = vec2(980., 424.);
uniform vec2 anchor = vec2(735., 212.);
uniform float reach = 735.;
uniform float wide = 1.; // hệ số bề rộng luồng (Battle.BEAM_HALF)
uniform vec4 touch = vec4(201., 426., -1e5, -1e5);
float hash(vec2 q){
 vec3 p=fract(q.xyx*.1031);
 p+=dot(p,p.yzx+33.33);
 return fract((p.x+p.y)*p.z);
}
float noise(vec2 p){
 vec2 c=floor(p), f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(hash(c),hash(c+vec2(1.,0)),f.x),mix(hash(c+vec2(0.,1)),hash(c+1.),f.x),f.y);
}
float line(float x,float w){return exp(-abs(x)/w);}
void fragment(){
 vec2 p=UV*extent-anchor;
 float t=age;
 float charge=smoothstep(-1.06,-.085,t);
 float hold=1.-smoothstep(.48,.89,t);
 float shoot=smoothstep(-.007,.027,t)*hold;
 float flash=line(t-.03,.061);
 float x=-p.x;
 float a=atan(p.y,p.x);
 float r=length(p);
 float current=noise(vec2(x*.012-t*15.,p.y*.077));
 float streak=noise(vec2(x*.033-t*32.,p.y*.29));
 float eddy=noise(vec2(cos(a+r*.042),sin(a+r*.042))*3.+vec2(t*2.,-t*3.));
 float energy=charge*hold;
 float radius=energy*(24.-shoot*12.+sin(17.*t)*1.8+eddy*4.);
 float d=r-radius;
 vec3 red=vec3(1.,.025,.095);
 vec3 amber=vec3(1.,.45,.16);
 vec3 pearl=vec3(1.,.92,.77);
 float sphere=(1.-smoothstep(-2.,2.,d))*energy;
 float skin=line(d,2.4);
 float swirl=pow(eddy,3.)*4.;
 vec3 col=mix(vec3(.18,.004,.049),red,swirl)*sphere+energy*(red*line(d,20.)*.81+amber*skin+pearl*line(d,1.35));
 float alpha=max(sphere,energy*line(max(0.,d),21.));
 float spark=line(r,11.)*energy*(.85+swirl+3.*shoot);
 col+=pearl*spark;
 float width=(21.+flash*6.)*wide*(.28+.72*hold);
 float y=p.y;
 float flow=current*.77+streak*.23;
 float beam_mask=shoot*smoothstep(-17.,2.,x)*(1.-smoothstep(t*11400.-abs(y)*1.5,t*11400.+45.-abs(y)*1.5,x))*(1.-smoothstep(reach-60.,reach,x));
 float edge=abs(y)-width;
 float core=line(y,width*.27+.6);
 float body=1.-smoothstep(-6.,5.,edge);
 float filaments=line(edge,2.)+line(edge-width*.31,1.3)*.66;
 float aura=line(max(edge,0.),21.);
 vec3 jet=mix(vec3(.16,.005,.036),red,smoothstep(.15,.83,flow))*body;
 jet+=red*(.34*aura+filaments)+amber*filaments*.39;
 jet+=pearl*(core*1.85+line(y,2.)*.56)+amber*line(abs(y)-width*.27,2.)*.52;
 float opacity=max(.54*body+.32*core,.37*aura);
 col=mix(col,jet,beam_mask);
 alpha=max(alpha,beam_mask*opacity);
 float tc=min(min(abs(x-touch.x),abs(x-touch.y)),min(abs(x-touch.z),abs(x-touch.w)));
 float contact=line(tc,16.)*line(abs(y)-width*.73,12.)*beam_mask;
 col+=amber*contact*.9;
 alpha*=1.-.29*line(tc,35.)*beam_mask;
 float flare=(line(r,37.)+line(p.y,2.4)*line(p.x,120.))*flash;
 col+=pearl*flare*1.27;
 alpha=max(alpha,flare);
 COLOR=vec4(col,clamp(alpha,0.,1.));
}
