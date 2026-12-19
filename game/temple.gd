extends "res://models.gd"
const PANEL=preload("res://art/panel.png")
const FIRE=preload("res://art/embers.gdshader")
const PETROL="2e2929"
const CAST="766965"
var room
var torches=[]
var doors=[]
var points=[]
var light
var flame_tint
var oxidized
var shadow_iron
var plate
var cut
var edging
var vent
var wood
var trim
var mineral
var scaffold
var ember
var flame_rng=RandomNumberGenerator.new()

func metal(color,roughness=.81,metallic=.18,repeat_size=0.0,tex=PANEL):
	var m=StandardMaterial3D.new()
	m.albedo_texture=tex
	m.albedo_color=Color(color)
	m.metallic=metallic
	m.roughness=roughness
	if repeat_size==0: m.uv1_scale=Vector3(3,2,1)
	if repeat_size>0:
		m.uv1_triplanar=true
		m.uv1_world_triplanar=true
		m.uv1_scale=Vector3.ONE/repeat_size
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	return m

func prepare():
	oxidized=metal("998582",.75,.34,1.45)
	shadow_iron=metal("494042",.81,.22,1.1)
	plate=metal("917c72")
	cut=metal("afa4a0",.64,.42,2.52)
	edging=metal("d4bba3",.54,.48,1.5)
	vent=metal("37363a",.66,.35)
	wood=metal("8d6655",.95,.05,.81)
	trim=metal("8e7873",.78,.24)
	mineral=metal("84706a",.94,.04,3.8,STONE)
	ember=material("!ffbd40")

func lighting(cam):
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("09060b")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b89caa")
	env.ambient_light_energy=.124
	env.ambient_light_sky_contribution=0
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=.87
	env.ssao_enabled=true
	env.ssao_radius=1.36
	env.ssao_intensity=3.0
	env.ssao_light_affect=.83
	env.glow_enabled=true
	env.glow_intensity=.42
	env.glow_strength=.86
	env.glow_bloom=.018
	env.glow_hdr_threshold=1.3
	env.volumetric_fog_enabled=true
	env.volumetric_fog_density=.00085
	env.volumetric_fog_albedo=Color("b7a09c")
	env.volumetric_fog_length=39
	env.volumetric_fog_ambient_inject=.14
	cam.environment=env
	light=DirectionalLight3D.new()
	add_child(light)
	light.rotation_degrees=Vector3(-54,-66,0)
	light.shadow_enabled=true
	light.directional_shadow_max_distance=34
	light.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	light.shadow_bias=.028
	light.shadow_blur=.7
	light.shadow_normal_bias=.34
	light.light_energy=1.32
	light.light_color=Color("ecc7b1")
	light.light_volumetric_fog_energy=.04
	var rim=DirectionalLight3D.new()
	add_child(rim)
	rim.rotation_degrees=Vector3(-37,142,0)
	rim.light_energy=.29
	rim.light_color=Color("b29bb2")
	rim.light_volumetric_fog_energy=0.0
	rim.shadow_enabled=false
	rim.directional_shadow_max_distance=43

func lamp(pos,tint,r,energy,shadow=true):
	var bulb=OmniLight3D.new()
	room.add_child(bulb)
	bulb.position=pos
	bulb.light_color=Color(tint)
	bulb.omni_range=r
	bulb.omni_attenuation=1.46
	bulb.light_energy=energy
	bulb.shadow_enabled=shadow
	bulb.shadow_bias=.028
	bulb.shadow_normal_bias=.7
	bulb.light_size=.19
	bulb.light_volumetric_fog_energy=.25
	return bulb

