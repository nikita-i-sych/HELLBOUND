extends "res://temple.gd"
const Layout=preload("res://layout.gd")
var boxes={}
var screens=[]
var stains
var masonry
var panels

func floor_at(s,x,z):
	return Vector3(x,Layout.height(s.kind,Vector2(x,z)),z)

func chamber(s,neighbors):
	boxes.clear()
	screens.clear()
	flame_tint=["ff641e","519cde","ff3143"][(s.world-1)%3]
	stains=ShaderMaterial.new()
	stains.shader=preload("res://art/stain.gdshader")
	masonry=ShaderMaterial.new()
	masonry.shader=preload("res://art/basalt.gdshader")
	masonry.set_shader_parameter("slag",STONE)
	masonry.set_shader_parameter("iron",PANEL)
	masonry.set_shader_parameter("tint",Color(["796665","625e63","604947","69534a","746468","655357"][s.kind]))
	panels=masonry.duplicate()
	panels.set_shader_parameter("metal",.56)
	# Dark masonry extends into the shaft. There is no emissive floor.
	var abyss=metal("292432",.96,.04,5.6,STONE)
	box(room,Vector3(0,-4.86,0),Vector3(70,.25,56),abyss)
	for j in 94:
		var v=Vector3(flame_rng.randf_range(-s.half.x-7,s.half.x+7),-4.55,flame_rng.randf_range(-s.half.y-6,s.half.y+6))
		if not Layout.inside(s.kind,Vector2(v.x,v.z)):
			box(room,v,Vector3(2.7,flame_rng.randf_range(.27,2.),1.8),abyss,Vector3(.32,j*.78,.21))
	var hx=int(s.half.x)
	var hz=int(s.half.y)
	# Partition at all architectural breaks. Each span has exactly one top surface.
	var xs=[-hx,hx]
	var zs=[-hz,hz]
	for span in Layout.SHAPES[s.kind]:
		for v in [span.position,span.end]:
			if not v.x in xs: xs.append(int(v.x))
			if not v.y in zs: zs.append(int(v.y))
	if s.kind==4:
		for side in [-1,1]:
			for j in 13: xs.append((6+j/3.)*side)
	xs.sort()
	zs.sort()
	for i in xs.size()-1:
		for j in zs.size()-1:
			var x=(xs[i]+xs[i+1])*.5
			var z=(zs[j]+zs[j+1])*.5
			if not Layout.inside(s.kind,Vector2(x,z)): continue
			var size=Vector2(xs[i+1]-xs[i],zs[j+1]-zs[j])
			var step=size.x<.4
			var center=floor_at(s,x,z)
			box(room,center-Vector3.UP*2.7,Vector3(size.x,5.32,size.y),shadow_iron)
			var rows=ceili(size.y/(2.2 if s.kind==3 else 3.65))
			var cols=ceili(size.x/(3. if s.kind==2 else 4.65))
			for a in cols:
				for b in rows:
					var v=center+Vector3(((a+.5)/cols-.5)*size.x,0,((b+.5)/rows-.5)*size.y)
					var mat=panels if s.kind in [2,3] or step or flame_rng.randf()<.19 else masonry
					box(room,v-Vector3.UP*.096,Vector3(size.x/cols-.018,.192,size.y/rows-.018),mat)
					if not step and (a+b+j*3)%3==1:
						for corner in [-1,1]:
							var bolt=v+Vector3((size.x/cols*.5-.12)*corner,.012,(size.y/rows*.5-.12)*corner)
							cone(room,bolt,Vector3(.095,.026,.095),cut,.8,1,6)
					if step: box(room,v+Vector3(-sign(x)*.13,.006,0),Vector3(.06,.018,size.y/rows),edging)
					elif flame_rng.randf()<.23: stain(v)
	for d in 4:
		var normal=[Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT][d]
		var side=normal.orthogonal()
		var width=hx if d%2==0 else hz
		var depth=hz if d%2==0 else hx
		for i in range(-depth,depth+1):
			var start=-100
			for j in range(-width,width+1):
				var v=normal*i+side*(j+.5)
				var edge=j<width and Layout.inside(s.kind,v-normal*.5) and not Layout.inside(s.kind,v+normal*.5)
				if edge and start==-100: start=j
				if not edge and start!=-100:
					var mid=normal*i+side*((j+start)*.5)
					var base=pivot(room,floor_at(s,mid.x,mid.y))
					base.rotation.y=-PI*.5*d
					var door=neighbors[d] and i==depth and start<0 and j>0
					if door:
						gate(base,d,true)
						for k in [-1,1]:
							var span=(j-start)*.5-1.36
							wall(pivot(base,Vector3(k*(1.36+span*.5),0,0)),d,span,true)
					else: wall(base,d,j-start,i==depth and s.kind!=2)
					start=-100
	for v in s.rocks:
		var pos=floor_at(s,v.x,v.y)
		var base=pivot(room,pos)
		var tall=4.8 if s.kind!=2 else 2.95
		pier(base,Vector3.ZERO,tall,1.12)
		for k in [-1,1]:
			pipe(base,Vector3(k*.54,.28,.54),Vector3(k*.54,tall,.54),.108,shadow_iron)
		if v.y<0 or s.kind==3:
			chain(base,Vector3(.46,tall,.81),17)
			lamp(pos+Vector3(0,1.92,1.03),flame_tint,5.1,7.3,false)
			for k in [-1,1]:
				cone(base,Vector3(k*.21,1.52,.83),Vector3(.086,.7,.086),wood)
				cone(base,Vector3(k*.21,1.96,.83),Vector3(.077,.24,.077),ember,.04,1.)
		box(room,pos+Vector3.UP*.15,Vector3(1.7,.3,1.7),cut)
		screens.append([base,v])
	for v in s.traps:
		var base=pivot(room,floor_at(s,v.x,v.y))
		box(base,Vector3(0,.01,0),Vector3(2.4,.02,2.4),vent)
		for j in range(-6,7):
			box(base,Vector3(j*.18,.04,0),Vector3(.053,.05,2.29),cut)
			if j%2==0: box(base,Vector3(0,.035,j*.18),Vector3(2.29,.043,.058),oxidized)
	for v in s.crates:
		crate(floor_at(s,v.x,v.y))
		boxes[v]=room.get_child(-1)
	for side in [-1,1]:
		var x=(hx-.68)*side
		torch(floor_at(s,x,-2.83))
		torch(floor_at(s,side*(4.97 if s.kind in [0,5] else 2.85),-hz+.62))
		if s.kind==2:
			for z in [-3.5,3.5]: lamp(Vector3(6*side,-.84,z),"8d768b",4.,.77,false)
		if s.kind in [0,5]:
			monument(side*3.26,-hz+.98)
		if s.kind==5 and side==1:
			for r in [4.5,4.77,5.7]:
				var hoop=ring(room,Vector3(0,-.012,0),r,cut)
				hoop.scale.y=.56
	lamp(Vector3(-2,6,2),"b9c9ff",12.,3.8,false)

