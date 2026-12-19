shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, fog_disabled;
uniform float t;
varying float fade;
varying float hot;
void vertex(){
 float turn=INSTANCE_CUSTOM.x;
 float age=fract(t*INSTANCE_CUSTOM.w+turn);
 float a=age*6.283185+turn*5.;
 float radius=INSTANCE_CUSTOM.y;
 vec3 loc=MODEL_MATRIX[3].xyz;
 loc+=vec3(cos(a)*.14+age*.49,age*INSTANCE_CUSTOM.z,sin(a)*.16+age*.18);
 fade=smoothstep(.03,.24,age)*(1.-smoothstep(.59,.98,age));
 hot=.52+.44*sin(3.*a);
 vec3 xy=vec3(VERTEX.x+VERTEX.y*(.31+.23*sin(a)),VERTEX.y,0.);
 loc+=mat3(INV_VIEW_MATRIX)*xy*radius;
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(loc,1.);
}
void fragment(){
 vec2 d=abs(UV-.5);
 float stroke=1.-smoothstep(.37,.5,d.x+d.y);
 ALBEDO=mix(vec3(.93,.038,.002),vec3(3.2,1.05,.08),hot);
 ALPHA=fade*stroke;
}