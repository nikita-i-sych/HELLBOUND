shader_type spatial;
render_mode unshaded,cull_disabled;
void fragment(){
	float edge=1.-abs(dot(NORMAL,VIEW));
	float gold=step(.5,COLOR.r);
	float sweep=smoothstep(.85,.96,abs(dot(NORMAL,normalize(vec3(.4,.6,.7)))));
	vec3 core=mix(vec3(.08,.98,.21),vec3(1.45,.6,.055),gold);
	ALBEDO=core*(.56+.9*COLOR.g+.53*edge)+vec3(1.3,.96,.53)*sweep;
	if(COLOR.b>.9) ALBEDO=vec3(.21,.081,.017);
	if(edge>.93) ALBEDO*=.2;
}
