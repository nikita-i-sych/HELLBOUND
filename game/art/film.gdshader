shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
float bayer(vec2 v){
	vec2 i=mod(floor(v),2.);
	return mod(2.*i.x+3.*i.y,4.);
}
uniform vec4 distort[6];
uniform int lenses;
void fragment(){
	vec2 uv=SCREEN_UV;
	for(int i=0;i<lenses;i++){
		vec2 d=(uv-distort[i].xy)*vec2(1.7778,1.);
		float r=length(d)/distort[i].z;
		float w=1.-smoothstep(.0,1.,r);
		vec2 tangent=vec2(d.y,-d.x);
		uv+=(tangent*.41+d*.2*sin(r*15.-TIME*17.))*w*distort[i].w;
	}
	vec3 c=texture(screen,uv).rgb;
	vec2 t=(uv-.5)*vec2(1.38,1.3);
	float d=dot(t,t);
	c*=1.02-.57*smoothstep(.14,1.,d);
	float g=fract(52.982*fract(dot(FRAGCOORD.xy+floor(TIME*9.),vec2(.06711,.005837))))-.5;
	float m=(bayer(FRAGCOORD.xy)*4.+bayer(FRAGCOORD.xy*.5)-7.5)/16.;
	c=mix(c,vec3(dot(c,vec3(.3,.55,.15))),.06);
	c=max(c*1.065-.035,vec3(.008,.003,.006));
	c=floor(c*115.+.5+m*.61+g*.87)/115.;
	COLOR=vec4(max(c,vec3(.001)),1.);
}
