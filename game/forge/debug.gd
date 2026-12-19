extends SceneTree
func _init():
	var n=load("res://models/Warden.glb").instantiate()
	var sk=n.find_children("*","Skeleton3D",true,false)[0]
	for i in sk.get_bone_count(): print(sk.get_bone_name(i)," ",sk.get_bone_global_rest(i))
	n.free()
	quit()
