extends RefCounted

# Item numbers persist in shop, network snapshot, inventory and choice cards.
const LIST=[
	["Раскол","ЛКМ выпускает волну сквозь ряд"],
	["Пепельный след","Рывок поджигает землю"],
	["Обратный ход","Убийство снимает 0,35 с откатов"],
	["Разлом","Оглушение раскалывает броню"],
	["Звон цепей","Крит стягивает соседних врагов"],
	["Казнь","Добиваете цели ниже 10% ОЗ"],
	["Второе дыхание","Раз за зал переживаете смерть"],
	["Громоотвод","Удар по метке бьёт молнией"],
	["Сухой порох","Враги взрываются при смерти"],
	["Зимний прах","Рывок замораживает на старте"],
	["Осколки","Убийство выпускает 5 осколков"],
	["Горнило","Каждый 5-й удар критический"],
	["Кровавая месть","Получив урон, бьёте в ответ"],
	["Резонанс","Повторный взрыв после Q"],
	["Клеймо охоты","ЛКМ оставляет метку для всех"],
	["Сердце печи","Убийство вблизи лечит на 2 ОЗ"],
	["Тихий шаг","Рывок гасит вражеские снаряды"],
	["Расплата","Первый удар после рывка ×2"],
	["Дань крови","Потеря ОЗ ускоряет откат R"],
	["Лавина","В конце рывка — град камней"],
	["Отголосок","Парирование режет всех рядом"],
	["Зубцы","Болты скачут между целями"],
	["Горизонт","Телепорт ставит воронку"],
	["Зубец короны","Третий удар дробится на три"],
	["Магнит","Подбор с 4,8 м вместо 2,15 м"],
	["Руна пепла","Магический урон по вам −18%"],
	["Третий глаз","Интеллект +16% • магия и яд"],
	["Струна ветра","Скорость снарядов +25%"]]
const EPIC=[11,22,24,27,29,39]
const RARE=[10,13,16,19,20,23,26,31,33,35,36,37,38]

static func grade(i):
	return 2 if i in EPIC else 1 if i in RARE else 0

static func choices(g,p):
	var bag=[]
	for i in range(10,44):
		if i in [12,14,15] or p.items.has(i): continue
		if i==43 and p.hero<2 and 16 not in p.items: continue
		if i==42 and p.hero!=3 and not (10 in p.items or 24 in p.items or 11 in p.items): continue
		if 36<=i and i<40 and (i-35)%4!=p.hero: continue
		for j in [5,3,2][grade(i)]: bag.append(i)
	while p.picks.size()<3:
		if bag.is_empty():
			for j in 8:
				if not j in p.picks: bag.append(j)
		var pick=bag[g.rng.randi_range(0,bag.size()-1)]
		p.picks.append(pick)
		bag=bag.filter(func(n): return n!=pick)

static func cast(g,id,p,a,dir):
	var items=p.items
	if a==0 and 16 in items:
		g.shoot(id,p.p,dir,12.,19.,"ffa15b",true)
	if a==3 and 29 in items:
		g.zone(id,"echo",p.p+dir*.6,3.8,.85)
	if a!=2: return
	if 17 in items: g.zone(id,"flame",p.p,1.56,2.)
	if 25 in items:
		g.fx("ring",p.p,"72c4fb",2.95,.36)
		g.area(p,p.p,2.95,12.,1.22)
	if 32 in items:
		g.fx("ring",p.p,"ffedd1",4.,.26)
		for b in g.s.shots.duplicate():
			if b.enemy and b.p.distance_to(p.p)<4.: g.s.shots.erase(b)
	if 33 in items: p.reprisal=true

static func finish_dash(g,id,p):
	if 35 in p.items:
		g.zone(id,"stones",p.p,2.27,1.36)
	if 17 in p.items:
		for i in [1,2,3]:
			g.zone(id,"flame",p.origin.lerp(p.p,i/3.),1.16,1.82)

static func on_kill(g,m,p):
	if 18 in p.items:
		g.fx("number",p.p,"83d7ff",1.,.43,Vector2.ZERO,"−0,35 с")
		for j in range(1,5): p.cd[j]=maxf(0,p.cd[j]-.35)
	if 31 in p.items and p.hp>0 and p.p.distance_to(m.p)<2.56: g.restore(p,2.,p)
	if 24 in p.items:
		g.fx("smash",m.p,"f06031",2.4,.4)
		for other in g.s.foes.values():
			if other.p.distance_to(m.p)<2.4: g.splash(other,24.*p.intellect,p)
	if 26 in p.items:
		var id=g.s.party.find_key(p)
		for i in 5: g.shoot(id,m.p,Vector2.RIGHT.rotated(i*TAU/5.),11.,17.,"ff9b72")
