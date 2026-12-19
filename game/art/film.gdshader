shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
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
	COLOR=texture(screen,uv);
}
