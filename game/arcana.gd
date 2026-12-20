extends Node3D
# Client-only effects. Combat authority is always Run, including during replays.
const VIOLET=Color("c052ff")
const BLUE=Color("847bff")
const PALE=Color("ffd6fb")
var arena
var film
var strokes=ImmediateMesh.new()
var ink=ShaderMaterial.new()
var nodes={}
var alive={}
var trails={}
var tips={}
var origins={}
var ghosts={}
var viewed={}
var scars=[]
var lens=PackedVector4Array()
var time=0.
var previous=-1
var vertices=false
var dust
var stamp
var camera_dir
var random=RandomNumberGenerator.new()

func _ready():
	random.seed=59
	var lines=MeshInstance3D.new()
	lines.mesh=strokes
	ink.shader=preload("res://art/ribbon.gdshader")
	lines.cast_shadow=0
	lines.extra_cull_margin=28.
	add_child(lines)
	dust=BoxMesh.new()
	dust.size=Vector3(.028,.026,.097)
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo=true
	mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	dust.material=mat
	var grad=Gradient.new()
	grad.offsets=PackedFloat32Array([0.,.31,.43,.64,1.])
	grad.colors=PackedColorArray([Color("190e1fee"),Color("20101dea"),Color("4a1c42a3"),Color("250d2292"),Color("10082200")])
	stamp=GradientTexture2D.new()
	stamp.gradient=grad
	stamp.fill=GradientTexture2D.FILL_RADIAL
	stamp.fill_from=Vector2(.5,.5)
	stamp.fill_to=Vector2(1.,.5)

func ground(v,y=0.):
	return arena.xyz(v,y)

func lens_at(at,r,force):
	if lens.size()>=6: return
	var v=arena.cam.unproject_position(at)/get_viewport().get_visible_rect().size
	lens.append(Vector4(v.x,v.y,r/arena.cam.size,force))

func light(key,pos,color,power,r):
	alive[key]=true
	if not nodes.has(key):
		var bulb=OmniLight3D.new()
		bulb.light_volumetric_fog_energy=.3
		bulb.omni_attenuation=1.36
		add_child(bulb)
		nodes[key]=bulb
	var lamp=nodes[key]
	lamp.position=pos
	lamp.light_color=color
	lamp.light_energy=power
	lamp.omni_range=r

func trail(path,width,color,alpha=1.,taper=true):
	if alpha<=0 or path.size()<2: return
	if not vertices:
		vertices=true
		strokes.surface_begin(Mesh.PRIMITIVE_TRIANGLES,ink)
	var last=[]
	var uv=[Vector2(),Vector2()]
	for i in path.size():
		var t=float(i)/(path.size()-1)
		var dir=path[mini(path.size()-1,i+1)]-path[maxi(i-1,0)]
		var normal=dir.cross(camera_dir).normalized()
		var thick=width*(.015+.985*pow(t,.74) if taper else 1.)
		var current=[path[i]-normal*thick,path[i]+normal*thick]
		var uv2=[Vector2(t,0),Vector2(t,1)]
		if i>0:
			for n in [0,1,2,2,1,3]:
				strokes.surface_set_color(Color(color,alpha))
				strokes.surface_set_uv(uv[n] if n<2 else uv2[n-2])
				strokes.surface_add_vertex(last[n] if n<2 else current[n-2])
		last=current
		uv=uv2

func shards(pos,n,speed,size,gravity=6.,radius=.11):
	var particles=GPUParticles3D.new()
	var process=ParticleProcessMaterial.new()
	particles.emitting=false
	particles.amount=n
	particles.one_shot=true
	particles.lifetime=.53
	particles.explosiveness=.98
	particles.visibility_aabb=AABB(Vector3(-5,-5,-5),Vector3.ONE*10.)
	particles.draw_pass_1=dust
	process.direction=Vector3.UP
	process.spread=128.
	process.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius=radius
	process.initial_velocity_min=speed*.31
	process.initial_velocity_max=speed
	process.gravity=Vector3(0,-gravity,0)
	process.scale_min=size*.4
	process.scale_max=size*1.4
	process.angular_velocity_min=-370.
	process.angular_velocity_max=370.
	var gradient=Gradient.new()
	gradient.offsets=PackedFloat32Array([0.,.14,.6,1.])
	gradient.colors=PackedColorArray([Color("fffeda"),Color("ffc3ff"),Color("db5affbc"),Color("6427ff00")])
	var ramp=GradientTexture1D.new()
	ramp.gradient=gradient
	process.color_ramp=ramp
	particles.process_material=process
	particles.position=pos
	add_child(particles)
	particles.finished.connect(particles.queue_free)
	particles.emitting=true

