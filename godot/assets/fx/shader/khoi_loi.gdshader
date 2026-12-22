// Khôi Lỗi. Đồng đỏ và lõi ngọc chạy bằng đồng hồ của cảnh.
shader_type canvas_item;
render_mode unshaded, blend_mix;
uniform int mode;
uniform float clock_s;
uniform float charge;
uniform float opacity;

float hair(float d,float w) {
	return 1.-smoothstep(w,w+.014,abs(d));
}

float segment(vec2 p,vec2 a,vec2 b) {
	vec2 v=b-a;
	return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.));
}

// Ba kênh lần lượt là thân đồng, gờ sáng và lõi ngọc.
vec3 cog(vec2 p,float turn,float teeth,float width) {
	float a=atan(p.y,p.x+.00001)+turn;
	float r=length(p);
	float notch=smoothstep(-.28,.24,cos(teeth*a));
	float rim=r-.86-.095*notch;
	float cavity=r-.69;
	float metal=smoothstep(-width,width,cavity)*(1.-smoothstep(-width,width,rim));
	float bevel=hair(rim,width)+hair(cavity,width)+hair(r-.784,width*.42)*.62;
	float jewel=hair(r-.615,width)*smoothstep(-.4,.1,cos(a*6.));
	jewel+=hair(r-.774,width*1.4)*pow(max(0.,cos(a*teeth)),7.);
	return vec3(metal,bevel,jewel);
}

void fragment() {
	vec2 p=UV*2.-1.;
	float r=length(p);
	float a=atan(p.y,p.x+.00001);
	float t=clock_s;
	vec3 layer=vec3(0.);
	float flash=0.;
	if(mode==0) {
		// Thiên Ti Dẫn: bốn con thoi siết dần quanh đích.
		vec2 q=abs(p);
		float radius=.84-.22*charge;
		float thread=q.x+q.y-radius;
		layer.z=hair(thread,.008)+hair(thread+.105,.005)*.68;
		layer.y=hair(r-radius*.86,.009)*smoothstep(.05,.55,cos(a*4.+t*4.));
		vec2 pin=vec2(max(q.x,q.y)-radius,min(q.x,q.y));
		float diamond=abs(pin.x)*.68+pin.y-.108;
		layer.x=1.-smoothstep(-.02,.01,diamond);
		layer.y+=hair(diamond,.012);
		layer.z+=hair(length(pin)-.048,.014);
		flash=exp(-26.*abs(thread))*pow(max(0.,cos(4.*a-t*9.)),10.);
	} else if(mode==1) {
		// Cánh nỏ gập mở quanh trục.
		vec2 q=vec2(p.x,abs(p.y));
		vec2 hub=vec2(-.14,0.);
		vec2 tip=vec2(-.3+.29*charge,.38+.43*charge);
		vec2 elbow=vec2(.21,.27+.09*charge);
		float limb=min(segment(q,hub,elbow),segment(q,elbow,tip));
		layer.x=1.-smoothstep(.048,.075,limb);
		layer.y=hair(limb-.063,.008)+hair(q.y-.045,.008)*step(abs(q.x),.47);
		layer.z=hair(segment(q,vec2(-.18-.32*charge,0.),tip),.009);
		layer.z+=hair(limb,.008)*(.5+.5*cos(q.y*26.-t*10.));
		layer+=cog((p-hub)/.32,t*2.,12.,.034);
		layer+=cog((q-elbow)/.145,-t*3.,8.,.05);
		flash=exp(-12.*length(p-vec2(.47,0.)));
	} else if(mode==2) {
		// Cơ Quan Trận: vành khắc, ổ trục giữa và bốn bánh vệ tinh.
		layer=cog(p,-t*.46,32.,.006);
		layer+=cog(p/.367,t*1.22,16.,.02);
		float sector=mod(a-t*.46+.785398,1.570796)-.785398;
		vec2 local=r*vec2(cos(sector),sin(sector))-vec2(.525,0.);
		layer+=cog(local/.172,-t*2.65,10.,.035);
		layer.y+=hair(r-.997,.004)+hair(r-.408,.004);
		layer.z+=hair(r-.975,.003)*smoothstep(-.3,.4,cos(a*16.+t*3.));
		layer.y+=hair(r-.51,.004)*smoothstep(.25,.6,cos(8.*a+t));
		layer.z+=hair(abs(local.x)+abs(local.y)-.043,.009);
		flash=exp(-22.*abs(r-.82))*pow(max(0.,cos(a*4.-t*5.)),12.);
	}
	vec3 col=mix(vec3(.28,.09,.035),vec3(1.,.65,.23),clamp(layer.y+.26*layer.x,0.,1.));
	col=mix(col,vec3(.14,.99,.93),clamp(layer.z,0.,1.));
	col+=vec3(1.,.78,.45)*flash+.22*layer.y*max(0.,sin(a*3.+t*5.));
	float alpha=dot(layer,vec3(.6,.91,.95))+flash;
	COLOR=vec4(col,opacity*min(1.,alpha));
}
