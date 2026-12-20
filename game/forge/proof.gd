extends SceneTree

var scene
func _initialize():
	call_deferred("start")

func snap(key,wait=5):
	for i in wait:
		if not scene.is_processing(): scene.hud.time+=1./60.
		scene.hud.queue_redraw()
		await process_frame
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	image.save_png("res://build/proof-"+key+".png")
	print("PROOF ",key," ",image.get_size())

func start():
	scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	var game=scene.game
	var hud=scene.hud
	var s=game.s
	scene.prefs.show_fps=true
	s.run=1
	s.unlocked=false
	game.rng.seed=451
	await snap("hub",130)
	scene.action("settings")
	await snap("settings",28)
	scene.prefs.show_fps=false
	hud.panel=""
	game.command(1,"select",3)
	for id in [2,3,4]: game.join(id)
	await snap("party")
	game.command(1,"start")
	game.wake()
	var p=s.party[1]
	var n=0
	for i in 145:
		await physics_frame
		if i%6==0:
			for id in s.party:
				var member=s.party[id]
				var near=null
				for foe in s.foes.values():
					if near==null or member.p.distance_to(foe.p)<member.p.distance_to(near.p): near=foe
				if near!=null: game.inputs[id]={move=Vector2.ZERO,aim=near.p,mask=25}
				if id==1 and near!=null: scene.pending=25
		if i in [3,52,84,125]:
			await snap("battle"+str(n),1)
			n+=1
	scene.set_physics_process(false)
	scene.arena.cursor_point=game.slide(p.p+Vector2(-1,2.4))
	game.drop(p.p+Vector2(1.7,-2),0,3)
	game.drop(p.p+Vector2(3.1,-.8),1,1)
	await snap("aim")
	if not s.foes.is_empty():
		scene.arena.cursor_point=s.foes.values()[0].p
		scene.arena.target_lock=true
		await snap("lock")
	hud.panel="map"
	await snap("map")
	hud.panel="stats"
	await snap("stats")
	hud.panel=""
	# Use a populated inventory and an outstanding offer to exercise layout.
	for item in [8,17,11,40,41,42,43]: game.buff(p,item)
	s.fx.clear()
	scene.arena.target_lock=false
	scene.arena.cursor_point=game.slide(p.p+Vector2(-1,2.4))
	await snap("loot")
	scene.set_process(false)
	hud.inspect=true
	await snap("tab")
	hud.inspect=false
	p.picks=[40,42,11]
	hud.time+=1.
	await snap("choices",25)
	p.picks.clear()
	game.clear_room()
	s.foes.clear()
	game.enter(s.shop,-1)
	p.store=true
	scene.set_process(true)
	await snap("store",14)
	p.store=false
	hud.panel="map"
	await snap("route",12)
	scene.shutdown()
