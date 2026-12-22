shader_type spatial;
render_mode cull_disabled;
uniform vec3 c1:source_color=vec3(1.0); uniform vec3 c2:source_color=vec3(0.5); uniform vec3 c3:source_color=vec3(0.5);
uniform float s=14.0; uniform int pat=0; uniform float fuzz=0.5;
varying vec3 op; varying vec3 on;
void vertex(){ op=VERTEX; on=NORMAL; }
float st(vec2 p,out vec2 id){ p.y*=1.25; id=floor(p); vec2 f=fract(p)-0.5; f.x=abs(f.x)-0.25;
 float h=0.0; for(int k=-1;k<=1;k++){ vec2 q=f-vec2(0.0,float(k)); q.y-=f.x*1.3; float d=length(q*vec2(3.6,1.35)); h=max(h,1.0-d*d);} return clamp(h,0.0,1.0); }
vec3 colr(vec2 id){ if(pat==0) return c1; float r=mod(id.y,14.0), c=id.x;
 if(pat==1){ return mod(floor(id.y/4.0),2.0)<1.0?c1:c2; }
 if(pat==2){ if(r<2.0) return c2; if(r>=4.0&&r<=8.0){ float a=abs(mod(c,6.0)-3.0)+abs(r-6.0); return a<2.5?c3:(a<3.5?c2:c1);} if(r==10.0||r==12.0) return mod(c,2.0)<1.0?c3:c1; return c1; }
 return mod(c+id.y,5.0)<1.0?c2:c1; }
void fragment(){ vec3 w=abs(on); vec2 uv=w.x>w.y&&w.x>w.z?op.zy:(w.y>w.z?op.xz:op.xy);
 vec2 id; vec2 p=uv*s; float h=st(p,id); vec3 c=colr(id);
 vec3 T=normalize(dFdx(VERTEX)), B=normalize(dFdy(VERTEX));
 float fib=fract(sin(dot(floor(p*vec2(9.0,5.0)),vec2(12.9,78.2)))*43758.5);
 NORMAL=normalize(NORMAL-clamp(dFdx(h),-1.0,1.0)*T*0.6-clamp(dFdy(h),-1.0,1.0)*B*0.6);
 float fr=pow(1.0-clamp(dot(normalize(NORMAL),VIEW),0.0,1.0),2.5);
 ALBEDO=c*mix(0.32,1.08,smoothstep(0.0,0.55,h))*(0.88+0.2*fib)+c*fr*fuzz*0.5; ROUGHNESS=1.0; SPECULAR=0.1; }
