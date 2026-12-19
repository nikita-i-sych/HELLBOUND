extends SceneTree
# Bake busts using the actual game rigs and textures with a portrait light.
const Models=preload("res://models.gd")
func _initialize():
	call_deferred("bake")

func bake():
	var vp=SubViewport.new()
	vp.size=Vector2i(256,256)
	vp.own_world_3d=true
	root.add_child(vp)
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	var stage=Models.new()
	vp.add_child(stage)
	var camera=Camera3D.new()
	stage.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.environment=Environment.new()
	var env=camera.environment
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("120c0d")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("eae1e4")
	env.ambient_light_energy=.23
	for j in 2:
		var l=DirectionalLight3D.new()
		stage.add_child(l)
		l.rotation_degrees=[Vector3(-25,58,0),Vector3(-38,-128,0)][j]
		l.light_energy=[1.31,1.92][j]
		l.light_color=Color(["ffe0cb","e57136"][j])
		l.shadow_enabled=true
		l.directional_shadow_max_distance=6.0
	for i in 4:
		var r=stage.actor(stage,i)
		r.body.scale=Vector3.ONE
		r.node.rotation.y=[.73,.45,1.02,.46][i]
		stage.rotate_bone(r,"Head",Vector3([.04,-.32,0,.05][i],0,0))
		var pt=Vector3([.015,0,.103,.015][i],[1.917,1.958,1.993,1.932][i],0)
		camera.size=[.643,.84,.772,.737][i]
		camera.position=pt+Vector3(0,.61,3.7)
		camera.look_at(pt)
		for f in 4: await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("res://art/face%d.png"%i)
		r.node.queue_free()
	quit()
