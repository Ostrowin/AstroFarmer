shader_type canvas_item;
uniform float vig=0.5; uniform float grain=0.035; uniform vec3 tint=vec3(1.0);uniform float sat=1.0;
float h(vec2 p){ vec3 q=fract(vec3(p.xyx)*0.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
void fragment(){ vec3 c=texture(TEXTURE,UV).rgb; vec2 p=UV/TEXTURE_PIXEL_SIZE; float d=length((UV-0.5)*vec2(1.1,1.0));
 float g=dot(c,vec3(0.3,0.59,0.11)); c=mix(vec3(g),c,sat); c*=tint*(1.0-vig*smoothstep(0.3,0.85,d)); c+=(h(floor(p))-0.5)*grain; COLOR=vec4(c,1.0);}
