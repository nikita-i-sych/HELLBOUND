extends "res://models.gd"
const Layout=preload("res://layout.gd")
var boxes={}
var screens=[]
var doors=[]
var flame_rng=RandomNumberGenerator.new()

func at(kind,v,h=0.):
	return Vector3(v.x,h+Layout.height(kind,v),v.y)

# Split at span edges and ramp ends so the floor and collision surface coincide.
func paving(kind):
	var xs=[]
	var zs=[]
	for b in Layout.SHAPES[kind]:
		for x in [b.position.x,b.end.x]:
			if not x in xs: xs.append(x)
		for z in [b.position.y,b.end.y]:
			if not z in zs: zs.append(z)
	if kind==4: xs.append_array([-10.,10.])
	xs.sort()
	zs.sort()
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in xs.size()-1:
		for j in zs.size()-1:
			var a=Vector2(xs[i],zs[j])
			var b=Vector2(xs[i+1],zs[j+1])
			if not Layout.inside(kind,(a+b)*.5): continue
			var c=Vector2(b.x,a.y)
			var d=Vector2(a.x,b.y)
			for p in [a,c,b,a,b,d]:
				st.set_uv(p/18.5+Vector2(.5,.5))
				st.add_vertex(at(kind,p))
	st.generate_normals()
	var mat=material(STONE,{"ink":preload("benchmark/Oath.png"),"ground":1.0,"intensity":.711})
	mat.set_shader_parameter("paving",[0,3,0,1,0,0,2,3,0][kind])
	if kind in [3,6,7]:
		mat.set_shader_parameter("dye",Color("eeaf89" if kind==3 else "aac9b5" if kind==6 else "ffda9d"))
	surface(room,st.commit(),mat,Vector3.ZERO)
	if kind==2:
		magma=material(preload("benchmark/fissure.gdshader"),{"rock":ATLAS})
		surface(room,panel(64.,64.,true),magma,Vector3.DOWN*2.52)
	for j in 35:
		var theta=TAU*j/35
		var point=Vector2.from_angle(theta)*(Layout.HALF[kind]+Vector2.ONE*flame_rng.randf_range(3.,7.))
		module("crag",at(0,point,-3.6),theta,flame_rng.randf_range(.8,1.66))

func edge(kind,d,i,start,end,outer):
	if end-start<.1: return
	var normal=Vector2.UP.rotated(d*PI/2).round()
	var side=normal.orthogonal()
	var n=ceili((end-start)/3.7)
	var w=(end-start)/n
	var angle=-d*PI/2
	for j in n:
		var mid=normal*i+side*(start+(j+.5)*w)
		var skirt=module("abutment",at(kind,mid-normal*.16),angle+PI)
		skirt.scale.x=w/3.69
		if outer and d in [0,3]:
			var nave=module("chapel",at(kind,mid+normal*1.52,-.72),angle)
			nave.scale.x=w/4.1
			if j==0 and w>=2.:
				module("chain",at(kind,mid,2.38),angle,1.17)
				if kind in [3,6]: module("winch",at(kind,mid+normal*.38),angle,.69)
		if d in [1,2] and outer and j==n-1 and w>2.7:
			module("footing",at(kind,mid+normal*1.23,-.33),angle,.84)

func perimeter(s,gameplay):
	var size=Layout.HALF[s.kind]
	for d in 4:
		var normal=Vector2.UP.rotated(d*PI/2).round()
		var side=normal.orthogonal()
		var width=int(size.x if d%2==0 else size.y)
		var depth=int(size.y if d%2==0 else size.x)
		var exit_id=gameplay.neighbor(d) if not (s.hub or s.arrival) else -1
		for i in range(-depth,depth+1):
			var start=-100
			for j in range(-width,width+1):
				var v=normal*i+side*(j+.5)
				var boundary=j<width and Layout.inside(s.kind,v-normal*.5) and not Layout.inside(s.kind,v+normal*.5)
				if boundary and start==-100: start=j
				if boundary or start==-100: continue
				if i==depth and start<0 and j>0 and exit_id>=0:
					edge(s.kind,d,i,start,-1.7,true)
					edge(s.kind,d,i,1.7,j,true)
					var angle=-d*PI/2
					var p=at(s.kind,normal*depth)
					var gate=module("gate",p+at(0,normal*.78),angle,.78)
					module("bridge",p+at(0,normal*2.8,-.095),angle,.83)
					module("grate",p-at(0,normal*1.2),angle,.64)
					var light=lamp(p-at(0,normal*.7,-1.44),"ff5112",3.,4.7)
					doors.append([exit_id,gate,p.y,light,d in [1,2]])
				else: edge(s.kind,d,i,start,j,i==depth)
				start=-100

