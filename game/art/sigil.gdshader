shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform int shape;
uniform float charge;
uniform float sector;
uniform bool terraces;
uniform vec4 spans[6];
uniform int count;
uniform sampler2D brush : repeat_enable;
varying vec2 world;

void vertex() {
	vec4 p=MODEL_MATRIX*vec4(VERTEX,1.);
	world=p.xz;
	float h=terraces?clamp((abs(p.x)-6.)*.5,0.,2.):0.;
	VERTEX.y=h-MODEL_MATRIX[3].y+(shape<2?.114:.069);
}
void fragment() {
	bool valid=false;
	for(int i=0;i<count;i++){
		if(all(greaterThanEqual(world,spans[i].xy)) && all(lessThanEqual(world,spans[i].zw))) valid=true;
	}
	if(!valid) discard;
	vec2 p=UV*2.-1.;
	float d=length(p);
	float a=atan(p.y,p.x+.00001);
	float ink=texture(brush,world*.33).r;
	vec2 q=abs(p);
	float line=abs(d-.68);
	if(shape<2){
		float spoke=min(q.x,q.y);
		float cut=max(q.x,q.y);
		float fang=abs(spoke-.45*abs(cut-.47));
		float diamond=abs(q.x+q.y-.98);
		float mark=min(min(max(fang,abs(cut-.63)-.17),max(line,.19-spoke)),min(d*.58,max(diamond,spoke-.17)));
		vec3 hue=shape==1?vec3(3.2,.035,.01):vec3(1.3,1.,.52);
		ALBEDO=mix(vec3(.015,.002,.006),hue,1.-smoothstep(.031,.054,mark));
		ALPHA=1.-smoothstep(.064,.094,mark);
	}else{
		bool lane=shape==3;
		bool fan=shape==4;
		vec2 uv=vec2(p.x,UV.y);
		float travel=lane?uv.y:d;
		float dist=lane?max(q.x,abs(p.y)):d;
		if(fan) dist=max(d,abs(a)/sector);
		dist+=.046*(ink-.48)+.011*sin(a*29.);
		if(dist>1.) discard;
		float rim=smoothstep(.90,.97,dist);
		float etch=1.-smoothstep(.012,.029,abs(dist-.846));
		float glyph=step(.73,dist)*step(.89,sin((lane?p.y*4.:a)*18.))*step(dist,.94);
		float reach=1.-smoothstep(charge,charge+.045,travel);
		float flash=smoothstep(.76,1.,charge)*(.58+.42*cos(charge*37.));
		vec3 hue=fan||shape==5?vec3(1.1,.058,.34):vec3(1.45,.122,.009);
		ALBEDO=mix(hue*(.41+ink*.51+flash),vec3(1.8,.72,.22),max(rim,etch+glyph)*.84);
		ALPHA=clamp(.15+reach*.26+rim*.88+.32*etch+glyph*.6+flash*.2,.0,.96);
	}
}
