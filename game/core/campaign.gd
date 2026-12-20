extends RefCounted

var g
var d:
	get:return g.r.day
var p:
	get:return g.r.place
var s:
	get:return g.r.step
	set(value):g.r.step=value
var f:
	get:return g.r.flags
var pts:
	get:return g.pts
var q:
	get:return g.player.position
var cast:
	get:return g.cast
var cues={}
var back_lane=false
var watching_road=0
var return_side=0
var reached_bend=false
var close_hint=false

func go(day,area,n=0):return ["go",day,area,n]
func page(title,text):return ["page",title,text]
func ask(title,labels,cb):return ["ask",title,labels,cb]
func tell(lines):g.tell(lines)
func diary(text):
	while g.r.entries.size()<d:g.r.entries.append("")
	g.r.entries[d-1]=text
	return page("11월 %d일"%(16+d),text)

func weather():
	cues.clear()
	back_lane=false
	watching_road=0
	return_side=0
	close_hint=false
	reached_bend=false
	match p:
		"trail":
			g.lighting("dusk" if s>=4 else ("rain" if s>0 else "bridge"))
			g.ambience.tune("promise" if s==0 else "",-16)
		"cabin":
			var afternoon=d==2 and s in [1,4]
			g.lighting("night" if d==1 else ("supper" if s>=10 else ("evening" if s==2 else ("last_light" if afternoon else "morning"))))
			g.ambience.tune("promise",-13)
		"spring":
			g.water.weather()
		"market":
			g.lighting("night")
			g.ambience.tune("road",-13)

func resume_at():
	if d==2 and p=="spring":return g.water.resume_at()
	if d==2 and p=="cabin":
		if s==3:return [Vector3(1.52,0,-.44),PI]
		if s==5:return [Vector3(2.86,0,.83),.72]
		if s==1:return [Vector3(.05,0,-1.53),-PI/2]
	if p=="trail":
		if s in [1,2]:return [g.stage.trail_route[4],-1.84]
		if s==3:return [pts.log,-.69]
		if s==4:return [pts.tracks,.56]
		if s==6:return [pts.cloth,-.92]
	if p=="market":
		if s==2:return [pts.fork,0.0]
		if s==3:return [pts.square if f.get("through_mill",false) else pts.join,0.0 if f.get("through_mill",false) else -PI/2]
		if s==4:return [pts.bread+Vector3.BACK*1.25,-1.5]
		if s==6:return [pts.inside,0.0]
		if s==7:return [pts.inside,PI]
		if s==8:return [pts.join if f.get("road_back",false) else pts.alley_out,PI]
	return [pts.spawn,g.stage.yaw]

