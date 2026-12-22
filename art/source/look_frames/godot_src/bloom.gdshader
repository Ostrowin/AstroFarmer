shader_type canvas_item;
uniform float amt=0.5; uniform float rad=26.0; uniform float vig=0.4; uniform float bars=0.0; uniform float grain=0.03;
float h(vec2 p){ vec3 q=fract(vec3(p.xyx)*0.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
void fragment(){ vec3 c=texture(TEXTURE,UV).rgb; vec3 b=vec3(0.0); for(int i=0;i<40;i++){ float a=float(i)*2.39996,r=sqrt((float(i)+0.5)/40.0)*rad; b+=texture(TEXTURE,UV+vec2(cos(a),sin(a))*r*TEXTURE_PIXEL_SIZE).rgb; } b/=40.0;
 c+=max(b-0.12,0.0)*amt; c*=1.0-vig*smoothstep(0.35,0.85,length(UV-0.5)); c+=(h(floor(UV/TEXTURE_PIXEL_SIZE))-0.5)*grain; if(abs(UV.y-0.5)>0.5-bars) c=vec3(0.0); COLOR=vec4(c,1.0); }
