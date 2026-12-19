shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;
uniform float phase;
uniform vec3 flame : source_color;
float h(vec2 p) {return fract(sin(dot(p,vec2(143.37,63.31)))*4573.153);}
float n(vec2 p) {
	vec2 f=fract(p); f=f*f*(3.-2.*f); vec2 i=floor(p);
	return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1)),f.x),f.y);
}
void fragment(){
	vec2 uv=UV;
	float t=TIME+phase;
	vec2 p=uv*vec2(5.,3.)+vec2(phase,t*3.1);
	float g=n(p)*.58+n(p*2.7)*.29+n(p*6.)*.13;
	float x=(uv.x-.5)*2.+(g-.5)*.51;
	float d=uv.y*.88-.66*x*x-0.18+(g-.52)*1.13;
	vec3 c=mix(flame, vec3(1.,.55,.085),smoothstep(.2,.82,d));
	ALBEDO=c*(1.9+3.4*max(d,0.));
	ALPHA=smoothstep(.02,.4,d)*smoothstep(0.,.16,uv.y)*smoothstep(0.,.29,1.-uv.y)*smoothstep(0.,.19,min(uv.x,1.-uv.x));
}
