extends Node
const Run=preload("res://run.gd")
const Arena=preload("res://arena.gd")
const HUD=preload("res://hud.gd")
const PORT=27461
var prefs=preload("res://preferences.gd").new()
var click_held=false
var game=Run.new()
var arena
var hud
var arcana
var combat
var chart
var mode="solo"
var address=""
var addresses=[]
var invitation=""
var waiting={}
var last_input={}
var edge={}
var sent_edge=0
var accepted_edge={}
const PROTOCOL=5
# Session identities stay on the host. Peer numbers can change on each connection.
var slots={}
var tokens={}
var expires={}
var slot_id=0
var identity=""
var resume_data={}
var reconnecting=false
var retry_delay=0.
var established=false
var leaving=false
var session_file="user://party.cfg"
var retry_count=0
var previous_frame=0
var measured_frames=0

func remember():
	resume_data={address=address,invite=invitation,key=identity}
	if session_file.is_empty(): return
	var cfg=ConfigFile.new()
	for k in resume_data: cfg.set_value("return",k,resume_data[k])
	cfg.save(session_file)

func forget():
	resume_data.clear()
	if not session_file.is_empty() and FileAccess.file_exists(session_file):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(session_file))

func restore_identity():
	var cfg=ConfigFile.new()
	if session_file.is_empty() or not FileAccess.file_exists(session_file) or cfg.load(session_file)!=OK: return
	for k in ["address","invite","key"]: resume_data[k]=str(cfg.get_value("return",k,""))
	if not resume_data.address.is_valid_ip_address() or resume_data.key.length()!=32: resume_data.clear()

func ticket():
	return address+"#"+invitation

func parse_ticket(value):
	var pair=value.strip_edges().split("#")
	if pair.size()!=2 or pair[1].length()!=16 or not pair[1].is_valid_hex_number(): return false
	var ip=pair[0].strip_edges()
	if not ip.is_valid_ip_address() or ip.contains(":"): return false
	address=ip
	invitation=pair[1].to_lower()
	return true

var status=""
var peer
var muted=false
var timer=0.0
var sync_time=0.0
var pending=0
var sounds={}
var seen=0
var testing=false
var exhibition=false
var campaign=null
var picked=0
var args=OS.get_cmdline_user_args()
var net_time=0.0

