shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D sheet : source_color,filter_linear_mipmap;
uniform int cell = 0;
uniform float fade=1.;
uniform vec3 hue=vec3(1.);
uniform float erosion=0.;
uniform bool monochrome=false;
void fragment(){
 vec2 uv=(vec2(float(cell%3),float(cell/3))+.008+UV*.984)/3.;
 vec3 mark=texture(sheet,uv).rgb;
 float v=max(max(mark.r,mark.g),mark.b);
 float a=smoothstep(.009,.17,v)*smoothstep(erosion-.065,erosion+.005,v);
 if(a<.009){discard;}
 if(monochrome){mark=vec3(v)*mix(vec3(1.,.51,.19),vec3(1.),smoothstep(.24,1.,mark.g));}
 ALBEDO=mark*hue;
 ALPHA=clamp(fade*a,0.,1.);
}
