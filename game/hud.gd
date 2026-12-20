extends Control
const Run=preload("res://run.gd")
const FACES=preload("res://portraits.png")
const ICONS=preload("res://abilities.png")
const INK="100d10ed"
const GOLD="d9b597"
const SILVER="c0aa98"
const PORTRAIT=[preload("res://art/face0.png"),preload("res://art/face1.png"),preload("res://art/face2.png"),preload("res://art/face3.png")]
const IVORY="ffefd4"
const MUTED="c5ad94"
var serif=SystemFont.new()
var sans=SystemFont.new()
var host
var game
var arena
var s
var me
var mouse
var targets=[]
var hovered={}
var tooltip=""
var time=0.0
var inspect=false
var menu=false
var connecting=false
var ip=""

var halo=GradientTexture2D.new()

func _ready():
	var gradient=Gradient.new()
	gradient.colors=PackedColorArray([Color("ffffffed"),Color("ffffff80"),Color("ffffff00")])
	gradient.offsets=PackedFloat32Array([0.0,0.24,1.0])
	halo.gradient=gradient
	halo.width=128
	halo.height=128
	halo.fill=GradientTexture2D.FILL_RADIAL
	halo.fill_from=Vector2(0.5,0.5)
	halo.fill_to=Vector2(1.0,0.5)
	serif.font_names=PackedStringArray(["Georgia","Times New Roman"])
	sans.font_names=PackedStringArray(["Segoe UI","Arial"])
	sans.font_weight=650
	size=Vector2(1440,810)
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func rect(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),Color(c))

func line(a,b,c,width=1.0):
	draw_line(a,b,Color(c),width,true)

func label(x,y,txt,sz=20,col=IVORY,align=0,font=serif):
	var w=font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	var pos=Vector2(round(x-w*align*0.5),round(y))
	draw_string_outline(font,pos,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,5,Color("090607dc"))
	draw_string(font,pos,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color(col))

func diamond(x,y,r,c):
	draw_colored_polygon(PackedVector2Array([Vector2(x,y-r),Vector2(x+r,y),Vector2(x,y+r),Vector2(x-r,y)]),Color(c))

func border(x,y,w,h,c,thick=1):
	draw_rect(Rect2(x,y,w,h),Color(c),false,thick)

func frame(x,y,w,h,c="9d7654",bg=INK):
	rect(x,y,w,h,bg)
	border(x,y,w,h,c,1)
	for a in [x,x+w]:
		for b in [y,y+h]:
			diamond(a,b,3,c)

func image_cell(tex,i,n,m,x,y,w,h,tint="ffffff"):
	var dims=tex.get_size()/Vector2(n,m)
	var src=Rect2(Vector2(i%n,floori(i/float(n)))*dims,dims).grow(-3)
	draw_texture_rect_region(tex,Rect2(x,y,w,h),src,Color(tint))

func hit(x,y,w,h,what,i=0):
	targets.append([Rect2(x,y,w,h),what,i])
	return targets[-1][0].has_point(mouse)

func click():
	for item in targets:
		if item[0].has_point(get_local_mouse_position()):
			host.action(item[1],item[2])
			return true
	return false

func button(x,y,w,h,txt,what,i=0,main=false):
	var over=hit(x,y,w,h,what,i)
	var key=what+str(i)
	if over: hovered[key]=time
	var glow=clampf(1.-(time-hovered.get(key,-1.))/.18,0.,1.)
	if glow>0:
		draw_texture_rect(halo,Rect2(x-30,y-18,w+60,h+36),false,Color(1.,.53,.21,.33*glow))
		if over and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): y+=2
	frame(x,y,w,h,"ebd8c9" if over else "9b8a7e","753321" if over else ("752515" if main else "1a1415fa"))
	border(x+4,y+4,w-8,h-8,"c2ac9773")
	label(x+w/2,y+h/2+7,txt,20,IVORY,1)

func rim(x,y,w,h):
	var pts=PackedVector2Array()
	for v in [Vector2(6,0),Vector2(w-6,0),Vector2(w,6),Vector2(w,h-6),Vector2(w-6,h),Vector2(6,h),Vector2(0,h-6),Vector2(0,6),Vector2(6,0)]:
		pts.append(Vector2(x,y)+v)
	draw_polyline(pts,Color("080606"),5,true)
	draw_polyline(pts,Color(SILVER),1.25,true)
	for j in [1,3,5,7]: draw_circle(pts[j],1.6,Color("d9c8b0"))