func cloud(key,at,span,amount,flash,smoke=false):
	alive[key]=true
	if not nodes.has(key):
		var node=MeshInstance3D.new()
		node.mesh=QuadMesh.new()
		node.mesh.size=Vector2(1,1)
		node.cast_shadow=0
		var shader=ShaderMaterial.new()
		shader.shader=preload("res://art/cloud.gdshader")
		shader.set_shader_parameter("phase",random.randf()*7.)
		shader.set_shader_parameter("smoke",smoke)
		node.material_override=shader
		add_child(node)
		nodes[key]=node
	var puff=nodes[key]
	puff.position=at
	puff.basis=arena.cam.basis.scaled_local(Vector3(span.x,span.y,1.))
	puff.material_override.set_shader_parameter("charge",amount)
	puff.material_override.set_shader_parameter("flash",flash)

func scar(pos):
	var spot=Decal.new()
	spot.size=Vector3(.88,.7,.76)*random.randf_range(.8,1.5)
	spot.texture_albedo=stamp
	spot.rotation.y=random.randf()*TAU
	spot.position=ground(pos)
	spot.normal_fade=.7
	arena.room.add_child(spot)
	scars.append(spot)
	if scars.size()>23: scars.pop_front().queue_free()

func lightning(a,b,life,seed_value):
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_value+int(time*31.)
	var path=[a]
	for i in range(1,14):
		var v=a.lerp(b,i/14.)+Vector3(rng.randf_range(-.24,.24),rng.randf_range(-.17,.17),rng.randf_range(-.22,.22))
		path.append(v)
		if i%4==0:
			var end=v+Vector3(rng.randf_range(-.79,.79),-.88,rng.randf_range(-.57,.57))
			trail([end,v.lerp(end,.53)+Vector3.RIGHT*.17,v],.042,BLUE,life)
	path.append(b)
	trail(path,.21,BLUE,.31*life,false)
	trail(path,.048,PALE,life,false)

func phantom(key,id,at,f):
	if not arena.rigs.has(id): return
	alive[key]=true
	if not nodes.has(key):
		var actor=arena.rigs[id]
		var body=arena.SKINS[actor.h].instantiate()
		var ghost={body=body,node=body,sk=body.find_children("*","Skeleton3D",true,false)[0]}
		body.scale=actor.body.scale
		var material=ShaderMaterial.new()
		material.shader=preload("res://art/afterimage.gdshader")
		if actor.h!=3: material.set_shader_parameter("tint",Color("ee6b32"))
		for obj in ghost.body.find_children("*","MeshInstance3D",true,false):
			obj.material_overlay=null
			obj.material_override=material
			obj.cast_shadow=0
		add_child(body)
		for i in ghost.sk.get_bone_count():
			var pose=actor.sk.get_bone_pose(i) if actor.h!=3 or not ghosts.has(id) else ghosts[id][i]
			ghost.sk.set_bone_pose(i,pose)
		ghost.node.rotation=actor.node.rotation
		ghost.node.position=at
		ghost.node.set_meta("material",material)
		nodes[key]=ghost.node
	nodes[key].get_meta("material").set_shader_parameter("progress",1.-f)

func staff(id,p,rig,dt):
	var at=rig.sk.global_transform*rig.sk.get_bone_global_pose(rig.bones.Grip_R)*rig.socket
	tips[id]=at
	var key="staff"+str(id)
	if not trails.has(key): trails[key]=[]
	var list=trails[key]
	if list.size() and list.back()[0].distance_to(at)>3.1: list.clear()
	list.append([at,time])
	while list.size() and list[0][1]<time-.114: list.pop_front()
	if p.recover>0 and p.act!=2 and list.size()>1:
		var path=[]
		for point in list: path.append(point[0])
		trail(path,.109,VIOLET,.72)
	if p.windup>0:
		var charge=1.-p.windup/[.1,.283,.1,.233,.317][p.act]
		light(key,at,VIOLET,1.+charge*5.,3.1)
		var size=1.5 if p.act==1 else .82
		for i in (27 if p.act==1 else 12):
			var t=fposmod(i*.618+time*3.8,1.)
			var d=Vector3(cos(i*2.39+t*1.4),sin(i*4.92),sin(i*2.39+t*1.4))*size
			trail([at+d*(1.-t),at+d*maxf(0.,.88-t)],.031,PALE,t)

