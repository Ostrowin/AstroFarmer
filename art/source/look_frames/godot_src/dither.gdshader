shader_type canvas_item;
uniform sampler2D src : filter_nearest;
uniform vec3 p0; uniform vec3 p1; uniform vec3 p2; uniform vec3 p3; uniform vec3 acc; 
uniform float gain=1.0; uniform float lift=0.0;
uniform vec2 res=vec2(480.0,270.0);
float bay(ivec2 q){ int r=0; int x=q.x&7; int y=q.y&7; int m=0;
 for(int i=0;i<3;i++){ int bx=(x>>i)&1; int by=(y>>i)&1; r+=(((bx^by)<<1)|by)<<(2*(2-i)); } return (float(r)+0.5)/64.0; }
void fragment(){ vec2 c=floor(UV*res); vec3 s=texture(src,(c+0.5)/res).rgb;
 float hot=s.r-max(s.g*1.05,s.b); float l=clamp(dot(s,vec3(0.3,0.59,0.11))*gain+lift,0.0,0.999)*3.0;
 float t=bay(ivec2(c)); t=mix(0.5,t,0.82);
 float k=floor(l)+step(t,fract(l));
 vec3 o=k<0.5?p0:(k<1.5?p1:(k<2.5?p2:p3));
 if(hot>0.22+t*0.12) o=acc;
 COLOR=vec4(o,1.0); }