const RELIC_ART=preload("res://art/relics.png")
# Atlas cuts follow the painted margins. Weapon artwork follows the bearer.
const IX=[0,178,357,538,717,896,1074,1254]
const IY=[0,178,357,533,708,883,1054,1254]
func relic(i,h,x,y,side):
	if i in range(40,44):
		var c=Vector2(x,y)+Vector2.ONE*side*.5
		var r=side*.31
		var tint=Color(["ee6150","6bc7e9","cb85fb","ebc570"][i-40])
		rect(x,y,side,side,"130d18")
		draw_texture_rect(halo,Rect2(x,y,side,side),false,Color(tint,.55))
		if i==40:
			draw_arc(c+Vector2.UP*r*.19,r*.7,-.31,PI+.31,30,tint,r*.51,true)
			for k in [-1,1]:
				var v=c+Vector2(k*.662,-.39)*r
				draw_line(v,v+Vector2.UP*r*.52,Color("ffffce"),r*.51,true)
				line(v+Vector2(-k*.35,-.61)*r,c+Vector2(-k*.1,-.38)*r,"ffbe49",2)
		elif i==41:
			for k in [-1,1]:
				draw_colored_polygon([c+Vector2.UP*r,c+Vector2(k,-.6)*r,c+Vector2(k*.67,.51)*r,c+Vector2.DOWN*r],tint*(1. if k==1 else .58))
			diamond(c.x,c.y,r*.39,"fff3bc")
		elif i==42:
			for k in [-1,1]: draw_arc(c+Vector2.DOWN*k*r*.68,1.19*r,k*PI*.5+PI-.94,k*PI*.5+PI+.94,20,tint,2.,true)
			diamond(c.x,c.y,r*.39,"fff3bc")
		else:
			for j in [-1,0,1]:
				var v=c+Vector2(j*.4,j*.4)*r
				line(v+Vector2(-.66,.66)*r,v+Vector2(.6,-.6)*r,"f0bf74",3)
				diamond(v.x+r*.61,v.y-r*.61,r*.18,"ffffce")
		return
	if i==-1: i=40
	elif i==8: i=[8,43,41,42][h]
	var a=i%7
	var b=int(i/7.)
	var cell=Rect2(IX[a],IY[b],IX[a+1]-IX[a],IY[b+1]-IY[b])
	var ratio=Vector2(RELIC_ART.get_size())/Vector2(1254,1254)
	cell.position*=ratio
	cell.size*=ratio
	rect(x,y,side,side,"060508")
	draw_texture_rect_region(RELIC_ART,Rect2(x+2,y+2,side-4,side-4),cell)

func icon(h,a,x,y,side,cd=0.0):
	rect(x-2,y-2,side+4,side+4,"0a0608")
	if h==3: relic(44+a,h,x,y,side)
	else: image_cell(ICONS,5*h+a,5,4,x,y,side,side,"d6b7a4" if a==4 else "ac9da7")
	if cd>0:
		rect(x,y,side,side,"060714cb")
		label(x+side/2,y+side/2+8,"%.1f"%cd,22,IVORY,1,sans)
	rim(x,y,side,side)
	if Rect2(x,y,side,side).has_point((mouse-Vector2(388.8,218.7))/.73 if side==78 and crowding(Rect2(902,581,538,229)) else mouse):
		var scale_cd=(1./me.rate if a==0 else me.haste) if me!=null and h==me.hero else 1.
		tooltip=Run.KEYS[a]+"   •   "+Run.SKILL[h][a]+"    /    %.2f с"%(Run.CD[h][a]*scale_cd)
		border(x,y,side,side,IVORY,2)

func ornament(y,span):
	for d in [-1,1]:
		line(Vector2(720+14*d,y),Vector2(720+span*d,y),"99857a")
		diamond(720+d*(span+4),y,3,GOLD)
	diamond(720,y,7,GOLD)
	diamond(720,y,3,"501910")