func missile(b):
	var key="dart"+str(b.id)
	var p=ground(b.p,1.14)
	if not origins.has(b.id): origins[b.id]=tips.get(b.owner,p)
	var at=origins[b.id].lerp(p,smoothstep(0.,.16,2.2-b.life))
	if not trails.has(key): trails[key]=[origins[b.id]]
	var path=trails[key]
	path.append(at)
	if path.size()>10: path.pop_front()
	alive[key]=true
	if path.size()>=2:
		var end=path.back()
		var axis=Vector3(b.v.x,0,b.v.y).normalized()
		for i in 5:
			var d=Vector3(sin(i*2.35+time*11.),cos(i*2.35+time*11.),sin(i+time*12.))
			trail([end-axis*.72+d*.24,end-axis*.31+d*.12,end+axis*.14],.061,VIOLET,.9)
	trail(path,.26,VIOLET,.85)
	trail(path,.093,PALE,.93)
	for k in 3:
		var ribbon=[]
		for i in path.size():
			var t=float(i)/path.size()
			var a=t*7.+time*32.+k*TAU/3.
			ribbon.append(path[i]+Vector3(sin(a),cos(a),sin(a+1.6))*.13*(1.-t*.6))
		trail(ribbon,.042,BLUE,.85)
	light(key,at,VIOLET,4.,2.55)

func vortex(z):
	var age=z.duration-z.life
	var power=smoothstep(.0,.32,age)*smoothstep(.0,.41,z.life)
	var key="well"+str(z.id)
	var at=ground(z.p,.23)
	lens_at(at,z.r,power*.32)
	for j in 17:
		var a=j*2.34+time*(2.5+.14*(j%6))
		var radius=z.r*power*(.35+.48*fposmod(j*.236,1.))
		var spot=at+Vector3(cos(a)*radius,.23+power*(.58+.39*sin(j+time*4.)),sin(a)*radius)
		var k=key+":"+str(j)
		alive[k]=true
		if not nodes.has(k):
			var stone=arena.module("crag",spot)
			stone.reparent(self)
			nodes[k]=stone
		var rock=nodes[k]
		rock.position=spot
		rock.rotation=Vector3(a*2.,j,a)
		rock.scale=Vector3(.032,.067,.041)*maxf(.004,power)*(.57+.36*sin(j*6.92))
		if j%3==0:
			var ribbon=[]
			for i in 16:
				var t=i/15.
				var u=a-t*1.65
				ribbon.push_front(at+Vector3(cos(u)*radius,.11+t*.59,sin(u)*radius))
			trail(ribbon,.048,VIOLET,power*.79)

func storm(z):
	var age=z.duration-z.life
	var power=smoothstep(.0,.32,age)*smoothstep(.0,.56,z.life)
	var flash=pow(.5+.5*cos(age*19.63+1.31),12.)
	var at=ground(z.p,3.98)
	for i in 5:
		var a=i*2.51+time*.72
		var w=1.85+cos(a)*.35
		var pos=at+Vector3(cos(a)*.94,.14*sin(a*3.),sin(a)*.65)
		cloud("sky%d:%d"%[z.id,i],pos,Vector2(w*1.49,w*.87)*maxf(.03,power),power,flash)
	light("storm"+str(z.id),at-Vector3.UP*.43,BLUE,(2.3+flash*9.)*power,5.3)
	if flash>.31:
		lightning(at-Vector3.RIGHT*1.12,at+Vector3.RIGHT*1.13,flash*power,z.id)


