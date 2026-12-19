shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform float charge;
uniform float flash;
uniform float phase;
uniform bool smoke=false;
float hash(vec2 p){return fract(sin(dot(mod(p,512.),vec2(23.37,90.23)))*7463.21);}
float noise(vec2 p){
	vec2 i=floor(p),u=fract(p);u*=u*(3.-2.*u);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),u.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),u.x),u.y);
}
void fragment(){
	vec2 v=UV*2.-1.;
	vec2 q=v*vec2(3.2,2.1)+phase+TIME*vec2(.34,.55);
	float f=noise(q)+.52*noise(q*2.7+TIME*.4)+.27*noise(q*7.)+.135*noise(q*15.3);
	float d=(1.-dot(v,v))*1.36+(f-1.)*.96;
	float silver=pow(clamp(f-.65,0.,1.),2.)*.33;
	float core=pow(max(0.,1.-length(v-vec2(.04,.21))),2.);
	ALBEDO=mix(vec3(.016,.006,.029),vec3(.28,.158,.39),silver+.09);
	ALBEDO+=vec3(.48,.16,1.)*(core*flash*2.+silver*.32);
	if(smoke) ALBEDO=vec3(.28,.18,.32)*f;
	ALPHA=smoothstep(.15,.83,d)*charge*(smoke?.48:.93);
}