func hub():
	rect(0,0,1440,83,"0d0609a0")
	label(34,37,ProjectSettings.get_setting("application/config/name"),25)
	label(35,63,"УБЕЖИЩЕ    /    ЗАБЕГ %02d    ·    %d / 4"%[s.run,s.party.size()],14,GOLD,0,sans)
	button(1195,19,214,44,"Настройки","settings")
	if me!=null:
		var focus=game.hub_focus(me)
		var hint="WASD    Подойдите к герою или вратам      ·      E    Взаимодействие"
		for h in 4:
			var v=proj(Run.PODS[h].rotated(-PI/4),.15)
			var owner=null
			for member in s.party.values():
				if member.hero==h: owner=member
			var chosen=h==me.hero
			var tint="ffcf77" if chosen else ("9e9186" if owner!=null else IVORY)
			var nameplate=["Рыцарь","Самурай","Лис","Маг"][h]
			frame(v.x-87,v.y+10,174,50,tint if h==focus or chosen else "775744","150f11d4")
			label(v.x,v.y+31,nameplate,18,tint,1)
			var sub="Свободно" if owner==null else "P%d  ·  "%owner.slot+("Нет связи" if owner.offline else "Вы" if chosen else "Занято")
			label(v.x,v.y+50,sub,13,GOLD,1,sans)
			if focus==h:
				hint=Run.ROLE[h] if chosen else "E    Выбрать   ·   "+Run.HERO[h] if owner==null else "Место сохранено" if owner.offline else "E    Подтвердить обмен" if owner.get("swap",-1)==me.hero else "E    Предложить обмен"
			if owner!=null and owner.get("swap",-1)==me.hero:
				label(v.x,v.y+82,"Обмен  ·  E или %d"%(h+1),16,"ffe285",1,sans)
		for member in s.party.values():
			if member.offline: continue
			var a=proj(member.p,2.77)
			label(a.x,a.y,"P%d"%member.slot,16,GOLD if member.slot==host.my_id() else IVORY,1,sans)
		if focus==4: hint="Старт у ведущего" if host.mode=="client" else "E    Открыть врата"
		label(720,42,"Спуск через %d…"%ceili(s.launch) if s.launch>0 else "Врата спуска",26,"ffe1a3",1)
		label(720,68,"Ведущий открывает врата" if host.mode=="client" else "E   у врат     /     Enter",15,MUTED,1,sans)
		label(720,643,hint,20,IVORY,1,sans)
		if me.has("swap"): label(720,615,"Ожидание обмена    •    "+Run.HERO[me.swap],17,GOLD,1,sans)
	if s.unlocked and host.mode!="client":
		button(925,19,247,44,"Клятва огня   ·   "+("да" if s.oath else "нет"),"oath",0,s.oath)
	rect(0,668,1440,142,"0c080beb")
	if host.mode=="solo":
		button(40,688,234,50,"Создать отряд","host",0,true)
		button(290,688,234,50,"Подключиться","ip")
		if not host.resume_data.is_empty(): button(542,688,251,50,"Вернуться в отряд","rejoin")
		button(1110,688,290,50,"F7   ·   Арена мага","lab")
	elif host.mode=="server":
		button(40,688,320,50,"Копировать приглашение","copy",0,true)
		button(375,688,321,50,"Сеть   "+host.address+"   ›","cycle")
		button(710,688,242,50,"Вставить IP","paste_address")
		button(1165,688,235,50,"Закрыть отряд","leave")
	else:
		button(40,688,260,50,"Покинуть отряд","leave")
		label(720,721,"Ожидание ведущего",22,GOLD,1)
	var foot="1 – 4    Смена героя          J    Статистика          Esc    Меню"
	label(720,776,host.status if host.status!="" else (s.summary if s.summary!="" else foot),17,MUTED,1,sans)
	if connecting:
		targets.clear()
		tooltip=""
		rect(0,0,1440,810,"090306d9")
		frame(417,254,606,280)
		label(720,309,"Приглашение   •   Ctrl + V",32,GOLD,1)
		frame(434,344,572,55,"956b4a","0c090b")
		label(720,381,ip+("|" if sin(time*6)>0 else ""),21,IVORY,1,sans)
		if host.status!="": label(720,423,host.status,14,GOLD,1,sans)
		button(476,439,220,53,"Назад","cancel")
		button(741,439,220,53,"Войти","join",0,true)

func bar(x,y,w,h,value,c):
	rect(x-3,y-3,w+6,h+6,"10090a")
	border(x-2,y-2,w+4,h+4,SILVER)
	rect(x,y,w,h,"27191a")
	rect(x,y,w*clampf(value,0,1),h,c)
	rect(x,y,w*clampf(value,0,1),h*0.36,"ffffff26")

func map():
	var chart=host.chart
	var origin=Vector2(1148,3)
	draw_texture_rect(chart.get_texture(),Rect2(origin,Vector2(281,188)),false,Color(1,1,1,.92))
	for n in chart.nearby:
		var pos=origin+chart.camera.unproject_position(chart.nearby[n])*.5
		pos=pos.clamp(Vector2(1164,19),Vector2(1414,174))
		if n==s.secret: label(pos.x,pos.y+5,"?",18,"dd80ff",1,sans)
		elif n==s.boss: label(pos.x,pos.y+6,"☠",21,"ffa688",1,sans)
		elif n==s.shop: label(pos.x,pos.y+5,"$",18,"ffd070",1,sans)
		elif n==s.shrine: label(pos.x,pos.y+5,"+",18,"96fdd6",1,sans)
	if s.arrival: return
	label(1301,206,"M    ·    Зачищено  %d / 10"%game.progress(),16,IVORY,1,sans)
	if not s.foes.is_empty(): label(1301,228,"Врагов   %d"%s.foes.size(),14,MUTED,1,sans)

func crowding(box):
	if s.arrival or s.hub: return false
	for actor in s.party.values()+s.foes.values():
		if actor.hp>0 and box.has_point(proj(actor.p,1.3)): return true
	return false

