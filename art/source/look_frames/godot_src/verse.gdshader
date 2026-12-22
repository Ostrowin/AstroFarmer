shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, fog_disabled, cull_disabled;
uniform vec3 lit:source_color; uniform vec3 mid:source_color; uniform vec3 shade:source_color; uniform vec3 ink:source_color=vec3(0.03,0.01,0.09); uniform vec3 fog0:source_color; uniform vec3 fog1:source_color; uniform float f0=14.0; uniform float f1=120.0; uniform float glow=0.0; uniform float dots=9.0; uniform vec3 rimc:source_color=vec3(0.2,0.9,1.0); uniform vec3 rd=vec3(0.7,0.2,-0.6); uniform float brush=0.0; uniform float patch_=0.0;
varying float B0;
varying vec3 L0; varying vec3 M0; varying vec3 S0; varying vec3 I0; varying vec3 wn; varying vec3 wp;
float h3(vec3 p){ p=fract(p*0.1031); p+=dot(p,p.zyx+31.32); return fract((p.x+p.y)*p.z); }
float n3(vec3 x){ vec3 i=floor(x),f=fract(x); f=f*f*(3.0-2.0*f); return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z); }
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz); }
float dot2(vec2 p,float sz){ p=mat2(vec2(0.78,0.62),vec2(-0.62,0.78))*p/sz; return length(fract(p)-0.5); }
void fragment(){ float d=length(VERTEX); float F=smoothstep(f0,f1,d); vec3 fc=mix(fog1,fog0,clamp(SCREEN_UV.y*1.1,0.0,1.0)); float q=step(dot2(FRAGCOORD.xy,dots*1.3),0.75*F); F=mix(F,q,0.35)*0.92;
 float k=n3(wp*vec3(0.25,0.8,0.25))-0.5; float br=brush*(k*0.9+(n3(wp*2.2)-0.5)*0.5); vec3 n=normalize(wn)*(FRONT_FACING?1.0:-1.0); vec3 V=normalize((INV_VIEW_MATRIX*vec4(VERTEX,0.0)).xyz);
 B0=patch_*(smoothstep(0.47,0.62,n3(vec3(wp.x*0.55,1.0,wp.z*0.32))*0.75+n3(wp*2.4)*0.25)*0.62+0.1); float r=step(0.55,(1.0-abs(dot(n,V)))*step(0.05,dot(n,normalize(rd)))*step(n.y,0.72)); 
 L0=mix(mix(lit*(1.0+br),rimc,r),fc,F); M0=mix(mix(mid*(1.0+br),rimc,r),fc,F); S0=mix(mix(shade*(1.0+br),rimc,r*0.9),fc,F); I0=mix(ink,fc,F);
 ALBEDO=vec3(1.0); ROUGHNESS=1.0; EMISSION=glow>0.0?mix(lit*(1.0+glow),fc,F*0.4):I0*0.0; }
void light(){ if(glow<=0.0){ if(LIGHT_IS_DIRECTIONAL){ float n=dot(NORMAL,LIGHT)*0.5+0.5; float v=min(n,mix(0.30,1.0,smoothstep(0.3,0.7,ATTENUATION)))-B0;
  float dd=dot2(FRAGCOORD.xy,dots); float t1=smoothstep(0.52,0.80,v); vec3 c=mix(M0,L0,step(dd,t1*0.74)); 
  float hx=abs(fract((FRAGCOORD.x+FRAGCOORD.y*0.55)/(dots*0.95))-0.5)*2.0; float t0=smoothstep(0.50,0.24,v); c=mix(c,S0,step(1.0-t0*1.02,hx)); float t2=smoothstep(0.16,0.0,v); c=mix(c,I0,step(1.0-t2*0.7,abs(fract((FRAGCOORD.x-FRAGCOORD.y*0.55)/dots)-0.5)*2.0));
  DIFFUSE_LIGHT+=c; } else DIFFUSE_LIGHT+=L0*LIGHT_COLOR*step(0.18,ATTENUATION*max(dot(NORMAL,LIGHT),0.0))*0.25; } }