func begin(restore):
	if d==2 and p=="spring":
		g.water.begin(restore)
		return
	if d==2 and p=="cabin" and s==4:
		g.water.afternoon()
		return
	if d==2 and p=="cabin" and s==11 and (not f.has("supper") or g.r.entries.size()<2):
		g.r.step=10
	if d==2 and p=="cabin" and s==11 and f.has("supper"):
		tell([page("11월 18일",g.r.entries[1]),["end"]])
		return
	if p=="trail" and s in [1,2]:
		s=2
		cast.lead_to("log")
		g.note.caption("01    /    17 NOV 1944","산길","도하로 동쪽  ·  벌목장 오솔길","16 : 29")
		g.note.reminder("Shift    달리기",8.0)
		g.hear([.63,"안나/에밀아, 저 나무 밑에서 잠깐 쉬자."])
		return
	if restore and s!=0 and not (p=="cabin" and s>=10):
		if p=="trail":cast.lead_to(["bridge","bend","log","tracks","fence","cloth","cabin"][s])
		if p=="market" and s==2:g.note.reminder("Ctrl    웅크리기 전환       Q    돌 던지기       Tab    방향",5.5)
		if p=="market" and s==8:g.note.reminder("돌로 주의를 돌리거나, 담을 따라 우회하세요." if f.get("road_back",false) else "담을 끼고 골목을 따라가세요.",6)
		if p=="market" and s==7:g.note.reminder("뒷문을 지나 왼쪽으로 돌아가세요.",4)
		return
	match p:
		"trail":
			cast.lead_to("bridge")
			g.note.caption("01    /    17 NOV 1944","다리 너머","북부 벌목 지대  ·  남쪽 도하로","16 : 12")
			g.hear([.72,"안나/에밀, 엄마 잘 따라와.","에밀/응. 바로 뒤에 있어."])
		"cabin":
			if d==1:
				g.note.caption("01    /    17 NOV 1944","비가 그칠 때까지","숲속 벌목꾼의 집","17 : 26")
				if not restore:
					tell(["에밀/엄마, 여기 아무도 안 사나 봐.","안나/먼지 좀 봐. 비운 지 꽤 됐나 보다.",
						"에밀/우리 오늘은 여기서 자도 돼?","안나/그래. 어디가 좀 말랐나 보자."])
			elif s<10:
				g.note.caption("02    /    18 NOV 1944","둘째 날 아침","숲속 벌목꾼의 집","07 : 35")
				g.hear([.6,"에밀/아, 등 아파. 바닥이 너무 딱딱해." if f.get("cloth")=="window" else "에밀/엄마, 어젯밤에 나 자꾸 밀었지?","안나/그래도 바람은 안 불더라." if f.get("cloth")=="window" else "안나/누가 할 소리니. 엄마는 늘 끄트머리에 있었어.","에밀/어제 먹던 거 좀 남았지?"])
			else:
				g.hear(["안나/빵은 안 젖었니?","에밀/응. 수건으로 싸 왔잖아."])
		"market":
			g.note.caption("02    /    18 NOV 1944","불 꺼진 거리","제분소 마을  ·  북쪽 진입로","20 : 40")
			g.hear(["에밀/내려오니까 금방이네.","안나/발밑 조심해. 여기서부터 돌길이야."])

func update():
	match p:
		"spring":g.water.update()
		"trail":
			match s:
				0:g.task("bridge","다리 앞에서 엄마와 합류하기","대기 안내문 읽기","피란 행렬을 따라가세요.")
				1:g.task("bend","엄마를 따라 숲으로","", "오른쪽으로 난 길",2.9)
				2:g.task("log","엄마를 따라 나무 아래로 가기","","",1.72)
				3:g.task("tracks","비를 피할 곳 찾기","","오솔길을 따라 위로",1.95)
				4:g.task("fence","나무를 끌고 간 흔적 따라가기","","울타리가 끝나는 곳까지",3.25)
				5:g.task("cloth","울타리 너머 살피기","","",3.7)
				6:g.task("cabin","오두막에 누가 있는지 확인하기","문 두드리기")
		"cabin":
			if d==1:
				match s:
					0:g.task("leak","마른 자리 찾기","물이 떨어지는 곳 살펴보기")
					1:g.task("bed","침상 밑 살펴보기","두꺼운 천 꺼내기")
					2:g.task("window","바람이 드는 틈 막기","천 걸기")
					3:g.task("table","엄마와 식탁에 앉기","의자에 앉기")
			elif s>=10:g.task("table","엄마와 저녁 먹기","빵 나누기")
			else:
				match s:
					0:g.task("pantry","아침거리 찾기","찬장 열기")
					1:g.task("table","밤에 가져갈 가방 챙기기","가방 살펴보기")
					2:g.task("exit","파란 간판이 있던 빵집으로","엄마와 함께 출발하기")
					3:g.task("fetch","엄마와 함께 물을 길으러 가기","양동이를 들고 나가기")
					5:g.task("kettle","주전자에 물이 남았는지 보기","잔에 물 따르기")
		"market":
			match s:
				0:g.task("watch","불빛이 보이는 길목까지 내려가기","","",3.5)
				1:g.task("fork","길모퉁이에서 건널 길 찾기","","",1.02)
				2:g.task("join","군인들 눈에 띄지 않게 길 건너기","","왼쪽 담장 뒤로 돌아가거나 큰길에서 돌로 시선을 돌리세요.")
				3:g.task("bread","파란 간판이 달린 빵집 찾기" if f.get("through_mill",false) else "제분소 옆 골목으로 들어가기","덧문 두드리기")
				4:g.task("door","빵집 뒤로 돌아가기","뒷문 살피기")
				5:g.task("inside","엄마가 종을 잡은 사이 안으로 들어가기","","",1.46)
				6:g.task("baker","빵집 주인에게 사정 설명하기","말 걸기")
				7,8:g.task("mountain","빵을 챙겨 검문소 건너편으로 돌아가기","","담장 골목이나 왔던 길로 돌아가세요.")

