shader_type canvas_item;
render_mode unshaded;
uniform float age;
uniform float aspect;
uniform bool subdued;

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(41.17,289.3)))*43758.5453);
}
float mist(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);
}
void fragment(){
	float t=age;
	vec2 p=(UV-vec2(0.30,0.46))*vec2(aspect,1.0);
	float strength=subdued?0.36:1.0;
	float bloom=smoothstep(0.73,1.08,t);
	float pulse=bloom*(1.0-smoothstep(1.08,1.68,t));
	vec2 q=vec2(p.x+0.44*p.y,p.y);
	vec2 z=q*vec2(3.8,2.6)+vec2(-0.09,0.15)*t;
	float fog=mist(z)*0.56+mist(z*2.15)*0.26+mist(z*5.2)*0.13+mist(z*12.0)*0.05;
	vec3 sky=mix(vec3(0.012,0.024,0.091),vec3(0.23,0.08,0.37),fog*fog);
	sky+=vec3(0.01,0.45,0.67)*smoothstep(0.37,0.84,fog)*exp(-abs(p.x)*1.75);
	float fold=q.x+0.09*sin(q.y*4.0+t*0.68)+0.045*fog;
	for(int i=0;i<5;i++){
		float k=float(i)-2.0;
		float dx=fold-k*(0.48-0.44*smoothstep(0.25,0.89,t)+0.22*bloom);
		vec3 ink=0.55+0.45*cos(vec3(0,4.19,2.09)+float(i)*1.23);
		float beam=exp(-abs(dx)*24.0)+0.62*exp(-abs(dx)*340.0);
		sky+=ink*beam*(0.22+0.75*pulse+0.45*(1.0-bloom))*strength;
	}
	// Five tapered currents unfurl behind the portrait.
	float radius=length(p);
	float angle=atan(p.y,p.x);
	for(int i=0;i<5;i++){
		float k=float(i);
		float a=angle+k*1.256637-0.66*t+1.2*(1.0-bloom);
		float wave=0.032*sin(a*3.0+1.5*t)+0.018*sin(a*5.0-t);
		float r=0.32+0.15*bloom+0.11*sin(a)+wave;
		float width=0.005+0.047*pow(0.5+0.5*cos(a*2.0+t),2.0);
		float d=(radius-r)/width;
		float taper=pow(0.5+0.5*cos(a-0.5),2.0);
		vec3 silk=0.58+0.42*cos(vec3(0,4.19,2.09)+k*1.256637);
		float flow=0.5+0.5*sin(d*7.0+3.0*a-2.0*t);
		sky+=silk*taper*strength*bloom*(0.35*exp(-abs(d)*0.55)+0.6*exp(-abs(d)*5.0)+0.32*flow*exp(-d*d));
	}
	sky+=vec3(0.33,0.83,1.0)*exp(-length(p)*3.8)*bloom;
	sky*=1.0-0.66*smoothstep(0.49,0.72,UV.x)*(1.0-smoothstep(0.74,1.0,UV.x));
	sky+=strength*pulse*vec3(0.76,0.95,1.0)*(exp(-abs(q.x)*5.0)+exp(-abs(p.y)*95.0));
	COLOR=vec4(sky,1.0);
}
