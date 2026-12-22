shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float size=3.0;
void vertex(){ float d=length((MODELVIEW_MATRIX*vec4(VERTEX,1.0)).xyz); POINT_SIZE=clamp(size*15.0/d,1.7,6.0); }
void fragment(){ if(length(POINT_COORD-0.5)>0.5) discard; ALBEDO=COLOR.rgb; }
