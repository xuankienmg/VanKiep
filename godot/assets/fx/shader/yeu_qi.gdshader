// Yêu thú — dải khí (port output/Yeu-Thu-v3.zip qi.gdshader): vẽ lên quad của strip(), UV.x dọc dải, UV.y ngang dải; hoà cộng.
shader_type canvas_item;
render_mode blend_add, unshaded;
uniform float clock;
void fragment(){
 float x=UV.x;
 float y=UV.y*2.-1.;
 float stream=sin(x*22.-clock*19.+sin(x*13.+clock*7.)+y*4.);
 float d=abs(y+.037*stream);
 float body=exp(-d*5.)*(.74+.23*stream+.12*sin(y*39.+x*21.-clock*25.));
 float rim=exp(-abs(d-.29-.07*stream)*49.);
 float hot=1.-smoothstep(.017,.126,d);
 COLOR=vec4(COLOR.rgb*(body+rim*.37+hot*.42)+vec3(.73,.85,1.)*hot*hot*.85,COLOR.a);
}
