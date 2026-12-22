// Ngự Thú. Mặt nạ đối xứng, vân khí trôi theo bờm và dải đuôi.
shader_type canvas_item;
render_mode unshaded, blend_mix;
uniform int mode;
uniform float clock_s;
uniform float charge;
uniform float opacity;

float line_dist(vec2 p, vec2 a, vec2 b) {
	vec2 v = b-a;
	return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.));
}

float ink(float d, float w) {
	return 1.-smoothstep(w,w+.018,abs(d));
}

float path(vec2 p, vec2 a, vec2 b, vec2 c) {
	return min(line_dist(p,a,b),line_dist(p,b,c));
}

void fragment() {
	vec2 uv = UV*2.-1.;
	float t = clock_s;
	float r = length(uv);
	float ang = atan(uv.y,uv.x+.00001);
	vec2 p = vec2(abs(uv.x),uv.y);
	float flow = sin(ang*8.+r*15.-t*6.)*.5+.5;
	float spark = 0.;
	float body = 0.;
	float edge = 0.;
	float hot = 0.;
	vec3 base = vec3(.43,.10,.024);
	vec3 light = vec3(1.,.56,.08);
	if (mode == 1 || mode == 3) {
		// Khế ấn: đệm chân, bốn ngón, hai vòng lá đối chuyển.
		base = vec3(.015,.24,.21);
		light = vec3(.19,1.,.69);
		if (mode == 3) { // Ấn Hồn: cùng ấn vuốt, sắc hổ phách
			base = vec3(.30,.13,.01);
			light = vec3(1.,.66,.16);
		}
		vec2 pad = (p-vec2(.0,.17))*vec2(.86,1.);
		float d = length(pad)-.203-.036*cos(3.*atan(pad.y,pad.x+.0001)-1.57);
		d = min(d,length((p-vec2(.127,-.21))*vec2(1.2,.83))-.103);
		d = min(d,length((p-vec2(.338,-.065))*vec2(1.24,.88))-.086);
		body = .85*(1.-smoothstep(-.03,.01,d));
		edge = ink(d,.012)+ink(r-.52,.005);
		hot = ink(r-.59,.012)*smoothstep(-.55,.65,cos(ang*3.-t*5.));
		float leaf = cos(ang*8.+t*2.);
		spark = ink(r-.69-.055*leaf,.009)*smoothstep(-.8,.8,leaf);
		spark += pow(max(0.,cos(ang*6.-t*4.)),28.)*exp(-22.*abs(r-.77));
	} else {
		
		{
			base = vec3(.32,.035,.29);
			light = vec3(1.,.31,.64);
		}
		// Vân trán, mõm và viền tai.
		vec2 ear = vec2(.56,-.78);
		vec2 jaw = vec2(.0,.44);
		float side = .40;

		float d = path(p,vec2(0.,-.36),vec2(.23,-.31),ear);
		d = min(d,path(p,ear,vec2(side-.08,-.12),vec2(side+.09,.04)));
		d = min(d,path(p,vec2(side+.09,.04),vec2(.29,.21),jaw));
		float mask = max(p.x-side+.12*abs(p.y),max(-p.y-.35,p.y-jaw.y+p.x*.55));
		body = (1.-smoothstep(-.04,.03,mask))*(.77+.19*flow);

		for (int i=0;i<5;i++) {
			float j = float(i);
			float h = .09+j*.13;
			float w = p.x-.47-.055*j-.065*sin(6.*p.y+j+t*3.)+.18*p.y;
			float tail = smoothstep(-.33,.05,p.y)*(1.-smoothstep(h,h+.18,p.y));
			edge += ink(w,.004+.01*tail)*tail;
			body += .32*exp(-24.*abs(w))*tail;
		}
		edge += ink(d,.009);
		edge += ink(line_dist(p,vec2(.28,-.255),ear*.79),.012);
		// Mắt xếch có đồng tử dọc, sống mũi và hoa văn trán.
		float eye = length(vec2((p.x-.204)*.37,p.y+.043+(p.x-.204)*.44));
		hot += (1.-smoothstep(.032,.052,eye))*(.3+.7*smoothstep(.002,.014,abs(p.x-.205)));
		spark += exp(-14.*eye)*.94;
		edge += ink(path(p,vec2(.045,.014),vec2(.125,-.118),vec2(.374,-.17)),.012);
		edge += ink(path(p,vec2(.04,-.02),vec2(.092,.116),vec2(.0,.179)),.009);
		hot += ink(path(p,vec2(.0,.146),vec2(.077,.125),vec2(.0,.19)),.012);
		edge += ink(path(p,vec2(0.,.204),vec2(.12,.238),vec2(.22,.177)),.006);
		for(int i=0;i<3;i++) {
			float j=float(i);
			edge += ink(line_dist(p,vec2(.12,.13+j*.035),vec2(.45+j*.04,.02+j*.116)),.003);
		}
		{
			hot += ink(abs(p.x)+abs(p.y+.207)*.58-.062,.01);
			for(int i=0;i<3;i++) {
				float j = float(i);
				float v = p.y+.45-j*.076;
				float ribbon = p.x-.14-.20*j-.09*sin(v*6.-t*5.+j);
				float fade = smoothstep(-.48,-.14,v)*(1.-smoothstep(-.12,.45,v));
				spark += fade*exp(-18.*abs(ribbon));
			}
		}
		spark += .27*exp(-14.*d);
	}
	float mist = .5+.5*sin(ang*11.+r*20.-t*8.+flow*2.);
	float reveal = 1.-smoothstep(charge*.94+.04,charge*.94+.26,r+.07*mist);
	float a = body*charge + edge + hot + spark;
	vec3 rgb = mix(base,light,clamp(edge*.9+spark+body*.24*mist,0.,1.));
	rgb = mix(rgb,vec3(1.,.99,.81),clamp(hot+edge*.35*flow,0.,1.));
	COLOR = vec4(rgb,clamp(a,0.,1.)*opacity*reveal*(1.-smoothstep(.9,1.,r)));
}
