shader_type sky;
uniform vec3 sd; uniform vec3 a:source_color; uniform vec3 b:source_color; uniform vec3 c:source_color; uniform vec3 d:source_color; uniform vec3 sun:source_color; uniform float R=0.16; uniform float n=22.0;
float h(vec2 p){ vec3 q=fract(vec3(p.xyx)*0.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
void sky(){ vec3 D=normalize(sd),X=normalize(cross(D,vec3(0,1,0))),Y=cross(X,D); vec2 q=vec2(dot(EYEDIR,X),dot(EYEDIR,Y))/max(dot(EYEDIR,D),0.05); float L=length(q),A=atan(q.y,q.x)/6.28318+0.5;
 float ring=L<R?-1.0:floor(log(L/R)/0.36); float rs=R*exp(ring*0.36), re=R*exp((ring+1.0)*0.36); float m=ring<0.0?8.0:n*(ring<2.0?1.0:2.0); float k=A*m+ring*0.37; float ci=mod(floor(k),m);
 float dl=min(fract(k),1.0-fract(k))/m*6.283*L; float dr=min(abs(L-rs),abs(re-L)); if(ring<0.0){ dr=min(abs(L-R),abs(L-R*0.55)); if(L<R*0.55) dl=1.0; }
 float w=0.0045+0.002*L; float l=smoothstep(w,w*1.4,min(dl,dr)); float r=h(vec2(ci,ring+5.0)); float t=clamp(ring/6.0+(r-0.5)*0.35,0.0,1.0);
 vec3 col=t<0.33?mix(a,b,t*3.0):(t<0.66?mix(b,c,t*3.0-1.0):mix(c,d,t*3.0-2.0)); col*=0.75+0.5*h(vec2(ci,ring+17.0)); if(ring<0.0) col=sun*(L<R*0.55?1.25:0.95+0.1*r);
 COLOR=mix(vec3(0.008,0.007,0.014),col,l); }
