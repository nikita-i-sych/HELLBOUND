shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never;
uniform float progress;
uniform vec3 tint : source_color=vec3(.75,.39,1.);
varying vec3 rest;
void vertex(){
	rest=VERTEX;
	VERTEX+=NORMAL*progress*.065;
	VERTEX.y+=progress*progress*.44;
}
void fragment(){
	float n=fract(sin(dot(floor(rest*33.),vec3(73.2,98.3,12.9)))*473.3);
	float rim=pow(clamp(1.-abs(dot(NORMAL,VIEW)),0.,1.),2.1);
	ALBEDO=tint*(.25+rim*2.5+n*.52)+vec3(.36,.22,.85)*pow(n,8.);
	ALPHA=.62*(1.-progress)*smoothstep(progress-.23,progress+.08,n);
}
