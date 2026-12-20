extends RefCounted

# Overlapping spans form the actual walkable surface. The same spans drive
# the masonry, navigation grid, controller, door thresholds and spawn checks.
const SHAPES=[
	[Rect2(-12,-12,24,24)],
	[Rect2(-19,-5,38,10),Rect2(-6,-15,12,30)],
	[Rect2(-18,-2,36,4),Rect2(-3,-13,6,26),Rect2(-12,-8,24,3),Rect2(-12,5,24,3),Rect2(-12,-8,4,16),Rect2(8,-8,4,16)],
	[Rect2(-25,-6,50,12),Rect2(-4,-12,8,24),Rect2(-17,-8,9,16),Rect2(8,-8,9,16)],
	[Rect2(-19,-13,38,26),Rect2(-6,-17,12,34)],
	[Rect2(-16,-7,32,14),Rect2(-10,-9,20,18),Rect2(-6,-15,12,30)],
	# Switchbacks, with two offset return passages.
	[Rect2(-18,-2,36,4),Rect2(-2,-16,4,32),Rect2(-11,-10,4,12),Rect2(-11,-10,13,4),Rect2(7,-2,4,12),Rect2(-2,6,13,4)],
	[Rect2(-10,-4,20,8),Rect2(-5,-8,10,16)],
	[Rect2(-7,-3,14,6),Rect2(-3,-7,6,14)]]
const HALF=[Vector2(12,12),Vector2(19,15),Vector2(18,13),Vector2(25,12),Vector2(19,17),Vector2(16,15),Vector2(18,16),Vector2(10,8),Vector2(7,7)]
const COLUMNS=[
	[Vector2(4,3),Vector2(4,-3)],
	[Vector2(-3,2),Vector2(3,2),Vector2(1.8,8)],
	[Vector2(10,3.8)],
	[Vector2(9,2.4),Vector2(14,-2.4),Vector2(17,2.4)],
	[Vector2(10,4),Vector2(6,-6),Vector2(3,7)],
	[Vector2(7.5,6),Vector2(7.5,-6)],
	[Vector2(-5,.99),Vector2(-9.92,-5)],
	[Vector2(4,3),Vector2(4,-3)],[Vector2(4.5,1.4)]]
const GRATES=[[],[Vector2(0,0)],[Vector2(-6,0),Vector2(6,0)],[Vector2(-6,-2),Vector2(6,2),Vector2(-6,2),Vector2(6,-2),Vector2.ZERO],[Vector2(-9,0),Vector2(9,0)],[],[Vector2(-5,-8),Vector2(5,8)],[],[]]

static func height(kind,pos):
	if kind!=4: return 0.
	return clampf((absf(pos.x)-6.)*.5,0.,2.)

static func inside(kind,v,inset=0.):
	for b in SHAPES[kind]:
		if absf(v.x-b.get_center().x)<=b.size.x*.5-inset and absf(v.y-b.get_center().y)<=b.size.y*.5-inset: return true
	return false

static func bound(kind,v):
	var best=INF
	var point=v
	for b in SHAPES[kind]:
		var probe=v.clamp(b.position+Vector2.ONE*.32,b.end-Vector2.ONE*.32)
		var d=v.distance_squared_to(probe)
		if d==0: return v
		if d<best:
			point=probe
			best=d
	return point

static func populate(s):
	s.half=HALF[s.kind]
	s.crates=[]
	s.traps=GRATES[s.kind]
	for v in COLUMNS[s.kind]:
		var pos=Vector2(v.x,v.y*(-1 if s.layout%2 and s.kind!=6 else 1))
		s.rocks.append(pos)
		s.rocks.append(-pos)
		if s.kind not in [5,7,8] and inside(s.kind,pos+Vector2(0,1.52),.55):
			s.crates.append(pos+Vector2(0,1.52))
			s.crates.append(-pos-Vector2(0,1.52))

static func grid(s):
	var nav=AStarGrid2D.new()
	nav.region=Rect2i(-Vector2i(s.half),Vector2i(s.half)*2+Vector2i.ONE)
	nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	for x in range(-int(s.half.x),int(s.half.x)+1):
		for z in range(-int(s.half.y),int(s.half.y)+1):
			var v=Vector2(x,z)
			var solid=not inside(s.kind,v,.32)
			for rock in s.rocks:
				if rock.distance_squared_to(v)<1.32: solid=true
			if solid: nav.set_point_solid(Vector2i(x,z))
	return nav

static func anchor(nav,v):
	var center=Vector2i(v.round())
	var best=INF
	var result=center
	for x in range(-1,2):
		for y in range(-1,2):
			var n=center+Vector2i(x,y)
			var d=v.distance_squared_to(Vector2(n))
			if d<best and nav.is_in_boundsv(n) and not nav.is_point_solid(n):
				result=n
				best=d
	return result
