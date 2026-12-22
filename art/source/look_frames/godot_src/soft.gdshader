shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform vec3 col:source_color; uniform float al=0.5; uniform int kind=0; uniform bool bill=true;
uniform sampler2D D:hint_depth_texture, filter_nearest;
float h(vec2 p){ vec3 q=fract(vec3(p.xyx)*0.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
float n(vec2 x){vec2 i=floor(x),f=fract(x);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
varying vec3 o;
void vertex(){ o=MODEL_MATRIX[3].xyz; if(bill){ float sx=length(MODEL_MATRIX[0].xyz),sy=length(MODEL_MATRIX[1].xyz); mat4 m=mat4(INV_VIEW_MATRIX[0]*sx,INV_VIEW_MATRIX[1]*sy,INV_VIEW_MATRIX[2],MODEL_MATRIX[3]); MODELVIEW_MATRIX=VIEW_MATRIX*m; } }
void fragment(){ vec2 p=UV*2.0-1.0; float z=texture(D,SCREEN_UV).r; vec4 q=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,z,1.0); float sf=clamp((VERTEX.z+q.z/-q.w*-1.0-0.0)*0.0+(-q.z/q.w*1.0+VERTEX.z)*0.7,0.0,1.0);
 float a; if(kind==0) a=smoothstep(1.0,0.0,length(p)); else if(kind==1){ a=smoothstep(1.0,0.0,length(p))*smoothstep(0.2,0.8,n(p*vec2(3.0,2.0)+o.xz)+0.25); } else if(kind==2){ a=smoothstep(1.0,0.2,abs(p.x))*smoothstep(1.0,-0.2,p.y)*smoothstep(-1.0,-0.7,p.y)*(0.45+0.75*n(vec2(p.x*5.0+o.x,0.3))); } else { float l=length(p); a=smoothstep(0.22,0.12,l)+0.35*pow(max(1.0-l,0.0),2.0); }
 ALBEDO=col*COLOR.rgb*(kind==3?1.35:1.0); ALPHA=clamp(a*al*(kind==3?1.0:sf),0.0,1.0); }
