extends SceneTree
# Fixed-step input replay in the actual game. Only the opponent is a training dummy.
func _initialize():
	call_deferred("record")

func record():
	var main=load("res://main.tscn").instantiate()
	root.add_child(main)
	main.muted=false
	main.testing=false
	main.set_physics_process(false)
	var g=main.game
	g.rng.seed=451
	g.command(1,"start")
	g.wake()
	var s=g.s
	s.foes.clear()
	s.reserve.clear()
	s.ttl=0
	var p=s.party[1]
	var folder="res://build/review/frames"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	main.arena.detail=true
	main.arena.reel=true
	g.spawn(Vector2(1.37,.8),2)
	var m=s.foes.values()[0]
	m.hp=2000.
	m.maxhp=2000.
	p.p=Vector2(-1.41,.4)
	for f in 186:
		var mask=0
		var move=Vector2.ZERO
		if f>=11 and f<60: mask=1
		if f>=76 and f<=107: mask=2
		if f==131: mask=8
		if f==161: mask=4
		if f>=66 and f<=75: move=Vector2.RIGHT
		m.stun=1.
		m.state="rest"
		m.p=m.p.move_toward(Vector2(1.35,.8),.085)
		g.inputs[1]={move=move,aim=m.p,mask=mask}
		for j in 2: g.tick(1.0/60)
		await RenderingServer.frame_post_draw
		var rig=main.arena.rigs[1]
		if f%4==0: print(f," ",rig.motion.current," ",snappedf(rig.motion.elapsed,.01)," hp ",m.hp)
		if not OS.has_feature("movie") and not "--write-movie" in OS.get_cmdline_args(): root.get_texture().get_image().save_png(folder+"/%03d.png"%f)
	main.shutdown()
