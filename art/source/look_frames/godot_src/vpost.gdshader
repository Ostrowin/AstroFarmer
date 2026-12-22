shader_type canvas_item;
uniform float ca=5.0; uniform vec2 foc=vec2(0.5,0.5); uniform float speed=0.0; uniform vec3 sc:source_color=vec3(1.0);
float h(vec2 p){ vec3 q=fract(vec3(p.xyx)*0.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
void fragment(){ vec2 px=TEXTURE_PIXEL_SIZE; vec2 u=(UV-0.5)*0.965+0.5; vec2 d=UV-foc; float k=smoothstep(0.12,0.62,length(d*vec2(1.0,0.75))); vec2 o=(vec2(0.9,0.35)*0.25+normalize(d+0.0001)*k)*ca*px*(0.3+k*1.7);
 vec3 c=vec3(texture(TEXTURE,u+o).r,texture(TEXTURE,u).g,texture(TEXTURE,u-o).b); 
 vec2 e=UV/px; float g=h(floor(e/2.0)); c*=0.97+0.06*g;
 if(speed>0.0){ float a=atan(d.y,d.x*1.78)*38.0; float s=h(vec2(floor(a),2.0)); float w=abs(fract(a)-0.5)*2.0; float l=length(d*vec2(1.0,0.6)); float st=0.36+0.25*h(vec2(floor(a),7.0)); if(s>0.5&&l>st&&w<(l-st)*2.6*speed) c=s>0.8?sc:vec3(0.03,0.01,0.09); }
 COLOR=vec4(c,1.0); }
