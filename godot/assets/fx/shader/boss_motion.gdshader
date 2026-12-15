// Boss — chuyển động phụ theo vùng thân (port output/Boss-Motion-v2.zip boss.gdshader, nguyên công thức).
// species 0 Lang Vương (bờm/đuôi, vá mõm) · 1 Hồ Vương (đuôi, hạ cổ khi hú grid 1) · 2 Huyền Quy (cổ thở, chân bước).
// grid/cell: lưới sheet và ô đang vẽ (Sprite2D hframes); phase = đồng hồ, effort = lực ra đòn, stride = pha bước.
shader_type canvas_item;
render_mode unshaded;
uniform float phase;
uniform bool walking;
uniform float effort;
uniform float stride;
uniform int species;
uniform float grid;
uniform vec2 cell;
void fragment(){
 vec2 p=UV*grid-cell;
 vec2 q=p;
 float x=p.x,y=p.y;
 float top=1.-smoothstep(.55,.87,y);
 float inhale=sin(phase*3.65)+.21*sin(phase*7.3-.7);
 float neck=(1.-smoothstep(.21,.54,x))*top;
 float tail=smoothstep(.48,.82,x)*top;
 float weight=cos(stride*2.)*.006;
 if(species==0){
  float mane=smoothstep(.83,1.,1.-y+.19)*(1.-smoothstep(.49,.82,x));
  q.y+=top*(.012*inhale+weight)+mane*.016*sin(phase*5.2+x*9.)+tail*.032*sin(phase*4.6-x*7.);
  q.x+=mane*.017*sin(phase*4.+y*8.)+neck*.013*effort;
 }else if(species==1){
  if(grid<1.5){
   float front=1.-smoothstep(.27,.415,x);
   float lower=(1.-smoothstep(.455,.63,y))*front;
   q.y-=lower*(.142-.014*effort);
   q.x+=lower*.015;
  }
  float wave=sin(phase*3.75-x*6.5+y*9.);
  float plume=smoothstep(.32,.68,x)*(1.-smoothstep(.52,.76,y));
  q.y+=top*(.011*inhale+weight)+plume*(.034*wave+.033*effort*sin(phase*7.+y*8.));
  q.x+=plume*(.018*cos(phase*3.-x*7.+y*6.)+.024*effort)+neck*.006*inhale;
 }else{
  q.x+=.019*sin(stride)*smoothstep(.6,.86,y)*sin(8.*x);
  float breath=sin(phase*2.23);
  q.y+=top*(.005*breath+.5*weight)+neck*(.019*breath+.022*effort);
  q.x+=neck*(.011*sin(phase*2.23-.7)+.019*effort);
 }
 vec4 texel=texture(TEXTURE,(clamp(q,vec2(.002),vec2(.998))+cell)/grid)*step(.0,min(min(q.x,q.y),min(1.-q.x,1.-q.y)));

 if(species==0 && q.x<.34 && q.y>.46 && q.y<.77 && texel.a<.99){
  vec2 uv=(q+cell)/grid;
  vec2 pixel=TEXTURE_PIXEL_SIZE;
  float up=0.;
  float down=0.;
  for(int j=1;j<=15;j++){
   float a=texture(TEXTURE,uv-vec2(0.,pixel.y*float(j))).a;
   float b=texture(TEXTURE,uv+vec2(0.,pixel.y*float(j))).a;
   if(up==0. && a>.79)up=float(j);
   if(down==0. && b>.79)down=float(j);
  }
  if(up*down>0. && up+down<16.){
   vec3 fur=mix(vec3(.79,.65,.59),vec3(.43,.29,.29),up/(up+down));
   texel=vec4(mix(fur,texel.rgb,texel.a),1.);
  }
 }
 COLOR=texel;
}
