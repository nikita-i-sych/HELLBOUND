extends "res://halls.gd"
const Run=preload("res://run.gd")
const Oracle=preload("res://oracle.gd")
const Motion=preload("res://motion.gd")
var game
var cam
var serial=-1
var rigs={}
var clock=0.0
var detail=false
var reel=false
var viewer=1
var bloodstains=[]
var yaw=0.0
var shake=0.

func xyz(v,y=0.0):
	return Vector3(v.x,y+Layout.height(game.s.kind,v),v.y)

func project(v,y=0.0):
	return cam.unproject_position(xyz(v,y))

func ground(mouse):
	var a=cam.project_ray_origin(mouse)
	var b=cam.project_ray_normal(mouse)
	var pt=a-b*(a.y/b.y)
	pt=a-b*((a.y-Layout.height(game.s.kind,Vector2(pt.x,pt.z)))/b.y)
	return Vector2(pt.x,pt.z)

func _ready():
	cam=Camera3D.new()
	add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=13.45
	cam.near=8.0
	cam.far=44.0
	cam.position=Vector3(0,16.3,15.25)
	cam.look_at(Vector3(0,0.65,0))
	cam.current=true
	prepare()
	lighting(cam)

func build(s):
	if room: room.queue_free()
	room=pivot(self)
	rigs.clear()
	fields.clear()
	bloodstains.clear()
	points.clear()
	torches.clear()
	doors.clear()
	serial=s.serial
	flame_rng.seed=s.get("layout",48)
	if not s.hub and not s.arrival:
		var exits=[]
		for d in 4: exits.append(game.neighbor(d)>=0)
		chamber(s,exits)
	else: vestibule(s)
	if not s.hub and s.room in [s.shop,s.shrine]:
		var npc=actor(room,10)
		npc.node.position=xyz(Run.SHRINE)
		if s.room==s.shop:
			box(room,Vector3(0,0.39,-0.87),Vector3(2.8,0.76,0.63),wood)
			for k in [-1,1]:
				box(room,Vector3(1.32*k,.4,-.87),Vector3(.16,.88,.71),cut)
				for i in 3:
					var v=Vector3(k*(.34+i*.31),.83,-.825)
					cone(room,v,Vector3(.19,.198,.19),wood,.62,.87)
					cone(room,v+Vector3.UP*.135,Vector3(.079,.12,.079),edging)
			lamp(Vector3(0,2.7,.18),"ffb776",3.9,3.8)