func torch(pos):
	var base=pivot(room,pos)
	cone(base,Vector3(0,.15,0),Vector3(.92,.34,.92),shadow_iron,.52)
	cone(base,Vector3(0,.66,0),Vector3(.33,1.12,.33),oxidized,1,.85)
	cone(base,Vector3(0,1.04,0),Vector3(1.13,.53,1.13),shadow_iron,1,.4,9)
	cone(base,Vector3(0,1.29,0),Vector3(1.15,.095,1.15),cut,1,.93,9)
	cone(base,Vector3(0,1.345,0),Vector3(.96,.04,.96),ember,1,1,9)
	var fire=pivot(base,Vector3(0,1.83,0))
	for k in [-1,1]:
		stick(base,Vector3(.32*k,.78,0),Vector3(.56*k,1.38,0),.108,shadow_iron)
		stick(base,Vector3(.56*k,1.38,0),Vector3(.63*k,1.74,0),.064,shadow_iron)
	cone(base,Vector3(0,2.85,0),Vector3(1.05,.49,1.05),shadow_iron,.15,1,7)
	chain(base,Vector3(0,4.07,0),8)
	stick(base,Vector3(0,4.05,0),Vector3(2.5*sign(pos.x),6.18,0),.136,oxidized)
	for j in 3:
		var obj=MeshInstance3D.new()
		fire.add_child(obj)
		obj.mesh=QuadMesh.new()
		obj.mesh.size=Vector2(1.21,1.72)
		obj.rotation=Vector3(-.59,.26*(j-1),0)
		obj.position=Vector3((j-1)*.113,0,0)
		var shader=ShaderMaterial.new()
		shader.shader=FIRE
		shader.set_shader_parameter("phase",flame_rng.randf()*31)
		shader.set_shader_parameter("flame",Color(flame_tint))
		obj.material_override=shader
		obj.cast_shadow=0
	torches.append(fire)
	points.append(lamp(pos+Vector3(0,1.74,-.08),flame_tint,5.75,10.8))

func pipe(root,a,b,r,c,cuffs=3):
	var v=b-a
	var center=pivot(root,(a+b)*.5)
	center.quaternion=Quaternion(Vector3.UP,v.normalized())
	cone(center,Vector3.ZERO,Vector3(r*2,v.length(),r*2),c,1,1,10)
	for j in cuffs:
		var y=v.length()*((j+.18)/(cuffs-.64)-.5)
		cone(center,Vector3(0,y,0),Vector3(r*2.37,.11,r*2.37),edging,1,1,10)
		cone(center,Vector3(0,y-.067,0),Vector3(r*2.4,.046,r*2.4),shadow_iron,1,1,10)

func pier(root,pos,h,w):
	var b=pivot(root,pos)
	box(b,Vector3(0,h*.5,0),Vector3(w,h,w),oxidized)
	for y in [.16,.38,h-.22]:
		box(b,Vector3(0,y,0),Vector3(w*1.41,.2,w*1.41),cut)
		box(b,Vector3(0,y+.115,0),Vector3(w*1.32,.049,w*1.32),edging)
	for side in [-1,1]:
		box(b,Vector3(w*.4*side,h*.5,w*.51),Vector3(.12,h,.13),trim)
	box(b,Vector3(0,h*.5,w*.52),Vector3(w*.56,h-.98,.075),shadow_iron)
	box(b,Vector3(0,h*.5,w*.57),Vector3(w*.4,h-1.09,.055),plate)

func grate(root,pos,w,h):
	var b=pivot(root,pos)
	box(b,Vector3.ZERO,Vector3(w+.13,h+.13,.14),cut)
	box(b,Vector3(0,0,.086),Vector3(w,h,.09),vent)
	for j in int(h/.158):
		box(b,Vector3(0,-h/2+.1+j*.158,.14),Vector3(w,.061,.118),oxidized,Vector3(.53,0,0))
	for side in [-1,1]:
		box(b,Vector3(side*w*.44,0,.17),Vector3(.06,h,.048),edging)

func chain(root,origin,len_links):
	for j in len_links:
		var n=ring(root,origin-Vector3.UP*.153*j,.128,shadow_iron)
		n.rotation=Vector3(PI/2,j*PI/2,0)
		n.scale=Vector3(.172,.69,.27)

