shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 c1:source_color; uniform vec3 c2:source_color; uniform vec3 c3:source_color; uniform float s=1.0; uniform float lead=0.05; uniform float e=1.0; uniform vec3 st=vec3(1.0);
varying vec3 wp;
vec3 h33(vec3 p){ p=fract(p*vec3(0.1031,0.1030,0.0973)); p+=dot(p,p.yxz+33.33); return fract((p.xxy+p.yxx)*p.zyx); }
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){ vec3 p=wp*s*st; vec3 b=floor(p),f=fract(p); float d1=9.0; vec3 mr,mg;
 for(int x=-1;x<=1;x++)for(int y=-1;y<=1;y++)for(int z=-1;z<=1;z++){ vec3 g=vec3(float(x),float(y),float(z)); vec3 r=g+h33(b+g)*0.85-f; float d=dot(r,r); if(d<d1){d1=d;mr=r;mg=g;} }
 float d2=9.0; for(int x=-1;x<=1;x++)for(int y=-1;y<=1;y++)for(int z=-1;z<=1;z++){ vec3 g=mg+vec3(float(x),float(y),float(z)); vec3 r=g+h33(b+g)*0.85-f; if(dot(mr-r,mr-r)>0.0001) d2=min(d2,dot(0.5*(mr+r),normalize(r-mr))); }
 vec3 k=h33(b+mg+7.0); vec3 c=k.x<0.55?c1:(k.x<0.86?c2:c3); c*=0.72+0.6*k.y;
 float w=max(lead,fwidth(d2)*1.2); float l=smoothstep(w,w*1.35,d2);
 ALBEDO=mix(vec3(0.008,0.007,0.014),c*e*mix(1.25,0.75,smoothstep(0.0,0.55,d2)),l); }