func hud():
	var j=0
	if crowding(Rect2(0,0,340,s.party.size()*74+95)):
		draw_set_transform(Vector2.ZERO,0,Vector2(.67,.67))
	for p in s.party.values():
		var y=23+j*74
		j+=1
		draw_texture_rect(PORTRAIT[p.hero],Rect2(28,y-5,66,66),false,Color.WHITE if p.hp>0 else Color("695e5d"))
		rim(28,y-5,66,66)
		if j==1:
			var crown=PackedVector2Array()
			for v in [Vector2(0,0),Vector2(5,5),Vector2(9,-3),Vector2(13,5),Vector2(18,0),Vector2(16,10),Vector2(2,10)]:
				crown.append(Vector2(252,y+2)+v)
			draw_colored_polygon(crown,Color("ffcc38"))
			rect(254,y+14,14,2,"ffcc38")
		label(108,y+15,"P%d    "%p.slot+["Рыцарь","Самурай","Лис-арбалетчик","Маг"][p.hero],17,IVORY)
		bar(109,y+25,160,9,p.hp/p.maxhp,"a11b19")
		if p.offline: label(273,y+54,"НЕТ СВЯЗИ",13,GOLD,2,sans)
		elif not s.arrival: label(273,y+54,"%d / %d"%[ceili(p.hp),p.maxhp] if p.hp>0 else "ПАЛ",13,IVORY,2,sans)
		bar(109,y+42,97,5,1.0-p.cd[4]/(Run.CD[p.hero][4]*p.haste),"ad9382")
	draw_set_transform(Vector2.ZERO)
	if crowding(Rect2(1160,0,280,264)): draw_set_transform(Vector2(475.2,0),0,Vector2(.67,.67))
	if not s.practice: map()
	draw_set_transform(Vector2.ZERO)
	if s.practice:
		label(720,27,"АРЕНА МАГА    •    "+("Мишени" if s.passive else "Бой"),18,IVORY,1)
		label(720,53,"F5   Заново      F8   Сменить режим      F7   В хаб",13,MUTED,1,sans)
	elif not s.arrival: label(720,27,"%s    •    %d – %02d"%[Run.WORLDS[(s.world-1)%3],s.world,s.loc],19,IVORY,1)
	if s.arrival and not host.exhibition: label(720,663,"Двигайтесь или атакуйте, чтобы начать",21,GOLD,1)
	if s.room==s.boss:
		for m in s.foes.values():
			if m.k==5:
				bar(500,66,440,13,m.hp/m.maxhp,"b81e29")
				label(720,57,Run.TITLES[s.loc-1]+("   •   "+["I","II","III"][m.tier-1]),22,GOLD,1)
	if me==null: return
	var p=me
	for radius in [17,15,12,10]:
		draw_circle(Vector2(42,704),radius,Color({17:"110b05",15:"936222",12:"e7a236",10:"995a0e"}[radius]))
	draw_string(serif,Vector2(36,710),"$",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("ffe17a"))
	label(68,715,str(p.gold),28,GOLD)
	label(31,747,"Ур. %d"%p.lv,21)
	bar(30,759,243,16,p.xp/float(p.need),"693588")
	label(151,773,"%d / %d"%[p.xp,p.need],15,IVORY,1,sans)
	if crowding(Rect2(902,581,538,229)): draw_set_transform(Vector2(388.8,218.7),0,Vector2(.73,.73))
	for a in 5:
		var x=946+a*99
		icon(p.hero,a,x,681,78,p.cd[a])
		rect(x+12,755,54,24,"100906")
		rect(x+14,756,50,21,"dcae89")
		draw_string(sans,Vector2(x+11,773),Run.KEYS[a],HORIZONTAL_ALIGNMENT_CENTER,57,15,Color("201414"))
	draw_set_transform(Vector2.ZERO)
	if p.hp<=0 and game.nearest(Vector2.ZERO)==null:
		label(720,640,"Клятва прервана",32,IVORY,1)
	elif p.hp<=0:
		label(720,744,"Вы пали  •  Союзник может выкупить вас в лавке",21,"ffa696",1)
	elif s.ttl>0 and (s.foes.is_empty() or not s.notice.begins_with("Мир ")): label(720,660,s.notice,22,GOLD,1)

	if p.windup>0 or p.charge>0:
		var ratio=p.charge/1.1 if p.charge>0 else 1.-p.windup/.33
		bar(638,592,164,6,ratio,Run.COLORS[p.hero])
	if p.store: store_screen(p)
	elif inspect: inventory(p)
	elif not p.picks.is_empty() and p.hp>0 and not blocks(): choices(p)
	else: offer_id=-1

func curtain(title,sub):
	targets.clear()
	tooltip=""
	rect(0,0,1440,810,"0c080bdd")
	label(720,181,title,44,IVORY,1)
	ornament(211,197)
	label(720,248,sub,20,GOLD,1)

