shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec3 a:source_color; uniform vec3 b:source_color; uniform vec3 haze:source_color; uniform float n=60.0; uniform float r=1.0; uniform float hard=0.0; uniform float e=1.2; uniform float f0=10.0; uniform float f1=90.0; uniform float fm=0.9;
varying vec3 o;
void vertex(){ o=VERTEX; }
void fragment(){ float q=length(o.xz)/r; float a1=atan(o.z,o.x)+sin(q*7.0)*0.02; float w=abs(fract(a1/6.28318*n)-0.5)*2.0; w=mix(smoothstep(0.1,0.95,w),step(0.5,w),hard); w=mix(0.55,w,1.0-smoothstep(0.3,1.2,fwidth(a1/6.28318*n)));
 float g=smoothstep(0.05,0.95,q); vec3 c=mix(b,a,g*(0.35+0.65*w))*(0.25+0.95*g)*e; float F=smoothstep(f0,f1,length(VERTEX))*fm; ALBEDO=mix(c,mix(haze,a,0.25),F*0.8); }
