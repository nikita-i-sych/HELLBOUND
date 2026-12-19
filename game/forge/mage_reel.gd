extends SceneTree
# Fixed 60 Hz simulation. Input only, no pose, particle or damage overrides.
func _initialize():
	call_deferred("record")

func record():
	var main=load("res://main.tscn").instantiate()
	root.add_child(main)
	main.testing=false
	main.set_physics_process(false)
	main.training()
	var g=main.game
	var args=OS.get_cmdline_user_args()
	g.s.passive=not args.has("live")
	var p=g.s.party[1]
	var close=args.has("close")
	main.arena.detail=close
	main.arena.reel=close
	var previous={}
	var tip=Vector3.ZERO
	for f in (143 if close else 473):
		var mask=0
		var move=Vector2.ZERO
		var aim=Vector2(5.,1.54)
		if f in [10,27,45]: mask=1
		if f==68: mask=2
		if f==97: mask=4
		if f>=96 and f<101: move=Vector2.UP
		if f==116:
			aim=Vector2(1.7,-.82)
			mask=8
		if f>=136 and f<157: move=Vector2.DOWN
		if f==261: mask=16
		if f>=270 and f<294: move=Vector2.RIGHT
		if f>=312 and f<344: move=Vector2.LEFT
		if f>=346 and f<375: move=Vector2.UP
		if f>=377 and f<418: move=Vector2.DOWN
		if f>=416 and f<445: move=Vector2.RIGHT
		if f>=322 and f<402: mask=1
		if f==448: mask=4
		if f==449: move=Vector2.LEFT
		g.inputs[1]={aim=aim,move=move,mask=mask}
		for j in 2: g.tick(1./60)
		await RenderingServer.frame_post_draw
		var rig=main.arena.rigs[1]
		var w=rig.sk.global_transform*rig.sk.get_bone_global_pose(rig.bones.Grip_R)*Vector3(.089,1.401,.037)
		if f<136 and (mask or f%6==0): print(f," ",rig.motion.current," tip ",(w-rig.node.position).snapped(Vector3.ONE*.01))
		if f in [14,21,72,78,99,128,175,226,278,304,352,413]:
			root.get_texture().get_image().save_png("res://build/review/mage%03d.png"%f)
	main.shutdown()
