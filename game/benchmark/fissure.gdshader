shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D rock : source_color,filter_linear_mipmap;
uniform float time;
varying vec3 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 p=UV*7.;
 p+=.045*vec2(sin(p.y*8.+time),cos(p.x*11.+time));
 vec3 base=texture(rock,fract(p)*.485+.009).rgb;
 float q=texture(rock,fract(p*.63+sin(time)*.008)*.479+.011).g;
 float glow=1.-smoothstep(.004,.086,base.r+q*.5);
 vec3 heat=mix(vec3(.053,.003,.001),vec3(.76,.042,.001),glow)+vec3(1.,.31,.003)*step(.89,glow);
 float rim=max(abs(pos.x),abs(pos.z-2.27));
 float ditch=1.-smoothstep(10.,15.2,rim+base.r*.64);
 ALBEDO=mix(vec3(.013,.005,.004),heat,ditch*ditch);
}