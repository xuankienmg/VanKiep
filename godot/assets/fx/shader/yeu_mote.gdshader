// Huyết Lang Quang v5 (output/Huyet-Lang-Quang-v5.zip, mote.gdshader): đốm linh khí tụ về miệng (quad UV 0..1, hoà cộng).
shader_type canvas_item;
render_mode unshaded,blend_add;
void fragment(){
 float r=length(UV*2.-1.);
 float halo=exp(-r*r*5.5);
 float body=1.-smoothstep(.19,.36,r);
 vec3 col=vec3(1.,.008,.052)*(.67*halo+.62*body)+vec3(1.,.56,.3)*exp(-r*r*48.)+vec3(.52,.33,.31)*exp(-r*r*152.);
 COLOR=vec4(col,COLOR.a*(1.-smoothstep(.7,1.,r)));
}
