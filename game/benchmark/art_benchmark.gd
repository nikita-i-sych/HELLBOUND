extends "res://benchmark/library.gd"
var foes=[]
var victim_ink=[]
var mage:Node3D
var sorcerer:AnimationPlayer
var hand:Skeleton3D
var wrist:int
var socket:Vector3
var clock=1.289
var capture=false
var paused=false
var wide=false
var focus=false
var orbit=0.
var zoom=1.
var pace=1.
var frame=0

func architecture():
	var origin=local_pt(-1.65,1.56)
	var floor_mat=material(STONE,{"ink":preload("Oath.png"),"ground":1.0,"intensity":.711})
	surface($Temple,panel(18.5,18.5,true),floor_mat,origin)
	magma=material(preload("fissure.gdshader"),{"rock":ATLAS})
	surface($Temple,panel(64.,64.,true),magma,Vector3.DOWN*2.52)
	for i in 4:
		for j in range(-2,3):
			var side=Vector3(j*3.7,0.,8.81).rotated(Vector3.UP,i*PI*.5)
			module("abutment",origin+side,i*PI*.5)
	var seed_rng=RandomNumberGenerator.new()
	seed_rng.seed=2677
	for i in 24:
		var theta=i*TAU/24
		var distance=seed_rng.randf_range(14.1,17.4)
		var offset=Vector3(cos(theta),0.,sin(theta))*distance
		if abs(offset.z)<4. and offset.x>0: continue
		module("crag",origin+offset+Vector3.DOWN*.49,theta,seed_rng.randf_range(.86,1.52))
	for i in range(-2,3):
		if i!=0: module("chapel",origin+Vector3(i*4.12,-.57,-10.65))
		module("chapel",origin+Vector3(-10.93,-.7,i*4.12),PI/2.)
	module("gate",origin+Vector3(0,0,-10.52))
	module("bridge",origin+Vector3(0,-.17,-12.1))
	module("bridge",origin+Vector3(12.04,.008,0),PI/2)
	module("footing",origin+Vector3(15.81,0.,0),PI/2,1.57)
	module("gate",origin+Vector3(16.33,0.,0),-PI/2.)
	module("stair",origin+Vector3(16.49,-.07,0),-PI/2)
	lamp(origin+Vector3(14.43,2.1,0),"ff8034",5.,4.71)
	module("stair",origin+Vector3(-6.51,-.03,-4.51),PI/2)
	var effigy=local_pt(8.42,-.97)
	module("idol",effigy,.17,1.04)
	stamp(effigy,3.12,2.81)
	lamp(effigy+local_pt(-1.35,1.33,2.93),"ff9657",4.92,4.55)
	module("winch",local_pt(9.72,.59),-.29,.81)
	module("winch",local_pt(-9.45,-1.4),1.78,1.23)
	for p in [local_pt(-8.2,3.54),local_pt(5.06,-2.16),local_pt(-6.,-6.46)]:
		module("grate",p)
	for f in [[-6.9,-4.32,1.0],[2.,-4.39,1.],[2.57,10.48,.93],[-6.94,10.17,.92]]:
		var p=local_pt(f[0],f[1])
		brazier(p,f[2],f[1]>5.)
	var altar=local_pt(6.39,3.51)
	module("altar",altar,.52)
	stamp(altar,3.78,3.78)
	lamp(altar+local_pt(-.41,.7,2.21),"ffa22f",3.9,3.23)
	lamp(altar+local_pt(-1.18,1.89,3.47),"fad799",5.37,4.17)
	for p in [local_pt(-9.48,4.27,2.02),local_pt(9.55,3.78,1.86)]:
		module("chain",p,0.,1.46)
	lamp(local_pt(-9.23,1.,2.),"fa3610",7.,5.73)
	lamp(local_pt(8.22,-3.87,2.8),"f65713",6.,6.02)
	lamp(local_pt(-1.17,1.8,4.01),"ffde98",2.6,7.53)
	lamp(local_pt(1.38,4.33,2.27),"ac38da",.64,4.1)

func person(model,p,ang,hero,sz):
	var body=model.instantiate()
	$Actors.add_child(body)
	body.position=p
	body.rotation.y=ang
	body.scale*=sz
	dress(body,hero)
	stamp(p,1.76*sz,1.37*sz,.97)
	return body

