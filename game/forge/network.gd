extends SceneTree
# Five real processes. The fixture controls encounter setup on the host only.
# Clients must use the same commands and snapshots as a player in the GUI.
var scene
var args=OS.get_cmdline_user_args()
var phase=0
var started=0.
var total=0.
var buyer=0
var fallen=0
var leaving=0
var server=false
var asked=false
var countdown=false
var chosen=false

func _initialize():
	call_deferred("start")

func start():
	scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	server=args.has("server")
	while total<18.:
		await physics_frame
		total+=1./60.
		var s=scene.game.s
		if server: host(s)
		else: client(s)
		if phase==99:
			print("NET PASS ",("server" if server else "unauthorized" if args.has("invalid") else "client")," t ",total)
			scene.shutdown()
			return
	print("NET FAIL ",scene.mode," step ",phase," party ",scene.game.s.party.size()," time ",scene.game.s.tm," room ",scene.game.s.room)
	quit(1)

func next():
	phase+=1
	started=total

func host(s):
	match phase:
		0:
			if s.party.size()!=4 or total<2.6: return
			if s.party[2].hero!=2 or s.party[3].hero!=1: return
			for guest in [2,3,4]:
				if s.party[guest].p.rotated(PI/4).y>=2.1: return
			var heroes=[]
			for p in s.party.values():
				if p.hero in heroes: return
				heroes.append(p.hero)
			buyer=s.party.keys()[1]
			fallen=s.party.keys()[2]
			leaving=s.party.keys()[3]
			print("NET HUB moved and swapped")
			s.party[1].p=scene.game.PORTAL.rotated(-PI/4)
			scene.action("use")
			next()
		1:
			if s.arrival or s.tm<.7: return
			for id in [buyer,fallen,leaving]:
				if s.party[id].stamp==0: return
			var g=scene.game
			var victim=s.foes.values()[0]
			g.damage(victim,99999.,s.party[buyer])
			for id in s.party: s.party[id].pending=2
			s.foes.clear()
			s.reserve.clear()
			g.clear_room()
			for d in 4:
				if not g.open(g.neighbor(d)): continue
				for id in s.party: s.party[id].p=g.slide(g.gate_pos(d))
				g.inputs[1]={move=g.DIR[d],aim=Vector2.ZERO,mask=0}
				g.pass_gate()
				break
			print("NET input and gate ",s.room," kills ",s.kills)
			next()
		2:
			if s.room<=0: return
			if total-started<.53 or s.party[buyer].items.size()!=1 or s.party[buyer].picks.size()!=3: return
			print("NET REWARD kills ",s.party[buyer].stats.kills," XP ",s.party[buyer].xp," gifts ",s.party[buyer].items.size())
			if s.party[buyer].xp<=0 or s.party[buyer].stats.kills!=1: return
			scene.game.enter(s.shop,-1)
			for id in s.party:
				var p=s.party[id]
				p.p=scene.game.SHRINE
				p.inv=0.
				p.pending=0
				p.picks=[]
				p.gold=110
			scene.game.hurt(s.party[fallen],99999.,-1)
			print("NET SHOP ",s.room," fallen ",s.party[fallen].hp," buyer ",buyer)
			next()
		3:
			var p=s.party[buyer]
			if p.gold!=20 or p.forge<0 or s.party[fallen].hp<=0 or p.store: return
			print("NET SHOP revived and equipped ",s.party[fallen].hp," gold ",p.gold)
			next()
		4:
			if leaving in s.party or leaving in scene.game.inputs: return
			print("NET dropout ",s.party.size())
			for p in s.party.values():
				p.inv=0.
				scene.game.hurt(p,99999.,-1)
			next()
		5:
			if not s.hub or total-started<2.: return
			if s.party.size()!=3: return
			scene.action("start")
			next()
		6:
			if total-started>.65: phase=99

func client(s):
	if args.has("invalid"):
		if scene.mode=="solo" and s.party.size()==1: phase=99
		return
	var id=scene.my_id()
	if phase==6 and scene.mode=="solo":
		phase=99
		return
	if not id in s.party: return
	var role=s.party.keys().find(id)
	match phase:
		0:
			if s.hub:
				if s.launch>0: countdown=true
				scene.set_meta("test_move",Vector2.UP.rotated(-PI/4) if s.party[id].p.rotated(PI/4).y>1.82 else Vector2.ZERO)
				if s.party.size()==4 and not asked and id in [2,3]:
					if id==2 or s.party[2].get("swap",-1)==2:
						scene.action("select",2 if id==2 else 1)
						asked=true
			elif countdown:
				scene.set_meta("test_move",Vector2.ZERO)
				scene.pending=4
				next()
		1:
			if s.hub or s.arrival or s.party[id].stamp==0: return
			print("NET CAST ",s.party[id].hero," serial ",s.serial)
			next()
		2:
			if s.room<=0 or s.kills<1: return
			var first=s.party[2]
			if first.stats.kills!=1 or first.xp<=0: return
			if id==2 and not chosen and first.picks.size()==3:
				chosen=true
				scene.choose.rpc_id(1,0,first.pick_serial)
				scene.choose.rpc_id(1,0,first.pick_serial)
			if first.items.size()!=1 or first.picks.size()!=3: return
			print("NET MAP ",hash(s.rooms)," with kill ",s.kills," XP ",s.party[id].xp)
			next()
		3:
			if s.room!=s.shop or s.party.size()!=4 or s.party.values()[2].hp>0: return
			if role==1:
				if s.lock>0: return
				scene.action("use")
			next()
		4:
			if role==1 and s.party[id].store:
				scene.action("buy",-s.party.keys()[2])
				scene.action("buy",0)
				scene.action("use")
				next()
			elif role!=1: next()
		5:
			if s.party.size()!=4 or s.party.values()[2].hp<=0 or s.party.values()[1].gold!=20 or s.party.values()[1].forge<0: return
			print("NET SYNC ",s.party.values()[1].items," revive ",s.party.values()[2].hp)
			next()
		6:
			if role==3:
				if total-started>.35 and not scene.leaving: scene.action("leave")
			elif s.hub and s.party.size()==3: next()
		7:
			if s.hub or s.party.size()!=3 or s.party[id].gold!=0 or not s.party[id].items.is_empty(): return
			print("NET fresh run ",s.run)
			phase=99
