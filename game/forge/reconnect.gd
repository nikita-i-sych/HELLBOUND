extends SceneTree

func _initialize():
	call_deferred("exercise")

func exercise():
	var scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	var args=OS.get_cmdline_user_args()
	if args.has("restart"): scene.action("rejoin")
	var phase=0
	var seen=false
	for frame in 1400:
		await physics_frame
		var game=scene.game
		var s=game.s
		if scene.reconnecting: seen=true
		if phase==7 and not 2 in s.party:
			print("RECOVER PASS host")
			quit()
			return
		if not 2 in s.party: continue
		var p=s.party[2]
		if args.has("server"):
			if phase==0 and s.hub and not p.offline:
				# Drop a real ENet peer in the lobby and again mid-run.
				scene.peer.disconnect_peer(scene.slots.find_key(2))
				phase=1
			elif phase in [1,3,5] and p.offline:
				print("RESERVED ",phase)
				phase+=1
			elif phase==2 and not p.offline:
				game.command(2,"select",3)
				game.start_run()
				game.enter(s.shop,-1)
				p=s.party[2]
				p.lv=4
				p.gold=51
				p.xp=12
				p.hp=44.
				p.pending=3
				game.offer(p)
				p.items[11]=1
				p.stats.kills=13
				phase=3
			elif phase==4 and not p.offline and scene.timer-scene.last_input[2]<.03:
				await create_timer(.48).timeout
				scene.peer.disconnect_peer(scene.slots.find_key(2))
				phase=5
			elif phase==6 and not p.offline: phase=7
		elif not s.hub and scene.my_id()==2 and p.hero==3 and p.lv==4 and p.hp==44 and p.xp==12 and p.gold==51 and p.pending==2 and p.picks.size()==3 and 11 in p.items and p.stats.kills==13 and s.room==s.shop and seen and not scene.reconnecting:
			if args.has("restart"):
				scene.action("leave")
				await create_timer(.4).timeout
			print("RECOVER PASS ",args.has("restart"))
			quit()
			return
	print("RECOVER FAIL ",phase)
	quit(1)
