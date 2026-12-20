extends "res://halls.gd"
const Run=preload("res://run.gd")
const Oracle=preload("res://oracle.gd")
const Motion=preload("res://motion.gd")
var game
var serial=-1
const PoseClock=preload("res://pose_clock.gd")
var rigs={}
var fallen=[]
var statues=[]
var clock=0.0
var detail=false
var reel=false
var viewer=1
var interpolate=false
var bloodstains=[]
var yaw=0.0
var shake=0.
var shake_strength=.8
var cursor_enabled=false
var cursor_point=Vector2.ZERO
var target_lock=false

func xyz(v,y=0.0):
	return Vector3(v.x,y+Layout.height(game.s.kind,v),v.y)

func project(v,y=0.0):
	return cam.unproject_position(xyz(v,y))

func ground(mouse):
	var a=cam.project_ray_origin(mouse)
	var b=cam.project_ray_normal(mouse)
	var pt=a-b*(a.y/b.y)
	for i in (9 if game.s.kind==4 else 1): pt=a-b*((a.y-Layout.height(game.s.kind,Vector2(pt.x,pt.z)))/b.y)
	return Vector2(pt.x,pt.z)

func _ready():
	cam=Camera3D.new()
	add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=13.45
	cam.near=0.1
	cam.far=90.0
	cam.position=Vector3(0,16.3,15.25)
	cam.look_at(Vector3(0,0.65,0))
	cam.current=true
	prepare()


func build(s):
	if room: room.queue_free()
	room=pivot(self)
	rigs.clear()
	fallen.clear()
	fields.clear()
	marks.clear()
	treasures.clear()
	bloodstains.clear()
	temple_root=room
	serial=s.serial
	flame_rng.seed=s.get("layout",48)
	chamber(s,game)
	statues.clear()
	if s.hub:
		module("gate",local_pt(0,-6.8),ANGLE,.86)
		module("stair",local_pt(0,-6.,-.08),ANGLE,.64)
		lamp(local_pt(0,-5.4,2.),"ff8730",5.,5.6)
		for h in 4:
			var pt=Run.PODS[h]
			var pos=local_pt(pt.x,pt.y)
			var base=module("footing",pos,ANGLE,.59)
			var top=base.get_aabb().end.y*base.scale.y
			base.position.y+=.32-top
			var statue=actor(room,h)
			var p=game.new_slot(h,1)
			p.p=pt.rotated(-ANGLE)
			p.dir=Vector2(-pt.x*.074,1).rotated(-ANGLE)
			var light=lamp(pos+Vector3.UP*2.9,Run.COLORS[h],3.,3.7)
			statues.append([statue,p,light])

func hub_art(s,dt):
	for entry in statues:
		var p=entry[1]
		var chosen=s.party.get(viewer,{}).get("hero",-1)==p.hero
		entry[2].light_energy=(4.+.55*sin(clock*3.)) if chosen else (1.45 if game.available(p.hero) else .52)
		pose(entry[0],p,dt,not entry[0].has("cadence"))
		entry[0].node.position.y=.32
		entry[0].body.scale=Vector3.ONE*[1.29,1.03,1.04,1.065][p.hero]*(1.1 if chosen else 1.)