func chamber(s,gameplay):
	for a in [screens,doors,flame,tongues]: a.clear()
	boxes.clear()
	magma=null
	paving(s.kind)
	perimeter(s,gameplay)
	var lobby=s.hub or s.arrival
	var columns=[Vector2(-6,2),Vector2(2,-6),Vector2(-6,-6),Vector2(6,6)] if lobby else s.rocks
	if s.hub: columns=[Vector2(-7,4),Vector2(4,-7),Vector2(-6,-1),Vector2(-1,-6)]
	for v in columns:
		var p=at(s.kind,v)
		var group=pivot(room,p)
		temple_root=group
		brazier(Vector3.ZERO,.84 if s.kind in [1,2,6] else 1.)
		temple_root=room
		screens.append([group,v])
	if not lobby:
		for v in s.crates:
			boxes[v]=module("winch",at(s.kind,v),flame_rng.randf()*TAU,.36)
		for v in s.traps: module("grate",at(s.kind,v),0.,.9)
		if s.room in [s.shop,s.shrine]:
			var priest=actor(room,10)
			priest.node.position=at(s.kind,gameplay.SHRINE)
			priest.node.rotation.y=ANGLE
			module("altar",Vector3(-1.,0.,-3.8),ANGLE)
			lamp(Vector3(0,2.2,-1.),"ffd687" if s.room==s.shop else "c067ff",4.,4.2)
		if s.kind==6:
			for side in [-1,1]:
				var end=Vector3(10.72*side,0.,9.85*side)
				module("winch",end,ANGLE,.63)
				lamp(end+Vector3.UP*2.7,"aee88a",4.8,5.8)
		if s.kind==4:
			for side in [-1,1]:
				var end=Vector3(side*13.4,2.,-9.83)
				module("idol",end,side*-.49,1.19)
				lamp(end+Vector3(0,2.1,1.35),"d54425",5.2,5.44)
		if s.kind==3:
			for x in [-12,12]:
				module("grate",Vector3(x,0,0),0.,1.34)
				lamp(Vector3(x,2.2,0),"ff5c22",4.,5.8)
	if s.kind==8:
		module("altar",Vector3(0,0,-2.36),ANGLE)
		lamp(Vector3(0,1.64,-1.7),"c055ff",6.,6.2)
	if s.kind==7:
		for side in [-1,1]:
			module("altar",Vector3(3.1*side,0.,-6.64),side*-.44,.84)
			module("chain",Vector3(3.65*side,2.,-6.8),0.,1.24)
			lamp(Vector3(3.05*side,1.91,-5.7),"ffb742",3.1,4.6)
	if s.kind in [0,4,5]:
		var size=Layout.HALF[s.kind]
		var point=Vector2(-size.x+.44,-size.y+.62) if s.kind==0 else Vector2(-4.4,-size.y+.53)
		module("idol",at(s.kind,point),ANGLE,1.42)
		module("stair",at(s.kind,point+Vector2.ONE*.53,-.045),ANGLE,.7)
		lamp(at(s.kind,point+Vector2.ONE*1.19,2.64),"ff8b38",6.,5.2)
		if s.kind==5:
			module("altar",Vector3(4.6,0,-10.65),-.21,1.34)
			lamp(Vector3(4.4,2.,-9.),"ff3722",6.,6.1)
	lamp(local_pt(-9.23,1.,2.),"fa3610",7.,5.73)
	lamp(local_pt(8.22,-3.87,2.8),"f65713",6.,6.02)
	lamp(local_pt(-1.17,1.8,4.01),"ffde98",2.6,7.53)
	lamp(local_pt(1.38,4.33,2.27),"ac38da",.64,4.1)
	cinders()

func animate_hall(gameplay,time):
	var phase=time*TAU/CYCLE
	if magma: magma.set_shader_parameter("time",phase)
	dust.set_shader_parameter("t",time/CYCLE)
	for brush in tongues: brush.set_shader_parameter("phase",phase)
	for i in flame.size(): flame[i].light_energy=3.12+.89*sin(phase*9.+i*1.78)
	for door in doors:
		var unlocked=gameplay.open(door[0])
		door[1].position.y=door[2]-(5. if unlocked else (3.28 if door[4] else 0.))
		door[3].light_color=Color("b554ff" if door[0]==gameplay.s.secret else "f6ce5a" if unlocked else "e72415")
