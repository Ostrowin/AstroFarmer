shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec3 a:source_color; uniform vec3 b:source_color; uniform float r=1.0; uniform float hard=0.0;
varying vec3 o;
void vertex(){ o=VERTEX; }
void fragment(){ float q=length(o.xz)/r; float t=atan(o.z,o.x); float s=sin(t*3.0+q*9.0)*0.5+0.5; s=mix(s,step(0.5,s),hard); ALBEDO=mix(b,a,s*0.6+0.4*q)*(0.9+0.5*smoothstep(0.75,1.0,q)); }