func stain(v):
	var obj=MeshInstance3D.new()
	obj.mesh=PlaneMesh.new()
	obj.mesh.size=Vector2(flame_rng.randf_range(1.48,2.72),flame_rng.randf_range(.85,1.52))
	room.add_child(obj)
	obj.position=v+Vector3.UP*.01
	obj.rotation.y=flame_rng.randf_range(-.67,.67)
	obj.cast_shadow=0
	obj.material_override=stains

func wall(base,d,w,outer):
	var tall=outer and d!=2
	var h=5.8 if tall else .41
	box(base,Vector3(0,h*.5-2.6,-.42 if outer else -.11),Vector3(w,h+5.2,.83 if outer else .22),mineral)
	box(base,Vector3(0,.13,.01),Vector3(w,.23,.17),cut)
	if tall:
		var n=ceili(w/3.2)
		for j in n:
			var x=w*((j+.5)/n-.5)
			pier(base,Vector3(x-w/n*.46,0,.03),h,.45)
			if w/n>1.5:
				if j%3==0: grate(base,Vector3(x,1.97,.09),w/n*.61,1.77)
				else:
					box(base,Vector3(x,2.44,.05),Vector3(w/n*.7,4.32,.19),shadow_iron)
					for k in [-1,0,1]: pipe(base,Vector3(x+k*.32,.23,.27),Vector3(x+k*.32,h,.27),.14,oxidized)
		for y in [.47,3.61,4.04]:
			pipe(base,Vector3(-w*.5,y,.28),Vector3(w*.5,y,.28),.125,cut,n)
	else:
		box(base,Vector3(0,.41,-.09),Vector3(w,.07,.29),edging)
		for j in ceili(w/2.5):
			var x=j*2.5-w*.5
			pier(base,Vector3(x,-4.88,-.45),5.58,.59)
			if j%3==0: chain(base,Vector3(x,.26,-.86),14)
