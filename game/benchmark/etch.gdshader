shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform sampler2D frame : hint_screen_texture,filter_nearest,repeat_disable;
uniform sampler2D depth : hint_depth_texture,filter_nearest,repeat_disable;
uniform sampler2D normals : hint_normal_roughness_texture,filter_nearest,repeat_disable;
uniform float line_width=1.28;
void vertex(){ POSITION=vec4(VERTEX.xy,1.,1.); }
void fragment(){
 vec2 uv=SCREEN_UV;
 vec2 px=line_width/VIEWPORT_SIZE;
 float d=texture(depth,uv).r;
 vec3 n=texture(normals,uv).xyz*2.-1.;
 float border=0.;
 float fold=0.;
 for(int i=0;i<4;i++){
    vec2 delta= i==0?vec2(px.x,0.):(i==1?vec2(-px.x,0.):(i==2?vec2(0.,px.y):vec2(0.,-px.y)));
    float dz=texture(depth,uv+delta).r-d;
    vec3 other=texture(normals,uv+delta).xyz*2.-1.;
    border=max(border, smoothstep(.00068,.00155,dz));
    fold=max(fold,smoothstep(.35,.92,1.-dot(n,other))*step(0.,dz));
 }
 vec3 ink=vec3(.003,.001,.004);
 vec3 c=texture(frame,uv).rgb;
 ALBEDO=mix(c,ink,max(border*.92,fold*.54));
}