func gate(root,d,exists):
	var tall=4.5 if d!=2 else .3
	if d!=2:
		for side in [-1,1]:
			for j in 4:
				box(root,Vector3(side*(1.29+j*.165),tall*.5,.1+j*.082),Vector3(.162,tall,.29),[shadow_iron,cut,edging,oxidized][j])
			pier(root,Vector3(2.15*side,0,.18),5.2,.56)
			pipe(root,Vector3(side*2.58,0,.2),Vector3(side*2.58,5.22,.2),.135,oxidized,5)
		box(root,Vector3(0,3.68,0),Vector3(3.76,.4,.7),cut)
		for y in [3.4,3.93]: box(root,Vector3(0,y,.16),Vector3(3.2,.085,.42),edging)
	box(root,Vector3(0,.047,.03),Vector3(2.74,.094,.59),cut)
	var door=pivot(root)
	box(door,Vector3(0,tall*.5,-.21),Vector3(2.63,tall,.34),trim)
	if d!=2:
		box(door,Vector3(0,1.79,-.025),Vector3(2.25,3.41,.13),shadow_iron)
		box(door,Vector3(0,1.75,.064),Vector3(2.04,3.25,.1),plate)
		for side in [-1,1]:
			box(door,Vector3(side*.93,1.77,.154),Vector3(.147,3,.083),oxidized)
			for j in 7:
				box(door,Vector3(side*.924,.45+j*.423,.201),Vector3(.072,.072,.062),edging,Vector3(0,0,.77))
			for j in 3:
				box(door,Vector3(side*.65,1.46+j*.24,.15),Vector3(.64,.063,.071),shadow_iron,Vector3(0,0,.51*side))
		for y in [.53,2.10]:
			box(door,Vector3(0,y,.175),Vector3(1.0,.22,.11),shadow_iron)
			box(door,Vector3(0,y,.241),Vector3(.71,.056,.03),"!c5a824" if d==0 or exists else oxidized)
	box(root,Vector3(0,tall*.5,-.76),Vector3(2.8,tall,.12),"080609")
	if exists:
		var led=box(root,Vector3(0,.101,.23),Vector3(1.54,.019,.055),cut)
		doors.append([door,led,d])

func monument(x,z=-5.62):
	var plinth=pivot(room,Vector3(x,.26,z))
	for j in 3:
		box(plinth,Vector3(0,.105+j*.166,0),Vector3(1.58-.135*j,.17,1.41-.134*j),[cut,shadow_iron,mineral][j])
	var fig=actor(plinth,0)
	fig.node.rotation.y=-sign(x)*.68
	fig.node.position.y=.48
	fig.node.scale=Vector3.ONE*.89
	for m in fig.body.find_children("*","MeshInstance3D",true,false): m.material_override=mineral
	rotate_bone(fig,"Head",Vector3(.36,0,0))
	rotate_bone(fig,"Spine",Vector3(.15,0,.03))
	rotate_bone(fig,"Arm_L",Vector3(-.38,.68,.67))
	rotate_bone(fig,"Grip_L",Vector3(1.45,0,0))
	rotate_bone(fig,"Arm_R",Vector3(-.55,-.16,-.71))
	lamp(Vector3(x*.86,2.16,z+.78),flame_tint,3.2,12.25)

func crate(v):
	var root=pivot(room,v)
	root.rotation.y=flame_rng.randf_range(-.3,.3)
	box(root,Vector3(0,.54,0),Vector3(1.1,1.08,1.1),wood)
	for side in [-1,1]:
		for j in 2:
			var cross=pivot(root)
			cross.rotation.y=PI/2*j
			box(cross,Vector3(.47*side,.56,0),Vector3(.15,1.16,1.21),oxidized)
			box(cross,Vector3(0,.54+.465*side,.559),Vector3(1.1,.145,.12),wood)
			box(cross,Vector3(.45*side,.56,.64),Vector3(.03,1.09,.06),shadow_iron)

func keg(pos):
	var root=pivot(room,pos)
	for j in 2:
		cone(root,Vector3(0,.31+.57*j,0),Vector3(.97,.57,.97),wood,1 if j==0 else .87,.87 if j==0 else 1,12)
	for y in [.11,.43,.75,1.085]:
		var d=1.0-abs(y-.6)*.24
		cone(root,Vector3(0,y,0),Vector3(d,.099,d),shadow_iron,1,1,12)
	for i in 12:
		var a=i*TAU/12
		for j in 2:
			var p=Vector3(sin(a),0,cos(a))
			stick(root,Vector3.UP*.6+p*.481,Vector3.UP*(.023+j*1.15)+p*.42,.022,shadow_iron)
	for j in range(-2,3):
		box(root,Vector3(j*.149,1.181,0),Vector3(.013,.012,.76-.09*abs(j)),shadow_iron)


