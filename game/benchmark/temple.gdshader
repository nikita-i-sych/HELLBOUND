shader_type spatial;
render_mode cull_disabled,specular_disabled;
uniform sampler2D ink : source_color,filter_linear_mipmap_anisotropic;
uniform vec4 dye : source_color = vec4(1.);
uniform float metal=0.;
uniform float fire=0.;
uniform float ground=0.;
uniform int paving=0;
uniform float intensity=1.;
varying vec3 world;

void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 if(!FRONT_FACING){NORMAL=-NORMAL;}
 vec2 stone_uv=UV;
 if(paving>0){
   // Fold just the flagstone quadrants, preserving the original brush scale.
   vec2 slabs=abs(fract(UV*1.42+.5)-.5)*.81;
   if(paving==1) stone_uv=vec2(slabs.x,UV.y);
   if(paving==2) stone_uv=slabs;
   if(paving==3) stone_uv=vec2(UV.x,slabs.y);
 }
 vec3 paint=texture(ink,stone_uv).rgb*dye.rgb*intensity;
 float pool=1.-smoothstep(3.,12.,length(world.xz-vec2(-.5,0.)));
 vec3 bounce=vec3(0.);
 if(ground>.5){
   // Long diagonals of light across the paving, interrupted by rough paint.
   vec2 stage=vec2(world.x-world.z,world.z+world.x)*.70710678;
   float brush=texture(ink,UV*1.7+.23).g-.17;
   float a=stage.y+stage.x*.32+brush*.59;
   float light=(1.-smoothstep(2.6,4.2,abs(a)))*.32+.25*(1.-smoothstep(1.7,1.86,abs(a)));
   light+=.17*(1.-smoothstep(.19,.28,abs(a-2.31)));
   float soot=dot(paint,vec3(.31,.53,.16));
   paint=mix(paint,vec3(.68,1.24,.71)*soot,.59-.28*pool-.18*light);
   float sulfur=1.-smoothstep(.68,3.8,length(stage-vec2(3.43,1.24))+brush*.31);
   vec3 tint=mix(vec3(.64,.86,1.18),vec3(1.,1.05,.82),light+pool*.34);
   paint*=tint*(.68+light*.61);
   bounce=paint*(vec3(.15,.43,.09)*light+vec3(1.5,1.09,.22)*sulfur);
   bounce+=vec3(.13,.113,.013)*sulfur*sulfur*(.49+soot);
 }
 ALBEDO=paint*mix(1.,.34+.66*pool,ground);
 EMISSION=ALBEDO*(vec3(.25,.189,.24)+fire)+bounce;
}
void light(){
 float key=dot(NORMAL,LIGHT);
 float value=.06+.24*smoothstep(-.1,-.03,key)+.43*smoothstep(.27,.34,key)+.48*smoothstep(.69,.73,key);
 float halfdot=dot(NORMAL,normalize(LIGHT+VIEW));
 float glint=smoothstep(.84,.87,halfdot)*.09+smoothstep(.96,.97,halfdot)*.32;
 DIFFUSE_LIGHT+=(ALBEDO*value+vec3(1.,.70,.31)*metal*glint)*ATTENUATION*LIGHT_COLOR/PI;
}
