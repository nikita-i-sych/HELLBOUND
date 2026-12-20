extends SceneTree
# Cinematography regression. Drive the same server input as a four-person session.
func _initialize():
	call_deferred("record")

func record():
	var main=load("res://main.tscn").instantiate()
	root.add_child(main)
	main.testing=false
	main.set_physics_process(false)
	var g=main.game
	g.rng.seed=451
	for id in [2,3,4]: g.join(id)
	g.start_run()
	var s=g.s
	main.arena.cursor_enabled=true
	if OS.get_cmdline_user_args().has("bridge"):
		s.kinds[0]=2
		g.enter(0,-1)
	elif OS.get_cmdline_user_args().has("regent"):
		g.enter(s.boss,-1)
	for f in 360:
		for id in s.party:
			var p=s.party[id]
			if p.hp<=0: continue
			if not p.picks.is_empty(): g.command(id,"pick",0)
			var m=null
			for enemy in s.foes.values():
				if m==null or enemy.p.distance_to(p.p)<p.p.distance_to(m.p): m=enemy
			var move=Vector2.ZERO
			var aim=Vector2.ZERO
			var mask=0
			if m:
				aim=m.p
				var d=p.p.distance_to(aim)
				move=g.Director.route(g,{p=p.p,way=p.p,repath=0.},aim)
				if d<(2.35 if id<=2 else 6.5): move=Vector2.ZERO
				if id>2 and d<4.2: move=p.p.direction_to(aim).rotated(1.95)
				if d<(3. if id<=2 else 11.): mask=1
				if id==4 and f in [17,199]: mask=8
				if id==4 and f in [51,165]: mask=2
				if id==3 and f==70: mask=4
				if id==2 and f==81: mask=2
				if id==1 and f==99: mask=8
				if id==1 and f>152 and f<187: mask=2
				if id==1 and f==247: mask=16
				if id==1 and f==264: mask=4
				if id==2 and f==113: mask=8
				if id==2 and f==239: mask=16
				if id==3 and f==140: mask=16
				if id==4 and f==288: mask=16
			g.inputs[id]={move=move,aim=aim,mask=mask}
			if id==1: main.arena.cursor_point=g.limit(aim)
		for j in 2: g.tick(1.0/60)
		await RenderingServer.frame_post_draw
		if f in [31,47,63,82,113,225,276]:
			root.get_texture().get_image().save_png("res://build/review/party%d.png"%f)
	print("party replay: ",s.kills," kills; wave ",s.wave,"; time ",s.tm)
	main.shutdown()
