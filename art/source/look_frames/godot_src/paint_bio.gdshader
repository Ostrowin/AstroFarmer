shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, fog_disabled, cull_disabled;
uniform sampler2D nt : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 a:source_color=vec3(0.6); uniform vec3 b:source_color=vec3(0.3); uniform vec3 moss:source_color=vec3(0.2,0.5,0.1);
uniform float mossy=0.0; uniform float s=0.25; uniform vec2 sq=vec2(1.0); uniform float con=1.0; uniform float trans=0.0; uniform float glow=0.0; uniform float base=0.0; uniform float rim=0.5; uniform float sway=0.0;
uniform vec3 sd=vec3(0,0.3,-1); uniform vec3 sunc:source_color=vec3(1.0); uniform vec3 up:source_color=vec3(0.4); uniform vec3 dn:source_color=vec3(0.15); uniform vec3 haze:source_color=vec3(0.5); uniform vec3 gl:source_color=vec3(1.0);
uniform float f0=8.0; uniform float f1=90.0; uniform float fm=0.95; uniform float hf=0.0; uniform float grade=0.35; uniform vec3 tint:source_color=vec3(1.0); uniform float sune=1.0;
uniform vec3 bio:source_color=vec3(0.2,0.9,0.9); uniform float ba=0.0; uniform int bm=0; uniform float b0=0.0; uniform float b1=1.0; uniform vec2 wc=vec2(-1.5,2.8); uniform float tm=0.0;
varying vec3 lp; varying vec3 ln; varying vec3 wp; varying vec3 wn; varying float oy; varying vec3 C; varying vec3 FC; varying float F;
// bm: 1 tips by local height, 2 ripple only, 3 speckles, 4 whole, 5 underside ribs, 6 veins, 7 hanging ribbon
float ripple(float q){ float d=length(wp.xz-wc)+q*2.4; return pow(0.5+0.5*cos(d*0.95-tm*6.28318),18.0)*exp(-max(d-1.0,0.0)*0.06)*smoothstep(1.0,2.4,d); }
float biom(vec3 n,vec4 t,vec4 t2){ if(bm==1) return smoothstep(b0,b1,oy)*(0.02+3.0*ripple(t.r)); if(bm==2) return pow(ripple(t.r),1.7)*(0.35+0.9*t2.r); if(bm==9) return 0.12+0.88*smoothstep(-0.1,0.85,n.y); if(bm==3) return smoothstep(0.56,0.7,t2.r)*(0.7+0.3*sin(tm*6.28318+wp.y*3.0)); if(bm==8) return (1.0-smoothstep(0.05,0.17,length(lp.xy/b0-vec2(0.21,0.92))))*smoothstep(0.8,0.99,abs(normalize(ln).z))*(0.65+0.35*sin(tm*6.28318-oy*2.5)); if(bm==12) return (1.0-smoothstep(b0,b1,oy))*(0.8+0.2*sin(tm*6.28318+wp.x+wp.z)); if(bm==4) return 0.8+0.2*sin(tm*6.28318+wp.x*2.0);
 if(bm==5) return smoothstep(b0,b1,length(lp.xz))*(1.0-smoothstep(-0.5,0.1,n.y))*(0.25+0.75*pow(0.5+0.5*cos(atan(lp.z,lp.x)*30.0),2.0)); if(bm==6) return smoothstep(0.022,0.0,abs(t.r-0.5))*(0.6+0.4*sin(tm*6.28318+wp.y*0.25));
 if(bm==7){ float k=1.0-smoothstep(b1,b0,oy); return k*k*(0.45+0.8*pow(0.5+0.5*sin(oy*15.0+tm*6.28318+floor(wp.x*2.0)),3.0)); } return 0.0; }
void vertex(){ lp=VERTEX; ln=NORMAL; oy=VERTEX.y; wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz); }
vec4 tri(vec3 p,vec3 w){ return texture(nt,p.zy*sq)*w.x+texture(nt,p.xz)*w.y+texture(nt,p.xy*sq)*w.z; }
void fragment(){ vec3 n=normalize(wn)*(FRONT_FACING?1.0:-1.0); vec3 w=pow(abs(n),vec3(4.0)); w/=w.x+w.y+w.z;
 vec4 t=tri(wp*s,w), t2=tri(wp*s*3.7+0.3,w); float k=clamp((t.r-0.5)*1.5*con+(t2.g-0.5)*0.9*con+0.5,0.0,1.0); float br=t2.b;
 vec3 c=mix(b,a,k)*(0.78+0.44*br)*COLOR.rgb;
 float mo=smoothstep(0.25,0.6,n.y*mossy+(t.g-0.5)*0.9*mossy); c=mix(c,moss*(0.6+0.8*t2.r),mo);
 float ao=base>0.0?mix(0.35,1.0,smoothstep(-0.05,base,oy)):1.0;
 float lu=dot(c,vec3(0.3,0.59,0.11)); c=mix(c,lu*tint*1.7,grade);
 float sk=0.0; if(bm==11){ sk=smoothstep(b0,b1,-oy+(t2.r-0.5)*0.08); c=mix(c,bio*(0.5+0.75*k)*(0.8+0.4*br),sk); } // 11 painted sack growing out of the skin
 vec3 V=normalize((INV_VIEW_MATRIX*vec4(VERTEX,0.0)).xyz); vec3 D=normalize(sd); float d=length(VERTEX);
 F=smoothstep(f0,f1,d); F=F*(2.0-F)*fm; if(hf>0.0) F=max(F,(1.0-smoothstep(0.0,hf,wp.y))*smoothstep(f0*0.6,f1*0.5,d)*0.85);
 FC=mix(haze,gl,pow(max(dot(V,D),0.0),5.0)*0.85);
 vec3 amb=mix(dn,up,n.y*0.5+0.5)*ao; float r=pow(1.0-abs(dot(n,V)),3.0)*rim*(0.35+0.65*max(dot(V,D),0.0));
 C=c*ao; ALBEDO=vec3(1.0); ROUGHNESS=1.0; vec3 e=c*amb+gl*r*0.6; e=mix(e,a*(1.0+glow)*mix(vec3(0.62)*mix(a,vec3(1.0),0.0),vec3(1.05),smoothstep(-0.7,0.6,n.y*0.8+0.35*abs(dot(n,V)))),step(0.001,glow)); EMISSION=mix(e,FC,F*(glow>0.0?0.55:1.0))+bio*ba*(bm==10?pow(1.0-abs(dot(n,V)),2.2)*smoothstep(0.0,0.8,n.y)*(0.45+0.9*t2.r):biom(n,t,t2))*(1.0-F*0.55)+bio*ba*sk*(0.45+0.6*k); }
void light(){ if(glow<=0.0){ float n=dot(NORMAL,LIGHT);
 if(LIGHT_IS_DIRECTIONAL){ float l=smoothstep(-0.08,0.75,n)*ATTENUATION; float bk=trans*max(-n,0.0)*0.9*ATTENUATION; DIFFUSE_LIGHT+=C*sunc*sune*(l+bk)*(1.0-F); }
 else DIFFUSE_LIGHT+=C*LIGHT_COLOR*ATTENUATION*(0.25+0.75*max(n,0.0))*0.32*(1.0-F); } }
