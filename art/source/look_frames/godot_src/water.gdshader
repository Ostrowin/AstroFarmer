shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
uniform vec3 deep:source_color; uniform vec3 mid:source_color; uniform vec3 gl:source_color; uniform vec3 haze:source_color; uniform vec3 scum:source_color; uniform vec3 sd; uniform float sc=0.5; uniform float cut=0.55;
varying vec3 wp;
float h(vec2 p){ vec3 q=fract(vec3(p.xyx)*0.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
float n(vec2 x){vec2 i=floor(x),f=fract(x);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){ vec3 V=normalize((INV_VIEW_MATRIX*vec4(VERTEX,0.0)).xyz); float d=length(VERTEX); vec2 q=wp.xz; float w=n(q*vec2(0.5,1.6))+0.5*n(q*vec2(1.4,4.5)); 
 vec3 N=normalize(vec3((n(q*vec2(0.9,2.6))-0.5)*0.12,1.0,(n(q*vec2(0.8,3.1)+9.0)-0.5)*0.16)); vec3 Rr=reflect(V,N); float s=pow(max(dot(normalize(vec3(Rr.x,Rr.y*0.75,Rr.z)),normalize(sd)),0.0),90.0);
 float fr=pow(1.0-abs(V.y),2.5); vec3 c=mix(deep,mid,fr); c=mix(c,gl,s*0.95); c+=mid*smoothstep(1.02,1.12,w)*0.35;
 float k=n(q*sc)*0.6+n(q*sc*2.7)*0.4; float e=n(q*7.0); float m=smoothstep(cut,cut+0.02,k+(e-0.5)*0.12); c=mix(c,scum*(0.55+0.7*e)*mix(0.7,1.1,fr),m*(1.0-smoothstep(25.0,60.0,d)));
 float F=smoothstep(14.0,85.0,d); ALBEDO=mix(c,mix(haze,gl,pow(max(dot(V,normalize(sd)),0.0),5.0)*0.85),F*0.9); }
