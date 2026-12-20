shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D ink : source_color, filter_linear_mipmap_anisotropic;
uniform float metal=0.0;
uniform float intensity=1.0;
uniform bool sorcerer=false;
uniform float scorch=0.;
uniform vec3 edge : source_color = vec3(1.,.67,.26);

void fragment(){
 vec3 paint = texture(ink,UV).rgb*intensity;
 if(!FRONT_FACING){ NORMAL=-NORMAL; }
 float silhouette = 1.-clamp(dot(NORMAL,VIEW),0.,1.);
 vec3 light_side=normalize(vec3(-.72,.64,-.4));
 float rim=smoothstep(.71,.74,silhouette+.14*dot(NORMAL,light_side))*smoothstep(-.05,.48,dot(NORMAL,light_side));
 ALBEDO=mix(paint,vec3(.002,.0005,.001),scorch);
 EMISSION=paint*vec3(.23,.18,.35)+edge*rim*(.115+.54*metal);
 float cold=smoothstep(.65,.72,silhouette)*smoothstep(.15,.55,dot(NORMAL,normalize(vec3(.79,.33,.13))));
 EMISSION+=vec3(.073,.123,.27)*cold*(.68+metal);
 EMISSION=mix(EMISSION,vec3(.021,.002,.001)+vec3(1.,.092,.003)*step(.76,silhouette),scorch);
 if(sorcerer && UV.x>.75 && UV.y<.25){
   EMISSION+=vec3(2.5,1.1,.22)*paint;
 }
}
void light(){
 float key=dot(NORMAL,LIGHT)*.5+.5;
 float value=.06+.23*smoothstep(.29,.32,key)+.50*smoothstep(.55,.58,key)+.72*smoothstep(.82,.845,key);
 float glint=dot(NORMAL,normalize(LIGHT+VIEW));
 float shine=smoothstep(.87,.884,glint)*.15+smoothstep(.964,.973,glint)*.69;
 DIFFUSE_LIGHT+=(ALBEDO*value+metal*vec3(1.,.82,.57)*shine*(1.-scorch))*ATTENUATION*LIGHT_COLOR/PI;
}