func guide():
	if p=="spring":return g.water.guide()
	if p=="cabin" and d==2 and s<10:return g.water.inside_guide()
	if p=="trail":return "route"
	if p!="market":return g.target
	if s==2:
		if q.z>9.4 and (q.x< -4 or (not g.field.investigating and g.thrown<=0)):
			return "alley_in" if q.x> -17.85 else "alley"
		if q.x< -15:
			return "alley" if q.z>5 else "alley_out"
		if q.z>5:return "road"
	if s==3:
		if q.z> -8.5:
			if q.x< -2:return "join"
			return "mill" if q.x<7.3 else "turn"
		if q.z> -26.9:return "turn"
		if q.x>1.53 and q.z> -32.05:return "square"
		if q.z> -43:return "row"
		return "bread"
	if s==4 and (q.x<7.6 or q.z>pts.corner.z+1.6):return "corner"
	if s in [7,8]:
		if q.x>4.3 and q.z<pts.door.z-.9:return "door"
		if q.x>5. and q.z<pts.corner.z-1.05:return "corner"
		if q.z< -46.45 and q.x>1.7:return "bread"
		if q.z< -30.3:return "square"
		if q.z< -25.8 and q.x<7.25:return "turn"
		if q.z< -6.68:return "mill"
		if q.x>1.65 and q.z< -3:return "join"
		if q.z<=-3 and q.x> -17.84:
			if q.x> -3 and (g.field.investigating or g.thrown>0):return "road"
			return "alley_out"
		if q.x< -8 and q.z<2.15:return "alley"
		if q.x< -8 and q.z<10.7:return "alley_in"
		if q.x< -2 and q.z<15:return "fork"
		if q.z<10.6:return "fork"
	return g.target

func once(id):
	if cues.has(id):return false
	cues[id]=true
	return true

func passed(id,margin=0.0):
	return cast.route>=cast.path.get_closest_offset(pts[id])+margin

func crossing(_dt):
	if p=="spring":return g.water.crossing()
	if p=="trail":
		if s==0:
			if g.elapsed>.4 and once("teach"):g.note.reminder("W A S D    걷기      마우스    둘러보기      Tab    목표",14)
			if q.x>4.18 and once("wait_for_anna"):
				g.stop_talk()
				g.hear(["안나/에밀, 여기야. 다리 앞에!"])
				g.note.recall()
			if q.z<15 and once("van"):g.hear(["피란민/앞에 차들 다 빠져야 우리도 간대요."])
		if s==1 and q.x>10 and q.z<14:g.choose("bend");return true

		# Catch a sprint along either verge, even outside the manual interaction radius.
		if s==2 and passed("log",-.72):
			g.choose("log")
			return true
		if s==3 and passed("tracks",.18):
			g.choose("tracks")
			return true
		if s==4 and passed("fence"):
			g.choose("fence")
			return true
		if s==5 and passed("cloth"):
			g.choose("cloth")
			return true
		if s==3 and q.z<6 and once("lost"):
			g.hear(["에밀/……엄마, 사람들 소리가 안 나.","안나/응. 여기서부턴 우리 둘이 가자."])
		if s==4 and q.z< -22 and once("fence"):g.hear(["안나/에밀. 저기 울타리 좀 봐."])
	if p=="market":
		if s==0 and q.z<17:g.choose("watch");return true
		if s==1 and q.z<12:g.choose("fork");return true
		if s==2:
			if not g.player.crouched and q.z<11.2 and q.z>9.2 and q.x< -1.27 and q.x> -3.55 and once("parapet"):
				g.note.reminder("Ctrl    낮은 돌담 뒤에 숨기",3.8)
			if q.x< -4:back_lane=true
			if q.x< -13 and once("left"):g.hear(["안나/담에 바짝 붙어."])
			if q.z<=-4.12:
				f.west=q.x< -10
				g.choose("join")
				return true
		if s==3:
			if q.z< -10.5 and q.z> -25 and once("lane_objective"):
				g.note.task("제분소를 끼고 왼쪽으로 돌기","")
			if q.z< -15.5 and q.z> -23 and once("mill"):g.hear(["에밀/여기서도 밀가루 냄새 나.","안나/저 모퉁이에서 왼쪽으로 꺾으면 돼."])
			if q.z< -27 and absf(q.x)<2.7 and not f.get("through_mill",false):
				f.through_mill=true
				g.checkpoint()
				update()
				g.note.recall()
			if q.z< -36.7 and once("enamel"):g.hear(["에밀/엄마, 저기 파란 간판.","안나/응. 불이 다 꺼졌네."])
		if s==5 and q.z<pts.inside.z and q.x>6:g.choose("inside");return true
		if s==7 and q.z> -27.5 and q.z< -16.5 and once("on_way_back"):g.hear(["안나/여기서부턴 다시 조심하자."])
		if s==7 and q.z>=-6.1 and (q.x< -16.9 or absf(q.x)<2.4):
			f.road_back=q.x> -10
			s=8
			g.checkpoint()
			g.note.recall()
			g.note.reminder("Ctrl   웅크리기 전환       Q   돌 던지기       Tab   방향",5.2)
		if s>=7 and q.z>=11.76 and not g.missed and g.field.threat<.1:
			g.choose("mountain")
			return true
	return false

