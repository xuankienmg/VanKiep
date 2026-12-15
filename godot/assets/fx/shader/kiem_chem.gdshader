// Vòng chém ngang đánh thường Kiếm tu (port output/Chem-Ngang-Godot-v4 slash.gdshader, nguyên công thức; tâm/bán trục thành uniform).
// battle_view._chem_update đặt một ColorRect mỗi nhát, age 0→0,45 s theo tuổi vfx "kiem".
shader_type canvas_item;
render_mode unshaded,blend_add;
uniform float age;
uniform vec2 rsize = vec2(560., 280.); // cỡ ColorRect (px)
uniform vec2 r = vec2(206., 98.); // bán trục elip vòng chém (px) — demo 206×98

void fragment(){
 vec2 p=(UV-.5)*rsize/r; // tâm elip = tâm ColorRect
 float ang=atan(p.y,p.x);
 float u=mod(ang+1.53+6.283185,6.283185)/4.66;
 float head=smoothstep(.051,.222,age);
 float tail=smoothstep(.155,.373,age);
 float s=clamp((u-tail)/max(.001,head-tail),0.,1.);
 float mask=smoothstep(tail,tail+.03,u)*(1.-smoothstep(head-.026,head,u))*(1.-smoothstep(.24,.38,age));
 float k=pow(max(0.,sin(3.14159*s)),.72);
 float d=(1.-length(p))*98.; // đo theo px demo: bề dày vệt co giãn cùng r
 float w=k*25.*(.57+s*.88);
 float v=d/(w+.5);
 float f=sin(u*22.-age*57.+v*9.)*.5+.5;
 float grain=.5+.5*sin(v*37.+3.*f+sin(u*39.)*.68);
 float inner=exp(-abs(v-.64)*3.1);
 vec3 c=vec3(.07,.29,1.)*exp(-abs(d)*.055)*k*.93;
 c+=vec3(.04,.56,1.)*exp(-abs(v-.32)*4.);
 c+=vec3(.61,1.,1.)*exp(-abs(v-.055)*8.)*1.45;
 c+=vec3(.1,.27,.94)*inner*(.19+.81*grain)*f;
 c+=vec3(.34,.92,1.)*exp(-abs(d+6.*k)*.74)*k*f;
 c+=vec3(.15,.49,1.)*exp(-abs(v-1.1+.09*f)*27.)*f;
 float wake=smoothstep(.02,.18,head-u)*smoothstep(.0,.25,u)*(1.-smoothstep(.19,.424,age));
 c=c*mask+vec3(.04,.16,.68)*wake*(.38*exp(-abs(d)*.11)+.27*exp(-abs(d-15.-6.*f)*.24));
 COLOR=vec4(c,1.);
}


