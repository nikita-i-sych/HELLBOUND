extends RefCounted

# Server only. Costs are spent per reinforcement, never on a dead player's slot.
const COST=[2,3,5,3,5]
static func plan(g):
	var s=g.s
	var cleared=s.done.size()
	var live=g.living()
	var ranged=0
	for p in s.party.values():
		if p.hp>0 and not p.offline and p.hero>=2: ranged+=1
	var tier=mini(9,cleared+g.depth()+int(s.wave/2.)+mini(3,int((s.run-1)/2.)))
	var budget=(11 if s.oath else 8)+mini(tier,8)+4*(live-1)+s.wave
	var units=[]
	var recipe=[[0,1,0],[3,0,1],[2,1,0],[4,0,3],[2,4,0],[3,1,3],[4,2,1]]
	var base=recipe[(s.wave+cleared+s.kind-1)%recipe.size()]
	if ranged>0 and s.wave%2==0: units.append(3)
	elif live>ranged and tier>=3: units.append(1)
	for k in units: budget-=COST[k]
	for k in base:
		if budget>=COST[k]:
			units.append(k)
			budget-=COST[k]
	while budget>=2 and units.size()<6+(live-1)*2:
		var k=g.rng.randi_range(0,4)
		if COST[k]>budget or units.count(k)>=(1 if k in [2,4] else 2): k=0
		budget-=COST[k]
		units.append(k)
	if s.wave==s.waves:
		units[0]=[2,3,1,4,0,2,3,0,1][s.kind]
		units.append(0)
	s.reserve=units.slice(ceili(units.size()*.58)) if units.size()>3 else []
	s.delay=4.8+.65*live
	deploy(g,units.slice(0,units.size()-s.reserve.size()),tier,cleared,s.wave==s.waves)

static func deploy(g,units,tier,cleared,finale=false):
	var s=g.s
	for i in units.size():
		var v=g.spawn_point()
		g.spawn(v,units[i])
		var m=s.foes[g.uid]
		m.cd+=i*.095
		if finale and i==0:
			m.captain=true
			m.elite=2
			m.maxhp=(448+cleared*31)*(1.+(g.living()-1)*.62)*(1.+g.depth()*.13)
			m.hp=m.maxhp
		elif i==0 and (s.oath or tier>=3 and (s.wave+cleared)%2==0):
			m.elite=1+(tier+s.wave)%2
			m.maxhp*=1.28
			m.hp=m.maxhp
		g.fx("ring",v,"c25131",.83,.52)

static func advance(g,dt):
	var s=g.s
	if s.room in s.done: return
	if not s.reserve.is_empty():
		s.delay-=dt
		if s.delay<=0 or s.foes.is_empty():
			deploy(g,s.reserve,s.done.size()+g.depth(),s.done.size())
			s.reserve=[]
	if s.foes.is_empty():
		for p in s.party.values():
			if p.hp>0 and not p.offline and (p.pending>0 or not p.picks.is_empty()): return
		s.next_wave-=dt
		if s.next_wave<=0 and s.wave<s.waves: g.wave()
		return
	s.heat-=dt
	if s.heat<=0:
		s.heat=4.25
		s.cycle+=1
		for i in s.traps.size():
			if s.traps.size()==1 or (i+s.cycle)%2==0: g.zone(-1,"eruption",s.traps[i],1.77,1.3)

static func sight(s,a,b):
	for rock in s.rocks:
		if Geometry2D.get_closest_point_to_segment(rock,a,b).distance_to(rock)<.92: return false
	return true

static func route(g,m,destination):
	var v=destination-m.p
	var clear=sight(g.s,m.p,destination)
	if clear:
		for i in range(1,ceili(v.length()/1.25)):
			if not g.Layout.inside(g.s.kind,m.p+v.normalized()*i*1.25,.32):
				clear=false
				break
	if clear: return v.normalized()
	if m.repath<=0 or m.p.distance_to(m.way)<.25:
		var a=g.Layout.anchor(g.nav,m.p)
		var b=g.Layout.anchor(g.nav,destination)
		var path=g.nav.get_point_path(a,b)
		m.way=destination
		if path.size()>=2: m.way=path[1]
		m.repath=.23
	return m.p.direction_to(m.way)

static func choose(g,m):
	var best=INF
	var target=null
	for p in g.s.party.values():
		if p.hp<=0 or p.offline: continue
		var score=m.p.distance_to(p.p)
		if m.k==3 and p.hero>=2: score-=2.7
		if m.k==4: score+=p.hp/p.maxhp*3.
		if score<best:
			target=p
			best=score
	return target