func act(id):
	match p:
		"spring":g.water.act(id)
		"trail":woods(id)
		"cabin":hut(id)
		"market":village(id)

func woods(id):
	match id:
		"bridge":
			tell([["item","notice_bridge","안나","학교가 다리 건너자마자 있대."],
				"에밀/저 트럭 지나가면 우리도 건너?",["film","raid"],go(1,"trail",2)])
		"bend":
			s=2
			cast.lead_to("log")
			cast.wave()
			g.sfx("siren")
			g.hear(["안나/저 나무 밑까지 뛰어!"])
			g.note.reminder("Shift    달리기",4.2)
		"log":
			g.sfx("breath")
			tell([["film","shelter"],"안나/잠깐만. 얼굴 좀 보자.","에밀/나 괜찮아.","안나/여기 빨간 건 뭐야?","에밀/엄마 손에서 묻은 거잖아.","안나/……그러네.",
				["wait",.58],"에밀/엄마, 비행기 소리 안 들려.","안나/응. 다 지나갔나 봐. 이제 괜찮아.",
				"안나/너 옷이 다 젖었네. 비 좀 피할 데를 찾자.",
				func():leave_tree(),
				"에밀/내가 앞에 갈게. 엄마, 손 꼭 누르고 있어."])
		"tracks":
			s=4
			cast.lead_to("fence")
			var at=pts.tracks
			g.view(at+Vector3(1.39,2.14,1.21),at+Vector3(0,.14,-.36),54)
			g.lighting("dusk")
			tell([["cut"],"에밀/엄마, 여기 좀 봐. 길이 쭉 파였어.","안나/통나무를 끌고 내려왔나 봐. 따라가면 오두막이 있을지도 몰라.",func():g.checkpoint()])
		"fence":
			s=5
			cast.lead_to("cloth")
		"cloth":
			s=6
			cast.lead_to("cabin")
			g.hear(["에밀/엄마. 지붕 보여?","안나/저기서 비 좀 피하자."])
			g.checkpoint()
		"cabin":
			tell([["film","knock"],"에밀/누구 계세요?",["wait",1.1],["film","latch"],"에밀/엄마, 문 열려.",go(1,"cabin")])

func leave_tree():
	s=3
	cast.bent=false
	cast.lead_to("tracks")
	g.follow_cam()
	g.checkpoint()

func at_table(shot="table"):
	cast.seat()
	g.look_shot(shot)

