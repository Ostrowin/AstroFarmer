shader_type sky;
uniform vec3 top:source_color; uniform vec3 mid:source_color; uniform vec3 gl:source_color; uniform vec3 haze:source_color; uniform vec3 disc:source_color; uniform vec3 cl:source_color;
uniform vec3 sd=vec3(0,0.3,-1); uniform float r=0.12; uniform float stars=0.0; uniform float cloud=0.8; uniform float puffy=0.0;
float h(vec2 p){ vec3 q=fract(vec3(p.xyx)*0.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
float n(vec2 x){vec2 i=floor(x),f=fract(x);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
float fb(vec2 p){ float v=0.0,a=0.5; for(int i=0;i<5;i++){ v+=a*n(p); p=p*2.03+17.0; a*=0.5; } return v; }
void sky(){ vec3 D=normalize(sd); float y=max(EYEDIR.y,0.0); float d=max(dot(EYEDIR,D),0.0); float L=length(EYEDIR-D);
 vec3 c=mix(haze,mid,smoothstep(0.0,0.22,y)); c=mix(c,top,smoothstep(0.15,0.75,y)); c=mix(c,gl,pow(d,7.0)*0.85); c+=gl*0.35*exp(-max(L-r,0.0)*7.0);
 if(stars>0.0){ vec2 g=vec2(atan(EYEDIR.x,-EYEDIR.z),EYEDIR.y)*60.0; vec2 i=floor(g); float s=h(i); float q=length(fract(g)-vec2(h(i+3.0),h(i+9.0))*0.6-0.2); if(s>0.85) c+=smoothstep(0.12*fract(s*77.0)+0.03,0.0,q)*stars*smoothstep(0.05,0.3,y); }
 c=mix(c,disc,smoothstep(r,r-0.004,L)*(0.9+0.1*fb(EYEDIR.xy*30.0)));
 vec2 p=vec2(atan(EYEDIR.x,-EYEDIR.z)*mix(1.6,2.6,puffy),y*mix(9.0,5.0,puffy)); vec2 wv=vec2(fb(p*1.3+4.0),fb(p*1.3+9.0)); float k=fb(p*1.2+wv*1.3); float m=smoothstep(mix(0.42,0.5,puffy),mix(0.72,0.6,puffy),k)*smoothstep(0.02,0.12,y)*cloud; float lit=fb(p*1.2+wv*1.3+vec2(D.x,0.35)*0.35); vec3 cc=mix(cl,mix(cl,gl,0.8),clamp(0.5+(k-lit)*4.0,0.0,1.0)*(0.4+0.6*pow(d,2.0))+puffy*0.2); c=mix(c,cc,m*(1.0-0.65*smoothstep(r+0.03,r-0.02,L)));
 COLOR=c; }
