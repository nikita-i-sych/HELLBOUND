extends SubViewport

const Layout=preload("res://layout.gd")
const Run=preload("res://run.gd")
var camera=Camera3D.new()
var chart
var markers={}
var nearby={}
var serial=-1
var palette={}
var cube=BoxMesh.new()
var arrow=PrismMesh.new()
var dot=SphereMesh.new()

func _ready():
	size=Vector2i(562,376)
	transparent_bg=true
	own_world_3d=true
	msaa_3d=Viewport.MSAA_2X
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.far=190.
	add_child(camera)
	camera.current=true
	arrow.size=Vector3(2.33,2.92,.74)
	dot.radius=.44
	dot.height=.88
	dot.radial_segments=8
	dot.rings=4

func mesh(parent,shape,pos,dims,hue):
	var obj=MeshInstance3D.new()
	parent.add_child(obj)
	obj.mesh=shape
	obj.position=pos
	obj.scale=dims
	if not palette.has(hue):
		var mat=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color=Color(hue)
		palette[hue]=mat
	obj.material_override=palette[hue]
	obj.cast_shadow=0
	return obj

func platform(center,kind,active,visited):
	# Derive slab solids and boundary edges from the same spans as collision.
	var xs=[]
	var zs=[]
	for b in Layout.SHAPES[kind]:
		for v in [b.position,b.end]:
			if not v.x in xs: xs.append(v.x)
			if not v.y in zs: zs.append(v.y)
	if kind==4:
		for i in 5: xs.append(6.+i); xs.append(-6.-i)
	xs.sort()
	zs.sort()
	var top="695147" if active else ("574c4b" if visited else "362d33")
	var rim="ffe3a7" if active else "988579"
	for i in xs.size()-1:
		for j in zs.size()-1:
			var mid=Vector2(xs[i]+xs[i+1],zs[j]+zs[j+1])*.5
			if not Layout.inside(kind,mid): continue
			var w=xs[i+1]-xs[i]
			var d=zs[j+1]-zs[j]
			var h=Layout.height(kind,mid)
			var pos=center+Vector3(mid.x,h,mid.y)
			mesh(chart,cube,pos-Vector3.UP*(1.1+h*.5),Vector3(w,2.1+h,d),"372026" if active else "201b21")
			mesh(chart,cube,pos,Vector3(w,.11,d),"a88869" if active and h>1.8 else top)
			if h>0 and h<2.:
				mesh(chart,cube,pos+Vector3(w*.45,.09,0),Vector3(.17,.13,d),rim)
			for side in Run.DIR:
				var off=Vector2(w,d)*side*.5
				if Layout.inside(kind,mid+off+side*.05): continue
				mesh(chart,cube,pos+Vector3(off.x,.18,off.y),Vector3(w if side.x==0 else .28,.39,d if side.y==0 else .28),rim)

func build(game):
	if chart: chart.queue_free()
	chart=Node3D.new()
	add_child(chart)
	markers.clear()
	nearby.clear()
	var s=game.s
	serial=s.serial*2+int(s.discovered)
	platform(Vector3.ZERO,s.kind,true,false)
	for pos in s.rocks:
		var base=map3(s,pos,1.05)
		mesh(chart,cube,base,Vector3(1.6,2.,1.6),"342a30")
		mesh(chart,cube,base+Vector3.UP,Vector3(1.63,.18,1.63),"c5afa1")
	for v in s.traps:
		mesh(chart,cube,map3(s,v,.11),Vector3(2.,.12,2.),"a84d35")
	for d in 4:
		var n=game.neighbor(d)
		if n<0 or n==s.secret and not s.discovered: continue
		var dir=Run.DIR[d]
		var edge=game.gate_pos(d)
		var dest=edge+dir*(Layout.HALF[s.kinds[n]]+Vector2.ONE*3.5)
		var offset=Vector3(dest.x,-1.,dest.y)
		platform(offset,s.kinds[n],false,n in s.done)
		var start=map3(s,edge,.57)
		var end=map3(s,edge+dir*3.5,.57)
		mesh(chart,cube,(start+end)*.5,Vector3(2.4+absf(dir.x)*1.5,.21,2.4+absf(dir.y)*1.5),"b28b60")
		nearby[n]=end+Vector3(dir.x,1.,dir.y)*2.1

func map3(s,v,y):
	return Vector3(v.x,Layout.height(s.kind,v)+y,v.y)

func update(game,id,yaw):
	var s=game.s
	if s.hub or s.practice or not s.party.has(id):
		render_target_update_mode=SubViewport.UPDATE_DISABLED
		serial=-1
		return
	render_target_update_mode=SubViewport.UPDATE_ALWAYS
	if serial!=s.serial*2+int(s.discovered): build(game)
	var p=s.party[id]
	if p.hp<=0 and game.nearest(Vector2.ZERO)!=null: p=game.nearest(Vector2.ZERO)
	camera.rotation=Vector3(-1.04,yaw,0)
	camera.size=maxf(40.,maxf(s.half.y*2.99,s.half.x*2.27))
	camera.position=map3(s,p.p,0)+camera.basis.z*90.
	var active={}
	for group in [s.party,s.foes]:
		for key in group:
			var a=group[key]
			if a.hp<=0: continue
			var party=a.has("hero")
			var tag=key if party else -key
			active[tag]=true
			var local=party and key==id
			if not tag in markers:
				var hue=("fff2c4" if local else "7ef7da") if party else "ff6b54"
				markers[tag]=mesh(chart,arrow if party else dot,Vector3.ZERO,Vector3.ONE,hue)
			markers[tag].position=map3(s,a.p,2.15 if party else .81)
			if party: markers[tag].rotation=Vector3(PI*.5,atan2(a.dir.x,a.dir.y),0.)
	for tag in markers.keys():
		if not tag in active:
			markers[tag].queue_free()
			markers.erase(tag)
