shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float dark=.72;
void fragment(){
 vec2 p=2.*(UV-.5);
 float d=length(p)+.019*sin(p.x*21.+5.)+.014*sin(p.y*28.);
 ALBEDO=vec3(.007,.001,.004);
 ALPHA=(1.-smoothstep(.48,1.,d))*(.74+.26*step(d,.66))*dark;
}