func hut(id):
	if d==1:
		match id:
			"leak":
				s=1
				cast.settle("bed")
				g.look_shot("leak")
				tell([["cut"],"에밀/여기도 비가 새. 벌써 이만큼이나 찼어.","안나/엄마가 비울게. 넌 침상 밑에 깔 만한 게 있나 좀 봐."])
			"bed":
				g.look_shot("bed")
				tell([["cut"],"에밀/두꺼운 천이야. 이쪽은 아직 말랐어.","안나/한 장밖에 없네. 창문에다 칠까?",
					ask("마른 천 한 장",["창 틈으로 들어오는 바람을 막는다","엄마가 누울 자리에 깔아 둔다"],func(i):
						if i==0:
							s=2
							cast.settle("window")
							tell(["에밀/응. 거기 좀 잡아 줘."])
						else:
							s=3
							f.cloth="bed"
							g.sfx("paper")
							cast.settle("table")
							tell(["에밀/엄마 여기서 자.","안나/이리 줘 봐. 잘 펴면 둘 다 누울 수 있어."])
				)])
			"window":
				s=3
				f.cloth="window"
				g.sfx("paper")
				g.look_shot("window")
				cast.settle("table")
				tell([["cut"],"에밀/거기 누르고 있어 봐.","안나/됐어. 바람 안 들어온다."])
			"table":
				f.fire=true
				g.sfx("stove")
				var entry="판자 틈에 천을 끼웠다. 이제 창문이 덜 운다." if f.cloth=="window" else "엄마랑 천을 깔고 누웠다. 발만 조금 삐져나왔다."
				tell([["film","seat"],"안나/가방에 젖은 거 없어?","에밀/아, 사진!",["film","family_out"],
					"에밀/엄마, 형 군대 가기 전에 찍은 거 기억나?",func():g.look_shot("table"),
					"안나/그럼. 네가 형 옆구리 찔렀잖아.","에밀/형이 먼저 했거든.",
					["wait",.55],"에밀/다시 찍자니까 형이 뭐랬는지 알아?","안나/뭐라는데?","에밀/자긴 원래 이렇게 생겼대.",
					func():g.anna.set_mood("smile"),["wait",1.3],
					"에밀/형 돌아오면 다시 찍자.","안나/그래. 그땐 바다 가서 셋이 찍자.",
					ask("가족사진",["마른 안주머니에 넣는다"],func(_i):pass),["film","family_in"],
					diary(entry+"\n\n형이 있는 데는 창문만 열면 바다가 보인댔다.\n형이 돌아오면 우리도 같이 보러 가기로 했다."),
					func():f.fire=false,go(2,"cabin")])
	elif s==10:
		at_table("bread")
		g.sfx("bread")
		tell([["cut"],"안나/자. 이게 네 거.","에밀/왜 내 게 더 커?",
			func():g.look_shot("table"),
			ask("빵 반 덩이",["큰 쪽을 엄마한테 밀어 준다","빵을 한 번 더 나눈다"],func(i):
				f.supper=i
				tell([func():cast.begin_supper(),["wait",2.48],func():cast.finish_supper()])
				if i==0:tell(["안나/엄마는 작은 거면 돼.","에밀/끝에 딱딱한 데 엄마가 좋아하잖아.","안나/……그건 맞아."])
				else:tell(["안나/왜, 더 잘게?","에밀/나머진 내일 아침에 먹자.","안나/그래. 아침에 따뜻한 물에 불려 줄게."])
				tell([func():g.anna.set_mood("smile"),["wait",1.2],
					diary("엄마가 종을 꼭 잡고 있었다. 문을 열어도 아무 소리도 안 났다.\n\n"+("엄마는 빵 끝을 좋아한다. 나도 그렇다." if i==0 else "빵 두 조각을 남겼다. 아침에 눈뜨면 바로 먹을 거다.")),
					["end"]])
				s=11
				g.checkpoint()
		)])
	else:
		match id:
			"pantry","kettle","fetch":g.water.morning(id)
			"table":
				tell([["film","seat"],"안나/에밀아, 가방 밑이 터졌어.","에밀/어쩐지. 연필이 없어졌더라.",
					"안나/안주머니는 멀쩡하네. 빵은 수건에 싸서 여기 넣자.",["film","pack"],
					func():ready_to_leave(),["wait",.65],"안나/밖이 벌써 어둡네. 가자."])
			"exit":
				g.stage.set_door(true)
				g.sfx("creak")
				tell([["wait",.46],go(2,"market")])