func choices(p):
	if offer_id!=p.pick_serial or previous_serial!=s.serial:
		offer_id=p.pick_serial
		previous_serial=s.serial
		consumed=-1
		appeared=time
	var x=26.-(1.-smoothstep(0.,.26,time-appeared))*26.
	label(x+4,394,"ДАР    /    1 – 3"+("     •     Ещё %d"%p.pending if p.pending else ""),16,GOLD,0,sans)
	for j in 3:
		var i=p.picks[j]
		var y=405+j*83
		var hue=["dfb077","85cdff","e49bff"][Run.Relics.grade(i)]
		var over=hit(x,y,359,76,"pick",j) and can_pick(p)
		if over:
			tooltip=["Обычный","Редкий","Эпический"][Run.Relics.grade(i)]+" дар    ·    "+Run.PERK[i][0]
		frame(x,y,359,76,hue if over else "86624c","482427ea" if over else "130d14bd")
		draw_texture_rect(halo,Rect2(x-8,y-10,153,95),false,Color(hue,.46 if over else .24))
		relic(i,p.hero,x+10,y+10,56)
		rim(x+10,y+10,56,56)
		label(x+80,y+30,Run.PERK[i][0],20,hue)
		label(x+80,y+55,Run.PERK[i][1],14,IVORY,0,sans)
		label(x+338,y+28,str(j+1),17,hue if can_pick(p) else MUTED,1,sans)
		if not can_pick(p): rect(x,y+74,359*minf(1.,(time-appeared)/.28),2,hue)

func store_screen(p):
	curtain("Лавка угольщика","Монеты   %d     •     E   вернуться"%p.gold)
	var row=0
	for j in 4:
		var i=s.goods[j]
		var y=274+row*58
		rect(223,y-4,954,53,"532d21ca" if Rect2(223,y-4,954,53).has_point(mouse) else "22171cc1")
		relic(i,p.hero,240,y,46)
		rim(240,y,46,46)
		label(306,y+30,Run.FORGE[s.forge][p.hero] if i==8 else Run.PERK[i][0],22,IVORY)
		label(589,y+30,Run.ENCHANT[s.forge] if i==8 else Run.PERK[i][1],18,MUTED,0,sans)
		if j in p.bought: label(1054,y+30,"Куплено",19,GOLD,1)
		elif p.gold<Run.PRICE[j]: label(1054,y+30,"%d монет"%Run.PRICE[j],19,"e88f82",1)
		else: button(967,y,176,44,"%d монет"%Run.PRICE[j],"buy",j)
		row+=1
	for id in s.party:
		var ally=s.party[id]
		if ally.hp<=0 and not ally.offline:
			var y=274+row*58
			relic(-1,p.hero,240,y,46)
			rim(240,y,46,46)
			label(306,y+30,"Воскресить   •   "+Run.HERO[ally.hero],22,"9effbd")
			if p.gold>=35: button(967,y,176,44,"35 монет","buy",-id)
			else: label(1054,y+30,"35 монет",19,"e88f82",1)
			row+=1
	button(605,710,230,48,"Уйти","use")

var panel=""
var millis=0.
var scroll=0
var offer_id=-1
var consumed=-1
var appeared=0.
var previous_serial=-1

func blocks():
	return menu or connecting or inspect or panel!="" or host.reconnecting or game.s.party.get(host.my_id(),{}).get("store",false)

func can_pick(p):
	return not blocks() and not p.picks.is_empty() and offer_id==p.pick_serial and consumed!=offer_id and time-appeared>=.28

func settings():
	targets.clear()
	tooltip=""
	rect(0,0,1440,810,"070509b5")
	frame(387,114,666,577,"b18a62","170e12f8")
	label(720,184,"Настройки",40,IVORY,1)
	ornament(213,212)
	var pref=host.prefs
	var values=[pref.show_fps,pref.fullscreen,pref.volume,pref.shake,pref.numbers]
	var actions=["toggle_fps","fullscreen","volume","shake","numbers"]
	for i in values.size():
		var y=240+i*66
		label(437,y+29,["FPS и время кадра","Полный экран    ·    F11","Громкость","Тряска камеры","Боевые числа"][i],21)
		if i in [2,3]:
			button(794,y,44,43,"−",actions[i],-10)
			button(957,y,44,43,"+",actions[i],10)
			label(899,y+24,"%d %%"%values[i],18,GOLD,1,sans)
			bar(853,y+33,89,4,values[i]*.01,"b35336")
		else:
			button(794,y,207,43,"Включено" if values[i] else "Выключено",actions[i],0,values[i])
	button(578,602,284,50,"Esc    ·    Назад","back")

