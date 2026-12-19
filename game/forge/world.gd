extends SceneTree
func _init():
	var win=preload("res://forge/pilot.gd").new().play(4,451,true)
	print("Whole world cleared ",win)
	quit(0 if win else 1)
