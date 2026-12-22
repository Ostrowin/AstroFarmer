shader_type sky;
uniform vec3 top:source_color; uniform vec3 mid:source_color; uniform vec3 bot:source_color;
uniform float bands=0.0; uniform float hgt=0.45;
uniform vec3 disc_dir=vec3(0,0.3,-1); uniform float disc_r=0.0; uniform vec3 disc_col:source_color; uniform vec3 disc_sh:source_color; uniform float phase=0.35;uniform float ring=0.0;uniform float halo=0.0;
uniform float stars=0.0; uniform float cloud=0.0; uniform vec3 cloud_col:source_color;
float h(vec2 p){ vec3 q=fract(vec3(p.xyx)*0.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
float n(vec2 x){vec2 i=floor(x),f=fract(x);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void sky(){ float y=max(EYEDIR.y,0.0)/hgt; if(bands>0.0) y=floor(y*bands+0.35*n(vec2(EYEDIR.x*3.0,EYEDIR.y*9.0)))/bands; y=clamp(y,0.0,1.0);
 vec3 c=y<0.4?mix(bot,mid,y/0.4):mix(mid,top,(y-0.4)/0.6);
 if(stars>0.0){ vec2 g=vec2(atan(EYEDIR.x,-EYEDIR.z),EYEDIR.y)*70.0; vec2 i=floor(g); float s=h(i); vec2 o=vec2(h(i+3.0),h(i+9.0))*0.6+0.2; float r=length(fract(g)-o); if(s>0.86) c=mix(c,vec3(1.0,0.96,0.85),step(r,0.02+0.07*fract(s*91.0))*stars*smoothstep(0.03,0.2,EYEDIR.y)); }
 vec3 dd=normalize(disc_dir); vec3 X=normalize(cross(dd,vec3(0,1,0))); vec3 Y=cross(X,dd);
 float f=dot(EYEDIR,dd); if(f>0.0){ vec2 q=vec2(dot(EYEDIR,X),dot(EYEDIR,Y))/f; float L=length(q);
  c+=disc_col*halo*exp(-L*3.0);
  if(disc_r>0.0){ vec2 t=q/disc_r; 
   if(length(t)<1.0){ vec3 dc=length(t-vec2(phase,phase*0.7))<1.02?disc_col:disc_sh; c=dc; }
   if(ring>0.0){ vec2 e=mat2(vec2(0.94,-0.34),vec2(0.34,0.94))*t; float R=length(vec2(e.x,e.y*4.6)); bool front=e.y<0.0||length(t)>1.0; if(front&&R>1.45&&R<2.2&&abs(R-1.95)>0.04) c=mix(disc_col,disc_sh,step(1.75,R)*0.6); } } }
 if(cloud>0.0&&EYEDIR.y>0.0){ vec2 p=vec2(atan(EYEDIR.x,-EYEDIR.z)*2.2,EYEDIR.y*9.0); float k=n(p*1.3)*0.55+n(p*3.1+5.0)*0.3+n(p*7.0)*0.15; k=smoothstep(0.56,0.6,k-abs(EYEDIR.y-0.2)*0.4); c=mix(c,cloud_col,k*cloud);}
 COLOR=c; }
