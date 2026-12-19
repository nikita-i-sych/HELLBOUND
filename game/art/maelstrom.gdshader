shader_type spatial;
render_mode cull_disabled, unshaded, blend_add, depth_draw_never;
uniform sampler2D ink : repeat_enable;
uniform vec3 tint : source_color;
uniform float charge;
uniform vec4 spans[6];
uniform int count;
uniform bool terraces;
varying vec2 world;
void vertex(){
	vec4 pos=MODEL_MATRIX*vec4(VERTEX,1.);
	world=pos.xz;
	if(terraces){
		float h=clamp((abs(pos.x)-6.)*.5,0.,2.);
		VERTEX.y=h-MODEL_MATRIX[3].y+.146;
	}
}
uniform int style;
void fragment(){
	bool on_floor=false;
	for(int i=0;i<count;i++){
		if(all(greaterThanEqual(world,spans[i].xy)) && all(lessThanEqual(world,spans[i].zw))) on_floor=true;
	}
	if(!on_floor) discard;
	vec2 p=(UV-.5)*2.;
	float r=length(p);
	float a=atan(p.y,p.x);
	float t=TIME;
	float f=texture(ink,p*.89+vec2(.17,.22)*t).r;
	float g=texture(ink,p*1.52-vec2(.32,.08)*t).b;
	float grain=.4*f+.6*g;
	float edge=1.-smoothstep(.72,1.,r);
	float v=0.;
	if (style==0){
		float arm=sin(a*4.+t*7.+r*14.+2.*grain);
		float w=sin(a*8.+t*10.+r*29.+3.*g);
		float core=pow(1.-clamp(r,0.,1.),5.);
		v=(pow(arm*.5+.5,4.)+pow(w*.5+.5,9.)*.6)*edge*grain*.61+core*.71+edge*.053;
	}else if(style==1){
		float ring=1.-smoothstep(.012,.065,abs(r-.929+.019*g));
		float burn=pow(max(0.,1.-abs(r-charge)),9.);
		v=grain*(burn*.85+ring*.82+edge*.28)+.28*edge*pow(1.-charge,3.);
	}else{
		v=grain*grain*edge*(1.+.26*sin(a*12.+t*5.+r*7.));
	}
	ALBEDO=tint*(1.4+max(v-.65,0.)*4.);
	ALPHA=style==1 ? min(.78,v*.68) : min(1.,v);
}