func rig_pose(r,m,a,swing,dead):
	var f=sin(clock*2.7)*.026
	var lean=0.17 if m.walk else .04
	r.body.position.y=abs(a)*.09
	if r.h==2 and m.get("dash",0)>0:
		var t=1-m.dash/.23
		r.body.rotation.x=t*TAU
		r.body.position.y=1.04-1.04*cos(t*TAU)+.28*sin(t*PI)
		r.body.position.z=-1.04*sin(t*TAU)
	else:
		r.body.position.z=0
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
		1:
			rotate_bone(r,"Grip_R",Vector3(-swing*.2,-.33-swing*1.21,.06))
			rotate_bone(r,"Arm_R",Vector3(-.25-a*.26,-.04,.05))
			rotate_bone(r,"Head",Vector3(-.32-lean,-.17,.34))
		2:
			rotate_bone(r,"Spine",Vector3(lean+f-swing*.18,.095,0))
			rotate_bone(r,"Head",Vector3(-.28-lean,.07,0))
			rotate_bone(r,"Tail",Vector3(f*2,.21+.18*sin(clock*3.1),0))
			for k in ["_L","_R"]:
				rotate_bone(r,"Arm"+k,Vector3(-.17-swing*.13,0,0))
				rotate_bone(r,"Elbow"+k,Vector3.ZERO)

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
	var a=sin(clock*13.0)*0.66 if m.walk else 0.0
	var swing=sin(clampf(m.anim/0.29,0,1)*PI)
	var to=xyz(m.p)
	n.position=to if snap or h==3 or n.position.distance_to(to)>2 else n.position.lerp(to,minf(1,dt*31))
	n.rotation.y=lerp_angle(n.rotation.y,atan2(m.dir.x,m.dir.y),1.0 if snap else 1.-exp(-dt*(42. if h==3 else 24.)))
	if h==3:
		if not r.has("motion"): r.motion=Oracle.new(r.body,m.p)
		r.motion.step(m,dt)
	elif h==0:
		if not r.has("motion"): r.motion=Motion.new(r.body)
		r.motion.step(m,dt)
	elif m.get("stop",0.0)<=0: rig_pose(r,m,a,swing,dead)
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
	cam.h_offset=shake*sin(clock*123)
	cam.v_offset=shake*.62*cos(clock*92)
	var changed=serial!=s.serial
	if changed: build(s)
	var focused=s.arrival or s.hub
	yaw=.395 if not focused and not detail else 0.
	var target=Vector3(0,0.6,-2.46 if focused else 0.0)
	var desired=9.55 if focused else 12.62
	if not focused:
		var self_actor=s.party.get(viewer)
		if self_actor==null or self_actor.hp<=0 and game.nearest(Vector2.ZERO)!=null: self_actor=game.nearest(Vector2.ZERO)
		if self_actor:
			var center=self_actor.p.clamp(-s.half+Vector2(7,5),s.half-Vector2(7,5))
			target=xyz(center,.65)-Vector3(0,0,.74)
			desired=10.95 if s.practice else (12.74 if s.kind==0 else 13.55)
		for entry in screens:
			var hidden=false
			for actor in s.party.values()+s.foes.values():
				var diff=(entry[1]-actor.p).rotated(yaw)
				if absf(diff.x)<1.17 and diff.y>.15 and diff.y<4.2:
					hidden=true
					break
			entry[0].scale.y=lerpf(entry[0].scale.y,.13 if hidden else 1.,minf(1,dt*22))
		for v in boxes.keys():
			if not v in s.crates:
				boxes[v].queue_free()
				boxes.erase(v)
	if detail:
		target=Vector3(0,1.42,0.0)
		desired=6.7 if reel else 4.2
	var speed=1.0 if changed else 1-exp(-dt*5.7)
	cam.size=lerpf(cam.size,desired,speed)
	cam.position=cam.position.lerp(target+Vector3(0,19.7,15.39).rotated(Vector3.UP,yaw),speed)
	cam.rotation_degrees=Vector3(-52,rad_to_deg(yaw),0)
	for i in points.size():
		var f=sin(clock*13+i*17)*0.12+sin(clock*23+i*8)*0.09
		torches[i].scale.y=1.0+f
		torches[i].rotation.z=.046*sin(clock*4.8+i)
		points[i].light_energy=10.8+3.0*f
	if s.hub: return
	field_fx(s)
	for gate in doors:
		var unlocked=not s.arrival and game.open(game.neighbor(gate[2]))
		gate[0].visible=not unlocked
		gate[1].material_override=material("!b9a564" if unlocked else "4a3733")
	var live={}
	for group in [s.party,s.foes]:
		for id in group:
			var m=group[id]
			var key=id if m.has("hero") else -id
			live[key]=true
			var fresh=not rigs.has(key)
			if fresh:
				rigs[key]=actor(room,m.hero if key>0 else m.k+4)
				if key<0 and m.captain:
					rigs[key].body.scale*=1.33
					var crown=pivot(rigs[key].body,Vector3(0,2.36,0))
					ring(crown,Vector3.ZERO,.32,"!ffa04b")
					for i in 7:
						var a=i*TAU/7.
						cone(crown,Vector3(.32*cos(a),.09,.32*sin(a)),Vector3(.12,.29,.12),edging,0,1,5)
				if key<0 and m.k==5:
					var root=rigs[key].body
					var hue=["f35729","9ae0ff","92e75f","ff9e4f","cc78ff","e73745","b4edfa","fceb67","aa72fc","ff1d13"][s.loc-1]
					var aura=OmniLight3D.new()
					root.add_child(aura)
					aura.position=Vector3(0,2.1,.81)
					aura.light_color=Color(hue)
					aura.light_energy=2.2
					aura.omni_range=2.55
					for i in s.loc+2:
						var a=i*TAU/(s.loc+2)
						cone(root,Vector3(0.94*cos(a),1.75+0.94*sin(a),-0.42),Vector3(0.23,0.66,0.21),edging,0,1,4,Vector3(0,0,a-PI/2))
					ring(root,Vector3(0,1.75,-0.42),0.94,oxidized).rotation.x=PI/2
			pose(rigs[key],m,dt,fresh)
	for key in rigs.keys():
		if not live.has(key):
			rigs[key].node.queue_free()
			rigs.erase(key)


func blood(v):
	if game.s.arrival or stains==null: return
	if bloodstains.size()>=26: bloodstains.pop_front().queue_free()
	stain(xyz(v,.001*flame_rng.randf()))
	var spot=room.get_child(-1)
	spot.scale*=.67
	bloodstains.append(spot)

func vestibule(s):
	foundation(0 if s.hub else (s.world-1)%3)
	for d in 4:
		var root=pivot(room,xyz(Run.GATES[d]+Run.DIR[d]*.48))
		root.rotation.y=-PI*.5*d
		var h=[5.7,3.4,.51,3.4][d]
		var exists=(s.hub and d==0) or (not s.hub and game.neighbor(d)>=0)
		var span=11 if d%2==0 else 7
		for side in [-1,1]:
			var x=(span+1.3)*.5*side
			box(root,Vector3(x,h*.5,-.35),Vector3(span-1.3,h,.86),plate)
			for y in [.12,h-.12]:
				box(root,Vector3(x,y,.21),Vector3(span-1.3,.24,.31),cut)
			if d!=2:
				for i in 3:
					box(root,Vector3((2.46+1.63*i)*side,h*.5,.1),Vector3(1.56,h,.23),oxidized)
				pier(root,Vector3(side*5.21,0,.26),h,.72)
		if d==0 or exists: gate(root,d,exists)
		else: box(root,Vector3(0,h*.5,-.35),Vector3(2.67,h,.86),plate)


var fields={}
func field_fx(s):
	var active={}
	for z in s.zones:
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
			shader.set_shader_parameter("ink",STONE)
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
