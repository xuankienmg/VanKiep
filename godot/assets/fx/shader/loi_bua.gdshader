// Lôi tu — lá bùa Tịch Tà phát sáng, vạch quét (port output/Loi-Tu-Godot-v1 talisman.gdshader). Ảnh: tk_art/phu_tich_ta.png.
shader_type canvas_item;
render_mode unshaded,blend_add;
uniform float t;
uniform float intensity;
uniform vec3 hue : source_color;
void fragment(){
 vec2 uv=UV;
 uv.x+=.019*sin(t*18.+uv.y*6.);
 vec4 ink=texture(TEXTURE,uv);
 float glyph=smoothstep(.21,.58,ink.r-ink.g);
 float edge=1.-smoothstep(.0,.065,min(min(uv.x,1.-uv.x),min(uv.y,1.-uv.y)));
 float line=exp(-abs(uv.y-fract(t*1.8))/.06);
 vec3 c=hue*(.36+.35*ink.g+.48*line+edge);
 c=mix(c,vec3(.39,.045,.005),glyph);
 COLOR=vec4(c,ink.a*intensity);
}

