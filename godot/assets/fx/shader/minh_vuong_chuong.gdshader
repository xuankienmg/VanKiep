// Bất Động Minh Vương — chuông đồng hiện từ dưới lên, ngân 3 nhịp (0,95 / 2,14 / 3,36), tan ở 4,53–4,95
// (port output/minh-vuong-godot-v1 form.gdshader, nguyên công thức). Ảnh: assets/fx/tk_art/minh_vuong_chuong.png.
shader_type canvas_item;
render_mode unshaded,blend_add;
uniform float t;
uniform float gain = 1.0;
float pulse(float x){return exp(-abs(x)*9.);}
void fragment(){
 vec2 uv=UV;
 float burst=pulse(t-.95)+pulse(t-2.14)+pulse(t-3.36);
 float fade=smoothstep(4.53,4.95,t);
 uv.x+=sin(uv.y*22.+t*34.)*.0038*burst;
 uv.x+=fade*.023*sin(uv.y*50.+t*16.);
 vec4 paint=texture(TEXTURE,uv);
 float l=dot(paint.rgb,vec3(.42,.5,.08));
 vec2 e=TEXTURE_PIXEL_SIZE*4.;
 float rim=1.-min(texture(TEXTURE,uv+vec2(e.x,0.)).a,texture(TEXTURE,uv-vec2(e.x,0.)).a);
 float y=uv.y+.035*sin(uv.x*17.+t*6.)+.016*sin(uv.x*46.-t*9.);
 float formed=smoothstep(.19,.96,t);
 float front=y-1.13+1.29*formed;
 float mask=smoothstep(-.05,.09,front)*(1.-smoothstep(y-.1,y+.13,fade*1.3-.15));
 float trace=exp(-abs(front)*28.)+exp(-abs(y-fade*1.3+.15)*41.);
 float rays=pow(.5+.5*sin(uv.x*58.+sin(uv.y*12.+t*3.)+t*4.),6.);
 float sheen=exp(-abs(uv.x-.16*sin(uv.y*3.)-fract(t*.49)*1.6+.3)*19.);
 float hole=1.-smoothstep(.13,.33,length((uv-vec2(.5,.704))*vec2(1.42,1.)));
 float engraving=smoothstep(.22,.86,l);
 vec3 gold=vec3(1.,.57,.09);
 vec3 c=mix(vec3(.95,.34,.045),vec3(1.,.83,.34),l)*(l*l*.82+.52*engraving+.077);
 c+=gold*(rim*.85+min(1.,fwidth(l)*2.3)*.32+.09*rays+.33*sheen+burst*.16);
 c*=1.-.89*hole;
 c+=vec3(1.,.85,.38)*trace;
 // v2 (The-Tu-Godot-v2): lòng chuông quanh người gần trong suốt, chỉ thành chuông đậm
 COLOR=vec4(c*gain,paint.a*mask*mix(.045,.85,smoothstep(.095,.22,length((uv-vec2(.5,.38))*vec2(1.45,.74)))));
}
