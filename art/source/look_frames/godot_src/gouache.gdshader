shader_type canvas_item;
uniform float r=5.0; uniform float tex=0.10;
float h(vec2 p){ vec3 q=fract(vec3(p.xyx)*0.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
float n(vec2 x){vec2 i=floor(x),f=fract(x);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void fragment(){ vec2 p=UV/TEXTURE_PIXEL_SIZE;
 vec2 j=vec2(n(p*0.045)-0.5,n(p*0.045+31.0)-0.5)*7.0; vec2 uv=UV+j*TEXTURE_PIXEL_SIZE;
 float ang=n(p*0.012)*6.28; mat2 R=mat2(vec2(cos(ang),sin(ang)),vec2(-sin(ang),cos(ang)));
 vec3 sum=vec3(0.0); float sw=0.0;
 for(int s=0;s<8;s++){ float a0=float(s)*0.7854; vec3 m=vec3(0.0),q=vec3(0.0); float k=0.0;
  for(int i=0;i<4;i++) for(int t=-1;t<=1;t++){ float a=a0+float(t)*0.26; float rr=(float(i)+0.5)/4.0*r;
   vec2 o=R*(vec2(cos(a)*1.7,sin(a)*0.75)*rr); vec3 c=texture(TEXTURE,uv+o*TEXTURE_PIXEL_SIZE).rgb; m+=c;q+=c*c;k+=1.0; }
  m/=k; q=abs(q/k-m*m); float w=1.0/(1.0+pow(4000.0*(q.r+q.g+q.b),2.0)); sum+=m*w; sw+=w; }
 vec3 c=sum/sw; vec2 q2=R*p; float b=n(q2*vec2(0.035,0.35))*0.6+n(p*0.6)*0.4-0.5; 
 COLOR=vec4(c*(1.0+b*tex),1.0); }
