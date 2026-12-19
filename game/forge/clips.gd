extends SceneTree
func _init():
	var n=load("res://models/Warden.glb").instantiate()
	var a=n.find_children("*","AnimationPlayer",true,false)[0]
	for k in a.get_animation_list(): print(k," ",a.get_animation(k).length," ",a.get_animation(k).get_track_count())
	n.free()
	quit()