static func windup(g,m,p,reach):
	var s=g.s
	var k=m.k
	m.target=p.p
	m.state="wind"
	m.pattern=[0,1,0,3,4,0][k]
	m.phase+=1
	if k==5:
		if s.loc==1:
			var tier=1+int(m.hp<=m.maxhp*.68)+int(m.hp<=m.maxhp*.32)
			if tier>m.tier:
				m.tier=tier
				for i in tier:
					g.spawn(g.spawn_point(),4 if i==0 else 3)
					if i==0:
						m.seal=g.uid
						var priest=s.foes[g.uid]
						priest.ward=true
						priest.maxhp=305.*(1.+(g.living()-1)*.51)
						priest.hp=priest.maxhp
						g.notice("Разбейте печать  •  Убейте связанного жреца")
				g.fx("quake",m.p,"ed4924",4.,.7)
			m.pattern=[[1,3,0,1],[2,3,4,0],[4,3,2,3,0]][tier-1][(m.phase-1)%(5 if tier==3 else 4)]
			if m.pattern==0 and m.p.distance_to(p.p)>reach: m.pattern=3
			if tier==3 and m.pattern==2:
				for i in 6: g.zone(m.id,"eruption",g.limit(m.p+Vector2.RIGHT.rotated(TAU*i/6.)*4.4),1.6,1.8)
		else: signature(g,m,p)
	if m.pattern==3:
		m.target=m.p
		for j in 35:
			var next=g.slide(m.target+m.dir*.24)
			if next.distance_to(m.target+m.dir*.24)>.05: break
			m.target=next
			if m.p.distance_to(m.target)>m.p.distance_to(p.p)+1.4: break
	if m.pattern==4:
		for ally in s.party.values():
			if ally.hp<=0 or ally.offline: continue
			g.zone(m.id,"eruption",ally.p,2.1 if k==5 else 1.77,1.27)
			if k==5: g.zone(m.id,"eruption",g.limit(ally.p+ally.motion*.62),1.75,1.62)
	m.wind=[.54,.66,.92,.62,.86,1.04][k]-.08*(m.tier-1)
	m.duration=m.wind

static func signature(g,m,p):
	var s=g.s
	var tier=1+int(m.hp<=m.maxhp*.61)+int(m.hp<=m.maxhp*.28)
	if tier>m.tier:
		m.tier=tier
		g.fx("quake",m.p,"ef5723",3.3,.61)
		# Rotate the safe lanes between phases.
		for i in 3+tier:
			var center=m.p+Vector2.RIGHT.rotated(TAU*(i+.33*s.loc)/(3+tier))*4.1
			if g.Layout.inside(s.kind,center): g.zone(m.id,"eruption",center,1.43,1.44)

	m.pattern=0 if m.p.distance_to(p.p)<2.5 and m.phase%2==0 else 1+(m.phase+s.loc)%3
	match s.loc:
		2: m.pattern=2 if m.phase%2 else 1
		3,8:
			if m.phase%2 and s.foes.size()<5: g.spawn(g.spawn_point(),3 if s.loc==3 else 1)
		4: m.pattern=3 if m.phase%2 else 0
		5,9:
			for ally in s.party.values():
				if ally.hp>0 and not ally.offline: g.zone(m.id,"eruption",ally.p,1.8,1.15)
		6:
			if m.phase%2: m.pattern=3
			m.hp=minf(m.maxhp,m.hp+minf(62.,m.maxhp*.012)) if m.phase%3==0 else m.hp
		7:
			for i in 4: g.zone(m.id,"eruption",g.limit(m.p+m.dir*(1.9+i*2.15)),1.28,1.1)
		10:
			for i in 6: g.zone(m.id,"eruption",g.limit(p.p+Vector2.RIGHT.rotated(TAU*i/6.)*3),1.48,1.45)
			if m.phase%3==0 and s.foes.size()<5: g.spawn(m.p,4)