func rig_pose(r,m,a,swing,dead):
	var f=sin(clock*2.7)*.026
	var lean=0.17 if m.walk else .04
	r.body.position.y=abs(a)*.09
	r.body.rotation.x=1.5 if dead else 0.0
	rotate_bone(r,"Spine",Vector3(lean+f,swing*1.04-.14,-f))
	rotate_bone(r,"Head",Vector3(-.29-lean,.13-swing*.74,0))
	rotate_bone(r,"Mantle",Vector3(-.07+f+abs(a)*.33,.11*sin(clock*1.7),.315))
	for k in [-1,1]:
		var suffix="_L" if k<0 else "_R"
		rotate_bone(r,"Thigh"+suffix,Vector3(k*(a+(.19 if r.h==0 else -.22)),0,k*.123 if r.h==0 else .021*k))
		rotate_bone(r,"Calf"+suffix,Vector3(maxf(0,-a*k)*.83+.09,0,0))
		rotate_bone(r,"Arm"+suffix,Vector3(-a*k*.57+(.17 if k>0 else -.1)-swing*.82-m.get("charge",0)*.82,0,k*.05))
		rotate_bone(r,"Elbow"+suffix,Vector3(-swing*.33-m.get("charge",0)*.32,0,0))
	match r.h:
		0,6,9:
			var charge=m.get("charge",0)
			rotate_bone(r,"Grip_L",Vector3(-swing*.52-charge*.57,-1.4+swing*2.62+charge*1.37,.04))
		4,5,7,8:
			rotate_bone(r,"Spine",Vector3(.29+lean,.13+f,0))
			rotate_bone(r,"Head",Vector3(-.69,.13,0))
			rotate_bone(r,"Arm_R",Vector3(-.45-swing*.91,0,.25))
	# Anticipation belongs to the enemy state, independent of render rate.
	if m.has("k"):
		var t=smoothstep(.0,.81,1.-m.wind/m.duration) if m.wind>0 else 0.
		var brace=.37 if m.state=="rush" else 0.
		if m.stun>.0:
			rotate_bone(r,"Head",Vector3(.34,0,.2))
			rotate_bone(r,"Spine",Vector3(.55,0,.09))
		elif m.k in [2,5]:
			rotate_bone(r,"Spine",Vector3(lean-.32*t+.46*swing+brace,-.28-.81*t+1.3*swing,-.12*t))
			rotate_bone(r,"Arm_L",Vector3(-.25-a*.51-1.61*t-.69*swing,0,-.26*t))
			rotate_bone(r,"Elbow_L",Vector3(-.26-.6*t,0,0))
			rotate_bone(r,"Grip_L",Vector3(.57*t,-1.34+.87*t+2.12*swing,.15))
			rotate_bone(r,"Arm_R",Vector3(-.25-.74*t+a*.41,0,.26))
		elif m.k in [1,4]:
			rotate_bone(r,"Spine",Vector3(.28+lean-.36*t+.22*swing,-.28*t,0))
			rotate_bone(r,"Arm_R",Vector3(-.45-(2. if m.k==4 else .97)*t-swing*1.1,0,.31*t))
			rotate_bone(r,"Arm_L",Vector3(-.12-2.17*t if m.k==4 else -.25-.7*t,0,-.48*t))
		else:
			rotate_bone(r,"Spine",Vector3(.39+lean+.24*t+brace,-.58*t+swing*.74,0))
			rotate_bone(r,"Arm_R",Vector3(-.5-1.6*t-swing*.81,.38*t,.44*t))

func pose(r,m,dt,snap):
	var h=r.h
	var n=r.node
	var dead=m.hp<=0
	var to=xyz(m.p)
	var direction=atan2(m.dir.x,m.dir.y)
	if not r.has("cadence"): r.cadence=PoseClock.new()
	var cadence=r.cadence
	var sample=cadence.advance(m,dt,angle_difference(n.rotation.y,direction),h>=4 and not cam.is_position_in_frustum(to+Vector3.UP))
	n.position=to if snap or h<=3 and not interpolate or n.position.distance_to(to)>2 else n.position.lerp(to,minf(1,dt*31))
	n.rotation.y=lerp_angle(n.rotation.y,direction,1.0 if snap else 1.-exp(-dt*(42. if h<=3 else 24.)))
	if sample:
		if h<=3:
			if not r.has("motion"): r.motion=Motion.new(r.body) if h==0 else Oracle.new(r.body,m.p)
			r.motion.step(m,cadence.step)
		elif m.stop<=0:
			var a=sin(cadence.stride)*.66 if m.walk else 0.
			var swing=sin(clampf(m.anim/.32,0,1)*PI)
			rig_pose(r,m,a,swing,dead)
		cadence.accent(r.body,m)
	if h>=4:
		for dye in r.pigments: dye.set_shader_parameter("scorch",smoothstep(.0,.11,m.flash)*.72)
	if m.flash>0 or m.get("rage",0)>0:
		if not r.has("glow"):
			var lamp=OmniLight3D.new()
			n.add_child(lamp)
			lamp.position=Vector3(0,1.6,0.4)
			lamp.omni_range=2.3
			r.glow=lamp
		r.glow.light_energy=3.0*m.flash/.13 if m.flash>0 else 3.
		r.glow.light_color=Color("ff5512" if m.flash>0 else "ffcc32")
	elif r.has("glow"): r.glow.light_energy=0

