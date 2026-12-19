shader_type spatial;
render_mode cull_disabled,depth_draw_never;
float hash(vec2 p){return fract(sin(dot(p,vec2(33.37,73.1)))*2223.8746);}
void fragment(){
	vec2 p=floor(UV*144.)/144.-.5;
	vec2 v=p*vec2(2.2,2.);
	float grain=hash(floor(p*126.));
	float wet=hash(floor(p*24.))*.3+hash(floor(p*10.))*.23+grain*.14;
	float d=length(v)+.15*sin(11.*p.x+3.)+.09*cos(23.*p.y)+.07*sin(8.*p.y);
	float ink=1.-smoothstep(.75,1.,d+wet);
	vec2 cells=v*14.;
	float speck=length(fract(cells)-.5);
	ink=max(ink,step(speck,hash(floor(cells))*.52-.19*grain)*step(.82,hash(floor(cells)*2.)));
	ALBEDO=vec3(.028,.0001,.0001)*(.35+grain);
	ALPHA=ink*(1.-smoothstep(.63,1.15,d))*.99;
	ROUGHNESS=.43;
}
