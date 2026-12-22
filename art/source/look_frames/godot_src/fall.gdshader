shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec3 a:source_color; uniform vec3 b:source_color;
float h(vec2 p){ vec3 q=fract(vec3(p.xyx)*0.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
float n(vec2 x){vec2 i=floor(x),f=fract(x);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void fragment(){ float s=n(vec2(UV.x*9.0,UV.y*2.0))*0.6+n(vec2(UV.x*26.0,UV.y*4.0))*0.4; ALBEDO=mix(a,b,smoothstep(0.35,0.7,s)); }
