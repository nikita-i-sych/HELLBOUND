extends Node3D
# A clock-driven flipbook of illustrated strokes. Every mesh lives in world
# space, including the ribbon, whose start point is the animated staff socket.
const PAPER = preload("splat.gdshader")
const SHEET = preload("Bursts.png")
const THROW = 1.095
const HIT = 1.219
const HOT = Vector3(3.2,2.1,1.3)
const AETHER = Vector3(2.15,1.5,2.8)
var planes={}
var traces={}
var camera:Camera3D
var impact:OmniLight3D
var charge:OmniLight3D
var target:Vector3
var floor_y=0.

func ink(index,tint,layer):
	var mat=ShaderMaterial.new()
	mat.shader=PAPER
	mat.set_shader_parameter("sheet",SHEET)
	mat.set_shader_parameter("cell",index)
	mat.set_shader_parameter("hue",tint)
	mat.render_priority=layer
	return mat

func sheet(key,index,tint=Vector3.ONE,order=12):
	var m=MeshInstance3D.new()
	var quad=QuadMesh.new()
	quad.size=Vector2.ONE
	m.mesh=quad
	m.material_override=ink(index,tint,order)
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	planes[key]=m

func build(cam,point,flare,spark):
	camera=cam
	target=point
	impact=flare
	charge=spark
	sheet("flare",4,AETHER,26)
	sheet("swoop",3,Vector3(1.,.58,1.9),22)
	sheet("wave",8,HOT,4)
	sheet("split",0,HOT,17)
	sheet("blast",1,HOT,19)
	sheet("embers",2,HOT,21)
	sheet("back",2,Vector3(2.,1.,.7),15)
	sheet("blood",7,Vector3(.51,.21,.23),8)
	sheet("cinders",2,Vector3(1.7,.64,.24),16)
	sheet("dirt",7,Vector3(.246,.07,.07),-32)
	for i in 4: sheet("smoke"+str(i),6,Vector3(.17,.13,.16),1)
	for i in 3:
		var strand=MeshInstance3D.new()
		strand.mesh=ImmediateMesh.new()
		strand.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		strand.material_override=ink(5,[AETHER,Vector3(1.,.5,2.),AETHER][i],10+i)
		strand.extra_cull_margin=6.
		add_child(strand)
		traces[i]=strand

func draw_mark(key,p,w,h,angle,alpha,burn=0.,flat=false):
	var panel=planes[key]
	panel.visible=alpha>.009 and minf(absf(w),absf(h))>.001
	if not panel.visible: return
	var axes=camera.global_basis
	if flat: axes=Basis(Vector3.UP,camera.rotation.y)*Basis(Vector3.RIGHT,-PI/2.)
	panel.transform=Transform3D(axes*Basis(Vector3.BACK,angle)*Basis.from_scale(Vector3(w,h,1.)),p)
	panel.material_override.set_shader_parameter("fade",alpha)
	panel.material_override.set_shader_parameter("erosion",burn)

func stroke(n,from,to,age,strength):
	var item=traces[n]
	item.visible=strength>.008
	if not item.visible: return
	var mesh=item.mesh
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var normal=camera.global_basis.z.cross(to-from).normalized()
	var tip=clampf(age/(HIT-THROW),0.,1.)
	var tail=clampf((age-.197)/.162,0.,1.)
	for j in 35:
		var u=j/34.
		var v=lerpf(tail,tip,u)
		var taper=sin(PI*v)
		var center=from.lerp(to,v)
		var curve=sin(v*TAU*(.7+n*.2)+n*2.-age*8.)
		center+=normal*taper*(curve*(.075+.158*n)-.083)
		var spread=[.62,.24,.135][n]*(1.-.33*tail)*(.55+u*.44)
		mesh.surface_set_uv(Vector2(u,.0))
		mesh.surface_add_vertex(center+normal*spread)
		mesh.surface_set_uv(Vector2(u,1.))
		mesh.surface_add_vertex(center-normal*spread)
	mesh.surface_end()
	item.material_override.set_shader_parameter("fade",strength)
	item.material_override.set_shader_parameter("erosion",.4*tail)

func render(t,tip):
	var b=camera.global_basis
	var age=t-THROW
	var dt=t-HIT
	var raise=smoothstep(-.26,-.013,age)
	var magic=raise*(1.-smoothstep(.021,.34,age))
	var reach=smoothstep(-.023,.124,age)
	var energy=1.-smoothstep(.174,.359,age)
	var hit=smoothstep(-.02,.04,dt)
	var after=maxf(0.,dt)
	var center=target+b.z*.42+b.y*.09
	var ground=target
	ground.y=floor_y+.047
	charge.position=tip+b.z*.41
	charge.light_energy=magic*3.2
	impact.light_energy=hit*(1.-smoothstep(.028,.44,dt))*33.
	draw_mark("flare",tip+b.z*.216,.38+1.23*magic,.47+1.41*magic,age*2.7,.69+magic*.31)
	draw_mark("swoop",tip+b.x*.28+b.z*.18,1.48+reach,1.41+reach*.86,-.84+age*3.3,magic*.84*reach,1.-magic)
	for i in 3: stroke(i,tip,center,age,energy*smoothstep(-.008,.03,age))
	var boom=hit*(1.-smoothstep(.081,.261,dt))
	var scale_up=.14+1.04*smoothstep(-.01,.108,dt)
	var w=4.51*scale_up
	var h=(3.15+.66*after)*scale_up
	draw_mark("split",center-b.z*1.26+b.y*(h*.389-.39),w,h,-.14,boom,smoothstep(.094,.37,dt))
	var core=hit*(1.-smoothstep(.049,.163,dt))
	draw_mark("blast",center+b.z*.31,2.63*scale_up,1.46*scale_up,.07,core)
	var radial=hit*(1.-smoothstep(.107,.46,dt))
	var size=1.+5.48*smoothstep(-.01,.365,dt)
	draw_mark("wave",ground,size,size*1.79,-.025,radial*.79,.62*(1.-radial),true)
	var spray=hit*(1.-smoothstep(.142,.53,dt))
	var spread=1.27+after*5.96
	draw_mark("back",center-b.x*spread*.46+b.y*.83,-spread*.98,spread,.23,spray*.72,1.-spray)
	draw_mark("embers",center+b.x*spread*.63+b.y*.63,spread*1.35,spread,-.33,spray,1.-spray)
	draw_mark("cinders",center-b.x*.57-b.y*spread*.32,-spread,-spread*.79,-.56,spray*.8,1.-spray)
	draw_mark("blood",center-b.x*1.04+b.y*.59,-spread,spread,-.4,spray,.45*(1.-spray))
	draw_mark("dirt",ground-b.x*.73,-2.61,2.17,-.41,.84*hit*(1.-smoothstep(.92,1.34,dt)),0.,true)
	for i in 4:
		var smoke=smoothstep(.031+i*.031,.199+i*.04,dt)*(1.-smoothstep(.29,.83+i*.086,dt))
		var pos=center+b.x*(i-1.5)*(.31+after*.994)+b.y*(after*(.95+i*.36)-.41)-b.z*.63
		var vol=.87+.166*i+1.38*after
		draw_mark("smoke"+str(i),pos,vol if i%2 else -vol,vol,i*.29+after*.34,smoke*.45,.29*(1.-smoke))