func _ready():
	testing=args.has("photo") or args.has("server") or args.has("client") or args.has("battle") or args.has("team")
	if not testing and not args.has("isolated"):
		preload("res://profile_migration.gd").run()
	if testing or args.has("isolated"):
		session_file=""
		prefs.file=""
	else: prefs.restore()
	if args.has("recoverfixture") and not args.has("server"): session_file="user://test-party-"+str(int(test_pin().left(6).hex_to_int()))+".cfg"
	restore_identity()
	if not testing and not args.has("isolated") and FileAccess.file_exists("user://attempt.txt"):
		game.s.run=maxi(1,FileAccess.get_file_as_string("user://attempt.txt").to_int())
		game.s.unlocked=FileAccess.file_exists("user://oath.txt")
	game.join(1)
	# Clients only talk to the authority. Never relay client RPCs to other players.
	multiplayer.server_relay=false
	multiplayer.peer_connected.connect(connected)
	multiplayer.peer_disconnected.connect(disconnected)
	multiplayer.server_disconnected.connect(lost)
	multiplayer.connection_failed.connect(lost)
	arena=Arena.new()
	arena.game=game
	add_child(arena)
	var capture=BackBufferCopy.new()
	capture.copy_mode=BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(capture)
	var film=ColorRect.new()
	film.size=Vector2(1440,810)
	film.mouse_filter=Control.MOUSE_FILTER_IGNORE
	film.material=ShaderMaterial.new()
	film.material.shader=preload("res://art/film.gdshader")
	add_child(film)
	arcana=preload("res://arcana.gd").new()
	arcana.arena=arena
	arcana.film=film.material
	arena.add_child(arcana)
	combat=preload("res://combat_ink.gd").new()
	arena.add_child(combat)
	combat.attach(arena)
	chart=preload("res://chart.gd").new()
	add_child(chart)
	hud=HUD.new()
	hud.game=game
	hud.arena=arena
	hud.host=self
	add_child(hud)
	for ip in IP.get_local_addresses():
		if ip.contains(":") or ip.begins_with("169.254.") or ip.begins_with("127.") or not ip.is_valid_ip_address(): continue
		if ip.begins_with("100."): addresses.push_front(ip)
		else: addresses.append(ip)
	if addresses.is_empty(): addresses.append("127.0.0.1")
	address=addresses[0]
	make_sounds()
	if args.has("lab"): training()
	if args.has("gallery"): showroom()
	if args.has("skirmish") and args.has("photo"):
		game.rng.seed=421
		for id in [2,3,4]: game.join(id)
		game.command(1,"start")
		if args.has("bridges"): game.s.kinds[0]=2
		game.wake()
	if args.has("photo"):
		for i in Run.Layout.SHAPES.size():
			if args.has("hall"+str(i)):
				game.rng.seed=1234
				game.start_run()
				game.s.kinds[0]=i
				game.enter(0,-1)
	if args.has("server"):
		game.rng.seed=1234
		action("host")
	if args.has("client"):
		hud.ip="127.0.0.1#"+test_pin()
		if args.has("invalid"): hud.ip="127.0.0.1#1111111111111111"
		action("join")
	if args.has("entry") or args.has("battle") or args.has("team") or args.has("boss") or args.has("store") or args.has("choice"):
		if args.has("team"):
			game.rng.seed=451
			for id in [2,3,4]: game.join(id)
		if args.has("mage"): game.command(1,"select",3)
		game.start_run()
		if args.has("boss"):
			game.s.loc=1
			game.s.world=1
			game.enter(game.s.boss,-1)
		if args.has("store"):
			game.enter(game.s.shop,-1)
			game.s.party[1].store=true
		if args.has("choice"):
			game.s.party[1].picks=[16,22,17]
		if args.has("team"):
			for id in game.s.party:
				game.s.party[id].p=Vector2((id-2.5)*2.65,2.4-abs(id-2.5)*1.45)
				game.s.party[id].dir=Vector2(0.35,1).normalized()

		if args.has("entry"):
			game.arrival()
			if args.has("front"): game.s.party[1].dir=Vector2(-0.3,1)
			if args.has("detail"): arena.detail=true

func training():
	if mode!="solo" or exhibition: return
	if game.s.practice:
		game=campaign
		campaign=null
	elif game.s.hub:
		campaign=game
		game=Run.new()
		game.laboratory()
	else: return
	hud.menu=false
	hud.game=game
	arena.game=game
	arena.serial=-1
	pending=0
	seen=0

func showroom():
	if exhibition:
		exhibition=false
		game.s.hub=true
		game.s.arrival=false
		game.s.serial+=1
		game.s.party={1:game.new_slot(picked,1,game.s.party[1])}
		game.s.rooms.clear()
		game.s.done.clear()
		game.s.room=-1
		hud.menu=false
		hud.inspect=false
		return
	if mode!="solo" or not game.s.hub or hud.connecting: return
	exhibition=true
	picked=game.s.party[1].hero
	var saved_stats=game.s.party[1].stats
	var overview=Run.new()
	overview.rng.seed=451
	overview.s.run=game.s.run
	overview.s.unlocked=game.s.unlocked
	overview.s.oath=game.s.oath
	overview.s.serial=game.s.serial
	for id in range(1,5): overview.join(id)
	overview.command(1,"start")
	overview.s.summary=game.s.summary
	overview.s.party[1].stats=saved_stats
	game.s=overview.s
	hud.menu=false

func my_id():
	return slot_id if mode=="client" else 1

func test_pin():
	for arg in args:
		if arg.begins_with("pin="): return arg.substr(4)
	return ""

func connected(id):
	if mode=="client" and id==1:
		knock.rpc_id(1,PROTOCOL,invitation,identity)
	elif mode=="server":
		waiting[id]=timer+6.

