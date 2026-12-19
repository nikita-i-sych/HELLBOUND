shader_type canvas_item;
uniform sampler2D frame : hint_screen_texture,filter_linear,repeat_disable;
// The supplied swatches are in display space. Keep the high-value cores of
// the spell and flames separate from the tint on stone and oxidized metal.
const vec3 SHADOW=vec3(16.,11.,9.)/255.;
const vec3 STONE=vec3(57.,35.,27.)/255.;
const vec3 METAL=vec3(120.,80.,58.)/255.;
const vec3 BLOOD=vec3(140.,25.,19.)/255.;
const vec3 HEAT=vec3(240.,82.,8.)/255.;
const vec3 OCHRE=vec3(216.,163.,75.)/255.;
const vec3 TOXIN=vec3(89.,96.,57.)/255.;
const vec3 MAGIC=vec3(172.,56.,218.)/255.;
void fragment(){
 vec2 p=SCREEN_UV-.5;
 vec3 c=texture(frame,SCREEN_UV).rgb;
 float v=dot(c,vec3(.27,.63,.1));
 float shade=1.-smoothstep(.0,.46,v);
 vec3 mineral=mix(STONE,METAL,smoothstep(.12,.47,v));
 mineral=mix(mineral,TOXIN,smoothstep(.84,1.13,c.g/max(.001,c.r)));
 vec3 surface=mix(mineral,OCHRE,smoothstep(.44,.8,v));
 surface=mix(surface,mix(BLOOD,HEAT,smoothstep(.38,.84,c.r)),smoothstep(.2,.48,c.r-c.g));
 surface=mix(surface,MAGIC,smoothstep(.01,.37,c.b-c.g));
 c=mix(c,surface,.137*smoothstep(.055,.28,v)*(1.-smoothstep(.61,.86,v)));
 c*=mix(vec3(.78,.89,.98),vec3(1.05,1.,.96),smoothstep(.07,.69,v));
 c=(c-.28)*1.047+.28+SHADOW*.39*shade;
 c*=1.-.49*smoothstep(.142,.456,dot(p,p));
 COLOR=vec4(max(c,SHADOW*.51),1.);
}