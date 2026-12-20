extends SceneTree
# Exercise the real game nodes and input handler with rendered frames.
func _initialize():
	call_deferred("check_game")

func press(scene,key):
	var event=InputEventKey.new()
	event.physical_keycode=key
	event.pressed=true
	scene._input(event)

func check_game():
	var scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.testing=false
	scene.muted=true
	await RenderingServer.frame_post_draw
	press(scene,KEY_3)
	press(scene,KEY_F6)
	await RenderingServer.frame_post_draw
	assert(scene.arena.rigs.size()==4 and scene.exhibition)
	for i in scene.arena.rigs:
		var rig=scene.arena.rigs[i]
		var mesh=rig.body.find_children("*","MeshInstance3D",true,false)[0]
		assert(rig.has("motion"))
		var tracks=rig.motion.clips
		assert(tracks.get_animation_list().size()>=10)
		if rig.h!=0:
			for name in ["Dart","Focus","Blink","Well","Tempest","Step","Death"]:
				assert(tracks.has_animation(name) and tracks.get_animation(name).get_track_count()>8)
		assert(mesh.skin!=null and rig.sk.get_bone_count()>=15)
		var total=0
		for surf in mesh.mesh.get_surface_count():
			var arr=mesh.mesh.surface_get_arrays(surf)
			assert(arr[Mesh.ARRAY_TEX_UV].size()==arr[Mesh.ARRAY_VERTEX].size())
			assert(mesh.get_active_material(surf).get_shader_parameter("ink").get_width()>=512)
			total+=arr[Mesh.ARRAY_INDEX].size()/3
		print("HERO ",i," TRI ",total," JOINTS ",rig.sk.get_bone_count())
		assert(total>=1500 and total<=4000)
	press(scene,KEY_ESCAPE)
	await RenderingServer.frame_post_draw
	assert(scene.game.s.party[1].hero==2 and scene.game.s.hub)
	press(scene,KEY_ENTER)
	assert(scene.game.s.launch>0.)
	for frame in 184: await physics_frame
	await RenderingServer.frame_post_draw
	assert(scene.game.s.arrival)
	press(scene,KEY_SPACE)
	for t in 30: await physics_frame
	assert(not scene.game.s.arrival and scene.game.s.party[1].cd[2]>0)
	press(scene,KEY_Q)
	for t in 12: await physics_frame
	assert(scene.game.s.party[1].cd[3]>0)
	print("PASS F6 / Esc / Enter / Space / Q")
	quit()