func ledger():
	curtain("Летопись отряда","С начала сессии     •     Учитываются все забеги     •     J   закрыть")
	var xs=[530,670,805,940,1070,1203]
	for i in 6: label(xs[i],314,["Урон","Убито","Получено","Лечение","Смерти","Поднято"][i],16,GOLD,1,sans)
	var y=334
	for id in s.party:
		var p=s.party[id]
		var data=p.stats
		frame(165,y,1110,77,"c19560" if id==host.my_id() else "624437","1a1011d8")
		draw_texture_rect(PORTRAIT[p.hero],Rect2(184,y+9,58,58),false)
		label(261,y+33,"P%d   %s"%[id,Run.HERO[p.hero]],20)
		label(262,y+57,"Нет связи" if p.offline else "Боссы   %d"%data.bosses,15,MUTED,0,sans)
		var values=[data.dealt,data.kills,data.taken,data.healed,data.deaths,data.revives]
		for i in 6: label(xs[i],y+46,str(roundi(values[i])),22,["ffcb87",IVORY,"e4a494","95d8aa",IVORY,IVORY][i],1,sans)
		y+=86

func room_map():
	targets.clear()
	tooltip=""
	rect(0,0,1440,810,"0d080cef")
	label(720,62,Run.WORLDS[(s.world-1)%3]+"    /    %d – %02d"%[s.world,s.loc],32,IVORY,1)
	ornament(89,214)
	var centers={}
	var bounds=Rect2(Vector2.ZERO,Vector2.ZERO)
	for i in game.visible_rooms():
		var center=s.rooms[i].rotated(arena.yaw)*Vector2(1.48,1.)
		centers[i]=center
		bounds=bounds.expand(center)
	var step=minf(163,minf(1010./(bounds.size.x+1.),563./(bounds.size.y+1.)))
	for i in centers: centers[i]=Vector2(720,397)+(centers[i]-bounds.get_center())*step
	for i in centers:
		for j in centers:
			if j<=i or s.rooms[i].distance_to(s.rooms[j])>1.01: continue
			line(centers[i],centers[j],"36242a",9)
			line(centers[i],centers[j],"e3af71" if i in s.done and j in s.done else "886a56",2.)
	for i in centers:
		var c=centers[i]
		var here=i==s.room
		var lit=i in s.done
		var outline="ffdc85" if here else ("c7a582" if lit else "695963")
		var fill="985027" if here else ("63433c" if lit else "261d27")
		if here: draw_texture_rect(halo,Rect2(c-Vector2.ONE*84,Vector2.ONE*168),false,Color("dd682682"))
		for layer in [2,1,0]:
			for box in Run.Layout.SHAPES[s.kinds[i]]:
				var points=PackedVector2Array()
				var b=box.grow(.9 if layer else 0.)
				for corner in [b.position,Vector2(b.end.x,b.position.y),b.end,Vector2(b.position.x,b.end.y)]:
					points.append(c+corner.rotated(arena.yaw)*Vector2(1.,.68)*step*.022+Vector2(0,5 if layer==2 else 0))
				draw_colored_polygon(points,Color(["100c0c",outline,fill][2-layer]))
		var mark=game.map_mark(i)
		if mark!="":
			diamond(c.x,c.y,15,"170f11")
			label(c.x,c.y+6,mark,18,"ffe0ac",1,sans)
		elif here: diamond(c.x,c.y,6,"fff2b0")
	label(720,715,"◆  Вы здесь       •       Светлые залы зачищены       •       Тёмные залы ещё впереди",17,GOLD,1,sans)
	label(720,754,"$   Лавка       +   Странник       ☠   Босс       ?   Тайник                 %d / 10      ·      M   Закрыть"%game.progress(),17,IVORY,1,sans)

