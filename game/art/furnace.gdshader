shader_type spatial;
render_mode unshaded;
uniform sampler2D slag : repeat_enable;
void fragment() {
	vec2 st=UV*vec2(8.,6.);
	float a=texture(slag,mat2(vec2(.93,.4),vec2(-.4,.93))*st+TIME*vec2(.01,.021)).r;
	float b=texture(slag,st*2.-TIME*.023).g;
	float v=smoothstep(.21,.69,a*b*1.72);
	ALBEDO=mix(vec3(.032,.003,.001),vec3(1.,.075,.006),v)+vec3(2.,.76,.03)*pow(v,5.);
}
