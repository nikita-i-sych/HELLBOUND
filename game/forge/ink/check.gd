extends SceneTree

var stage
var failures=[]
func _initialize():
	call_deferred("inspect_scene")

func check(ok,msg):
	if not ok:
		failures.append(msg)
		push_error(msg)

func press(key):
	var event=InputEventKey.new()
	event.keycode=key
	event.pressed=true
	stage._unhandled_key_input(event)

func inspect_scene():
	stage=preload("res://benchmark/ArtBenchmark.tscn").instantiate()
	root.add_child(stage)
	press(KEY_F)
	await process_frame
	await process_frame
	check(stage.paused and is_equal_approx(stage.clock,1.289),"impact key")
	check(stage.hand.get_bone_count()==19,"mage rig")
	check(stage.library.size()==13,"modular meshes")
	check(stage.foes.size()==3,"target count")
	var spell=stage.get_node("Spell")
	check(spell.traces[0].visible and spell.planes.split.visible,"strike")
	var here=spell.planes.flare.position
	var socket=stage.hand.global_transform*stage.hand.get_bone_global_pose(stage.wrist)*stage.socket
	check(stage.cam.unproject_position(here).distance_to(stage.cam.unproject_position(socket))<.5,"staff alignment")
	press(KEY_RIGHT)
	stage.cue()
	check(stage.clock>1.3,"step forward")
	press(KEY_LEFT)
	stage.cue()
	check(here.distance_to(spell.planes.flare.position)<.001,"deterministic resampling")
	press(KEY_2)
	check(stage.cam.size<6.,"close up")
	press(KEY_3)
	check(stage.cam.size>19.,"overview")
	press(KEY_1)
	check(is_equal_approx(stage.cam.size,11.25),"default")
	press(KEY_S)
	check(is_equal_approx(stage.pace,.25),"slow motion")
	press(KEY_R)
	check(not stage.paused and stage.clock<.8,"replay")
	press(KEY_SPACE)
	for t in [0.,.812,1.12,1.25,1.32,1.45,1.78,2.1,2.59]:
		stage.clock=t
		stage.cue()
		await RenderingServer.frame_post_draw
		check(stage.hand.get_bone_global_pose(stage.wrist).is_finite(),"hand pose")
	check(not spell.traces[0].visible and not spell.planes.split.visible,"trail lifetime")
	await process_frame
	stage.queue_free()
	await process_frame
	print("ArtBenchmark - checks failed ",failures.size())
	call_deferred("quit",0 if failures.is_empty() else 1)