func update(s,dt):
	clock+=dt
	shake=maxf(0,shake-dt*.89)
	cam.h_offset=shake*shake_strength*sin(clock*123)
	cam.v_offset=shake*shake_strength*.62*cos(clock*92)
	var changed=serial!=s.serial
	if changed: build(s)
	var focused=s.arrival
	yaw=ANGLE if not detail else 0.
	var target=Vector3(0,1.1,0)
	var desired=10.4 if focused else 11.25
	if not focused:
		var self_actor=s.party.get(viewer)
		if self_actor==null or self_actor.hp<=0 and game.nearest(Vector2.ZERO)!=null: self_actor=game.nearest(Vector2.ZERO)
		if self_actor:
			var span=(s.half-Vector2.ONE*3.65).max(Vector2.ZERO)
			var center=self_actor.p.clamp(-span,span)
			target=xyz(center,.65)
			desired=10.7 if s.practice else (11.25 if s.kind==0 else 12.55)
		for entry in screens:
			var hidden=false
			for actor in s.party.values()+s.foes.values():
				if actor.get("offline",false) or actor.hp<=0: continue
				var diff=(entry[1]-actor.p).rotated(yaw)
				if absf(diff.x)<1.17 and diff.y>.15 and diff.y<4.2:
					hidden=true
					break
			if entry.size()==2: entry.append(entry[0].find_children("*","GeometryInstance3D",true,false))
			for part in entry[2]:
				part.transparency=lerpf(part.transparency,.70 if hidden else 0.,1.-exp(-dt*13.))
				if part.transparency<.002: part.transparency=0.
		for v in boxes.keys():
			if not v in s.crates:
				boxes[v].queue_free()
				boxes.erase(v)
	if detail:
		target=Vector3(0,1.42,0.0)
		desired=6.7 if reel else 4.2
	if s.hub:
		var pos=s.party.get(viewer,{}).get("p",Vector2.ZERO).rotated(yaw)
		target=local_pt(pos.x*.26,pos.y*.31-.41,1.01)
		desired=11.2
	var speed=1.0 if changed else 1-exp(-dt*5.7)
	cam.size=lerpf(cam.size,desired,speed)
	cam.rotation=Vector3(-PITCH,yaw,0)
	cam.position=cam.position.lerp(target+cam.basis.z*32.,speed)
	animate_hall(game,clock)
	if s.hub: hub_art(s,dt)
	else:
		field_fx(s)
		indicators(s)
		drops(s)
	var live={}
	for group in [s.party,s.foes]:
		for id in group:
			var m=group[id]
			if m.get("offline",false): continue
			var key=id if m.has("hero") else -id
			live[key]=true
			if key>0 and key in rigs and rigs[key].h!=m.hero:
				rigs[key].node.queue_free()
				rigs.erase(key)
			var fresh=not rigs.has(key)
			if fresh:
				rigs[key]=actor(room,m.hero if key>0 else m.k+4)
				if key<0 and m.captain:
					rigs[key].body.scale*=1.33
				if key<0 and m.k==5:
					var root=rigs[key].body
					var hue=["f35729","9ae0ff","92e75f","ff9e4f","cc78ff","e73745","b4edfa","fceb67","aa72fc","ff1d13"][s.loc-1]
					var aura=OmniLight3D.new()
					root.add_child(aura)
					aura.position=Vector3(0,2.1,.81)
					aura.light_color=Color(hue)
					aura.light_energy=2.2
					aura.omni_range=2.55
			pose(rigs[key],m,dt,fresh)
	for key in rigs.keys():
		if not live.has(key):
			if key<0 and fallen.size()<10:
				fallen.append([rigs[key],0.])
			else: rigs[key].node.queue_free()
			rigs.erase(key)
	for corpse in fallen.duplicate():
		corpse[1]+=dt
		var t=minf(1.,floor(corpse[1]*14.)/7.)
		var r=corpse[0]
		r.body.rotation.x=-1.38*smoothstep(.04,.82,t)
		r.body.rotation.z=.34*sin(PI*t)
		r.body.position.y=-.44*t*t
		rotate_bone(r,"Spine",Vector3(-.43*sin(t*PI),.46*t,.22*t))
		rotate_bone(r,"Arm_R",Vector3(-1.3*sin(PI*t),.1,.55*t))
		for mat in r.pigments: mat.set_shader_parameter("scorch",t)
		if t>=1.:
			r.node.queue_free()
			fallen.erase(corpse)