func inventory(p):
	targets.clear()
	tooltip=""
	rect(0,0,1440,810,"0b0709e9")
	frame(100,77,485,650)
	frame(602,77,738,650)
	draw_texture_rect(PORTRAIT[p.hero],Rect2(139,113,89,89),false)
	rim(139,113,89,89)
	label(251,144,Run.HERO[p.hero],26)
	label(251,173,"Ур. %d    ·    %d / %d опыта"%[p.lv,p.xp,p.need],17,GOLD,0,sans)
	bar(253,187,276,8,p.xp/p.need,"873f99")
	var stats=game.sheet(p)
	var fields=[["Здоровье","%d / %d"%[ceili(p.hp),p.maxhp]],["Базовый урон","%.1f"%stats.damage],["Атак в секунду","%.2f"%stats.rate],["Дальность выстрела" if p.hero>=2 else "Радиус удара","%.2f м"%stats.reach],["Физ. сопротивление","%.1f%%"%(stats.physical*100)],["Сопротивление магии","%.1f%%"%(stats.magic*100)],["Интеллект","×%.2f"%p.intellect],["Скорость снарядов","×%.2f"%p.missile],["Скорость бега","%.1f м/с"%p.speed],["Критический удар","%.0f%%  ×%.2f"%[p.crit*100,p.mult]],["Сокращение откатов","%.1f%%"%((1.-p.haste)*100)],["Лечение за убийство","+%d"%p.leech],["Радиус подбора","%.2f м"%p.magnet]]
	for j in fields.size():
		var y=255+j*34
		if j%2==0: rect(126,y-23,433,31,"38222683")
		label(142,y,fields[j][0],18,MUTED,0,sans)
		label(543,y,fields[j][1],18,IVORY,2,sans)
	label(645,140,"Снаряжение",30)
	label(1296,140,"%d предметов"%p.items.size(),18,GOLD,2,sans)
	scroll=clampi(scroll,0,maxi(p.items.size()-8,0))
	if p.items.is_empty(): label(967,412,"Пока нет улучшений",21,MUTED,1)
	var j=0
	for i in p.items.keys().slice(scroll,scroll+8):
		var y=166+j*64
		relic(i,p.hero,646,y,52)
		rim(646,y,52,52)
		var desc=[Run.FORGE[p.forge][p.hero],Run.ENCHANT[p.forge]] if i==8 else Run.PERK[i]
		label(716,y+20,desc[0],20,IVORY)
		label(716,y+44,desc[1],16,MUTED,0,sans)
		label(1284,y+30,"×%d"%p.items[i],22,GOLD,2)
		j+=1
	if p.items.size()>8: label(975,706,"Колесо мыши     •     %d – %d из %d"%[scroll+1,scroll+8,p.items.size()],16,GOLD,1,sans)

func proj(v,y=0.0):
	return arena.project(v,y)

func circle(v,r,c,width=2.0,from=0.0,span=TAU):
	var points=PackedVector2Array()
	for i in 41: points.append(proj(v+Vector2.RIGHT.rotated(from+span*i/40.0)*r,0.07))
	if span==TAU and width>0:
		var col=Color(c)
		col.a*=0.034
		if points[0].distance_to(points[20])>1.0: draw_colored_polygon(points.slice(0,40),col)
	draw_polyline(points,Color(c),width,true)

