shader_type canvas_item;
uniform float amt=0.7; uniform float vig=0.45; uniform float soft=0.25; uniform float sat=1.05; uniform float grain=0.02; uniform float con=1.08;
float h(vec2 p){ vec3 q=fract(vec3(p.xyx)*0.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
void fragment(){ vec3 c=texture(TEXTURE,UV).rgb; vec3 b=vec3(0.0),g=vec3(0.0); for(int i=0;i<44;i++){ float a=float(i)*2.39996,r=sqrt((float(i)+0.5)/44.0); vec2 o=vec2(cos(a),sin(a))*r*TEXTURE_PIXEL_SIZE; b+=texture(TEXTURE,UV+o*14.0).rgb; vec3 t=texture(TEXTURE,UV+o*70.0).rgb; g+=max(t-0.45,0.0); } b/=44.0; g/=44.0;
 c=mix(c,1.0-(1.0-c)*(1.0-b*0.55),soft); c+=(max(b-0.55,0.0)*0.6+g*0.9)*amt; float l=dot(c,vec3(0.3,0.59,0.11)); c=mix(vec3(l),c,sat); c=(c-0.4)*con+0.4; c*=1.0-vig*smoothstep(0.3,0.85,length(UV-0.5)); c+=(h(floor(UV/TEXTURE_PIXEL_SIZE))-0.5)*grain; COLOR=vec4(c,1.0); }