static func resolve(g,m,reach):
	var k=m.k
	var amount=[10,9,22,14,15,28][k]
	m.anim=.32
	m.state="rest"
	m.rest=[.48,.29,.88,.62,.53,.78][k]
	m.cd=[1.32,2.24,2.1,1.95,3.8,1.43][k]/(1.+.017*mini(g.s.run-1,10)+.13*(m.tier-1)+.24*int(m.elite==1))
	match m.pattern:
		0:
			for ally in g.s.party.values():
				if m.p.distance_to(ally.p)<reach and sight(g.s,m.p,ally.p): g.hurt(ally,amount,m.id)
			g.fx("smash" if k in [2,5] else "ring",m.p,"ff382b",reach,.37)
		1,2:
			var count=1 if k==1 else (5+m.tier*2 if m.pattern==1 else 12+m.tier*2)
			for i in count:
				var turn=(i-(count-1)*.5)*.212 if m.pattern==1 else i*TAU/count
				g.shoot(m.id,m.p,m.dir.rotated(turn),7.6 if m.pattern==1 else 5.2,amount*.79,"ff5626",false,true)
		3: m.state="rush"
	if k==4 and not m.ward:
		# Support one wounded non-boss per incantation. The tether reveals the priest.
		var ally=null
		for other in g.s.foes.values():
			if other.k in [4,5] or other.hp>=other.maxhp or other.p.distance_to(m.p)>5.8: continue
			if ally==null or other.hp/other.maxhp<ally.hp/ally.maxhp: ally=other
		if ally:
			ally.hp=minf(ally.maxhp,ally.hp+minf(28.,ally.maxhp*.13))
			g.fx("link",m.p,"96ff82",1.,.51,ally.p)
	if m.elite==2: g.zone(m.id,"eruption",m.p,2.43,1.12)

static func act(g,m,dt):
	var k=m.k
	m.walk=false
	m.repath-=dt
	m.cd-=dt
	if m.stun>0:
		if m.state=="wind" and m.stun>.28:
			m.state="rest"
			m.rest=.38
			m.cd=.71
			m.wind=0.
		return
	if m.captain:
		m.salvo-=dt
		if m.salvo<=0:
			m.salvo=4.7
			for i in 8:
				var pos=m.p+Vector2.RIGHT.rotated(i*TAU/8.+m.phase*.32)*3.1
				if g.Layout.inside(g.s.kind,pos): g.zone(m.id,"eruption",pos,1.,1.24)
	var reach=[1.67,9.,2.52,6.4,8.6,3.55][k]
	if m.seal and g.s.foes.has(m.seal):
		m.state="rest"
		m.wind=0.
		m.rest=.6
		m.salvo-=dt
		if m.salvo<=0:
			m.salvo=2.4
			for i in 10: g.shoot(m.id,m.p,Vector2.RIGHT.rotated(i*TAU/10.),4.6,13.,"f64535",false,true)
		return
	if m.state=="wind":
		m.wind-=dt
		if m.wind<=0: resolve(g,m,reach)
		return
	if m.state=="rush":
		m.p=g.slide(m.p.move_toward(m.target,dt*(14. if k==5 else 17.)))
		m.walk=true
		for p in g.s.party.values():
			if p.p.distance_to(m.p)<(1.59 if k==5 else .96):
				g.hurt(p,29 if k==5 else 15,m.id)
		m.rest-=dt
		if m.p.distance_to(m.target)<.1 or m.rest<=0:
			m.state="rest"
			m.rest=.7
			m.cd+=.7
			g.fx("dust",m.p,"d4ad8c",1.56,.43,m.dir)
		return
	if m.state=="rest":
		m.rest-=dt
		if m.rest>0: return
		m.state="move"
	var p=choose(g,m)
	if p==null: return
	var v=p.p-m.p
	var d=v.length()
	var aim=v.normalized()
	m.dir=Vector2.RIGHT.rotated(lerp_angle(m.dir.angle(),aim.angle(),minf(1.,dt*(4. if k==2 else 15.))))
	var visible=sight(g.s,m.p,p.p)
	if m.cd<=0 and (d<reach or k==5 and d<12.) and (visible or k==4) and m.dir.dot(aim)>.91:
		windup(g,m,p,reach)
		return
	var dir=route(g,m,p.p)
	var flank=1. if (m.id+m.phase)%2 else -1.
	if k in [1,4] and d<reach*.92 and visible:
		dir=(aim.orthogonal()*flank*.87+aim*clampf((d-5.8)*.72,-1.,1.)).normalized()
		if g.slide(m.p+dir*.54).distance_to(m.p)<.39: dir=-dir
	elif k==3 and d<7. and m.cd>.25: dir=(dir+aim.orthogonal()*flank*1.42).normalized()
	elif d<reach*.63 and k in [0,2,5]: dir=Vector2.ZERO
	for other in g.s.foes.values():
		if other.id==m.id: continue
		var diff=m.p-other.p
		if diff.length_squared()<1.55: dir+=diff.normalized()*(1.25-diff.length())*1.32
	m.walk=dir.length()>.05
	var speed=[2.52,2.21,1.87,3.59,1.81,2.71][k]*(1.31 if m.elite==1 else 1.)
	m.p=g.slide(m.p+dir.limit_length()*dt*speed)
