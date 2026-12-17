shader_type canvas_item;
render_mode unshaded;

uniform float age;
uniform float aspect;
uniform bool subdued;
uniform sampler2D landscape : source_color, filter_linear;

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(41.17,289.3)))*43758.5453);
}

void fragment() {
	float t = age;
	float impact = smoothstep(0.83,1.09,t)*(1.0-smoothstep(1.09,1.75,t));
	float open = smoothstep(0.1,1.08,t);
	float flare = subdued ? 0.0 : impact;
	vec2 p = vec2((UV.x-0.315)*aspect,UV.y-0.427);
	float r = length(p);
	float a = atan(p.y,p.x+0.00001);
	float rad = 0.124+open*0.157+0.025*flare;
	float dist = r-rad;
	vec3 gold = vec3(1.0,0.54,0.12);
	vec3 ivory = vec3(1.0,0.90,0.55);
	vec3 dusk = vec3(0.065,0.026,0.022);
	vec2 uv = (UV-0.5)*(0.93-0.017*t)+0.5;
	float ink = dot(texture(landscape,uv).rgb,vec3(0.299,0.587,0.114));
	vec3 col = dusk+vec3(0.45,0.21,0.066)*pow(ink,2.0);
	float streaks = pow(0.5+0.5*cos(a*17.0+t*0.55),10.0);
	float threads = pow(0.5+0.5*sin(a*155.0-t+sin(a*51.0+t)),5.0);
	float rays = (0.5+0.6*streaks+0.25*threads)*exp(-abs(dist)*5.0);
	col += gold*rays*(0.66+flare*0.5);
	col = mix(col,dusk+gold*0.22*exp(-abs(dist)*19.0),1.0-smoothstep(-0.002,0.002,dist));
	col += ivory*exp(-abs(dist)*440.0)+gold*0.75*exp(-abs(dist)*55.0);
	float dial = abs(dist-0.046);
	float teeth = smoothstep(0.55,0.8,cos(a*96.0-t*2.8));
	col += ivory*open*(0.67*exp(-dial*660.0)+0.47*teeth*(1.0-smoothstep(0.001,0.012,dial)));
	col += gold*open*exp(-abs(dist-0.069)*700.0)*(0.38+0.33*cos(a*8.0+t));
	float arc = a+t*0.72;
	col += ivory*pow(max(0.0,cos(arc*8.0)),170.0)*exp(-dial*40.0);
	col += ivory*flare*exp(-abs(p.y)*160.0-r*1.5);
	col *= 1.0-0.71*smoothstep(0.48,0.74,UV.x);
	col *= 0.48+0.52*sin(UV.y*3.14159);
	vec2 g = (p+vec2(-t*0.022,t*0.065))*16.0;
	vec2 id = floor(g);
	vec2 spark = abs(fract(g)-0.15-0.7*vec2(hash(id),hash(id+7.0)));
	float dust = exp(-spark.x*54.0-spark.y*20.0)*smoothstep(0.3,0.95,hash(id+5.0));
	col += ivory*dust*1.6;
	if (subdued) {
		col *= 0.67;
	}
	COLOR = vec4(col,1.0);
}