@rpc("any_peer","call_remote","reliable",1)
func knock(version:int,token:String,key:String):
	var peer_id=multiplayer.get_remote_sender_id()
	if mode!="server" or not waiting.has(peer_id): return
	waiting.erase(peer_id)
	var slot=tokens.get(key,0)
	if version!=PROTOCOL or token!=invitation or key.length()!=32 or not key.is_valid_hex_number() or (slot==0 and (not game.s.hub or game.s.party.size()>=4)):
		if testing: print("NET refused")
		peer.disconnect_peer(peer_id)
		return
	if slot:
		var old=slots.find_key(slot)
		if old!=null:
			slots.erase(old)
			peer.disconnect_peer(old)
		expires.erase(slot)
		game.resume(slot)
	else:
		slot=2
		while slot in game.s.party: slot+=1
		game.join(slot)
		tokens[key]=slot
	slots[peer_id]=slot
	accepted_edge.erase(slot)
	edge.erase(slot)
	last_input[slot]=timer
	accepted.rpc_id(peer_id,slot)
	sync_time=0.

@rpc("authority","call_remote","reliable",1)
func accepted(slot:int):
	if mode!="client": return
	slot_id=slot
	established=true
	remember()

func release_slot(slot):
	expires.erase(slot)
	last_input.erase(slot)
	edge.erase(slot)
	accepted_edge.erase(slot)
	var key=tokens.find_key(slot)
	if key!=null: tokens.erase(key)
	game.depart(slot)

@rpc("any_peer","call_remote","reliable",1)
func leave_party():
	var id=multiplayer.get_remote_sender_id()
	if mode!="server" or not id in slots: return
	var slot=slots[id]
	slots.erase(id)
	release_slot(slot)
	peer.disconnect_peer(id)

func disconnected(id):
	if mode!="server": return
	waiting.erase(id)
	if not id in slots: return
	var slot=slots[id]
	slots.erase(id)
	game.suspend(slot)
	last_input.erase(slot)
	accepted_edge.erase(slot)
	edge.erase(slot)
	expires[slot]=timer+90. if game.s.hub else INF

func monitor():
	for id in waiting.keys():
		if timer>waiting[id]:
			waiting.erase(id)
			peer.disconnect_peer(id)
	for slot in last_input.keys():
		var age=timer-last_input[slot]
		if age>.35: game.inputs[slot]={move=Vector2.ZERO,aim=game.s.party[slot].p,mask=0,blocked=true}
		if age>3.5:
			var id=slots.find_key(slot)
			if id!=null:
				disconnected(id)
				peer.disconnect_peer(id)
	for slot in expires.keys():
		if not game.s.hub: expires[slot]=INF
		elif is_inf(expires[slot]): expires[slot]=timer+90.
		elif timer>=expires[slot]: release_slot(slot)

func close_transport():
	if peer:
		multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
		peer.close()
		peer=null
	parts.clear()
	frame_id=-1
	edge.clear()
	pending=0
	net_time=0.

func offline():
	close_transport()
	mode="solo"
	waiting.clear()
	slots.clear()
	tokens.clear()
	expires.clear()
	last_input.clear()
	accepted_edge.clear()
	invitation=""
	identity=""
	slot_id=0
	reconnecting=false
	established=false
	leaving=false
	retry_count=0
	status=""
	hud.menu=false
	hud.connecting=false
	hud.panel=""
	game.s.launch=0.
	seen=0

func return_home(msg=""):
	offline()
	game=Run.new()
	game.join(1)
	if not testing and not args.has("isolated") and FileAccess.file_exists("user://attempt.txt"):
		game.s.run=maxi(1,FileAccess.get_file_as_string("user://attempt.txt").to_int())
		game.s.unlocked=FileAccess.file_exists("user://oath.txt")
	arena.game=game
	arena.serial=-1
	chart.serial=-1
	hud.game=game
	status=msg

func dial():
	net_time=0.
	peer=ENetMultiplayerPeer.new()
	if peer.create_client(address,PORT)!=OK:
		lost()
		return
	multiplayer.multiplayer_peer=peer