func ready_to_leave():
	s=2
	cast.rise()
	g.lighting("evening")
	g.follow_cam()
	g.checkpoint()

func pan_road():
	var dest=g.guard.position+Vector3.UP*1.21 if watching_road==1 else pts.post+Vector3.UP*1.33
	g.cut_cam.look_at(dest)

func observe(which):
	watching_road=which
	if which==1:g.view(Vector3(-.42,1.22,7.0),g.guard.position+Vector3.UP*1.21,38)
	elif which==2:g.view(Vector3(2.16,1.51,5.12),pts.post+Vector3.UP*1.33,35)
	else:g.follow_cam()

func village(id):
	match id:
		"watch":
			s=1
			cast.wave()
			observe(1)
			tell([["cut"],"안나/잠깐. 저기 군인들 보여?","에밀/낮에 짐을 보던 데잖아." if f.get("saw_checkpoint",false) else "에밀/어제는 없었는데.",func():observe(2),"안나/차는 끊겼는데 보초는 그대로네." if f.get("saw_checkpoint",false) else "안나/다리 끊기고 나서 여길 지키나 봐.",
				func():observe(0),"안나/왼쪽에 담이 있어. 저쪽으로 돌아가자."])
		"fork":
			s=2
			g.checkpoint()
			g.note.reminder("Ctrl    웅크리기 전환       Q    돌 던지기       Tab    방향",8)
			g.hear(["에밀/돌 하나 던져 볼까? 저쪽 보게."])
		"join":
			s=3
			g.checkpoint()
			g.hear(["안나/제분소가 보일 거야. 그 오른쪽 골목으로 가자."])
		"bread":
			s=4
			tell([["film","shutter"],["wait",.68],"에밀/아무도 없나 봐.",func():g.sfx("creak"),
				["wait",.8],"안나/쉿. 안에서 뭐 움직이는 소리 안 나?",
				"에밀/오른쪽에 길 있어. 뒤로 가 보자.",func():g.checkpoint()])
		"door":
			s=5
			tell(["안나/잠깐. 문 옆에 종 달렸어.",["film","bell"]])
		"inside":
			s=6
			cast.bring_baker()
			g.field.meet(pts.inside+Vector3(-1.03,0,-.71))
			g.sfx("creak")
			tell([["wait",.5],"제빵사/누구요? 거기 누구야?","안나/죄송해요. 불이 켜져 있길래요.",
				func():g.checkpoint()])
		"baker":
			var pos=pts.baker
			g.view(pos+Vector3(-1.38,1.57,1.59),pos+Vector3(0,1.36,.24),45)
			tell([["cut"],"제빵사/지금 몇 신 줄 알아요? 여덟 시부터 통행금지예요.",
				"안나/다리가 끊겨서요. 어제부터 애가 제대로 먹질 못했어요.",
				"제빵사/배급은 내일 아침인데. 배급증 있어요?",
				ask("빵집 뒷마당",["짐이랑 같이 잃어버렸어요.","돈 조금 있어요. 이걸로는 안 돼요?"],func(i):
					f.asked=i
					if i==0:tell(["에밀/기차에서 내릴 때 짐을 못 챙겼어요.","제빵사/그랬구나."])
					else:tell(["제빵사/돈으로는 못 사. 그거 넣어 둬."])
					tell(["제빵사/……잠깐만.",["wait",.74],func():cast.offer_bread(),["wait",2.56],
						func():cast.accept_bread(),func():g.sfx("bread"),
						["item","bread","제빵사","내 저녁이야. 이거라도 가져가."],
						"에밀/그럼 아저씨는요?","제빵사/난 부스러기 주워 먹느라 배불러.",
						"안나/정말 고맙습니다.",
						func():take_home()])
			)])
		"mountain":
			f.bread=true
			f.fire=true
			tell([["film","home"],go(2,"cabin",10)])

func take_home():
	cast.handout=0
	f.bread=true
	f.fire=true
	# A quit during the fade also resumes directly at supper.
	s=7
	g.checkpoint()
	tell([go(2,"cabin",10)])
