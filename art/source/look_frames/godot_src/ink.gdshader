shader_type canvas_item;
uniform float grain=0.05;
float h(vec2 p){ vec3 q=fract(vec3(p.xyx)*0.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
float n(vec2 x){vec2 i=floor(x),f=fract(x);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void fragment(){ vec3 c=texture(TEXTURE,UV).rgb; vec2 p=UV/TEXTURE_PIXEL_SIZE;
 float g=n(p*0.9)*0.5+n(p*0.35)*0.3+n(p*vec2(0.02,0.03))*0.4-0.6; COLOR=vec4(c*(1.0+g*grain*2.0),1.0); }
