shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_test_disabled, depth_draw_never;
uniform sampler2D S : hint_screen_texture, filter_nearest;
uniform sampler2D D : hint_depth_texture, filter_nearest;
uniform sampler2D N : hint_normal_roughness_texture, filter_nearest;
uniform vec3 ink : source_color = vec3(0.1);
uniform float width = 1.5;
uniform float wobble = 1.0;
uniform float far = 260.0;
uniform float ncut = 0.5;
void vertex(){ POSITION=vec4(VERTEX.xy*2.0,1.0,1.0); }
float dep(vec2 u,mat4 m){ u=clamp(u,vec2(0.002),vec2(0.998)); float z=texture(D,u).r; vec4 p=m*vec4(u*2.0-1.0,z,1.0); return min(-p.z/p.w,5000.0); }
vec3 nor(vec2 u){ return texture(N,u).rgb*2.0-1.0; }
void fragment(){
 vec2 px=1.0/VIEWPORT_SIZE; vec2 fc=FRAGCOORD.xy;
 vec2 w=vec2(sin(fc.y*0.045+sin(fc.x*0.017)*2.0),sin(fc.x*0.052+sin(fc.y*0.021)*2.0))*wobble;
 vec2 u=SCREEN_UV+w*px;
 float d=dep(u,INV_PROJECTION_MATRIX);
 float wd=width*mix(1.25,0.6,smoothstep(8.0,200.0,d))*(0.8+0.35*sin(fc.x*0.013+fc.y*0.019));
 vec2 o=px*wd;
 float a=dep(u+vec2(o.x,0),INV_PROJECTION_MATRIX),b=dep(u-vec2(o.x,0),INV_PROJECTION_MATRIX),c=dep(u+vec2(0,o.y),INV_PROJECTION_MATRIX),e=dep(u-vec2(0,o.y),INV_PROJECTION_MATRIX);
 float lap=max(abs(1.0/a+1.0/b-2.0/d),abs(1.0/c+1.0/e-2.0/d))*d;
 float ed=step(0.05,lap);
 vec3 n=nor(u); float nd=max(1.0-dot(n,nor(u+vec2(o.x,0))),1.0-dot(n,nor(u+vec2(0,o.y))));
 if(d<far*0.6) ed=max(ed,step(ncut,nd));
 float fade=1.0-smoothstep(far*0.35,far,min(d,min(min(a,b),min(c,e))));
 vec3 col=texture(S,SCREEN_UV).rgb;
 ALBEDO=mix(col,ink,ed*fade);
}
