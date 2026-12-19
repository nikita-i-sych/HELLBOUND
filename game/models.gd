extends "res://benchmark/library.gd"
var room:Node3D
const ROCK=preload("res://stone.png")
func pivot(parent,pos=Vector3.ZERO):
	var n=Node3D.new()
	parent.add_child(n)
	n.position=pos
	return n

const SKINS=[preload("res://models/Warden.glb"),preload("res://models/Ronin.glb"),preload("res://models/Ranger.glb"),preload("res://models/Hierophant.glb"),
	preload("res://models/Flayed.glb"),preload("res://models/Bishop.glb"),preload("res://models/Reaver.glb"),
	preload("res://models/Flayed.glb"),preload("res://models/Bishop.glb"),preload("res://models/Regent.glb"),preload("res://models/Oracle.glb")]
func actor(parent,h):
	var root=pivot(parent)
	var figure=SKINS[h].instantiate()
	root.add_child(figure)
	figure.scale=Vector3.ONE*[1.29,1.03,1.04,1.065,.859,.928,1.084,.665,.976,1.54,1.08][h]
	var sk=figure.find_children("*","Skeleton3D",true,false)[0]
	var bones={}
	for i in sk.get_bone_count(): bones[sk.get_bone_name(i)]=i
	dress(figure,h==3,parent==room)
	if parent==room:
		surface(root,panel(1.7,1.43,true),material(SHADOW,{"dark":.95}),Vector3.UP*.021,-70)
	var pigments=[]
	for piece in figure.find_children("*","MeshInstance3D",true,false):
		if piece.has_meta("projection"): continue
		for i in piece.mesh.get_surface_count():
			var pigment=piece.get_surface_override_material(i)
			pigments.append(pigment)
			if h<=2:
				pigment.set_shader_parameter("intensity",[1.08,1.36,1.39][h])
				var steel=piece.mesh.surface_get_material(i).resource_name.begins_with("Hammered")
				pigment.set_shader_parameter("metal",(.34 if h==0 else .28) if steel else .017)
				pigment.set_shader_parameter("edge",Color("ffe7ad"))
	var socket=sk.get_bone_global_rest(bones.Grip_R).affine_inverse()*Vector3(.559,2.44,.239) if h==3 else Vector3.ZERO
	return {node=root,body=figure,sk=sk,bones=bones,h=h,pigments=pigments,socket=socket}

func rotate_bone(r,bone,rot):
	if not r.bones.has(bone): return
	var id=r.bones[bone]
	r.sk.set_bone_pose_rotation(id,r.sk.get_bone_rest(id).basis.get_rotation_quaternion()*Quaternion.from_euler(rot))