func foundation(index):
	flame_tint=["ff5a14","519cde","ff3143"][index]
	box(room,Vector3(0,-.17,0),Vector3(26,.29,19),shadow_iron)
	var tones=["ab8b8b","9aa9c3","b697aa"]
	var floor_mat=metal(tones[index],.92,.17)
	detail_floor()
	for i in range(-3,4):
		for j in range(-2,3):
			var x=i*3.58
			var z=j*3.34
			box(room,Vector3(x,-.061,z),Vector3(3.564,.12,3.326),floor_mat,Vector3(0,(i+j)%2*PI,0))
			if (abs(i)==1 and j==0) or (i==0 and j==1):
				box(room,Vector3(x,-.046,z),Vector3(2.73,.1,2.54),trim)
	for side in [-1,1]:
		for i in 3:
			box(room,Vector3(3.94*side,.043+i*.09,-5.95-i*.145),Vector3(5.21-i*.26,.087,2.52-i*.29),[oxidized,shadow_iron,plate][i])
		monument(side*3.26)
		for j in 3:
			pipe(room,Vector3(side*(4.22+j*.31),.25,-6.03),Vector3(side*(4.22+j*.31),5.5,-6.03),.123,oxidized)
		var flank=pivot(room,Vector3(side*7.7,0,-4.75))
		flank.rotation.y=-side*.64
		box(flank,Vector3(0,2.82,-.26),Vector3(5.4,5.64,.77),oxidized)
		for j in range(-1,2):
			box(flank,Vector3(1.76*j,2.64,.12),Vector3(1.64,4.84,.2),trim)
			pier(flank,Vector3(1.76*j+.79,0,.24),5.44,.34)
			grate(flank,Vector3(1.76*j,1.56,.25),1.01,1.94)
		for y in [.25,.61,3.4,3.75]:
			pipe(flank,Vector3(-2.51,y,.45),Vector3(2.51,y,.45),.123,cut,5)
		chain(flank,Vector3(side*1.05,4.02,.68),20)
		torch(Vector3(side*6.82,0,.49+side*(-.67)))
		for pos in [Vector3(side*8.98,0,4.54),Vector3(side*5.5,0,-4.05)]:
			if side>0: crate(pos)
			else: keg(pos)
		keg(Vector3(side*6.44,0,5.17))
		lamp(Vector3(side*6.4,1.5,5.56),flame_tint,4.8,3.6,false)
	for i in range(2): keg(Vector3(-4.42+i*.73,0,2.44+i*.79))
	lamp(Vector3(-4.4,4.7,2.87),"ff8755",8.0,1.85)
	lamp(Vector3(3.7,4.32,-1.7),"ffb386",8.5,1.15)


func detail_floor():
	var sm=ShaderMaterial.new()
	sm.shader=preload("res://art/stain.gdshader")
	for pos in [Vector3(-4.42,.012,-.12),Vector3(-.84,.012,2.52),Vector3(3.92,.012,-2.85),Vector3(5.1,.012,-1.27),Vector3(-3.4,.013,.21),Vector3(-.49,.014,-3.3)]:
		var obj=MeshInstance3D.new()
		obj.mesh=PlaneMesh.new()
		obj.mesh.size=Vector2(flame_rng.randf_range(1.48,2.61),flame_rng.randf_range(.85,1.56))
		room.add_child(obj)
		obj.position=pos
		obj.rotation.y=flame_rng.randf_range(-.67,.67)
		obj.cast_shadow=0
		obj.material_override=sm
	for i in [-1,1]:
		var mechanism=pivot(room,Vector3(i*5.31,.0,-3.35))
		mechanism.rotation.x=-PI/2
		for j in 17:
			box(mechanism,Vector3((j-8)*.16,0,.01),Vector3(.118,.49,.024),shadow_iron)
		for j in [-1,1]: box(mechanism,Vector3(0,j*.252,.01),Vector3(2.72,.046,.039),cut)
		lamp(Vector3(i*7.27,1.47,-2.62),flame_tint,5.62,6.1)
