extends Node3D
# Local +Z points along the actor's aim.
var materials={}
var meshes={}
const STONE=preload("res://stone.png")
const DARK="211820"
const IRON="645860"
const GOLD="d69a49"

func pivot(parent,pos=Vector3.ZERO):
	var n=Node3D.new()
	parent.add_child(n)
	n.position=pos
	return n

func material(tone):
	if tone is Material: return tone
	if materials.has(tone): return materials[tone]
	var mat=StandardMaterial3D.new()
	var mode=tone[0]
	var col=Color(tone.substr(1) if mode in ["!","#","@"] else tone)
	mat.albedo_color=col
	mat.roughness=0.82
	if mode=="@":
		mat.albedo_texture=STONE
		mat.uv1_triplanar=true
		mat.uv1_world_triplanar=true
		mat.uv1_scale=Vector3.ONE*0.19
		mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	elif mode=="!":
		mat.emission_enabled=true
		mat.emission=col
		mat.emission_energy_multiplier=2.2
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	elif mode=="#":
		mat.metallic=0.31
		mat.roughness=0.58
	if col.a<1: mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	materials[tone]=mat
	return mat

func part(parent,key,pos,dims,tone,rot=Vector3.ZERO):
	var obj=MeshInstance3D.new()
	if not meshes.has(key):
		var mesh
		if key is String and key=="box": mesh=BoxMesh.new()
		elif key is String and key=="ring":
			mesh=TorusMesh.new()
			mesh.inner_radius=0.466
			mesh.outer_radius=0.5
			mesh.rings=48
			mesh.ring_segments=5
		else:
			mesh=CylinderMesh.new()
			mesh.radial_segments=key[0]
			mesh.rings=0
			mesh.height=1.0
			mesh.top_radius=key[1]*0.5
			mesh.bottom_radius=key[2]*0.5
		meshes[key]=mesh
	obj.mesh=meshes[key]
	obj.material_override=material(tone)
	parent.add_child(obj)
	obj.position=pos
	obj.scale=dims
	obj.rotation=rot
	if tone is String and (tone.begins_with("!") or tone.length()==8): obj.cast_shadow=0
	return obj

func box(parent,pos,dims,tone,rot=Vector3.ZERO):
	return part(parent,"box",pos,dims,tone,rot)

func cone(parent,pos,dims,tone,top=1.0,base=1.0,sides=8,rot=Vector3.ZERO):
	return part(parent,[sides,top,base],pos,dims,tone,rot)

func ring(parent,pos,r,tone):
	return part(parent,"ring",pos,Vector3(2*r,0.65,2*r),tone)

func stick(parent,a,b,width,col):
	var d=b-a
	var n=box(parent,(a+b)*0.5,Vector3(width,width,maxf(d.length(),0.01)),col)
	if d.length()>0.001: n.basis=Basis.looking_at(d,Vector3.RIGHT if abs(d.normalized().y)>0.98 else Vector3.UP).scaled_local(n.scale)
	return n

func shadow(parent,r):
	cone(parent,Vector3(0,0.025,0),Vector3(r,0.01,r*0.8),"08030891",1,1,16)

const SKINS=[preload("res://models/Warden.glb"),preload("res://models/Ronin.glb"),preload("res://models/Ranger.glb"),preload("res://models/Oracle.glb"),
	preload("res://models/Flayed.glb"),preload("res://models/Bishop.glb"),preload("res://models/Reaver.glb"),
	preload("res://models/Flayed.glb"),preload("res://models/Bishop.glb"),preload("res://models/Regent.glb"),preload("res://models/Oracle.glb")]
var rig_meshes={}
func actor(parent,h):
	var root=pivot(parent)
	var figure=SKINS[h].instantiate()
	root.add_child(figure)
	figure.scale=Vector3.ONE*[1.29,1.03,1.04,1.065,.859,.928,1.084,.665,.976,1.54,1.08][h]
	var sk=figure.find_children("*","Skeleton3D",true,false)[0]
	var bones={}
	for i in sk.get_bone_count(): bones[sk.get_bone_name(i)]=i
	for mesh in figure.find_children("*","MeshInstance3D",true,false):
		if rig_meshes.has(h):
			mesh.mesh=rig_meshes[h]
			continue
		mesh.mesh=mesh.mesh.duplicate()
		rig_meshes[h]=mesh.mesh
		for i in mesh.mesh.get_surface_count():
			var mat=mesh.get_active_material(i).duplicate()
			mesh.mesh.surface_set_material(i,mat)
			mat.cull_mode=BaseMaterial3D.CULL_DISABLED
			mat.albedo_color=Color("beb5b3") if i==0 else Color("cac0bc")
			if h>=4: mat.albedo_color=Color(["edc09f","fdccb0","96889b","ff875b","dd8391","ffa387","96b69a"][h-4])
			mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	if h==3:
		var att=BoneAttachment3D.new()
		sk.add_child(att)
		att.bone_name="Grip_R"
		var c=Vector3(.089,1.401,.037)
		var orb=ring(att,c,.104,"!ffc0ff")
		orb.material_override=orb.material_override.duplicate()
		orb.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL
		orb.material_override.emission=Color("f999ff")
		orb.material_override.emission_energy_multiplier=6.0
		orb.scale.y=1.36
		orb.rotation.x=PI/2
		var glow=OmniLight3D.new()
		att.add_child(glow)
		glow.position=c
		glow.light_color=Color("da75ff")
		glow.light_energy=1.15
		glow.omni_range=1.07
		glow.light_volumetric_fog_energy=.19
	if h>=4 and h<10:
		var eye=BoneAttachment3D.new()
		sk.add_child(eye)
		eye.bone_name="Head"
		for k in [-1,1]:
			var slit=box(eye,Vector3(.069*k,.186,.305),Vector3(.106,.021,.036),"!ff4824",Vector3(0,.66*k,.52*k))
			slit.material_override=slit.material_override.duplicate()
			slit.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL
			slit.material_override.emission_energy_multiplier=4.0
	return {node=root,body=figure,sk=sk,bones=bones,h=h}

func rotate_bone(r,bone,rot):
	if not r.bones.has(bone): return
	var id=r.bones[bone]
	r.sk.set_bone_pose_rotation(id,r.sk.get_bone_rest(id).basis.get_rotation_quaternion()*Quaternion.from_euler(rot))