func actors():
	mage=person(preload("res://models/Hierophant.glb"),local_pt(3.43,1.22),-.06,true,.999)
	sorcerer=mage.find_children("*","AnimationPlayer")[0]
	hand=mage.find_children("*","Skeleton3D")[0]
	wrist=hand.find_bone("Grip_R")
	socket=hand.get_bone_global_rest(wrist).affine_inverse()*Vector3(.559,2.44,.239)
	sorcerer.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	sorcerer.play("Focus")
	lamp(mage.position+local_pt(.78,.93,2.61),"ffedce",1.08,3.6)
	var i=0
	for pos in [[-.59,-4.84,1.59,.91],[-4.36,-1.81,1.94,.88],[-7.39,2.46,2.41,.84]]:
		var source=preload("res://models/Reaver.glb") if i!=1 else preload("res://models/Flayed.glb")
		var n=person(source,local_pt(pos[0],pos[1]),pos[2],false,pos[3])
		if i==1:
			for m in n.find_children("*","MeshInstance3D"):
				if m.material_override: continue
				for j in m.mesh.get_surface_count():
					victim_ink.append(m.get_surface_override_material(j))
		var sk=n.find_children("*","Skeleton3D")[0]
		var stance={"Spine": Vector3(.26,-.37,.11),"Head": Vector3(-.55,.37,0.),"Thigh_L":Vector3(.34,0,-.28),"Calf_L":Vector3(.43,0,0),"Thigh_R":Vector3(-.77,0,.24),"Calf_R":Vector3(.65,0,0),"Arm_R":Vector3(-.84,0,.91),"Arm_L":Vector3(.24,0,-.62),"Elbow_R":Vector3(-.66,0,.13),"Grip_L":Vector3(0,-1.9,0)}
		if i==2:
			stance["Spine"]=Vector3(.43,.58,-.16)
			stance["Arm_R"]=Vector3(-1.07,0,.26)
			stance["Arm_L"]=Vector3(-1.11,0,-.8)
			stance["Grip_L"]=Vector3(-.26,.14,0)
		if i==1:
			stance["Arm_L"]=Vector3(-.92,0,-.34)
			stance["Arm_R"]=Vector3(-.58,-.12,.42)
		var joints={}
		for key in stance: joints[key]=sk.find_bone(key)
		foes.append({"body":n,"base":n.position,"rig":sk,"pose":stance,"bones":joints})
		i+=1

func camera():
	cam.rotation=Vector3(-PITCH,ANGLE+orbit,0)
	var follow=Vector3.ZERO
	cam.size=11.25
	if wide: cam.size=19.25
	if focus:
		cam.size=5.28
		follow=mage.position+Vector3.UP*1.39-local_pt(.28,0.)
	cam.position=follow+cam.global_basis.z*32.
	cam.size*=zoom

func _ready():
	var args=OS.get_cmdline_user_args()
	capture=args.has("save")
	wide=args.has("wide")
	focus=args.has("focus")
	for a in args:
		if a.begins_with("t="): clock=float(a.trim_prefix("t="))
		if a.begins_with("yaw="): orbit=deg_to_rad(float(a.trim_prefix("yaw=")))
	cam=$Iso
	temple_root=$Temple
	prepare()
	architecture()
	atmosphere()
	actors()
	camera()
	var target=foes[1].base+Vector3.UP*.66
	$Spell.build(cam,target,lamp(target+Vector3.UP*.82,"ff8019",0.,6.47),lamp(Vector3.ZERO,"ac38da",0.,3.3))
	if args.has("reel"): clock=0.
	cue()

func _unhandled_input(event):
	if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
		orbit=clampf(orbit-event.relative.x*.004,-1.20,1.20)
		camera()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP: zoom=maxf(.56,zoom/1.1)
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN: zoom=minf(1.43,zoom*1.1)
		camera()

func _unhandled_key_input(event):
	if event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE: paused=not paused
			KEY_1,KEY_2,KEY_3:
				focus=event.keycode==KEY_2
				wide=event.keycode==KEY_3
				orbit=0.
				zoom=1.
			KEY_S: pace=.25 if pace==1. else 1.
			KEY_R: paused=false; clock=.71
			KEY_F: paused=true; clock=1.289
			KEY_LEFT,KEY_RIGHT:
				paused=true
				clock=fposmod(clock+(.016667 if event.keycode==KEY_RIGHT else -.016667),CYCLE)
			KEY_ESCAPE: get_tree().quit()
		camera()

func nudge(bone,rot):
	var id=hand.find_bone(bone)
	var q=hand.get_bone_pose_rotation(id)
	hand.set_bone_pose_rotation(id,Quaternion.from_euler(rot)*q)

