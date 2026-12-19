extends RefCounted

var tree: AnimationTree
var clips: AnimationPlayer
var current=""
var elapsed=0.0
var was_moving=false
var facing=Vector2.ZERO
var last_action=-1
var attack=""
var attack_time=0.0
var pace=1.0

func _init(body):
	clips=body.find_children("*","AnimationPlayer",true,false)[0]
	tree=AnimationTree.new()
	body.add_child(tree)
	tree.anim_player=tree.get_path_to(clips)
	tree.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var graph=AnimationNodeBlendTree.new()
	var cross=AnimationNodeTransition.new()
	graph.add_node("Pose",cross)
	cross.xfade_time=.068
	var i=0
	for k in clips.get_animation_list():
		if k=="RESET": continue
		var anim=AnimationNodeAnimation.new()
		anim.animation=k
		if k in ["Idle","Walk","Run","Dazed"]: clips.get_animation(k).loop_mode=Animation.LOOP_LINEAR
		cross.add_input(k)
		cross.set_input_reset(i,true)
		graph.add_node(k,anim,Vector2(-440,80*i))
		graph.connect_node("Pose",i,k)
		i+=1
	graph.connect_node("output",0,"Pose")
	tree.tree_root=graph
	tree.active=true
	change("Idle")
	tree.advance(0.0)

func change(next):
	if next!=current:
		tree.set("parameters/Pose/transition_request",next)
		current=next
		elapsed=0.0

func step(p,dt):
	var event=p.get("stamp",0)
	if event!=last_action:
		last_action=event
		if event!=0:
			attack=[["Cleave","Cut","Backhand"][p.combo],"Crush","Ram","Quake","Oath"][p.act]
			pace=clampf(p.rate,1.0,1.85) if p.act==0 else 1.0
			attack_time=clips.get_animation(attack).length/pace
	var turn=facing.dot(p.dir)<.15 and facing!=Vector2.ZERO
	facing=p.dir
	var moving=p.walk and p.hp>0
	var next="Idle"
	if p.hp<=0: next="Death"
	elif p.get("stagger",0.0)>0: next="Dazed"
	elif p.charge>0: next="Gather"
	elif attack_time>0: next=attack
	elif p.flash>0 or current=="Hurt" and elapsed<.24: next="Hurt"
	elif current in ["Crush","Quake","Cleave"] or current=="Recover" and elapsed<.19: next="Recover"
	elif turn or current=="Pivot" and elapsed<.19: next="Pivot"
	elif moving:
		if not was_moving or current=="StartRun" and elapsed<.18: next="StartRun"
		else: next="Walk" if p.get("motion",Vector2.ZERO).length()<3.35 else "Run"
	elif was_moving or current=="Brake" and elapsed<.21: next="Brake"
	was_moving=moving
	change(next)
	if p.get("stop",0.0)>0 and p.hp>0:
		var mark={"Cut":.144,"Backhand":.144,"Cleave":.24,"Crush":.207,"Quake":.325}.get(current,0.)
		if mark>elapsed:
			tree.advance(mark-elapsed)
			attack_time-=(mark-elapsed)/pace
			elapsed=mark
		return
	var speed=pace if current==attack else 1.0
	tree.advance(dt*speed)
	elapsed+=dt*speed
	attack_time-=dt
