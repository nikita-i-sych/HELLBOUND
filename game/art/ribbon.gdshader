shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled;
void fragment(){
	float t=UV.x;
	float x=clamp(abs(UV.y*2.-1.),0.,1.);
	float spine=pow(1.-x,6.);
	float mist=pow(1.-x,1.52)*(.69+.26*sin(t*47.+TIME*29.)+.1*cos(t*107.-TIME*19.));
	ALBEDO=COLOR.rgb*(mist*.81+spine*1.32)+vec3(.85,.68,1.)*spine*.49;
	ALPHA=clamp(COLOR.a,0.,1.);
}
