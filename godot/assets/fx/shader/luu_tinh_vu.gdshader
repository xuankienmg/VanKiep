shader_type canvas_item;
render_mode unshaded,blend_add;
uniform float age;
float g(float x,float w){return exp(-abs(x)/w);}
uniform float height;
void fragment(){
	vec2 p=UV*vec2(268.,height+115.)-vec2(134.,height);
	float t=age;
	float s=smoothstep(-.84,-.44,t)*(1.-smoothstep(.04,.32,t));
	float f=clamp((t+.31)/.31,0.,1.);
	float tip=mix(max(48.,height-185.),-13.,f*f);
	vec2 q=p+vec2(0.,tip);
	float x=abs(q.x+.082*q.y);
	float y=q.y;
	float d=max(x-min(8.,-y*.21),-y-122.);
	float h=max(abs(y+125.+.48*x)+.16*x-6.,x-31.);
	float grip=max(x-2.6,abs(y+145.)-17.);
	float gem=abs(y+166.)+x-7.;
	float edge=min(min(d,h),min(grip,gem));
	vec3 blue=vec3(.08,.56,1.);
	vec3 gold=vec3(1.,.63,.11);
	vec3 white=vec3(.84,.95,1.);
	vec3 c=s*(blue*(g(edge,14.)+.41*step(d,0.))+white*g(edge,1.6)+gold*g(min(h,gem),3.));
	c+=s*blue*g(x,12.)*smoothstep(0.,125.,-y)*f;
	float a=max(0.,t);
	float hit=step(-.00001,t)*(1.-smoothstep(.06,.61,a));
	float r=length(p);
	c+=hit*(white*g(r,20.)+gold*g(p.y,2.)*g(p.x,59.));
	c+=hit*blue*g(length((p-vec2(0.,47.))*vec2(1.,3.))-102.*smoothstep(0.,.3,a),4.);
	for(int i=0;i<19;i++){
		float k=float(i);
		float u=clamp(a/(.32+.44*fract(k*.37)),0.,1.);
		vec2 z=p-vec2(sin(k*2.4)*112.*sqrt(u),29.-4.*u*(1.-u)*(42.+116.*fract(k*.73)));
		c+=mix(blue,gold,fract(k*.618))*g(z.x,1.4)*g(z.y,6.)*sin(3.14159*sqrt(u));
	}
	COLOR=vec4(c*smoothstep(0.,.05,UV.y),1.);
}
