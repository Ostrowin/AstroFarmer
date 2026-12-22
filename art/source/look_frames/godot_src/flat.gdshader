shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, fog_disabled, cull_disabled;
uniform vec3 lit : source_color = vec3(1.0);
uniform vec3 shade : source_color = vec3(0.5);
uniform vec3 ink : source_color = vec3(0.1);
uniform vec3 fog_col : source_color = vec3(1.0);
uniform float fog_a = 60.0;
uniform float fog_b = 400.0;
uniform float fog_max = 0.9;
uniform float hatch = 0.0;
uniform float soft = 0.02;
uniform float th = 0.12;
uniform float brush = 0.0;
uniform float strata = 0.0;
uniform float glow = 0.0;
uniform float gnd = 0.0;
varying vec3 wp;
varying vec3 vL; varying vec3 vS; varying vec3 vI;
float h3(vec3 p){ p=fract(p*0.1031); p+=dot(p,p.zyx+31.32); return fract((p.x+p.y)*p.z); }
float n3(vec3 x){ vec3 i=floor(x),f=fract(x); f=f*f*(3.0-2.0*f);
 return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),
 mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z); }
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
 float d=length(VERTEX);
 float f=smoothstep(fog_a,fog_b,d)*fog_max;
 vec3 l=lit*COLOR.rgb, s=shade*COLOR.rgb;
 if(strata>0.0){ float w=wp.y/strata+n3(wp*0.12/strata*4.0)*0.8; float b=step(0.62,fract(w)); l=mix(l,mix(l,s,0.45),b); float b2=step(0.9,fract(w*2.3+0.3)); l=mix(l,s,b2*0.5);}
 if(brush>0.0){ float a=n3(wp*vec3(0.35,1.2,0.35))-0.5; float b=n3(wp*vec3(1.6,5.0,1.6)+7.0)-0.5; l*=1.0+brush*(a*0.9+b*0.5); s*=1.0+brush*(a*0.7+b*0.4);}
 if(gnd>0.0){ float a=smoothstep(0.52,0.56,n3(wp*0.09)*0.7+n3(wp*0.4)*0.3); l=mix(l,mix(l,s,0.35),a*gnd);}
 vI=mix(ink,fog_col,f); vL=mix(l,fog_col,f); vS=mix(s,fog_col,f);
 ALBEDO=vec3(1.0); ROUGHNESS=1.0; EMISSION=mix(vI,vL*(1.0+glow),step(0.001,glow));
}
void light(){
 float ndl=dot(NORMAL,LIGHT);
 if(glow>0.001){ DIFFUSE_LIGHT+=vec3(0.0);} else
 if(LIGHT_IS_DIRECTIONAL){
  float s=smoothstep(th-soft,th+soft,ndl)*smoothstep(0.35,0.65,ATTENUATION);
  float h=0.0;
  if(hatch>0.0){
   vec2 q=FRAGCOORD.xy; float w=sin(q.x*0.021+q.y*0.013)*1.7;
   float a=abs(fract((q.x+q.y+w)/hatch)-0.5)*2.0;
   float b=abs(fract((q.x-q.y+w)/hatch)-0.5)*2.0;
   h=step(0.80,a); 
   if(ndl<-0.25) h=max(h,step(0.82,b));
   // thin feathering at the terminator
   float t=smoothstep(th+0.22,th,ndl); if(s>0.5&&t>0.0) { float k=step(1.0-0.16*t,a); s=1.0-k; h=0.0; }
  }
  vec3 c=mix(mix(vS,vI,h),vL,s);
  DIFFUSE_LIGHT+=max(c-vI,vec3(0.0));
 } else {
  float s=smoothstep(-0.1,0.5,ndl)*ATTENUATION;
  if(hatch>0.0) s=ATTENUATION>0.16&&ndl>0.0 ? (ATTENUATION>0.4?1.0:0.5) : 0.0;
  DIFFUSE_LIGHT+=vL*LIGHT_COLOR*s*0.32;
 }
}
