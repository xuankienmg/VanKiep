shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform float age;
uniform bool ground = false;
uniform bool subdued;
uniform vec2 foot;
uniform vec2 field_size;

const vec3 hues[5] = vec3[5](
	vec3(1.0,0.24,0.41),vec3(1.0,0.79,0.19),vec3(0.16,1.0,0.55),
	vec3(0.18,0.80,1.0),vec3(0.73,0.39,1.0));

vec4 aurora(vec2 uv, float t) {
	vec2 p = uv * field_size - foot;
	float h = clamp(-p.y / max(foot.y, 1.0), 0.0, 1.0);
	float down = smoothstep(0.1, 1.04, t);
	float spread = 1.0 - 0.56 * down + 0.25 * smoothstep(1.06,1.73,t);
	float light = smoothstep(0.0,0.24,t) * (1.0-smoothstep(1.65,2.27,t));
	float veil = smoothstep(0.0,0.7,h);
	vec3 col = mix(vec3(0.009,0.018,0.07),vec3(0.075,0.025,0.17),uv.y);
	float beam = 0.0;
	for (int i=0; i<5; i++) {
		float k = float(i)-2.0;
		float bend = sin(6.1*h - 2.0*t + k*0.4)*0.24;
		float split = smoothstep(0.89,1.31,t)*(1.0-smoothstep(0.12,0.56,h));
		float x = (k*0.37*spread+bend)*h*foot.y + split*(k<0.0 ? -57.0 : 57.0);
		float d = abs(p.x-x);
		float path = smoothstep(0.0,0.22,h+down-0.96);
		float width = 5.0+21.0*h;
		float silk = (0.97*exp(-d/width)+0.80*exp(-d/2.8))*path;
		float thread = abs(d-width*(0.76+0.27*sin(16.0*h-4.0*t+k)));
		silk += 0.68*exp(-thread/1.5)*path;
		col += hues[i]*(silk+0.22*exp(-d/55.0)*veil) + vec3(0.36)*exp(-d/1.7)*path;
		beam = max(beam,silk);
	}
	// The expanding rings and rays stay behind the arriving unit.
	float r = length(p*vec2(1.0,3.1));
	float theta = atan(p.y*3.1,p.x+0.001);
	float phase = mod(theta*5.0/TAU + 5.0 + t*0.85,5.0);
	vec3 aura = mix(hues[int(phase)],hues[(int(phase)+1)%5],fract(phase));
	float power = 0.0;
	for (int j=0;j<3;j++) {
		float u = clamp((t-0.92-float(j)*0.23)/0.78,0.0,1.0);
		float delta = abs(r-28.0-215.0*(1.0-(1.0-u)*(1.0-u)));
		power += (1.55*exp(-delta/3.8)+0.58*exp(-delta/17.0))*sin(PI*u);
	}
	float rays = pow(max(0.0,cos(24.0*theta+0.65*t)),8.0);
	power += rays*exp(-abs(r-132.0)/65.0)*smoothstep(0.83,1.14,t)*(1.0-smoothstep(1.25,1.93,t));
	float above = 1.0-smoothstep(-36.0,0.0,p.y);
	float space = smoothstep(0.0,1.0,h);
	float dim = (0.56+0.35*space)*(1.0-smoothstep(0.81,1.0,uv.y));
	vec3 sky = mix(vec3(0.02,0.03,0.10),col,above);
	sky += aura*power;
	float clear = smoothstep(0.91,1.22,t)*(1.0-smoothstep(32.0,62.0,abs(p.x)))*(1.0-smoothstep(75.0,128.0,-p.y));
	return vec4(sky,light*clamp(max(dim,max(power,beam*above)),0.0,1.0)*(1.0-clear));
}

vec4 arrival(vec2 uv, float t) {
	vec2 p = (uv-vec2(0.5,0.85))*vec2(240.0,320.0);
	float h = max(0.0,-p.y);
	float r = length(p*vec2(1.0,3.0));
	float a = atan(3.0*p.y,p.x+0.001);
	float charge = smoothstep(0.0,0.62,t);
	float bloom = smoothstep(0.56,1.15,t);
	float fade = 1.0-smoothstep(1.48,1.94,t);
	float pulse = charge*(1.0-smoothstep(0.66,1.04,t));
	float ring = 26.0+39.0*charge+13.0*bloom;
	float band = exp(-abs(r-ring)*0.56)+0.7*exp(-abs(r-ring*0.8)*0.83);
	band += 0.86*exp(-abs(r-105.0*bloom)*0.34)*pulse;
	band += 0.44*exp(-abs(r-ring)/9.0)+0.65*exp(-abs(r-ring*1.19)/2.1);
	band += smoothstep(0.75,0.98,cos(36.0*a+t*3.0))*(1.0-smoothstep(1.5,5.0,abs(r-ring*0.90)));
	float index = mod((a+PI)*5.0/TAU+t*1.6,5.0);
	vec3 ink = mix(hues[int(index)],hues[(int(index)+1)%5],fract(index));
	vec3 rgb = (ink*1.38+vec3(0.22)*min(band,1.0))*band;
	float alpha = band;
	for(int i=0;i<5;i++){
		float phi = float(i)*TAU/5.0 + t*3.7 - h*0.021;
		float width = 35.0 + 33.0*bloom + 0.10*h;
		float d = abs(p.x-width*sin(phi));
		float mask = smoothstep(-5.0,10.0,-p.y)*(1.0-smoothstep(108.0,205.0,h));
		float silk = (1.32*exp(-d/3.6)+0.58*exp(-d/13.0))*mask*(0.82+0.18*cos(phi));
		silk *= 1.0-bloom*(1.0-smoothstep(32.0,56.0,abs(p.x)));
		rgb += (1.25*hues[i]+vec3(0.42)*exp(-d/1.6))*silk;
		alpha += silk;
	}
	float core = pulse*(exp(-r/29.0)+0.54*exp(-abs(p.x)/17.0)*smoothstep(0.0,24.0,h)*(1.0-smoothstep(90.0,190.0,h)));
	rgb += vec3(0.81,0.96,1.0)*core;
	alpha += core;
	return vec4(rgb/max(alpha,0.001),min(1.0,alpha)*fade*smoothstep(0.0,0.24,t));
}

void fragment() {
	vec4 effect = ground ? arrival(UV,age) : aurora(UV,age);
	effect.a *= subdued ? 0.48 : 1.0;
	COLOR = effect;
}

