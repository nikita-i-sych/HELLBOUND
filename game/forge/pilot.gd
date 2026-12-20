extends RefCounted
const Run=preload("res://run.gd")
func path(g):
	var s=g.s
	if s.room==s.boss: return -1
	var queue=[s.room]
	var via={}
	for at in s.rooms.size():
		if at>=queue.size(): break
		var room=queue[at]
		if not room in s.done: return via[room]
		for d in 4:
			var n=s.rooms.find(s.rooms[room]+Run.DIR[d])
			if g.open(n) and not queue.has(n):
				via[n]=d if room==s.room else via[room]
				queue.append(n)
	return -1

func play(count,seed_value,whole=false):
	var g=Run.new()
	g.rng.seed=seed_value
	for i in count: g.join(i+1)
	g.start_run()
	var s=g.s
	var history=[]
	var last=-1
	var door=-1
	var was=-1
	var last_move=0
	var last_kills=0
	for i in (720000 if whole else 72000):
		if s.hub or (s.world>1 if whole else s.loc==2): break
		if i%6==0:
			if last!=s.serial or last_kills!=s.kills: last_move=i
			last_kills=s.kills
			if i-last_move>4800: break
			if last!=s.serial:
				last=s.serial
				history.append(str(s.kind)+"@"+str(int(s.tm)))
				if s.room==s.boss: print("BOSS hp ",s.party.values().map(func(p): return int(p.hp)))
				if whole and s.room==0: print("WORLD ",s.world," location ",s.loc," t ",s.tm," kills ",s.kills," alive ",g.living())
			if s.room in s.done and was!=s.serial:
				last_move=i
				door=path(g)
				was=s.serial
			for id in s.party:
				var p=s.party[id]
				if p.hp<=0: continue
				if not p.picks.is_empty():
					var index=0
					for priority in [22,13,31,40,18,24,16,27,19,10,7,3,1]:
						if priority in p.picks:
							index=p.picks.find(priority)
							break
					g.command(id,"pick",index)
				var target=null
				var move=Vector2.ZERO
				var aim=Vector2.ZERO
				var mask=0
				for m in s.foes.values():
					if m.ward:
						target=m
						break
					if target==null or p.p.distance_to(m.p)<p.p.distance_to(target.p): target=m
				var walker={p=p.p,repath=0.,way=p.p}
				if target:
					aim=target.p
					var d=p.p.distance_to(aim)
					move=g.Director.route(g,walker,aim)
					if d<(2.1 if id<=2 else 5.2): move=Vector2.ZERO
					if id>2 and d<4.2: move=p.p.direction_to(aim).rotated(2.18)
					if d<(3. if id<=2 else 9.): mask=25 if id==1 else 27
					if id==1 and d<4.2 and p.cd[3]<=0: mask=8
					if id==1 and d>4.5 and p.cd[2]<=0: mask=4
					if target.wind>0 and target.wind<.24 and d<3.6 and p.cd[2]<=0:
						move=p.p.direction_to(aim).rotated(1.84) if id!=1 else p.p.direction_to(aim)
						mask=4
					if id==1 and d<3.1 and p.cd[1]<=0 and p.charge<.78 and p.cd[3]>.3: mask=2
					for item in s.loot:
						if item[1]==1 and p.hp<p.maxhp*.79 and p.p.distance_to(item[2])<7.:
							move=g.Director.route(g,walker,item[2])
							break
				elif s.room in s.done:
					if door>=0: aim=g.gate_pos(door)
					elif not s.portal: aim=Vector2(0,4)
					if s.room==s.shrine and not p.blessed:
						aim=g.SHRINE
						if p.p.distance_to(aim)<2.4: g.command(id,"use")
					if s.room==s.shop and i-last_move<180:
						aim=g.SHRINE
						if p.p.distance_to(aim)<2.4 and not p.store: g.command(id,"use")
						if p.store:
							for fallen in s.party:
								if s.party[fallen].hp<=0: g.command(id,"buy",-fallen)
							for idx in [3,0,1,2]: g.command(id,"buy",idx)
							g.command(id,"use")
					if s.room!=s.boss and i-last_move<150:
						var near=9.
						for item in s.loot:
							var dist=item[2].distance_to(p.p)
							if dist<near and (item[1]==0 or p.hp<p.maxhp):
								aim=item[2]
								near=dist
					move=g.Director.route(g,walker,aim)
				else:
					for v in s.loot:
						if v[1]==1 and p.hp<p.maxhp and p.p.distance_to(v[2])<5.: move=p.p.direction_to(v[2])
				g.inputs[id]={aim=aim,move=move,mask=mask}
		g.tick(1./60)
	if whole:
		print("END world ",s.world," location ",s.loc," seconds ",s.tm," kills ",s.kills," alive ",g.living() if not s.hub else 0)
		return s.world>1
	print(count,"/",seed_value," complete=",s.loc==2," t=",int(s.tm)," kills=",s.kills," rooms=",history," pos=",s.party[1].get("p")," hp=",s.party[1].get("hp"))
	if s.loc!=2 and not s.hub:
		for p in s.party.values(): print("player ",p.p," door ",door," ",s.half," target ",g.inputs[s.party.find_key(p)])
		for m in s.foes.values(): print("foe ",m.p)

	return s.loc==2