func blood(v):
	if game.s.arrival: return
	if bloodstains.size()>=26: bloodstains.pop_front().queue_free()
	var mark=surface(room,panel(2.4,1.69,true),material(preload("benchmark/splat.gdshader"),{"sheet":preload("benchmark/Bursts.png"),"cell":7,"hue":Vector3(.28,.023,.013),"fade":.71}),xyz(v,.031),-73)
	mark.rotation.y=flame_rng.randf()*TAU
	bloodstains.append(mark)

var fields={}
func field_fx(s):
	var active={}
	for z in s.zones:
		if z.k=="eruption": continue
		active[z.id]=true
		if not fields.has(z.id):
			var node=pivot(room)
			var disk=MeshInstance3D.new()
			disk.mesh=PlaneMesh.new()
			disk.mesh.size=Vector2.ONE*z.r*2.08
			if s.kind==4:
				disk.mesh.subdivide_width=32
				disk.extra_cull_margin=2.2
			disk.cast_shadow=0
			node.add_child(disk)
			var shader=ShaderMaterial.new()
			disk.material_override=shader
			shader.shader=preload("res://art/maelstrom.gdshader")
			shader.set_shader_parameter("ink",ROCK)
			var spans=PackedVector4Array()
			for rect in Layout.SHAPES[s.kind]:
				spans.append(Vector4(rect.position.x,rect.position.y,rect.end.x,rect.end.y))
			shader.set_shader_parameter("count",spans.size())
			spans.resize(6)
			shader.set_shader_parameter("spans",spans)
			shader.set_shader_parameter("terraces",s.kind==4)
			var hue=Color("f73413" if z.k=="eruption" else "af58ed" if z.k in ["pull","storm","arcane","echo"] else "ec861e")
			shader.set_shader_parameter("tint",hue)
			shader.set_shader_parameter("style",0 if z.k=="pull" else 1 if z.k=="eruption" else 2)
			var glow=OmniLight3D.new()
			node.add_child(glow)
			glow.omni_range=z.r*1.13
			glow.light_color=hue
			glow.position.y=.87
			glow.light_energy=2.74 if z.k=="pull" else .85
			fields[z.id]=[node,shader]
		fields[z.id][0].position=xyz(z.p,.06)
		fields[z.id][1].set_shader_parameter("charge",minf(1.,z.life/1.26))
	for id in fields.keys():
		if not active.has(id):
			fields[id][0].queue_free()
			fields.erase(id)



var marks={}
var treasures={}
var coin_mesh
var tonic_mesh

func glyph(id,pos,shape,size,amount,angle=0.,sector=.4):
	var n=marks.get(id)
	if n==null:
		n=MeshInstance3D.new()
		n.mesh=PlaneMesh.new()
		n.mesh.size=Vector2.ONE
		if game.s.kind==4:
			n.mesh.subdivide_width=18
			n.mesh.subdivide_depth=18
		n.extra_cull_margin=2.2
		n.cast_shadow=0
		var spans=PackedVector4Array()
		for rect in Layout.SHAPES[game.s.kind]:
			spans.append(Vector4(rect.position.x,rect.position.y,rect.end.x,rect.end.y))
		var count=spans.size()
		spans.resize(6)
		n.material_override=material(preload("res://art/sigil.gdshader"),{"brush":ROCK,"count":count,"spans":spans,"terraces":game.s.kind==4})
		n.material_override.render_priority=11 if id==0 else -23
		room.add_child(n)
		marks[id]=n
	n.scale=Vector3(size.x,1.,size.y)
	n.position=xyz(pos)
	n.rotation.y=-angle
	n.visible=true
	n.material_override.set_shader_parameter("shape",shape)
	n.material_override.set_shader_parameter("charge",amount)
	n.material_override.set_shader_parameter("sector",sector)

