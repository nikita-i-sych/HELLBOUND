extends SceneTree
const Run=preload("res://run.gd")
const Pref=preload("res://preferences.gd")
var count=0
var failed=0
func check(ok,msg):
	count+=1
	if not ok:
		failed+=1
		push_error(msg)

func _initialize():
	call_deferred("exercise")

func exercise():
	var a=Pref.new()
	check(not a.show_fps,"fps default off")
	a.file="user://options-test-"+str(OS.get_process_id())+".cfg"
	a.volume=32
	a.shake=-10
	a.show_fps=true
	a.apply()
	var b=Pref.new()
	b.file=a.file
	b.restore()
	check(b.show_fps and b.shake==0 and b.volume==32,"load local settings")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(a.file))
	var g=Run.new()
	g.rng.seed=451
	for id in 4: g.join(id+1)
	var s=g.s
	var p=s.party[1]
	var q=s.party[2]
	g.inputs[1]={move=Vector2.UP.rotated(-PI/4)}
	for i in 12: g.lobby(1./60)
	check(p.walk and p.p.rotated(PI/4).y<2.,"walk")
	p.p=g.PODS[1].rotated(-PI/4)
	q.p=g.PODS[0].rotated(-PI/4)
	g.command(1,"use")
	g.command(2,"use")
	check(p.hero==1 and q.hero==0,"physical swap")
	p.p=g.PORTAL.rotated(-PI/4)
	g.command(1,"use")
	check(s.launch>0,"portal")
	for i in 184: g.lobby(1./60)
	check(s.arrival and not s.hub,"countdown")
	g.wake()
	p=s.party[1]
	q=s.party[2]
	check(s.foes.size()>=24 and s.waves==1 and s.reserve.is_empty(),"single wave")
	for m in s.foes.values(): check(g.nearest(m.p).p.distance_to(m.p)>=4.,"spawn distance")
	check(g.visible_rooms().size()==10 and s.secret not in g.visible_rooms() and g.map_mark(s.secret)=="","secret")
	s.discovered=true
	check(g.map_mark(s.secret)=="?" and g.visible_rooms().size()==11,"map reveal")
	s.foes.clear()
	s.rocks.clear()
	g.spawn(Vector2.ZERO,0)
	var mob=s.foes.values()[0]
	mob.hp=100.
	mob.maxhp=100.
	g.wound(mob,85.,p)
	g.wound(mob,800.,q)
	check(p.xp>q.xp and q.xp>0 and s.party[3].xp==0,"shared XP by actual damage")
	check(q.stats.kills==1 and q.stats.dealt==15 and p.stats.dealt==85,"no overkill")
	g.spawn(Vector2.ZERO,0)
	mob=s.foes.values()[0]
	mob.hp=1.
	mob.poison=1.
	mob.dot=100.
	mob.dot_owner=1
	g.enemy(mob,.1)
	check(p.stats.kills==1 and p.stats.dealt==86,"poison author")
	p.guard=.01
	p.inv=0.
	g.hurt(p,20.,0)
	check(is_equal_approx(p.stats.taken,9.),"physical cap")
	p.inv=0.
	g.hurt(p,20.,0,true)
	check(is_equal_approx(p.stats.taken,29.),"magic type")
	g.restore(p,999,q)
	check(q.stats.healed==29 and p.hp==p.maxhp,"actual healing")
	g.suspend(2)
	q.inv=0.
	g.hurt(q,100.,0)
	check(q.hp==q.maxhp and g.nearest(q.p)!=q,"offline protection")
	g.resume(2)
	var mage=s.party[4]
	mage.crit=0.
	g.buff(mage,42)
	g.buff(mage,43)
	g.spawn(Vector2.ZERO,0)
	mob=s.foes.values()[0]
	g.damage(mob,30,mage)
	check(is_equal_approx(mage.stats.dealt,g.sheet(mage).damage),"intellect")
	s.kind=2
	s.half=g.Layout.HALF[2]
	var gap=Vector2(5.,3.5)
	check(not g.Layout.inside(2,gap),"hole fixture")
	for hostile in [true,false]:
		s.shots.clear()
		g.shoot(4,gap,Vector2.RIGHT,17.,10.,"fff",false,hostile)
		g.step_shots(.02)
		check(s.shots.size()==1,"cross gap")
		check(is_equal_approx(s.shots[0].v.length(),17. if hostile else 21.25),"velocity")
		s.shots[0].p.x=s.half.x+.1
		g.step_shots(.01)
		check(s.shots.is_empty(),"outer boundary")
	s.rocks=[Vector2(5.,1.)]
	g.shoot(4,Vector2(4.9,1),Vector2.RIGHT,10.,10.,"fff")
	g.step_shots(.01)
	check(s.shots.is_empty(),"column blocks")
	mob.p=Vector2(5.,5.4)
	var hp=mob.hp
	g.area(mage,Vector2(5.,1.5),4.4,11.)
	check(mob.hp<hp,"area across gap")
	p.p=mob.p
	p.inv=0.
	g.zone(-1,"eruption",Vector2(5.,1.5),4.4,.01)
	g.step_zones(.02)
	check(p.hp<p.maxhp,"enemy area across gap")
	s.loot=[]
	g.drop(p.p,0,9)
	g.pickups(.05)
	check(p.gold==0,"drop not instant")
	s.tm+=.51
	g.pickups(.05)
	check(p.gold==9 and q.gold==0,"personal coins")
	g.drop(p.p,1,1)
	q.hp=10.
	s.tm+=1.
	g.pickups(.03)
	check(p.hp==p.maxhp and q.hp==10.,"personal flask")
	for i in 80: g.drop(Vector2(i*2,0),0,1)
	check(s.loot.size()<=32,"bounded loot")
	s.tm+=5.1
	g.pickups(.016)
	check(s.loot.is_empty(),"coins expire")
	g.buff(p,40)
	g.drop(p.p+Vector2.RIGHT*3.5,0,5)
	s.tm+=1.
	for i in 40: g.pickups(.016)
	check(p.gold==14,"magnet")
	p.pending=2
	g.offer(p)
	p.inv=0.
	g.inputs[1]={move=Vector2.RIGHT,mask=1,aim=p.p+Vector2.RIGHT}
	for i in 8: g.step_player(1,p,1./60.)
	check(p.walk and p.stamp>0 and p.picks.size()==3,"nonblocking offer")
	var serial=p.pick_serial
	g.command(1,"pick",0)
	check(p.pick_serial>serial and p.picks.size()==3,"next offer")
	var total_damage=p.stats.dealt
	g.wipe()
	check(s.party[1].stats.dealt==total_damage and total_damage>=86 and s.party[1].items.is_empty(),"lobby stats survive wipe")
	var scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.game.start_run()
	var actor=scene.game.s.party[1]
	actor.pending=2
	scene.game.offer(actor)
	var hud=scene.hud
	hud.offer_id=actor.pick_serial
	hud.appeared=hud.time
	scene.action("pick",1)
	check(actor.items.is_empty(),"block accidental offer")
	hud.time+=.29
	scene.action("pick",1)
	scene.action("pick",1)
	check(actor.items.size()==1 and actor.picks.size()==3,"one click one level")
	for k in [KEY_M,KEY_J,KEY_ESCAPE]:
		var input=InputEventKey.new()
		input.physical_keycode=k
		input.pressed=true
		scene._input(input)
		check(hud.panel=={KEY_M:"map",KEY_J:"stats",KEY_ESCAPE:""}[k],"toggle")
		if k!=KEY_ESCAPE:
			scene.pending=1
			scene.sample()
			check(scene.game.inputs[1].mask==0,"panel eats attack")
	print("Assertions: ",count," failures: ",failed)
	scene.queue_free()
	await process_frame
	quit(1 if failed else 0)
