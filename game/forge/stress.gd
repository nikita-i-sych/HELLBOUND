extends SceneTree

func _initialize():
	call_deferred("sample")

func sample():
	root.size=Vector2i(1280,720)
	var scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	var game=scene.game
	var s=game.s
	game.rng.seed=451
	for id in [2,3,4]: game.join(id)
	s.oath=true
	s.run=8
	game.start_run()
	s.done=range(1,9)
	game.enter(0,-1)
	scene.set_physics_process(false)
	var rng=RandomNumberGenerator.new()
	rng.seed=14
	for m in s.foes.values():
		m.walk=true
		m.p=game.slide(Vector2(rng.randf_range(-8,8),rng.randf_range(-4,8)))
		if m.id%7==0:
			m.wind=.4
			m.duration=.7
	for i in 64:
		game.shoot(1234,Vector2.ZERO,Vector2.RIGHT.rotated(i*TAU/64.),6.,10.,"ff5626",false,true,i%6)
	for i in 24: game.drop(Vector2(i%8*2-7,i/8*3),0,1)
	var frames=[]
	var prev=0
	for i in 410:
		await process_frame
		s.tm+=.016
		for b in s.shots: b.p=b.v.normalized()*(1.+fmod(i*.06+b.id*.39,7.))
		for m in s.foes.values():
			m.p+=Vector2.RIGHT.rotated(i*.04+m.id)*.018
		var now=Time.get_ticks_usec()
		if i>=90: frames.append((now-prev)/1000.)
		prev=now
	frames.sort()
	var ms=frames.reduce(func(a,b): return a+b,0.)/frames.size()
	print("STRESS render only ",root.get_texture().get_image().get_size()," players 4 foes ",s.foes.size()," shots ",s.shots.size()," mean FPS ",1000./ms," p95 ms ",frames[int(frames.size()*.95)])
	scene.shutdown()
