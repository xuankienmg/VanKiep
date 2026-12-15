// Đánh thường Thể tu (mode 0 — quyền), Lôi tu (1 — sét), Đan sư (2 — đan xoắn): port output/Tam-Tu-Thuong-Godot attack.gdshader,
// nguyên công thức; toạ độ màn thay bằng rpos/rsize theo px demo. battle_view._tam_update đặt một ColorRect mỗi đòn.
shader_type canvas_item;
render_mode unshaded,blend_add;
uniform float age;
uniform int mode;
uniform vec2 origin;
uniform vec2 target;
uniform float contact;
uniform vec3 hue:source_color;
uniform vec2 rpos; // góc ColorRect, tính theo px demo (đã chia k)
uniform vec2 rsize = vec2(1280., 720.); // cỡ ColorRect theo px demo
float band(float d,float w){return exp(-abs(d)/max(.01,w));}
void fragment(){
 vec2 p=rpos+UV*rsize; // toạ độ px demo: origin/target cũng chia k → mọi hằng số demo giữ nguyên
 float f=clamp(age/contact,0.,1.);
 float post=clamp((age-contact)/(.45-contact),0.,1.);
 float power=smoothstep(.0,.055,age)*(1.-smoothstep(contact,contact+.093,age));
 vec2 v=p-target;
 vec3 c=hue*exp(-length(p-origin)/24.)*power;
 if(mode==0){
   vec2 q=(p-origin);
   float u=q.x/max(10.,target.x-origin.x);
   float mask=smoothstep(-.33,.12,u)*(1.-smoothstep(f-.06,f,u));
   float d=abs(q.y-u*(target.y-origin.y));
   float w=25.+13.*sin(u*3.14)-17.*u;
   c+=power*mask*(hue*(.66*band(d-w,3.)+.7*band(d,20.))+vec3(1.,.8,.43)*band(d,6.));
   vec2 z=vec2(q.x*1.7,q.y);
   c+=power*hue*band(length(z)-38.,3.)*.8;
 }
 if(mode==2){
   vec2 delta=target-origin;
   float u=(p.x-origin.x)/delta.x;
   float head=f*f*.42+f*.58;
   float tail=clamp(head-.53+post*1.9,0.,1.);
   float k=clamp((u-tail)/max(.001,head-tail),0.,1.);
   float y=p.y-origin.y-delta.y*u+46.*sin(3.14159*u);
   float a=smoothstep(tail,tail+.07,u)*(1.-smoothstep(head-.01,head,u));
   float helix=sin(13.*u-age*30.)*16.*sin(3.14159*k);
   c+=a*k*(hue*(band(y,12.)+.9*band(y-helix,2.))+vec3(.86,1.,.56)*band(y+helix,1.8));
   vec2 q=p-origin-delta*head+vec2(0.,46.*sin(3.14159*head));
   float r=length(q);
   c+=power*(hue*(1.5*band(r,23.)+.8*band(r-16.,2.))+vec3(1.,1.,.65)*band(r,8.));
 }
 if(post>0.){
   float life=(1.-post)*(1.-post);
   float rad=(1.-pow(1.-post,3.))*112.+10.;
   vec2 z=v;
   if(mode==0){z.x*=1.55; z.y+=v.x*.27;}
   float ang=atan(z.y,z.x);
   if(mode==2){rad*=.65+.12*cos(6.*ang+post*4.);}
   float dist=length(z)-rad;
   float ripple=clamp(.65+.36*sin(ang*5.+post*10.)+.22*sin(ang*11.),0.,1.);
   if(mode!=1){
     c+=life*ripple*(hue*(band(dist,14.)+.7*band(dist+13.,2.))+vec3(1.)*band(dist,2.5));
   }
   c+=hue*life*band(length(v),39.);
 }
 COLOR=vec4(c,1.);
}
