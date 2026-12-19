shader_type spatial;
uniform sampler2D slag : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D iron : source_color,repeat_enable,filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform float metal;
varying vec3 world;
float hash(vec2 p) {return fract(sin(dot(mod(p,512.),vec2(36.75,19.13)))*5387.4);}
float noise(vec2 p) {
	vec2 i=floor(p),u=fract(p);
	u=u*u*(3.-2.*u);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),u.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),u.x),u.y);
}
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 p=floor(world.xz*82.)/82.;
	float grain=hash(p*82.);
	float dust=noise(p*2.7)+.4*noise(p*10.)+.27*noise(p*23.)+grain*.29;
	float stains=noise(p*.54)+noise(p*.23)*.46;
	vec2 k=p*vec2(.47,.92);
	k.x+=floor(k.y)*.5;
	vec2 seam=.5-abs(fract(k)-.5);
	float gap=min(seam.x*1.9,seam.y)*1.5+.042*(dust-1.);
	float wear=hash(floor(k));
	vec3 oxide=texture(iron,p*.24).rgb;
	vec3 ash=texture(slag,mat2(vec2(.234,.38),vec2(-.38,.234))*p).rgb;
	float base=.10+.3*dust+.27*stains+.11*wear;
	vec3 albedo=mix(vec3(base)*(.19+.5*smoothstep(.001,.019,gap)+.17*(1.-smoothstep(.014,.059,gap))),oxide*1.5+.12,metal);
	ALBEDO=tint*(albedo*(.6+dust*.38)+ash*.14+vec3(.055,.027,.014)*smoothstep(.53,.82,grain*stains))*(.66+stains*.46);
	ROUGHNESS=.88-.23*stains;
	METALLIC=.139+metal*.24;
	SPECULAR=.32;
}