func cue():
	var active=clock-.824
	var key_time=clampf(active-.139*smoothstep(.285,.456,active),0.,.714)
	sorcerer.speed_scale=0.
	sorcerer.seek(key_time,true)
	var sway_phase=clock*TAU/CYCLE
	var exert=smoothstep(.11,.29,key_time)*(1.-smoothstep(.42,.68,key_time))
	nudge("Spine",Vector3(.034*sin(sway_phase),.07+.49*exert,.063*cos(sway_phase)))
	var grip=hand.get_bone_global_pose(wrist)
	var reach=Vector3(-.55,.18,.81).normalized()
	var rest=1.-smoothstep(0.,.169,key_time)+smoothstep(.52,.713,key_time)
	var tilt=Vector3(.34+.037*cos(sway_phase),.954,-.23+.085*sin(sway_phase)).normalized()
	var upright=Quaternion(grip.basis.y.normalized(),tilt)
	grip.basis=Basis(Quaternion.IDENTITY.slerp(upright,rest))*grip.basis
	var track=Quaternion(grip.basis.y.normalized(),reach)
	grip.basis=Basis(Quaternion.IDENTITY.slerp(track,exert))*grip.basis
	hand.set_bone_global_pose(wrist,grip)
	nudge("Mantle",Vector3(-.18+.16*sin(sway_phase),-.06+.16*cos(sway_phase),.19*sin(sway_phase*2.)))
	nudge("Train",Vector3(.13*cos(sway_phase+.36),-.11*exert,.226*sin(sway_phase*2.-.7)))
	var head=hand.find_bone("Head")
	var neck=hand.get_bone_global_pose(head)
	neck.basis=Basis.from_euler(Vector3(-.28+.09*exert,.09+.055*sin(sway_phase),.088*exert))*hand.get_bone_global_rest(head).basis
	hand.set_bone_global_pose(head,neck)
	var tip=hand.global_transform*hand.get_bone_global_pose(wrist)*socket
	$Spell.render(clock,tip)
	dust.set_shader_parameter("t",clock/CYCLE)
	var dt=clock-$Spell.HIT
	var contrast=smoothstep(-.009,.035,dt)*(1.-smoothstep(.147,.334,dt))
	for pigment in victim_ink: pigment.set_shader_parameter("scorch",contrast)
	for i in foes.size():
		var enemy=foes[i]
		var sk=enemy.rig
		var sway=sin(clock*TAU/CYCLE+i*1.6)
		var kick=smoothstep(.0,.205,dt)*(1.-smoothstep(.323,.87,dt)) if i==1 else 0.
		var hop=sin(PI*clampf(dt/.493,0.,1.)) if i==1 else 0.
		enemy.body.position=enemy.base+local_pt(-1.14*kick,-1.03*kick,.6*hop-.125)
		for key in enemy.pose:
			var idx=enemy.bones[key]
			var p=enemy.pose[key]
			match key:
				"Spine": p+=Vector3(.04*sway-.83*kick,-.32*kick,-kick*.16)
				"Head": p+=Vector3(.03*sway-.39*kick,.11*sway,0.)
				"Arm_R": p+=Vector3(.08*sway+.94*kick,0.,.42*kick)
				"Arm_L": p+=Vector3(-.08*sway-.42*kick,.36*kick,-.6*kick)
				"Thigh_L": p.x-=hop*.91
				"Calf_L": p.x+=hop*.73
			sk.set_bone_pose_rotation(idx,sk.get_bone_rest(idx).basis.get_rotation_quaternion()*Quaternion.from_euler(p))
	magma.set_shader_parameter("time",sway_phase)
	for brush in tongues: brush.set_shader_parameter("phase",sway_phase)
	for i in flame.size():
		flame[i].light_energy=3.12+.89*sin(TAU*clock*9./CYCLE+i*1.78)

func _process(dt):
	if not capture and not paused: clock=fmod(clock+dt*pace,CYCLE)
	cue()
	if capture:
		frame+=1
		if frame==12:
			await RenderingServer.frame_post_draw
			var img=get_viewport().get_texture().get_image()
			var path=OS.get_cmdline_user_args()[-1]
			var err=img.save_png(path)
			print("ArtBenchmark ",img.get_size()," ",path," result ",err)
			get_tree().quit(err)

func atmosphere():
	var ink=preload("splat.gdshader")
	for spec in [[-2.6,-5.41,2.,-.68],[2.65,5.69,1.88,.28],[-5.47,2.52,1.24,2.27],[-1.4,6.45,.94,-.79],[4.07,-3.84,1.07,1.13]]:
		var brush=material(ink,{"sheet":preload("Bursts.png"),"cell":7,"hue":Vector3(.32,.021,.017),"fade":.78})
		var mark=surface($Temple,panel(spec[2]*1.3,spec[2],true),brush,local_pt(spec[0],spec[1],.031),-73)
		mark.rotation.y=spec[3]
	cinders()
