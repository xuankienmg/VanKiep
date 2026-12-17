shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform float age;
uniform int grade;
uniform vec4 tint : source_color;
uniform vec4 rank_color : source_color;
uniform float intensity = 1.0;

float line_glow(float d) {
	return exp(-abs(d)*0.95) + 0.24*exp(-abs(d)*0.22);
}

void fragment() {
	// Local coordinates in pixels, origin at the disciple's feet.
	vec2 p = vec2(UV.x-0.5, 0.85-UV.y)*vec2(240.0, 320.0);
	float t = age;
	float q = float(grade);
	float charge = smoothstep(0.0, 0.52, t);
	float release = smoothstep(0.66, 1.32, t);
	float fade = 1.0-smoothstep(0.83+0.12*q, 1.32+0.2*q, t);
	float burst = smoothstep(0.45,0.66,t)*(1.0-smoothstep(0.69,0.96+0.055*q,t));
	float x = abs(p.x);
	float h = max(p.y,0.0);
	float r = length(p*vec2(1.0,3.0));
	float a = atan(3.0*p.y,p.x+0.001);
	float radius = (28.0+12.0*q)*(0.28+0.72*charge)+12.0*release;
	float ground = line_glow(r-radius);
	if (grade > 0) {
		ground += 0.72*line_glow(r-radius*0.79);
		ground += smoothstep(0.72,0.92,cos(32.0*a-6.0*t))*(1.0-smoothstep(2.0,4.0,abs(r-radius*0.89)));
	}
	float height = 115.0+50.0*q;
	float front = smoothstep(0.38,0.7,t);
	float mask = smoothstep(-4.0,3.0,p.y)*(1.0-smoothstep(height*0.64,height,h));
	if (grade == 3) {
		mask *= smoothstep(height*(1.0-front)-30.0,height*(1.0-front),h);
	} else {
		mask *= 1.0-smoothstep(height*front,height*front+20.0,h);
	}
	float width = 6.0+q*4.0;
	float shaft = exp(-x/width)*(0.95+0.32*cos(p.x*0.86+t*3.0));
	float ornament = 0.0;
	if (grade == 1) {
		// Two streams wind upwards and separate as the figure appears.
		float path = (19.0+release*17.0)*sin(h*0.048-t*7.0);
		ornament = line_glow(x-abs(path))*mask*(1.0-release);
	} else if (grade == 2) {
		// Eight unfolding petals around a suspended seal.
		vec2 v = p-vec2(0.0,100.0+release*44.0);
		float b = atan(v.y,v.x+0.001)+t*0.65;
		float d = length(v);
		float bloom = (32.0+37.0*release)*charge;
		ornament = line_glow(d-bloom) + 0.85*line_glow(d-bloom*(0.72+0.22*cos(8.0*b)));
		ornament += 0.7*line_glow(d-bloom*1.12)*smoothstep(0.35,0.75,cos(24.0*b));
	} else if (grade == 3) {
		// Descending golden gate and a shock wave along the ground.
		float gate = 24.0+41.0*release;
		ornament = (line_glow(x-gate)+0.5*line_glow(x-gate-7.0))*mask;
		ornament += line_glow(r-104.0*release)*burst;
		vec2 v = p-vec2(0.0,135.0+22.0*release);
		float b = atan(v.y,v.x+0.001)-t*0.36;
		float d = length(v);
		ornament += line_glow(d-49.0*charge)+line_glow(d-54.0*charge);
		ornament += pow(max(0.0,cos(12.0*b)),10.0)*exp(-abs(d-56.0)*0.085)*charge;
	}
	// Staggered rising sparks in separate lanes, with a brief glint at the apex.
	float lane = floor((p.x+120.0)/12.0);
	float seed = fract(sin(lane*53.1)*137.4);
	float life = fract(t*0.87+seed);
	vec2 spark = vec2(mod(p.x+120.0,12.0)-6.0+3.0*sin(t*5.0+lane), p.y-life*height*0.84);
	float glint = exp(-abs(spark.x)*1.3-abs(spark.y)*0.32)+exp(-abs(spark.x)*0.5-abs(spark.y)*2.0);
	ornament += glint*sin(life*3.14159)*(1.0-smoothstep(radius*0.65,radius*1.48,x));
	float detail = (ground+ornament)*charge*fade;
	float beam = mask*burst*shaft;
	float core = burst*(mask*exp(-x/4.0)+exp(-r/14.0));
	vec3 rank = grade == 0 ? vec3(0.86,0.96,1.0) : rank_color.rgb;
	vec3 color = mix(rank,tint.rgb,0.38*beam+0.12);
	color = mix(color,vec3(1.0),clamp(core+0.32*detail,0.0,1.0));
	float glow = charge*fade*exp(-r/28.0);
	COLOR = vec4(color,clamp(detail+beam+core+glow*0.46,0.0,1.0)*intensity);
}