func indicators(s):
	for n in marks.values(): n.visible=false
	if cursor_enabled:
		glyph(0,cursor_point,int(target_lock),Vector2.ONE*(1.39 if target_lock else 1.05),0.,yaw+(.77 if target_lock else 0.))
	for m in s.foes.values():
		if m.wind<=0 or m.stun>0: continue
		var t=1.-m.wind/m.duration
		match m.pattern:
			0: glyph(m.id,m.p,2,Vector2.ONE*2.*[1.67,0.,2.52,0.,0.,3.55][m.k],t)
			1: glyph(m.id,m.p,4,Vector2.ONE*18.,t,m.dir.angle(),.105 if m.k==1 and not m.elite else .36 if m.k==1 else .58+m.tier*.24)
			2: glyph(m.id,m.p,5,Vector2.ONE*7.,t)
			3: glyph(m.id,m.p.lerp(m.target,.5),3,Vector2(3.18 if m.k==5 else 1.92,maxf(.1,m.p.distance_to(m.target))),t,m.dir.angle()-PI*.5)
	for z in s.zones:
		if z.k=="eruption": glyph(z.id,z.p,5,Vector2.ONE*z.r*2.,1.-z.life/z.duration)
	for key in marks.keys():
		if not marks[key].visible:
			marks[key].queue_free()
			marks.erase(key)

# Revolve a stepped mint and a stoppered bottle. Both meshes are shared.
func treasure_mesh(flask):
	var mesh=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile=[Vector2(0,-.045),Vector2(.16,-.045),Vector2(.175,-.03),Vector2(.175,.03),Vector2(.16,.045),Vector2(.14,.045),Vector2(.13,.027),Vector2(.06,.027),Vector2(.045,.044),Vector2(0,.044)]
	if flask: profile=[Vector2(0,-.19),Vector2(.127,-.19),Vector2(.19,-.09),Vector2(.17,.067),Vector2(.072,.14),Vector2(.078,.19),Vector2(.104,.198),Vector2(.104,.237),Vector2(.063,.238),Vector2(.066,.317),Vector2(0,.317)]
	for ring in profile.size()-1:
		for j in 16:
			for idx in [0,1,2,2,1,3]:
				var v=profile[ring+(idx&1)]
				var d=Vector2.RIGHT.rotated(TAU*(j+(idx>>1))/16.)
				mesh.set_color(Color(0 if flask else 1,.98 if ring%2 else .21,1 if flask and ring>=8 else 0))
				mesh.add_vertex(Vector3(d.x*v.x,v.y,d.y*v.x))
	mesh.generate_normals()
	mesh.set_material(material(preload("res://art/treasure.gdshader")))
	return mesh.commit()

func drops(s):
	if coin_mesh==null:
		coin_mesh=treasure_mesh(false)
		tonic_mesh=treasure_mesh(true)
	var live={}
	for item in s.loot:
		var id=item[0]
		var flask=item[1]==1
		var age=s.tm-item[5]
		var fresh=not id in treasures
		if fresh:
			var body=MeshInstance3D.new()
			body.mesh=tonic_mesh if flask else coin_mesh
			body.cast_shadow=0
			room.add_child(body)
			var hue=Vector3(.09,1.,.27) if flask else Vector3(1.,.41,.03)
			var spot=surface(room,panel(1.3,1.3,true),material(preload("benchmark/splat.gdshader"),{"sheet":preload("benchmark/Bursts.png"),"cell":3,"hue":hue,"fade":.58}),Vector3.ZERO,-13)
			treasures[id]=[body,spot]
		live[id]=true
		var n=treasures[id][0]
		var t=minf(1.,age/.38)
		var arc=3.35*t*(1.-t)+.19*maxf(0.,sin((age-.38)*19.))*float(age>.38 and age<.55)
		var pos=xyz(item[2],.27+.045*sin(age*5.+id)+arc)
		n.position=pos if fresh else n.position.lerp(pos,.65)
		n.rotation=Vector3(.12 if flask else 1.24,clock*3.6+id,.09)
		n.visible=flask or age<4. or sin(age*25.)>-.33
		treasures[id][1].position=xyz(item[2],.045)
	for id in treasures.keys():
		if not id in live:
			for n in treasures[id]: n.queue_free()
			treasures.erase(id)
