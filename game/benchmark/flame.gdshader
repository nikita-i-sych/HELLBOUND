shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform float phase;
uniform float offset;
void fragment(){
 float t=phase+offset;
 float v=1.-UV.y;
 float u=(UV.x-.5)*2.;
 float x=u+(.07*sin(v*9.-t*3.)+.09*cos(v*5.-t*2.))*v;
 float peak=.62-.58*abs(x)+.138*cos(18.*x+t*2.-v*5.)+.082*sin(9.*x-t*3.+v*6.);
 float h=peak-v;
 float hot=h+sin(x*14.+t*4.)*.093;
 vec3 c=mix(vec3(.98,.047,.003),vec3(2.,.38,.006),step(.105,hot));
 c=mix(c,vec3(3.2,1.66,.14),step(.275,hot));
 c=mix(c,vec3(4.,3.1,1.32),step(.53,hot));
 float alpha=smoothstep(.0,.017,h)*smoothstep(.0,.111,v)*smoothstep(.0,.16,.99-abs(u));
 float ash=fract(v*1.72-phase/6.283185*2.-offset);
 float ember=1.-smoothstep(.006,.026,length(vec2(abs(u)-.48-.32*cos(v*3.+t*2.),(ash-.44)*.67)));
 ALBEDO=c;
 ALPHA=max(alpha,ember*(1.-v));
}