func lost():
	if mode!="client" or has_meta("stopping"): return
	if leaving:
		return_home()
		return
	if not established and not reconnecting:
		return_home("Проверьте приглашение, версию игры и доступность ведущего.")
		return
	close_transport()
	reconnecting=true
	retry_count+=1
	retry_delay=minf(4.,.65*retry_count)
	hud.menu=false

func action(what,i=0):
	if what=="lab" or what=="leave" and game.s.practice:
		training()
		return
	play("click")
	match what:
		"settings": hud.panel="settings"
		"back": hud.panel=""
		"toggle_fps","fullscreen","volume","shake","numbers":
			match what:
				"toggle_fps": prefs.show_fps=not prefs.show_fps
				"fullscreen": prefs.fullscreen=not prefs.fullscreen
				"numbers": prefs.numbers=not prefs.numbers
				"volume": prefs.volume+=i
				"shake": prefs.shake+=i
			prefs.apply()
		"pick":
			var p=game.s.party.get(my_id())
			if p==null or p.hp<=0 or not hud.can_pick(p) or i not in range(p.picks.size()): return
			hud.consumed=p.pick_serial
			if mode=="client": choose.rpc_id(1,i,p.pick_serial)
			else: game.command(1,"pick",i)
		"copy":
			if mode!="server": return
			DisplayServer.clipboard_set(ticket())
			status="Приглашение скопировано   •   Отправьте друзьям в личном сообщении"
		"paste_address":
			if mode!="server": return
			var ipv4=DisplayServer.clipboard_get().strip_edges()
			if not ipv4.is_valid_ip_address() or ipv4.contains(":"):
				status="Скопируйте свой внешний IPv4 и нажмите «Вставить IP»"
				return
			address=ipv4
			if not addresses.has(ipv4): addresses.append(ipv4)
			status="Адрес обновлён   •   Теперь скопируйте приглашение"
		"cycle":
			address=addresses[(addresses.find(address)+1)%addresses.size()]
			status="Выберите адрес сети, общей с друзьями, затем скопируйте приглашение"
		"host":
			if mode!="solo" or not game.s.hub: return
			address=addresses[0]
			invitation=Crypto.new().generate_random_bytes(8).hex_encode()
			if testing and args.has("server") and test_pin().length()==16: invitation=test_pin()
			peer=ENetMultiplayerPeer.new()
			if peer.create_server(PORT,6)!=OK:
				status="Не удалось открыть UDP "+str(PORT)
				return
			multiplayer.multiplayer_peer=peer
			mode="server"
			game.s.party[1].stats=game.player(0).stats
			status="Для интернета выберите адрес VPN или укажите внешний IP в приглашении   •   UDP "+str(PORT)
		"ip":
			hud.connecting=true
			hud.ip=""
			status=""
		"rejoin","join":
			if mode!="solo" or not game.s.hub: return
			if what=="rejoin":
				if resume_data.is_empty(): return
				hud.ip=resume_data.address+"#"+resume_data.invite
			if not parse_ticket(hud.ip):
				status="Вставьте приглашение целиком, вместе с # и личным кодом"
				return
			hud.connecting=false
			identity=resume_data.key if resume_data.get("invite","")==invitation else Crypto.new().generate_random_bytes(16).hex_encode()
			mode="client"
			game.s.party.clear()
			arena.serial=-1
			seen=0
			status="Подключение…"
			dial()
		"home":
			return_home("Можно повторить вход по кнопке «Вернуться в отряд».")
		"leave":
			if mode=="client":
				if established and not reconnecting and peer!=null:
					leaving=true
					forget()
					leave_party.rpc_id(1)
					net_time=0.
				else: return_home()
			else:
				if not game.s.hub:
					game.wipe()
					save_run()
				offline()
				for id in game.s.party.keys():
					if id!=1: game.depart(id)
				game.s.party[1].erase("swap")
				game.s.party[1].stats=game.player(0).stats
		"mute": muted=not muted
		"quit": shutdown()
		"cancel":
			hud.connecting=false
			hud.menu=false
		_:
			if not what in ["oath","select","start","pick","buy","use"]: return
			if mode=="client":
				if game.s.party.has(my_id()): request.rpc_id(1,what,i)
			else: game.command(1,what,i)

