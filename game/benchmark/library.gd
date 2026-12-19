extends Node3D
# Shared rendering for the campaign and the art reference scene.
const STONE = preload("temple.gdshader")
const SILK = preload("figure.gdshader")
const SHADOW = preload("shade.gdshader")
const ATLAS = preload("Gouache.png")
const LAYOUT = {
	"Basalt":["be9a87",0.,0.], "Brass":["ffe4b2",.89,0.],
	"Relief":["ffffea",.16,0.], "Oxide":["ffddd2",.18,0.],
	"Iron":["867985",.49,0.], "Soot":["594044",.08,0.],
	"Bone":["fffada",.0,.83], "Coals":["ffea8b",0.,9.2],
	"Slag":["ff7e33",.09,2.1], "Patina":["a4ec91",.28,0.]
}
const ANGLE = PI/4.
const PITCH = .589
const CYCLE=2.6
var cam:Camera3D
var temple_root:Node3D
var library={}
var paint={}
func local_pt(right,back,h=0.):
	return Vector3(right,h,back).rotated(Vector3.UP,ANGLE)

func material(code,params={}):
	var mat=ShaderMaterial.new()
	mat.shader=code
	for k in params: mat.set_shader_parameter(k,params[k])
	return mat

func surface(parent,geo,mat,pt,order=0):
	var item=MeshInstance3D.new()
	item.mesh=geo
	item.material_override=mat
	mat.render_priority=order
	item.position=pt
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)
	return item

func panel(w,h,flat=false):
	var plane=QuadMesh.new()
	plane.size=Vector2(w,h)
	if flat: plane.orientation=PlaneMesh.FACE_Y
	return plane

func stamp(p,w,h,d=.86):
	return surface(temple_root,panel(w,h,true),material(SHADOW,{"dark":d}),p+Vector3.UP*.021,-70)

func module(key,p,ang=0.,size=1.):
	var n=MeshInstance3D.new()
	n.mesh=library[key]
	for i in n.mesh.get_surface_count():
		var label=n.mesh.surface_get_material(i).resource_name
		n.set_surface_override_material(i,paint[label])
	n.position=p
	n.rotation.y=ang
	n.scale*=size
	temple_root.add_child(n)
	return n

func prepare():
	for label in LAYOUT:
		var t=LAYOUT[label]
		paint[label]=material(STONE,{"dye":Color(t[0]),"ink":ATLAS,"metal":t[1],"fire":t[2]})
	var collection=preload("res://models/Kiln.glb").instantiate()
	for child in collection.find_children("*","MeshInstance3D"):
		library[child.name]=child.mesh
	collection.free()
	var world=WorldEnvironment.new()
	var env=Environment.new()
	world.environment=env
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("100b09")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("947998")
	env.ambient_light_energy=.18
	env.ssao_enabled=true
	env.ssao_radius=1.15
	env.ssao_power=1.75
	env.ssao_intensity=3.0
	env.ssao_light_affect=.76
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=1.06
	env.glow_enabled=true
	env.glow_intensity=.32
	env.glow_strength=.86
	env.glow_hdr_threshold=1.26
	env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
	add_child(world)
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-51,-25,0)
	sun.light_energy=1.36
	sun.light_color=Color("ffd8a1")
	sun.shadow_enabled=true
	sun.shadow_bias=.027
	sun.shadow_normal_bias=.63
	sun.directional_shadow_max_distance=58.
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)
	var edges=surface(cam,panel(2,2),material(preload("etch.gdshader")),Vector3.FORWARD,-120)
	edges.extra_cull_margin=64
	var grade=ColorRect.new()
	grade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	grade.material=material(preload("grade.gdshader"))
	add_child(grade)

func lamp(p,col,energy,r):
	var n=OmniLight3D.new()
	n.position=p
	n.light_color=Color(col)
	n.light_energy=energy
	n.omni_range=r
	n.omni_attenuation=1.28
	n.omni_shadow_mode=OmniLight3D.SHADOW_CUBE
	(temple_root if temple_root else self).add_child(n)
	return n

func dress(body,hero=false,shadows=true):
	for piece in body.find_children("*","MeshInstance3D"):
		for i in piece.mesh.get_surface_count():
			var base=piece.mesh.surface_get_material(i)
			var params={"ink":base.albedo_texture,"sorcerer":hero,"metal":.46 if base.resource_name in ["Gilt","Hammered"] else .03,"intensity":.89 if hero else .81,"edge":Color("ffdc98" if hero else "fa5d1a")}
			piece.set_surface_override_material(i,material(SILK,params))
		if not shadows: continue
		var silhouette=surface(piece.get_parent(),piece.mesh,material(preload("projection.gdshader")),piece.position,-68)
		silhouette.transform=piece.transform
		silhouette.skeleton=piece.skeleton
		silhouette.skin=piece.skin
		silhouette.extra_cull_margin=4.
		silhouette.set_meta("projection",true)

var flame=[]
var tongues=[]
var magma:ShaderMaterial
var dust:ShaderMaterial
func brazier(p,size=1.,support=false):
	module("pillar",p,0.,size)
	if support: module("footing",p)
	else: stamp(p,3.81,3.81)
	var crown=p+Vector3.UP*3.497*size
	for k in 2:
		var brush=material(preload("flame.gdshader"),{"offset":tongues.size()*2.13})
		var flame_mesh=surface(temple_root,panel(1.71*size,1.28*size),brush,crown+Vector3.UP*.48*size,-9)
		flame_mesh.rotation.y=ANGLE-.72+k*1.44
		tongues.append(brush)
	var fire=lamp(crown+Vector3.UP*.45,"ff4d12",3.,3.55)
	flame.append(fire)

func cinders():
	var rng=RandomNumberGenerator.new()
	rng.seed=400
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	batch.mesh=panel(.37,1.)
	batch.instance_count=124
	var motes=MultiMeshInstance3D.new()
	dust=material(preload("flecks.gdshader"))
	for j in batch.instance_count:
		var step=rng.randf()
		var height=rng.randf_range(.73,1.81)
		var radius=rng.randf_range(.041,.121)
		var spot=temple_root.to_local(flame[j%flame.size()].global_position)+local_pt(rng.randf_range(-.59,.41),rng.randf_range(-.4,.4),-.34) if not flame.is_empty() else Vector3.ZERO
		if j>60 or flame.is_empty():
			spot=local_pt(rng.randf_range(-9.,9.),rng.randf_range(-6.,8.),.014)
			height*=1.83
			radius*=.61
		batch.set_instance_transform(j,Transform3D(Basis.IDENTITY,spot))
		batch.set_instance_custom_data(j,Color(step,radius,height,1. if j>60 else 2.))
	motes.multimesh=batch
	motes.material_override=dust
	motes.extra_cull_margin=6.
	motes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	temple_root.add_child(motes)
