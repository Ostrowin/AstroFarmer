shader_type sky;
uniform vec3 a:source_color; uniform vec3 b:source_color; uniform vec3 c:source_color; uniform vec3 disc:source_color; uniform vec3 sd; uniform float r=0.3; uniform vec3 k1:source_color; uniform vec3 k2:source_color;
float h(vec2 p){ vec3 q=fract(vec3(p.xyx)*0.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
float n(vec2 x){vec2 i=floor(x),f=fract(x);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
float dt(vec2 p,float s){ p=mat2(vec2(0.78,0.62),vec2(-0.62,0.78))*p/s; return length(fract(p)-0.5); }
void sky(){ vec2 q=vec2(atan(EYEDIR.x,-EYEDIR.z),EYEDIR.y); vec3 D=normalize(sd); float L=length(EYEDIR-D); float y=clamp(q.y*1.35,0.0,1.0); float st=n(vec2(q.x*2.2+q.y*3.0,q.y*13.0))*0.22; y=clamp(y+st-0.1,0.0,1.0);
 float dd=dt(q,0.021); vec3 col=y<0.45?mix(a,b,step(dd,(y/0.45)*0.78)):mix(b,c,step(dd,((y-0.45)/0.55)*0.78));
 float ang=atan(q.y-D.y,q.x-atan(D.x,-D.z)); float ray=step(0.62,n(vec2(ang*7.0,1.0)))*step(r*1.15,L)*step(L,r*3.2); col=mix(col,mix(col,disc,0.55),ray*step(dt(q,0.016),0.62-L*0.35));
 if(L<r){ col=disc; col=mix(col,b,step(dt(q,0.026),0.75*smoothstep(D.y,D.y-r*0.9,EYEDIR.y))); } else if(L<r*1.06) col=vec3(0.03,0.01,0.09);
 for(int i=0;i<9;i++){ float f=float(i); vec2 o=vec2(h(vec2(f,3.0))*2.6-1.3,0.1+h(vec2(f,8.0))*0.62); float R=0.012+0.06*pow(h(vec2(f,5.0)),2.0); float l=length(q-o); if(l<R) col=mix(k1,k2,step(0.5,h(vec2(f,1.0)))); else if(l<R*1.5&&l>R*1.3) col=k1; }
 COLOR=col; }