@rpc("any_peer","call_remote","reliable",1)
func choose(i:int,serial:int):
	var id=slots.get(multiplayer.get_remote_sender_id(),0)
	if mode=="server" and id in game.s.party and game.s.party[id].pick_serial==serial:
		game.command(id,"pick",i)

@rpc("any_peer","call_remote","reliable",1)
func request(what:String,i:int):
	if mode=="server" and what in ["select","use","buy"]: game.command(slots.get(multiplayer.get_remote_sender_id(),0),what,i)

@rpc("any_peer","call_remote","unreliable_ordered",2)
func control(move:Vector2,aim:Vector2,mask:int,seq:int,press:int,blocked:bool):
	var id=slots.get(multiplayer.get_remote_sender_id(),0)
	if mode=="server" and game.s.party.has(id) and move.is_finite() and aim.is_finite() and move.length_squared()<=4. and aim.length_squared()<=100000.:
		last_input[id]=timer
		game.inputs[id]={move=move.limit_length(),aim=game.limit(aim),mask=mask&3,blocked=blocked}
		if blocked: edge.erase(id)
		if not blocked and press!=0 and seq>accepted_edge.get(id,0):
			accepted_edge[id]=seq
			edge[id]=edge.get(id,0)|(press&31)

@rpc("any_peer","call_remote","reliable",1)
func pressed(seq:int,mask:int,room:int,run_id:int):
	var id=slots.get(multiplayer.get_remote_sender_id(),0)
	if mode!="server" or not id in game.s.party or game.s.hub: return
	if game.s.room!=room or game.s.run!=run_id or seq<=accepted_edge.get(id,0): return
	accepted_edge[id]=seq
	edge[id]=edge.get(id,0)|(mask&31)

var sequence=0
var frame_id=-1
var parts=PackedByteArray()
const SEGMENT=1120

func broadcast():
	# Saved room layouts and the director queue never drive a client's view.
	var state=game.s.duplicate()
	state.erase("saved")
	state.erase("reserve")
	# Contributions, AI paths, hit history and steering are authority-only.
	state.foes=state.foes.duplicate()
	for id in state.foes:
		var compact=state.foes[id].duplicate()
		for key in ["credit","repath","way","dot","dot_owner","salvo","arc","cd","kick"]:
			compact.erase(key)
		state.foes[id]=compact
	var data=var_to_bytes(state).compress(FileAccess.COMPRESSION_DEFLATE)
	sequence+=1
	for offset in range(0,data.size(),SEGMENT):
		var chunk=data.slice(offset,offset+SEGMENT)
		for id in slots:
			if peer.get_peer(id).get_state()!=ENetPacketPeer.STATE_CONNECTED: continue
			snapshot.rpc_id(id,sequence,offset,offset+SEGMENT>=data.size(),chunk)

@rpc("authority","call_remote","unreliable_ordered",3)
func snapshot(serial:int,offset:int,last:bool,chunk:PackedByteArray):
	if mode!="client" or my_id()==0: return
	if serial<frame_id: return
	if serial!=frame_id:
		frame_id=serial
		parts.clear()
	if offset!=parts.size(): return
	parts.append_array(chunk)
	if not last: return
	var bytes=parts.decompress_dynamic(4194304,FileAccess.COMPRESSION_DEFLATE)
	var state=bytes_to_var(bytes)
	if state is Dictionary and state.party.has(my_id()):
		# Waking the entry hall rebuilds the same room. Preserve simultaneous
		# first presses from guests while that second snapshot is in flight.
		var waking=game.s.arrival and not state.arrival and not state.hub
		if reconnecting or (state.serial!=game.s.serial and not waking) or state.hub!=game.s.hub:
			if state.hub and hud.panel=="map": hud.panel=""
			pending=0
			hud.menu=false
			edge.clear()
		game.s=state
		reconnecting=false
		retry_count=0
		net_time=0
		status=""

