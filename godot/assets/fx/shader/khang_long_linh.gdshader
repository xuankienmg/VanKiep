// Long Trảo (the.khang_long) — rồng vàng linh hồn lao theo cú chưởng (port output/khang-long-godot-v1 form.gdshader, nguyên công thức).
// t = giây demo (điểm trúng 1,12). Ảnh: assets/fx/tk_art/khang_long_linh.png trên Sprite2D.
shader_type canvas_item;
render_mode unshaded,blend_add;
uniform float t;
uniform float gain = 1.0;
void vertex(){VERTEX*=1.48;}
void fragment(){
 vec2 uv=(UV-.5)*1.48+.5;
 float fade=smoothstep(1.17,1.68,t);
 float wave=sin(uv.x*13.-t*14.)+.36*sin(uv.x*26.-t*21.+uv.y*5.);
 uv.y+=wave*.105*(1.-smoothstep(.57,.94,uv.x))+fade*.045*sin(uv.x*38.+t*15.);
 uv.x+=sin(t*18.+uv.y*21.)*.006;
 vec4 src=texture(TEXTURE,uv);
 float lum=dot(src.rgb,vec3(.4,.5,.1));
 float edge=min(min(uv.x,1.-uv.x),min(uv.y,1.-uv.y));
 float q=uv.x+.04*sin(uv.y*36.+t*7.)+.018*sin(uv.y*93.-t*14.);
 float mask=smoothstep(-.07,.07,q-1.18+1.34*smoothstep(.26,.98,t)-fade*1.32);
 float wisps=pow(.5+.5*sin(uv.y*51.+uv.x*17.+wave*4.-t*18.),5.);
 float lines=min(1.,fwidth(lum)*2.1);
 vec3 c=mix(vec3(1.,.24,.018),vec3(1.,.89,.45),lum*lum)*lum*lum;
 c+=vec3(1.,.52,.075)*(.53*lines+wisps*.42*lum);
 COLOR=vec4(c*gain,mask*src.a*smoothstep(0.,.025,edge)*(.55+.45*uv.x));
}
