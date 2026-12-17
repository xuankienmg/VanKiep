shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform float age;
uniform bool solar;
uniform bool subdued;
uniform vec2 foot;
uniform vec2 field_size;

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}

float mist(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}

void fragment() {
	vec2 p = UV * field_size;
	float t = age;
	float rise = smoothstep(0.0,0.54,t);
	float opening = smoothstep(0.68,1.10,t);
	float envelope = rise*(1.0-smoothstep(1.06,1.82,t));
	vec2 center = vec2(clamp(foot.x,104.0,field_size.x-104.0),86.0-12.0*rise);
	vec2 v = p-center;
	float d = length(v);
	float angle = atan(v.y,v.x+0.001);
	float r = (solar ? 38.0 : 30.0)*(0.6+0.4*rise);
	vec3 accent = solar ? vec3(1.0,0.56,0.12) : vec3(0.64,0.39,1.0);
	vec3 white = solar ? vec3(1.0,0.94,0.64) : vec3(0.91,0.85,1.0);
	vec3 dusk = solar ? vec3(0.18,0.067,0.045) : vec3(0.08,0.038,0.22);
	float sky = 1.0-smoothstep(0.04,0.88,UV.y);
	vec2 wind = p*vec2(0.009,0.028)+vec2(t*0.65,0.0);
	float cloud = mist(wind)*0.65+mist(wind*2.34)*0.35;
	vec3 col = dusk+accent*(cloud*cloud*0.45+0.5*exp(-d/94.0));
	float alpha = 0.24+sky*0.7;
	// Fine moving star field, confined to the sky.
	vec2 grid = (p+vec2(t*10.0,t*22.0))/32.0;
	vec2 cell = floor(grid);
	float seed = hash(cell);
	vec2 star = abs(fract(grid)-0.2-0.6*vec2(seed,hash(cell.yx+3.0)))*32.0;
	float glint = exp(-star.x*2.5-star.y*0.5)+exp(-star.y*2.5-star.x*0.5);
	col += white*glint*sky*(0.6+0.4*sin(seed*43.0+t*4.0));
	float disc = 1.0-smoothstep(r-1.0,r+0.5,d);
	float rim = exp(-abs(d-r)*0.75);
	if (solar) {
		float ray = pow(0.5+0.5*cos(12.0*angle+t*1.6),12.0);
		float flame = 0.5+0.5*sin(53.0*angle+4.0*t+sin(9.0*angle-t)*3.0);
		col += accent*(0.7+0.5*flame+ray)*exp(-abs(d-r)/(11.0+17.0*opening));
		col += white*ray*exp(-abs(d-r)/65.0)*0.64;
		col = mix(col,vec3(0.095,0.035,0.05)+accent*0.22*opening,disc);
		col += white*(rim+0.48*exp(-abs(d-r-12.0-15.0*opening)));
		col += accent*exp(-abs(v.y)*0.34-abs(v.x)/108.0)*opening;
	} else {
		float shadow = smoothstep(r-2.0,r,length(v-vec2(12.0+8.0*opening,-10.0)));
		col += accent*0.38*exp(-abs(d-r)/17.0);
		col = mix(col,white,disc*shadow);
		col += white*0.36*rim;
		float veil = v.y-26.0*sin(v.x*0.012+t*1.8)-20.0;
		col += accent*exp(-abs(veil)/14.0)*sky*0.48;
		col += white*exp(-abs(veil-9.0)*0.8)*sky*0.32;
	}
	// Link the sky to the actual position, even at the edges of the field.
	float u = (p.y-center.y)/max(1.0,foot.y-center.y);
	float dx = abs(p.x-mix(center.x,foot.x,u));
	float shaft = smoothstep(r-2.0,r+8.0,v.y)*(1.0-smoothstep(0.85,1.0,u));
	shaft *= 1.0-smoothstep(opening,opening+0.1,u);
	col += white*shaft*exp(-dx/3.0)+accent*shaft*exp(-dx/22.0);
	alpha = max(alpha,disc);
	COLOR = vec4(col,alpha*envelope*(subdued ? 0.42 : 1.0));
}