func save_run():
	if testing or mode=="client" or args.has("isolated"): return
	var file=FileAccess.open("user://attempt.txt",FileAccess.WRITE)
	if file: file.store_string(str(game.s.run))
	if game.s.unlocked:
		var oath=FileAccess.open("user://oath.txt",FileAccess.WRITE)
		if oath: oath.store_string("1")

func _input(e):
	if hud==null: return
	if e is InputEventMouseButton and not e.pressed and e.button_index==MOUSE_BUTTON_LEFT: click_held=false
	if reconnecting or leaving:
		if e is InputEventKey and e.pressed and e.physical_keycode==KEY_ESCAPE: action("home")
		elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT: hud.click()
		return
	if exhibition:
		if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_ESCAPE,KEY_F6]: showroom()
		return
	if e is InputEventKey and e.pressed and not e.echo:
		var key=e.physical_keycode
		if key==KEY_F7 and not hud.blocks(): training()
		elif key==KEY_F8 and game.s.practice: game.s.passive=not game.s.passive
		elif key==KEY_F5 and game.s.practice:
			var frozen=game.s.passive
			training()
			training()
			game.s.passive=frozen
		elif key==KEY_F6 and not hud.blocks(): showroom()
		elif key==KEY_F11: action("fullscreen")
		elif key==KEY_ESCAPE:
			var p=game.s.party.get(my_id())
			if hud.panel!="": hud.panel=""
			elif hud.connecting or hud.menu: action("cancel")
			elif p!=null and p.get("store",false): action("use")
			else: hud.menu=true
			pending=0
			hud.targets.clear()
		elif hud.connecting:
			if key==KEY_ENTER: action("join")
			elif key==KEY_BACKSPACE: hud.ip=hud.ip.left(-1)
			elif key==KEY_V and e.ctrl_pressed: hud.ip=DisplayServer.clipboard_get().strip_edges().left(40)
			elif e.unicode>0 and char(e.unicode) in "0123456789.#ABCDEFabcdef" and hud.ip.length()<40:
				hud.ip+=char(e.unicode)
		elif not hud.menu and not hud.inspect:
			if key in [KEY_M,KEY_J] and hud.panel!="settings" and not game.s.party.get(my_id(),{}).get("store",false):
				if key==KEY_M and (game.s.hub or game.s.practice): return
				var next="map" if key==KEY_M else "stats"
				hud.panel="" if hud.panel==next else next
				hud.targets.clear()
				pending=0
				return
			if hud.panel!="": return
			if key==KEY_E: action("use")
			if key==KEY_ENTER and game.s.hub and mode!="client" and not game.s.launch: game.s.launch=3.
			if key in [KEY_1,KEY_2,KEY_3,KEY_4]: action("select" if game.s.hub else "pick",key-KEY_1)
			if key==KEY_SPACE: pending|=4
			if key==KEY_Q: pending|=8
			if key==KEY_R: pending|=16
	if e is InputEventMouseButton and e.pressed:
		if hud.inspect and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			hud.scroll+=1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
			return
		if e.button_index==MOUSE_BUTTON_LEFT:
			click_held=hud.click() or hud.blocks()
			if not click_held: pending|=1
		elif e.button_index==MOUSE_BUTTON_RIGHT and not hud.blocks(): pending|=2