func event(e,first):
	var key=e.k+str(e.id)
	var p=ground(e.p,1.05)
	var f=e.life/e.total
	var t=1.-f
	var owner=int(e.msg) if e.msg.is_valid_int() else -1
	match e.k:
		"cast":
			if first: origins[e.id]=tips.get(owner,p)
			var at=origins[e.id]
			if first: shards(at,22,3.8,.93,1.)
			light(key,at,PALE,5.*f*f,2.7)
		"lance":
			if first: origins[e.id]=tips.get(owner,p)
			var start=tips.get(owner,origins[e.id])
			var finish=ground(e.to,1.)
			var end=start.lerp(finish,minf(1.,t*1.35+.15))
			var strobe=.88+.12*sin(time*162.)
			var path=[start]
			for i in range(1,27):
				var u=i/27.
				var a=u*38.+time*94.
				path.append(start.lerp(end,u)+Vector3(cos(a),sin(a),sin(a+1.))*sin(u*PI)*.071)
			path.append(end)
			var power=minf(1.,f*2.7)*strobe
			trail(path,.55*power,VIOLET,power*.85,false)
			trail(path,.157*power,PALE,power,false)
			for i in 5: light(key+str(i),start.lerp(end,i/5.),VIOLET,(3.+3.*strobe)*power,4.4)
			if first: shards(start,26,6.,.84,2.4)
		"blink":
			var to=ground(e.to,1.1)
			phantom(key,owner,ground(e.p),f)
			lens_at(p,2.12,f*.48)
			lens_at(to,1.85,f*.46)
			if first:
				for place in [p,to]:
					for h in [-.54,.12,.76]: shards(place+Vector3.UP*h,28,5.1,.81,-4.,.45)
			light(key+"start",p,BLUE,f*5.,3.55)
			light(key+"end",to,VIOLET,f*f*12.,4.51)
			for j in 9:
				var path=[]
				for i in 11:
					var v=i/10.
					var a=j*2.34+v*5.+t*4.
					path.append(p.lerp(to,v)+Vector3(sin(a),cos(a),sin(a*1.7))*.38)
				trail(path,.054,BLUE,pow(f,4.))
		"well":
			if first: origins[e.id]=tips.get(owner,p)
			var path=[]
			for i in 19:
				var v=i/18.
				path.append(origins[e.id].lerp(ground(e.p,.4),v)+Vector3.UP*sin(v*PI)*.81)
			trail(path,.14,VIOLET,f*f)
			if first: shards(p,38,5.,1.,-1.)
		"collapse":
			if first: shards(p,110,8.,1.3,9.)
			light(key,p,PALE,12.*f*f,5.2)
			lens_at(p,e.r,-f*1.35)
			for i in 22:
				var a=i*2.4
				var d=Vector3(cos(a),sin(i)*.27,sin(a))
				trail([p+d*f*f*3.4,p+d*f*f*.46],.083,PALE,f)
		"arc_hit","fork":
			var bolt=e.k=="fork"
			if first:
				shards(p,26 if bolt else 12,5.4,1.12 if bolt else .85)
				if bolt or e.r>.52: scar(e.p)
			if bolt:
				var top=ground(e.to,3.95)
				lightning(top,p,f,e.id)
				cloud(key+"smoke",p+Vector3.UP*t,Vector2(1.4,1.5)*(t+.56),f,.0,true)
			light(key,p,PALE if bolt else VIOLET,(7. if bolt else 4.)*f*f,2.92)
			for i in 6:
				var a=e.id*.38+i*2.4
				var d=Vector3(cos(a),sin(i*3.45),sin(a))
				trail([p+d*t*.27,p+d*(.18+t*1.12)],.041,PALE,f)
		"thunder":
			if first: shards(ground(e.p,3.67),46,4.,1.2,5.)

var echoes={}
func tick(s,dt):
	time+=dt
	if previous!=s.serial:
		previous=s.serial
		viewed.clear()
		ghosts.clear()
		echoes.clear()
		trails.clear()
		origins.clear()
		scars.clear()
		for node in nodes.values(): node.queue_free()
		nodes.clear()
	alive.clear()
	tips.clear()
	lens.clear()
	vertices=false
	strokes.clear_surfaces()
	camera_dir=arena.cam.basis.z
	var now={}
	if not s.hub and not s.arrival:
		for id in s.party:
			var p=s.party[id]
			if not arena.rigs.has(id): continue
			var actor=arena.rigs[id]
			if p.hero==3: staff(id,p,actor,dt)
			elif actor.cadence.echo:
				echoes["smear"+str(id)+"/"+str(p.stamp)]=[id,actor.node.position,.16]
		for key in echoes.keys():
			var echo=echoes[key]
			echo[2]-=dt
			if echo[2]<=0: echoes.erase(key)
			else: phantom(key,echo[0],echo[1],echo[2]*4.)
		for b in s.shots:
			if b.get("magic",false):
				missile(b)
				now[b.id]=true
		for z in s.zones:
			if z.k=="pull": vortex(z)
			if z.k=="storm": storm(z)
		for e in s.fx:
			now[e.id]=true
			event(e,not viewed.has(e.id))
		for id in tips:
			var sk=arena.rigs[id].sk
			ghosts[id]=[]
			for j in sk.get_bone_count(): ghosts[id].append(sk.get_bone_pose(j))
	viewed=now
	for id in origins.keys():
		if not now.has(id): origins.erase(id)
	for k in nodes.keys():
		if not alive.has(k):
			nodes[k].queue_free()
			nodes.erase(k)
			trails.erase(k)
	if vertices: strokes.surface_end()
	film.set_shader_parameter("lenses",mini(lens.size(),6))
	if lens.size():
		lens.resize(6)
		film.set_shader_parameter("distort",lens)
