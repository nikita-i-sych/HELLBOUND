shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
void vertex(){
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 p.xz+=p.y*vec2(.31,-.77);
 p.y=.034;
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
}
void fragment(){
 ALBEDO=vec3(.004,.001,.005);
 ALPHA=.40;
}