func sample():
	var move=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))).normalized()
	move=move.rotated(-arena.yaw)
	var mask=pending
	if args.has("fixture"): move=get_meta("test_move",Vector2.ZERO)
	if not args.has("fixture") and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not click_held: mask|=1
	if not args.has("fixture") and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT): mask|=2
	if game.s.hub: mask=0
	if hud.blocks():
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): click_held=true
		move=Vector2.ZERO
		mask=0
	var mouse=get_viewport().get_mouse_position()
	var aim=arena.ground(mouse)
	# Resolve the model under the cursor to its feet on the simulation plane.
	var best=1.0
	for m in game.s.foes.values():
		var big=m.k==5
		var delta=(arena.project(m.p,1.52 if big else 0.9)-mouse)/(Vector2(45,76) if big else Vector2(26,42))
		if delta.length_squared()<best:
			best=delta.length_squared()
			aim=m.p
	if testing and args.has("client") and not args.has("fixture") and not game.s.foes.is_empty():
		mask=1
		aim=game.s.foes.values()[0].p
	arena.cursor_point=game.limit(aim)
	arena.target_lock=best<1.
	if mode=="client":
		if hud.blocks(): edge.clear()
		if pending and mask!=0:
			sent_edge+=1
			edge={mask=pending,until=timer+.14}
			pressed.rpc_id(1,sent_edge,pending,game.s.room,game.s.run)
		if timer>=edge.get("until",0.): edge.clear()
		if my_id()!=0 and not reconnecting: control.rpc_id(1,move,aim,mask&3,sent_edge,edge.get("mask",0),hud.blocks())
	else: game.inputs[1]={move=move,aim=aim,mask=mask,blocked=hud.blocks()}
	pending=0

func _physics_process(dt):
	if has_meta("stopping") or exhibition: return
	timer+=dt
	if mode=="client":
		if peer==null:
			retry_delay-=dt
			if retry_delay<=0: dial()
			return
		net_time+=dt
		if leaving or reconnecting or not established:
			if net_time>(1.5 if leaving else 6.): lost()
			return
	if not (testing and (args.has("team") or args.has("entry"))): sample()
	else: pending=0
	if testing and args.has("skirmish") and not game.s.hub:
		for id in game.s.party:
			var p=game.s.party[id]
			var nearest=null
			for foe in game.s.foes.values():
				if nearest==null or p.p.distance_to(foe.p)<p.p.distance_to(nearest.p): nearest=foe
			var dir=p.dir
			var mask=0
			if nearest!=null:
				dir=p.p.direction_to(nearest.p)
				if p.hero>=2 or nearest.p.distance_to(p.p)<2.6: mask=1
			if p.hero>=2: dir=Vector2.ZERO
			game.inputs[id]={move=dir,aim=nearest.p if nearest!=null else Vector2.ZERO,mask=mask}
	if mode=="client":
		if net_time>3.8: lost()
		return
	if mode=="server":
		monitor()
		for id in edge:
			if id in game.inputs and not game.inputs[id].get("blocked",false): game.inputs[id].mask|=edge[id]
		edge.clear()
	if testing and args.has("server") and not args.has("fixture") and game.s.tm>1.3 and not has_meta("gatecheck"):
		set_meta("gatecheck",true)
		var s=game.s
		s.foes.clear()
		s.reserve.clear()
		game.clear_room()
		for d in 4:
			if not game.open(game.neighbor(d)): continue
			for id in s.party:
				s.party[id].p=game.slide(game.gate_pos(d))
			game.inputs[1]={move=Run.DIR[d],aim=Vector2.ZERO,mask=0}
			break
	if game.s.hub:
		if mode!="solo" or not hud.blocks(): game.lobby(dt)
	elif not (mode=="solo" and hud.blocks() and not game.s.party.get(1,{}).get("store",false)):
		var was_unlocked=game.s.unlocked
		game.tick(dt)
		if mode=="server":
			for id in game.inputs:
				if id!=1: game.inputs[id].mask&=3
		if game.s.hub:
			hud.menu=false
			hud.panel=""
			last_input.clear()
			edge.clear()
		if game.s.hub or not was_unlocked and game.s.unlocked: save_run()
	if mode=="server":
		sync_time-=dt
		if sync_time<=0 and game.s.party.size()>1:
			sync_time=.042 if game.s.hub else 1.0/30
			broadcast()