func effects():
	for m in s.foes.values():
		var a=proj(m.p,3.8 if m.k==5 else (3.21 if m.captain else 2.25)*([0.79,0.87,1.11,0.58,0.9,1.68][m.k]))
		if m.hp<m.maxhp and m.k!=5: bar(a.x-20,a.y,40,4,m.hp/m.maxhp,"cc3933")
		if s.foes.has(m.seal):
			var dest=s.foes[m.seal].p
			var start=proj(m.p,1.87)
			var end=proj(dest,1.61)
			line(start,end,"58cced7f",6.)
			line(start,end,"d9f9ff",1.3)
			draw_circle(start.lerp(end,fmod(time,1.)),4.,Color("b1ecff"))
			circle(m.p,1.66,"8eeaff",3.)
			circle(dest,.95,"8eeaff",3.)
		if m.elite: diamond(a.x,a.y-10,6,"77dcff" if m.elite==1 else "ffa041")
		if m.marked>0: circle(m.p,.55,"8fdfff",2.,time*3,2.)
		if m.k==2 and m.state=="move" and m.rupture<=0 and m.stun<=0:
			circle(m.p,.96,"b4cfe4",3.,m.dir.angle()-1.28,2.56)
	for z in s.zones:
		if z.k=="eruption": continue
		var shade="c771ff" if z.k in ["storm","pull"] else "ffb941"
		if z.k in ["rain","trap"]:
			for i in 32:
				var pos=z.p+Vector2.RIGHT.rotated(i*2.401)*z.r*(.1+.86*fmod(i*.39,1.))
				var f=fposmod(i*.312+time*1.7,1.)
				var end=proj(pos,2.4-2.36*f)
				if z.k=="rain": line(end+Vector2(-7,-16),end,Color(shade,.68*f),1.5)
				else: draw_circle(end,f*2.,Color(shade,.82*f))
		if z.k=="pull":
			for j in 40:
				var radius=fposmod(j*.748-time*.48,1.)
				var pos=z.p+Vector2.RIGHT.rotated(time*3.+j*2.48-radius*2.4)*z.r*radius
				var pt=proj(pos,.21+sin(radius*PI)*.44)
				draw_circle(pt,2.3*radius,Color("d894ff",1.-radius*.68))
				if j%4==0: draw_texture_rect(halo,Rect2(pt-Vector2.ONE*17,Vector2.ONE*34),false,Color("b12dfc79"))
		if z.k=="trap": diamond(proj(z.p).x,proj(z.p).y,11,GOLD)
	for e in s.fx:
		var f=e.life/e.total
		if not host.prefs.numbers or e.k!="number": continue
		var a=proj(e.p,0.83)
		label(a.x+(e.id%5-2)*9,a.y-58-45*(1-f),e.msg,16,e.c,1,sans)
	var tags=[]
	for id in s.party:
		var p=s.party[id]
		if p.hp<=0 or p.offline: continue
		var c=Run.COLORS[p.hero]
		if p==me: circle(p.p,0.46,"ffda8b74",1.25)
		if p.hero==0 and p.runup>=.55: circle(p.p,.63,"ffb65c",3.,p.dir.angle()-1.,2.)
		if p.charge>0: circle(p.p,0.88,GOLD,4,0,minf(TAU,p.charge*TAU/1.1))
		if p.rage>0 or p.parry>0: circle(p.p,1.1,c,5)
		if s.party.size()>1:
			var a=proj(p.p,3.18 if p.hero==0 else 2.71)
			if p!=me and not Rect2(14,32,1412,750).has_point(a):
				a=a.clamp(Vector2(24,62),Vector2(1410,758))
				diamond(a.x,a.y+11,4,c)
			for existing in tags:
				if abs(a.x-existing.x)<28 and abs(a.y-existing.y)<19: a.y=existing.y-20
			tags.append(a)
			label(a.x,a.y,"P"+str(id),14,c,1,sans)
	if me==null: return
	if s.room in s.done:
		var rescue=s.party.values().any(func(member): return member.hp<=0 and not member.offline) and s.shop in s.done and s.room!=s.shop
		var route=game.guide(rescue)
		if route<0: route=game.guide()
		for d in 4:
			var n=game.neighbor(d)
			if n<0 or n==s.secret and not s.discovered: continue
			var gate=game.gate_pos(d)
			var a=proj(gate-Run.DIR[d]*.84,.14).clamp(Vector2(24,61),Vector2(1416,767))
			var dir=Run.DIR[d].rotated(arena.yaw)
			var shade="84766d" if n in s.done else "ffd58a" if game.open(n) else "a83927"
			if d==route:
				shade="aaeccf" if rescue else "ffda89"
				var caption="Лавка" if rescue else "Босс" if game.progress()>=9 else "Дальше"
				label(a.x,a.y+28,caption,16,shade,1,sans)
				diamond(a.x,a.y,12,"211419d9")
			for side in [-1,1]: line(a+dir*6,a-dir*4+dir.orthogonal()*side*9,shade,3.)
			if me.p.distance_to(gate)<1.8 and s.party.size()>1 and game.open(n):
				label(720,617,"Соберитесь у одного прохода",16,GOLD,1)
		if s.room==s.boss:
			circle(Vector2.ZERO,2.25,"e497ff",3)
			circle(Run.RETURN,1.76,"ffca61",3)
			var exit=proj(Run.RETURN)
			label(exit.x,exit.y,"Победа • В хаб",18,GOLD,1)
			var center=proj(Vector2.ZERO)
			label(center.x,center.y,("Новый мир" if s.loc==10 else "Следующая локация") if s.portal else "Выйдите за круг",20,IVORY,1)
	if me.p.distance_to(Run.SHRINE)<2.6 and (s.room==s.shop or s.room==s.shrine and not me.blessed):
		var npc=proj(Run.SHRINE,2.6)
		label(npc.x,npc.y,"[E]   Лавка" if s.room==s.shop else "[E]   Дар странника",21,GOLD,1)

func _draw():
	if not game: return
	s=game.s
	mouse=get_local_mouse_position()
	targets.clear()
	tooltip=""
	me=s.party.get(host.my_id())
	if s.hub: hub()
	else:
		if not s.arrival: effects()
		hud()
	if host.reconnecting:
		curtain("Переподключение…","Попытка %d    •    Ваш герой останется в отряде"%host.retry_count)
		button(550,442,340,50,"Esc   •   В хаб","home")
	elif panel=="map" and not s.hub: room_map()
	elif panel=="stats": ledger()
	elif panel=="settings": settings()
	elif menu:
		curtain("Меню","Игра приостановлена" if host.mode=="solo" else "Сетевой бой продолжается")
		button(535,310,370,54,"Продолжить","cancel")
		if not s.hub or host.mode!="solo": button(535,387,370,54,"Покинуть забег и отряд","leave")
		button(535,467,370,54,"Настройки","settings")
		button(535,547,370,54,"Выйти из игры","quit")
	if host.prefs.show_fps and millis>0:
		rect(1240,779,196,27,"0e0a0bcb")
		label(1425,798,"FPS %d   ·   %.1f ms"%[roundi(1000./millis),millis],14,"eddec4",2,sans)
	if tooltip!="":
		var x=clampf(mouse.x,222,1218)
		var y=clampf(mouse.y-57,7,755)
		frame(x-215,y,430,39)
		label(x,y+26,tooltip,17,IVORY,1,sans)
