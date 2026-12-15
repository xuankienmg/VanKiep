// Sư Tử Hống — đầu sư tử linh hồn (port output/Su-Tu-Hong-Godot-v2 spirit.gdshader, nguyên công thức).
// t = giây demo (điểm trúng 1,22). Ảnh: assets/fx/tk_art/su_tu_linh.png trên Sprite2D (tâm ảnh = vị trí).
shader_type canvas_item;
render_mode unshaded,blend_add;
uniform float t;
uniform float gain = 1.0;
uniform sampler2D img : source_color, filter_linear_mipmap;
float light_at(vec2 uv){
 vec4 c=texture(img,uv);
 return dot(c.rgb,vec3(.34,.55,.11))*c.a;
}
void vertex(){VERTEX*=1.25;}
void fragment(){
 vec2 uv=(UV-.5)*1.25+.5;
 float flow=1.-smoothstep(.22,.71,uv.x);
 float jaw=smoothstep(.64,.81,uv.x)*smoothstep(.60,.8,uv.y);
 float roar=smoothstep(1.03,1.22,t)*(1.-smoothstep(1.44,1.78,t));
 float show=smoothstep(.53,1.115,t);
 float vanish=smoothstep(1.39,1.9,t);
 uv.y-=jaw*(.09*roar-.059+.009*sin(36.*t));
 uv.x+=jaw*.024*roar;
 float wave=sin(uv.x*13.+t*13.+uv.y*5.)+.41*sin(uv.x*23.+t*19.+uv.y*16.);
 uv.y+=flow*.047*wave+vanish*.024*wave;
 uv.x+=flow*.038*sin(uv.y*21.+t*10.)+vanish*.02*sin(uv.y*36.-t*11.);
 vec4 src=texture(TEXTURE,uv);
 float edge=min(min(uv.x,1.-uv.x),min(uv.y,1.-uv.y));
 vec2 e=vec2(.0035,.005);
 float lum=light_at(uv);
 float gx=light_at(uv+vec2(e.x,0.))-light_at(uv-vec2(e.x,0.));
 float gy=light_at(uv+vec2(0.,e.y))-light_at(uv-vec2(0.,e.y));
 float ridge=smoothstep(.034,.43,length(vec2(gx,gy)));
 float brush=uv.x+.088*sin(uv.y*27.+t*8.)+.06*sin(uv.x*18.+uv.y*53.-t*14.);
 brush+=vanish*.26*sin(uv.x*37.+uv.y*43.+wave*3.2);
 float mask=smoothstep(-.06,.17,brush-1.24+1.55*show-1.65*vanish);
 float fill=smoothstep(.74,1.18,t)*(1.-smoothstep(1.38,1.71,t));
 float filament=.5+.5*sin(uv.y*73.+uv.x*19.+wave*3.+t*14.);
 vec3 c=mix(vec3(.95,.28,.016),vec3(1.,.88,.37),lum*lum)*lum*lum*(.2+.76*fill+.24*filament);
 c+=vec3(1.,.61,.11)*ridge*(.51+.63*filament);
 c+=vec3(1.,.48,.04)*pow(filament,5.)*lum*(.36+flow*.91);
 float eye=smoothstep(.16,.56,src.b-src.r)*smoothstep(.51,.75,src.g)*step(uv.y,.45);
 c=mix(c,vec3(.19,.94,1.3),eye);
 c+=vec3(1.,.67,.24)*pow(lum,6.)*.38*roar;
 COLOR=vec4(c*gain,src.a*mask*smoothstep(.0,.04,edge)*(.96-.38*flow));
}