func _process(dt):
	hud.time+=dt
	var now=Time.get_ticks_usec()
	if previous_frame==0: previous_frame=now
	else: measured_frames+=1
	if now-previous_frame>=250000:
		hud.millis=(now-previous_frame)/(1000.*maxi(1,measured_frames))
		measured_frames=0
		previous_frame=now
	if reconnecting:
		hud.queue_redraw()
		return
	hud.inspect=Input.is_physical_key_pressed(KEY_TAB) and not game.s.hub and not hud.menu and hud.panel=="" and not hud.connecting and not game.s.party.get(my_id(),{}).get("store",false)
	arena.cursor_enabled=not hud.blocks() and not game.s.hub and not game.s.arrival and game.s.party.get(my_id(),{}).get("hp",0)>0
	arena.shake_strength=prefs.shake*.01
	arena.viewer=my_id()
	arena.interpolate=mode=="client"
	arena.update(game.s,dt)
	arcana.tick(game.s,dt)
	combat.tick(game.s,dt,arcana.tips)
	chart.update(game,my_id(),arena.yaw)
	hud.queue_redraw()
	var played={}
	for e in game.s.fx:
		if e.id>seen:
			if e.k in ["lance","collapse","thunder","blink"] and e.msg==str(my_id()): arena.shake=.058 if e.k=="blink" else .11
			if e.k=="gore" and e.r>.68 and not game.s.hub: arena.blood(e.p)
			if e.k=="impact" and e.r>.55 and game.s.party.get(my_id(),{}).get("hero",-1)==int(e.msg):
				arena.shake=maxf(arena.shake,.148*e.r)
			if not played.has(e.k):
				play(e.k)
				played[e.k]=true
			seen=e.id
	if testing and not args.has("fixture") and not has_meta("stopping"): diagnostics()

func make_sounds():
	var limiter=AudioEffectHardLimiter.new()
	limiter.ceiling_db=-2.5
	AudioServer.add_bus_effect(0,limiter)
	var keys=["cast","arc_hit","blink","well","lance","fork","thunder","collapse","click","slash","burst","ring","link","critical","smash","quake","debris"]
	for h in 4:
		for a in 5: keys.append("skill"+str(h)+str(a))
	for k in ["spark","miss","gore"]:
		for n in 3: keys.append(k+str(n))
	for k in keys: sounds[k]=load("res://audio/"+k+".wav")

func shutdown():
	if has_meta("stopping"): return
	set_meta("stopping",true)
	muted=true
	for n in get_children():
		if n is AudioStreamPlayer:
			n.stop()
			n.queue_free()
	offline()
	await get_tree().create_timer(0.25).timeout
	get_tree().quit()

func play(k):
	if k=="pickup": k="click"
	if k in ["spark","miss","gore"]: k+=str(randi()%3)
	if muted or not sounds.has(k) or get_child_count()>20: return
	var speaker=AudioStreamPlayer.new()
	add_child(speaker)
	speaker.stream=sounds[k]
	speaker.pitch_scale=randf_range(0.91,1.08)
	speaker.volume_db=-6 if k=="thunder" else (-11 if k in ["smash","quake","critical","lance","collapse"] else -15)
	speaker.finished.connect(speaker.queue_free)
	speaker.play()

var captured=false
func diagnostics():
	if args.has("server") and game.s.party.size()==4 and game.s.hub and timer>3.0: game.command(1,"start")
	if args.has("client") and not game.s.hub and not captured:
		action("use")
		captured=true
	var frame_time=1.15
	for arg in args:
		if arg.begins_with("time="): frame_time=arg.substr(5).to_float()
	if args.has("photo") and (game.s.tm>=frame_time if args.has("skirmish") else hud.time>1.3) and not captured:
		captured=true
		await RenderingServer.frame_post_draw
		var path="res://build/"+args[-1].get_file()+".png" if OS.has_feature("editor") else "user://"+args[-1].get_file()+".png"
		print("SCREEN ",ProjectSettings.globalize_path(path)," ",get_viewport().get_texture().get_image().save_png(path))
		shutdown()
	if game.s.tm>=2.1 and not has_meta("netcheck") and (args.has("client") or args.has("server")):
		set_meta("netcheck",true)
		print("NET ",mode," PARTY ",game.s.party.size()," ID ",my_id()," HUB ", game.s.hub," TIME ",game.s.tm," ROOM ",game.s.room," SERIAL ",game.s.serial," INPUTS ",game.inputs.size()," KILLS ",game.s.kills)
	if timer>10.0 and not args.has("photo") and not has_meta("stopping"):
		shutdown()
