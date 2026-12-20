extends RefCounted

# Time the skeleton independently of world movement and camera tracking.
enum { IDLE, RUN, PIVOT, WIND, CAST, STRIKE, RECOVER, DASH, STUN, HURT, DEATH }
var state=-1
var age=0.
var debt=0.
var step=0.
var stamp=0
var pivot=0.
var turn=0.
var spin=0.
var stride=0.
var previous=Vector2.ZERO
var echo=false

func advance(m,dt,rotation,far):
	var fresh=state<0
	var action=m.get("stamp",0)!=stamp
	stamp=m.get("stamp",0)
	if not fresh and absf(rotation)>1.82 and turn<=0:
		turn=.19
		pivot=signf(rotation)
	if action and m.act==4 and m.hero==1: spin=.56
	turn=maxf(0.,turn-dt)
	spin=maxf(0.,spin-dt)
	var next=IDLE
	if m.hp<=0: next=DEATH
	elif m.get("stun",0.)>0 or m.get("stagger",0.)>0: next=STUN
	elif m.get("dash",0.)>0 or m.get("state","")=="rush": next=DASH
	elif m.get("wind",0.)>0 or m.get("windup",0.)>0 or m.get("charge",0.)>0: next=WIND
	elif m.anim>0 or action: next=CAST if m.get("hero",-1)==3 else STRIKE
	elif m.flash>0: next=HURT
	elif m.get("recover",0.)>0 or m.get("rest",0.)>.25: next=RECOVER
	elif turn>0: next=PIVOT
	elif m.walk: next=RUN
	if not fresh: stride+=minf(.5,previous.distance_to(m.p))*4.1
	previous=m.p
	age=0. if state!=next else age+dt
	echo=not far and (next==DASH and state!=DASH or action and m.act in [0,3] and m.hero in [0,1])
	debt+=dt
	var period=1./(7. if far else 14.)
	var sample=fresh or debt>=period or action or state!=next and next in [HURT,STUN,DASH,DEATH,WIND]
	state=next
	if sample:
		step=debt
		debt=0.
	return sample

func accent(body,m):
	var pivot_weight=sin(PI*turn/.19)*pivot
	body.rotation.z=.18*pivot_weight
	body.rotation.y=-.34*pivot_weight+(TAU*(1.-spin/.56) if spin>0 else 0.)
	if m.has("k"):
		if state==HURT: body.rotation.x=-.31*m.flash/.13
		if state==STRIKE and m.k==5 and m.tier>=2 and m.pattern==2:
			body.rotation.y+=TAU*clampf(1.-m.anim/.32,0.,1.)
		if state==WIND and m.k==5: body.position.y-=.13*(1.-m.wind/m.duration)
