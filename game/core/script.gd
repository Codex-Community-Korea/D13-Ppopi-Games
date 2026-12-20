extends RefCounted

const NOTICE="수신인   안나 바우어 님\n\n귀하의 아들 카를 바우어가 1944년 11월 12일 로젠항 인근에서 전사했음을 알려 드립니다.\n\n묘소의 위치를 확인하려는 유가족께서는 이 통지서를 지참하여 중앙광장 서편 시청 별관 1층 군인 가족 안내소 제3창구로 오시기 바랍니다."
const PROMISE="형은 창문만 열면 바다가 보인대. 형이 오면 우리 셋이 보러 가기로 했다."
var g
var six = preload("res://core/day06.gd").new()
var r
var d:int:
	get:return r.day
var p:String:
	get:return r.place
var s:int:
	get:return r.step
	set(value):r.step=value
var f:Dictionary:
	get:return r.flags

func note(title,body): return ["page",title,body]
func ask(title,options,cb): return ["ask",title,options,cb]
func go(day,place,step=0): return ["go",day,place,step]
func tell(lines): g.sequence(lines)
func goal(id,label,objective):
	g.target=id
	g.goal=objective
	g.actions[id]=label
func extra(id,label):
	if g.pts.has(id): g.actions[id]=label
func journal(entry):
	while r.entries.size()<d: r.entries.append("")
	r.entries[d-1]=entry
	return note("11월 %d일"%(16+d) if d!=4 else "",entry)
func give(item):
	if r.give(item):
		g.sfx("paper")
		g.ui.toast(item+"   +1")
		return true
	g.ui.toast("이미 챙겼다." if item in r.items else "빈자리가 없다.")
	return false

func arrive():
	if d==3: return g.third.arrive()
	if d==4 and g.fourth:return g.fourth.arrive()
	if d==5: return g.fifth.arrive()
	if d==6 and p in ["cabin","school","grave","station"]:return six.arrive()
	if d==8 and p=="train":return g.stage.arrive08()
	match p:
		"trail":
			g.hear(["안나     에밀, 엄마 보여?","에밀     엄마 가방밖에 안 보여.","안나     그럼 됐다. 그거 따라와.","Tab   주변 지도      I   가방      J   일기장"])
		"cabin":
			match d:
				1: g.hear(["안나     여기라면 며칠 지낼 수 있겠어."])
				2:
					g.hear(["판자가 딱딱해서 등을 펴기가 힘들다." if f.get("cloth")=="window" else "창 아래 빗물이 고였다.","안나     검문이 끝나면 시장 뒤로 가 보자."])
				3:
					if r.items:g.hear(["안나     오늘 안 가져갈 건 저 통 위에 올려 둬."])
					tell(["안나/너 자꾸 한 짝씩 벗어 놓을래?","에밀/둘 다 여기다 뒀는데.","안나/그럼 얘가 혼자 가방 밑까지 갔어?"])
				5:
					if s==0:g.hear(["검문이 끝나려면 아직 멀었다."])
				6:g.hear(["동이 트기 전에 학교로 가야 한다."])
		"market":
			if d==3 and not g.in_house and not f.get("visited",false):
				g.hear(["안나     빵집 앞에 장작 실은 수레 있지? 같이 가 보자.","에밀     저 집엔 아직 불이 켜져 있네."])
			if d==2:
				g.sfx("gravel")
				g.hear(["안나     쉿. 몸 낮춰.","Ctrl   웅크리기     ·     Q   돌 던지기     ·     Space   밀치기","안나     우물 건너 배급소에도 사람이 있네."])
			if d==5:g.hear(["목도리는 못에 걸어 두었다. 배낭만 메고 왔다."])
		"crater":
			g.hear(["어젯밤 그 나무다."])
		"school":
			if d==6: tell(["주민/왔구나. 아직 안 늦었어."])
		"station":
			if d==7: g.stage.get_node("Day07").arrive()
		"train":
			g.sfx("train")
			g.hear(["역무원     표 주세요. 가방은 선반에 올리세요."])
		"flat","square":
			if d==9:g.stage.arrive_home(g)

func options():
	if d==3: return g.third.options()
	if d==4 and g.fourth:return g.fourth.options()
	if d==5: return g.fifth.options()
	if d==6 and p in ["cabin","school","grave"]:return six.options()
	if d==8 and p=="train":return g.stage.options08()
	match p:
		"trail":
			if s==0:extra("refugee2","피란길 물어보기")
			extra("poster","낡은 신문 읽기")
			if s==1:extra("lookout","다리 건너편 보기")
			match s:
				0:goal("bridge","피란 안내문 읽기","다리 앞 수레까지 가기")
				1:goal("cloth","처마 아래 살펴보기","벌목길을 따라 산으로 오르기")
				2:goal("cabin","안으로 들어가기","빈 오두막 살피기")
		"cabin":
			if d>=2 and s==0:extra("cache","통 위에 짐 정리하기")
			if d==1:
				if s==0: goal("bed","짐 내리기","비 안 새는 자리 찾기")
				else: goal("table","가족사진 꺼내기","엄마 옆에 앉기")
			elif d==5 and s==10: goal("hook","목도리를 가방에 넣기","엄마 목도리 챙기기")
			elif d==6:
				if s==0:goal("table","짐 고르기","통 위의 물건을 확인하고 엄마 가방 꾸리기" if f.get("cache",[]) else "엄마 가방 꾸리기")
				else:goal("exit","학교로 떠나기","해 뜨기 전에 학교로 가기")
			elif s<10:
				var left=tasks()
				if left>0:
					if "stove" not in f.tasks:extra("stove","난로 살피기")
					if "bed" not in f.tasks:extra("bed","눈 붙이기")
					if "table" not in f.tasks:extra("table","식탁 살피기")
					if "window" not in f.tasks:extra("window","집 손보기")
				if d==5 and not f.get("thread",false):extra("hook","실패에 실 감기")
				goal("exit","해 지고 나서 출발하기","낮에 할 일  %d회 남음   ·   밤에 마을로 가기"%left if left>0 else "마을로 내려가기")
		"market": market()
		"crater":
			if s==0:goal("body","나무 아래 살피기","엄마 찾기")
			elif s==1:goal("bag","가방 풀기","가시덤불에 걸린 가방 찾기")
			else:goal("resident","말 걸기","수레 옆 사람에게 물어보기")
		"school":
			if d==6:
				if s==0:goal("ring","목도리 둘러 드리기","엄마 곁으로 가기")
				else:goal("exit","운동장으로","학교 뒤로 가기")
			elif s==0:goal("clerk","명부 앞에 서기","벌목길에서 온 사람들 찾기")
			elif s==1:goal("ring","얼굴 확인하기","교실 안으로 들어가기")
			else:goal("exit","오두막으로 돌아가기","엄마 목도리 가지러 가기")
		"grave","station","train": journey_options()
		"square","flat": home_options()

func tasks(): return maxi(0,(1 if d==5 else 2)-f.get("tasks",[]).size())

func act(id):
	if d==3: return g.third.act(id)
	if d==4 and g.fourth:return g.fourth.act(id)
	if d==5: return g.fifth.act(id)
	if d==6 and p in ["cabin","school","grave"]:return six.act(id)
	if d==8 and p=="train":return g.stage.act08(id)
	match p:
		"trail":
			match id:
				"refugee2":tell(["에밀/여기서 얼마나 더 가야 해요?","피란민/다리 건너면 학교 하나 보일 거야. 거기가 숙소래.","에밀/거기서 기차 타는 데도 갈 수 있어요?","피란민/글쎄. 우린 오늘로 사흘째 걷고 있어."])
				"poster":tell([note("개전 당일   /   호외","지도자, 로젠항 탈환 명령. 우리 군 국경 넘어 진격.\n\n항구를 되찾아 일자리를 되찾자.")])
				"lookout":
					g.cut_cam.position=Vector3(22,2.1,-5.4)
					g.cut_cam.look_at(Vector3(9,3.95,-11.6))
					g.cut_cam.make_current()
					tell(["에밀/저 집 굴뚝에 연기 난다.","안나/저기도 저녁 짓나 봐.","에밀/……우리도 얼른 가자.",func():g.player.camera.make_current()])
				"bridge":
					s=1
					tell([note("대피 안내","공장 지대 및 인근 주택가 주민은 철도 하차 후 다리 건너 임시 숙소로 이동하십시오.\n\n가족이 흩어진 경우 도착지에서 명부를 확인하십시오."),func():g.sfx("whistle"),["wait",1.4],func():bridge_fall(),"안나/에밀! 이쪽으로 와. 저 나무 밑으로!","안나/어디 봐. 얼굴 좀 보자.","에밀/괜찮아. 내가 앞에 갈게."])
				"cloth":
					s=2
					tell(["에밀/엄마, 저기 집이다.","안나/문이 열려 있네. 누구 계세요?"])
				"cabin":g.go(1,"cabin")
		"cabin": cabin_action(id)
		"market": market_action(id)
		"crater":crater_action(id)
		"school":school_action(id)
		"grave","station","train":journey(id)
		"flat","square":home(id)

func bridge_fall():
	g.sfx("blast")
	if g.stage.has_method("break_bridge"):g.stage.break_bridge()
	g.scene_ui.pulse()

func set_cloth(i):
	f.cloth="window" if i==0 else "bed"
	f.tired=i==0
	s=1
	tell(["안나/이제 바람은 안 들어오겠다." if i==0 else "안나/너도 이리 와. 둘이 눕기엔 충분해."])

func daywork(id,task):
	f.tasks.append(id)
	g.ui.toast(task+"    ·    %d회 남음"%tasks())

func keep_supplies(take_out=false):
	var stash=f.get("cache",[])
	var origin=stash if take_out else r.items
	if origin.is_empty():
		g.ui.toast("통 위에 둔 게 없다." if take_out else "꺼낼 짐이 없다.")
		return
	var opts=[]
	for item in origin:
		opts.append(item+"    ·    "+("2칸, 무거움" if item=="장작 묶음" else "1칸"))
	opts.append("닫기")
	tell([ask("배낭으로 옮기기" if take_out else "오두막에 두고 가기",opts,func(i):
		if i>=origin.size():return
		var item=origin[i]
		if take_out:
			if not give(item):return
			stash.erase(item)
		else:
			if stash.size()>=5 or item in stash:
				g.ui.toast("자리가 모자란다." if stash.size()>=5 else "이미 하나 올려 두었다.")
				return
			r.take(item)
			stash.append(item)
			g.ui.toast(item+"   ·   오두막에 보관했다.")
		f.cache=stash
		g.sfx("paper")
		if origin:keep_supplies(take_out)
	)])

func use_at_home(item):
	if r.take(item):return true
	if item in f.get("cache",[]):
		f.cache.erase(item)
		return true
	return false

func light_stove():
	if f.get("spare_logs",false):
		f.spare_logs=false
	elif use_at_home("나뭇조각"):pass
	elif f.get("dry",false):
		f.dry=false
	elif use_at_home("장작 묶음"):
		f.spare_logs=true
	elif d==2:pass
	elif use_at_home("성냥"):
		g.sfx("stove")
		g.health.warm()
		daywork("stove","성냥으로 남은 불씨를 살렸다.")
		return
	else:
		g.ui.toast("불씨를 살릴 성냥이나 마른 장작이 필요하다.")
		return
	g.health.warm()
	g.sfx("stove")
	daywork("stove","내일 쓸 장작까지 남았다." if f.get("spare_logs",false) else "양말을 난로 위에 널었다.")

func cabin_action(id):
	if id=="cache":
		var stock="  ·  ".join(f.get("cache",[]))
		tell([ask("통 위    "+(stock if stock else "비어 있다"),["배낭에서 꺼내 놓기","배낭에 넣기","그대로 두기"],func(i):
			if i<2:keep_supplies(i==1)
		)])
		return
	if d==1:
		if s==0:
			tell(["안나/침상 밑에 두꺼운 천이 있어. 창문에 칠까? 아님 깔고 잘래?",ask("두꺼운 천 한 장",["바람이 드는 창에 치기","엄마한테 깔고 자라고 주기"],set_cloth)])
		else:
			var diary=("창을 막았다." if f.cloth=="window" else "엄마랑 천을 깔고 잤다.")+"\n"+PROMISE
			tell([["look","photo","에밀","엄마, 형 군대 가기 전에 찍은 거 기억나?"],"안나/그럼. 네가 형 옆구리 찔렀잖아.","에밀/형이 먼저 했거든.","안나/사진 줘 봐. 안주머니 다 꿰맸어.","에밀/형은 좋겠다. 난 바다 한 번도 못 봤는데.","안나/형 오면 셋이 보러 가자.",ask("가족사진",["안주머니에 넣기"],func(_i):g.sfx("paper")),journal(diary),go(2,"cabin")])
		return
	if d==6:
		if id=="table":
			var stuff=r.items.duplicate()
			stuff.append("이대로 닫기")
			tell([ask("하나를 꺼내 엄마 가방에 넣는다",stuff,func(i):
				var kept=r.items[i] if i<r.items.size() else ""
				r.items.clear()
				if kept!="": r.give(kept)
				s=1
				g.ui.toast("사진과 반지를 안주머니에 챙겼다.")
			)])
		else:tell([go(6,"school")])
		return
	if d==5 and s==10:
		f.scarf=true
		tell([["look","photo","에밀","……."],journal("내일 아침에 학교 뒤에 엄마를 묻는다. 형한테는 내가 얘기해야 되는데."),go(6,"cabin")])
		return
	match id:
		"hook":
			f.thread=true
			tell([["sew",true]])
			g.sfx("paper")
			g.ui.toast("실 끝을 실패 틈에 끼웠다.")
		"bed":
			f.tired=false
			f.rested=true
			daywork(id,"잠깐 눈을 붙였다.")
		"stove":
			light_stove()
		"window":
			if d==3:
				f.dry=true
				daywork(id,"내일 쓸 장작을 처마 밑에 널었다.")
			elif use_at_home("방수포") or use_at_home("담요"):
				f.insulated=true
				daywork(id,"바람이 잦아들었다.")
			else:
				f.insulated=true
				daywork(id,"판자로 틈을 막았다.")
		"table":
			var opts=["끼니 챙기기","그냥 두기"]
			if d<5 and not f.get("repaired",false):opts.insert(1,"엄마와 배낭 수선하기    +1칸")
			tell([ask("식탁 위",opts,func(i):
				if i==0:
					if use_at_home("식량") or use_at_home("감자") or not f.get("soup",false):
						f.soup=true
						g.health.eat()
						daywork("table","둘이 나눠 먹었다." if d<5 else "혼자 먹을 만큼만 끓였다.")
					else: g.ui.toast("남은 식량이 없다.")
				elif opts.size()==3 and i==1:
					f.repaired=true
					daywork("table","엄마가 주머니를 하나 더 달아 줬다.")
					tell(["안나/너도 해 볼래? 바늘 끝이 어디로 나오는지 손끝으로 짚어 봐.",["sew",false],"에밀/여기 봐. 튼튼하지?"])
			)])
		"exit":
			var lines=[]
			if d==5:lines.append("에밀/엄마 가방은 두고 가자.")
			lines.append(go(d,"market"))
			tell(lines)

func market():
	if g.in_house:
		if s==10:
			goal("table","식탁 살피기","불 켜진 집 안을 둘러보기")
			extra("photo","액자 살펴보기")
			extra("stove","난로에 손 녹이기")
			extra("exit","집을 나서기")
		else:goal("exit","집을 나서기","골목으로 돌아가기")
		return
	if f.get("open","")=="":
		extra("door","문 밀기")
	elif f.get("left",false): extra("inside","배낭 당겨 오기")
	if d<5:
		extra("baker","빵집 주인과 이야기하기")
		extra("bread","앞문 살피기")
		if f.get("open","")!="": extra("store","선반 살피기")
		extra("well","물통 채우기")
	if d==2 and g.pts.has("ration"):
		extra("ration","배급 날짜 읽기")
		extra("local","배급소 앞 주민에게 말 걸기")
		if d==2 and not f.get("canteen",false) and not f.get("water_help",false):extra("can","빈 물통 살피기")
		if f.get("carry_water",false):extra("local","물을 건네기")
		elif f.get("canteen",false):extra("well","양철통에 물 길어 오기")
	if d==3:
		extra("wood","손수레 살피기")
		if not f.get("visited",false):extra("house","문 두드리기")
		if f.get("trip",0) in [1,2,3,4]:
			var drop=f.trip%2==0
			goal("baker" if drop else "wood","내려놓기" if drop else "한 아름 들기","장작 나르기    %d / 2"%int((f.trip-1)/2))
			extra("rock","바위에 앉기")
		else:
			goal("rock","바위에 앉기","산중턱 바위로 돌아가기")
			if not f.get("passed_baker",false) and not f.get("helped",false) and not f.get("stolen",false):
				goal("baker","빵집 주인과 이야기하기","빵집에 장작 물어보기   ·   산길로 돌아가도 된다")
	elif d==2 and s<2:
		if s==0:goal("door","문 밀기","시장 뒷문 찾기")
		else:goal("inside","선반 쪽으로 가기","엄마가 잡아 주는 동안 문 지나기")
	elif d==5:
		if f.open=="" and s==0:
			goal("door","문 밀기","뒷문을 열거나 동쪽 골목으로 돌아가기")
			extra("alley","골목으로 돌아가기")
			extra("school","학교 담 안으로")
		else:goal("school","학교 담 안으로","학교에 가기")
	else:
		goal("mountain","산길로 돌아가기","필요한 물건을 챙겨 산길로 돌아가기")

func door(mode):
	f.open=mode
	s=1
	g.field.open_door(mode)
	if mode=="bag":
		f.left=true
		g.bag=g.hero.make_bag("emil",f.get("repaired",false))
		g.stage.add_child(g.bag)
		g.bag.position=g.pts.door+Vector3(-0.77,0,-1.64)
		g.equipment()
	if mode=="anna": g.hear(["안나     잡고 있을게. 먼저 들어가."])

func market_action(id):
	if g.in_house:
		match id:
			"table":
				s=11
				g.stage.reveal()
				g.spawn("father","man",g.pts.father)
				g.spawn("child","boy",g.pts.child)
				tell(["아이/아빠?","남자/거기서 뭐 하니?",["ask","식탁 위의 감자",["먹을 게 좀 필요해요.","엄마, 그냥 나가자."],func(i):
					if i==0:
						if give("감자"):g.stage.take_potato()
						tell(["남자/하나만 가져가. 뜨거우니까 조심하고."])
					elif i<0:tell(["안나/미안해요. 금방 나갈게요."])
				,6.0]])
			"stove":tell(["안나/에밀, 남의 집이야. 얼른 나오자."])
			"photo":tell(["에밀/저 애, 오늘 빵집 앞에 있었는데."])
			"exit":
				g.visit_left=g.seconds
				f.backstreet=true
				tell([go(3,"market",f.prior)])
		return
	match id:
		"door":
			if d<5:
				door("anna")
				if d==2 and not g.field.chasing:tell([["latch"]])
			else:
				tell([["latch"],"에밀/…….",ask("손을 놓으면 방울이 울린다",["배낭으로 받치기","그냥 놓기","골목 쪽으로 돌아가기"],func(i):
					if i<2:door("bag" if i==0 else "loud")
					else:s=1
				)])
		"alley":s=1
		"inside":
			if f.left: recover_pack()
			else:s=2
		"store": supplies()
		"bread":tell([note("빵집 앞문","오늘 빵은 다 나갔습니다.\n\n다음 배급은 11월 20일 아침에 시작합니다.")])
		"ration":
			if d==2:tell([note("임시 배급소","11월 20일 아침부터 배급합니다.\n빵은 한 가구에 한 덩이씩. 배급증을 지참하세요.\n\n종이 아래에 연필로 작게 적혀 있다.\n‘집에 아픈 사람이 있으면 대신 서 드립니다.’")])
			else:tell([note("배급 종료","남은 빵이 없습니다. 다음 배급일은 벽보로 알립니다.")])
		"can":
			f.canteen=true
			tell(["에밀/아주머니, 이거 쓰세요?","주민/응. 아침부터 목이 타는데, 내가 가면 누가 여길 지켜.","안나/우물에 다녀올까? 큰길 건너서, 소리 안 나게."])
		"local":
			if f.get("carry_water",false):
				f.water_help=true
				f.canteen=false
				f.carry_water=false
				tell(["주민/이걸 다 들고 왔어? 손 시렸겠다.","에밀/손잡이가 빠질 것 같아서 밑을 받쳤어요.","주민/기다려 봐. 나눠 먹자. 엄마 것도 챙겨.",func():give("감자")])
			elif not f.get("water_help",false):
				f.water_request=true
				tell(["주민/잠깐, 우물에 물은 아직 나오니? 누구 한 사람 대신 서 주면 다녀올 텐데.","에밀/저기 수레에 있는 게 물통이에요?","주민/손잡이 헐거우니까 조심해."])
			else:tell(["주민/너도 한 모금 마시고 가."])
		"well":
			if d==2 and f.get("canteen",false):
				f.carry_water=true
				g.ui.toast("양철통이 무거워졌다. 배급소로 돌아가자.")
			else:give("물")
		"baker":
			if d==2:
				f.met=true
				g.health.eat()
				tell(["제빵사/순찰 지나갈 때까진 여기 있어. 이거라도 좀 먹고.","안나/괜찮으세요? 드실 것도 모자라실 텐데.","제빵사/조금씩 떼어 먹으면 되지."])
			elif d==3:
				if f.trip in [2,4]:
					f.trip+=1
					if f.trip==5:
						f.helped=true
						tell(["제빵사/수고했다. 남는 건 이게 다야. 가져가서 불 피워.",ask("자투리 장작 한 묶음",["받기  ·  1칸","돌아갈 때 받기"],func(i):
							if i==0:f.gotwood=give("나뭇조각")
						)])
					else:g.ui.toast("한 번 더 나르면 된다.")
				elif f.get("helped",false):
					if not f.get("gotwood",false): f.gotwood=give("나뭇조각")
					else:tell(["제빵사/고맙다. 내일 아침엔 빵도 구울 수 있겠어."])
				elif f.trip==0:
					f.passed_baker=true
					tell(["제빵사/어제 그 꼬마네. 저쪽 문 좀 잡아 줄래?" if f.get("met",false) else "제빵사/거기 꼬마야, 문 좀 잡아 줄래?","에밀/저 꼬마 아닌데요.","제빵사/그래, 그럼 이쪽 좀 들어 봐.",ask("장작 내리기",["같이 나르기","지금은 갈게요"],func(i):
						if i==0:f.trip=1
					)])
			elif f.get("stolen",false) and f.get("seen",false):tell(["제빵사/오늘은 그냥 가 줘."])
			elif f.get("helped",false):tell(["제빵사/일꾼 왔네.","에밀/오늘은 안 해요.","제빵사/나도 다 했어."])
			else:tell(["제빵사/내일은 또 얼마나 줄을 서려나."])
		"wood":
			if f.trip in [1,3]:
				f.trip+=1
				g.sfx("door")
			elif f.get("stolen",false):return_wood(0)
			else:
				tell([ask("화덕에 쓸 장작   ·   빵집 주인의 것",["들고 가기   ·   2칸, 무거움","그대로 두기"],func(i):
					if i==0 and give("장작 묶음"):
						f.stolen=true
						f.seen=not g.player.crouched
						if f.seen: tell(["제빵사/얘! 그건 안 돼. 내일 빵 구워야 해.",ask("장작 묶음",["돌려놓기","등을 돌린다"],return_wood)])
				)])
		"house":
			f.visited=true
			f.prior=s
			g.visit_left=g.seconds
			g.sfx("knock")
			tell([["wait",0.7],"에밀/문이 열려 있어. 잠깐만 보자.",go(3,"market",10)])
		"rock","mountain","school": depart()

func recover_pack():
	g.field.release_bag()
	f.left=false
	if is_instance_valid(g.bag): g.bag.queue_free()
	g.equipment()
	g.sfx("paper")
	g.ui.toast("배낭을 다시 멨다.")

func return_wood(i):
	if i==0:
		f.stolen=false
		r.take("장작 묶음")
		g.ui.toast("장작을 수레에 돌려놓았다.")

func supplies():
	f.checked_store=true
	s=2
	var options=[]
	for item in ["식량","성냥","방수포","담요","붕대"]:
		if item not in r.items: options.append(item)
	if options.is_empty():
		g.ui.toast("남은 것이 없다.")
		return
	var labels=[]
	for item in options: labels.append(item+"      1칸")
	labels.append("닫기")
	tell([ask("시장 선반     남은 자리 %d칸"%(r.capacity()-r.used()),labels,func(i):
		if i<options.size():
			f.scavenged=give(options[i])
			if f.scavenged and r.used()<r.capacity():supplies()
	)])

func depart():
	var remaining=g.seconds
	g.seconds=-1
	g.fail_request=false
	if d==2:
		f.canteen=false
		f.carry_water=false
		tell([journal("엄마는 자꾸 내 쪽을 돌아봤다. 내가 못 따라갈까 봐. 나 바로 뒤에 있었는데."),go(3,"cabin")])
	elif d==3:
		g.field.meet(g.pts.rock+Vector3(1.3,0,0))
		tell(["안나/먼저 가. 엄마 금방 가.","에밀/나도 쉬는 거야.",func():g.sfx("chime"),journal("엄마랑 산 중턱에서 좀 쉬었다. 가만히 있으니까 마을 시계 소리가 여기까지 들렸다."),go(4,"cabin")])
	elif f.left:
		var loss="  ·  ".join(r.items)
		if f.get("repaired",false):loss+="   수선한 주머니"
		tell([ask("배낭을 두고 갈까?   "+loss,["두고 학교로 가기","돌아가서 배낭 찾기"],func(i):
			if i==0:
				r.items.clear()
				f.repaired=false
				tell([go(5,"school")])
			else:
				g.seconds=maxf(remaining,0.1)
				f.fetch=true
		)])
	else:tell([go(5,"school")])

func crater_action(id):
	if id=="body":
		s=1
		g.ui.toast("구두 자국만 남아 있다.")
	elif id=="bag":
		s=2
		if is_instance_valid(g.bag):g.bag.queue_free()
		g.equipment()
		g.sfx("paper")
	else:tell(["에밀/저기요, 저희 엄마 좀 찾고 있는데요.","주민/마지막으로 본 게 어디야?","에밀/저기 쓰러진 나무 옆이요. 어젯밤엔 거기 계셨는데…….","주민/저 나무 옆에 계시던 분? 날 밝고 우리가 모셔 갔어.","에밀/어디로요?","주민/시장 뒤에 학교 있지? 거기야.",go(5,"cabin")])

func school_action(id):
	if d==6:
		if id=="ring":
			s=1
			f.scarf=false
			tell([["look","scarf","에밀","여기가 더 길다."],ask("엄마 목도리",["짧은 쪽을 당겨 길이 맞추기"],func(_i):g.sfx("paper"))])
		else:tell([go(6,"grave")])
	elif id=="clerk":
		s=1
		r.checkpoint()
		if not r.save_game():g.ui.toast("저장할 수 없습니다.")
		var greeting="주민/빵집에서 일 도와줬던 애구나. 누구 찾으러 왔어?" if f.get("helped",false) else ("주민/물 떠다 준 애구나. 누구 찾니?" if f.get("water_help",false) else "주민/누구 찾으러 왔니?")
		tell([greeting,"에밀/저희 엄마요. 벌목길에서 여기로 모셔 왔다고 해서요.","주민/벌목길…… 이쪽이야."])
	elif id=="ring":
		s=2
		f.ring=true
		tell(["주민/어머니 성함이 어떻게 되니?","에밀/안나…… 안나 바우어요.",note("신원 확인 명부","벌목길      성명 미상\n벌목길      안나 바우어\n벌목길      성명 미상"),["look","ring","","작은 봉투 안에 엄마의 결혼반지가 들어 있다."],ask("결혼반지가 든 작은 봉투",["안주머니에 넣기"],func(_i):g.sfx("paper")),"주민/내일 아침에 학교 뒤에 모실 거야. 오늘은 여기서 자고 갈래?","에밀/엄마 목도리 좀 가져올게요."])
	else:tell([go(5,"cabin",10)])

func journey_options():
	match p:
		"grave":
			match s:
				0:goal("grave","팻말을 세우기","엄마 무덤에 팻말 세우기")
				1:goal("man","종이와 연필 빌리기","담장 옆 인부에게 길 묻기")
				2:goal("tree","나무에서 걸음 세기","형에게 보낼 약도 그리기")
				3:goal("grave","약도 그리기","형이 찾을 수 있게 길 표시하기")
				4:goal("truck","운전사에게 묻기","학교 앞 트럭으로 가기")
				5:
					goal("truck","차에 오르기","제분소로 출발하기")
					extra("grave","한 번 더 인사하기")
					extra("man","길 떠날 채비하기")
		"station":
			if d==7: g.stage.get_node("Day07").options()
		"train":
			if not f.get("tuned",false):extra("radio","라디오 주파수 맞추기")
			if not f.get("wiped",false):extra("frost","소매로 성에 닦기")
			match s:
				0:goal("seat","가방 내려놓기","빈 창가에 앉기")
				1:
					goal("window","가죽 고리 잡기","차창 밖 바라보기")
					extra("photo","강변 살피기")
				2:
					goal("seat","쉬어 가기","자리에서 쉬거나 객차 둘러보기")
					extra("photo","강변 살피기")
				3:goal("window","손잡이 잡기","정오의 방송 듣기")
				4:goal("photo","형 사진 꺼내기","집에 가면")
				5:goal("seat","가방을 베고 눕기","내일이면 집이다")

func journey(id):
	match p:
		"grave":
			match id:
				"grave":
					if s==0:
						s=1
						f.marker=true
						g.stage.place_marker()
						g.sfx("door")
						tell([note("나무 팻말","안나 바우어")])
					elif s==3:
						s=4
						f.map=true
						tell([["draw_map"],note("형에게 보낼 약도","학교 뒷문을 지나 담장을 따라가면 큰 나무가 하나 있어.\n거기서 앞으로 열일곱 걸음.\n\n엄마는 거기 계셔."),"에밀/부대 주소가 뭐였지? ……엄마가 맨날 썼는데."])
					else:tell(["에밀/형이랑 또 올게."])
				"man":
					if s==1:
						s=2
						tell(["에밀/아저씨, 나중에 올 때도 저 문으로 들어오면 돼요?","인부/그래. 거긴 늘 열어 놔.","에밀/종이 좀 빌릴 수 있을까요? 형이 나중에 찾아오려면 길을 알아야 돼서요."])
					else: travel_prep()
				"tree":
					s=3
					tell([["count"]])
				"truck":
					if s==4:
						s=5
						f.prep=[]
						tell(["라디오/……휴전 협상이 막바지에…….","에밀/아저씨, 전쟁 끝나면 군인들도 바로 집에 와요?","운전사/다 같이야 못 오겠지. 누구 기다리니?","에밀/형이요. 형이 먼저 집에 가면 아무도 없는데.","운전사/상류 철교로 기차가 다녀. 밀가루 싣는 것 좀 도와주면 제분소까진 태워 줄게.",ask("밀가루 포대",["짐칸에 올리기"],func(_i):travel_prep())])
					else:tell([journal("학교 뒷문에서 큰 나무까지. 거기서 열일곱 걸음.\n잊어버릴까 봐 종이에 그렸다."),go(7,"station")])
		"station":
			if d==7: g.stage.get_node("Day07").act(id)
		"train":
			match id:
				"radio":
					f.tuned=true
					g.stage.tune_radio()
					tell(["라디오/오늘부터 열차가 종착역까지 정상 운행됩니다." if s>=4 else "라디오/잠시 후 정오에 특별 방송이 있겠습니다."])
				"frost":
					f.wiped=true
					g.stage.wipe_frost()
					tell(["에밀/엄마가 맨날 소매로 닦지 말랬는데."])
				"seat":
					if s==0:
						s=1
						g.sfx("paper")
						tell([["look","ticket","역무원","표 받으세요. 잃어버리지 말고."]])
					elif s==2:
						s=3
						tell([ask("철교를 건너는 동안",["약도 펴 보기","눈 붙이기","가방에서 먹을 것 찾기"],func(i):
							if i==0:tell([note("열일곱 걸음","학교 뒷문, 담장 옆 큰 나무.\n\n형이 길을 잘 찾아야 하는데.")])
							if i==1:f.tired=false
							if i==2:g.ui.toast("조금 먹었다." if r.take("식량") else "부스러기만 남았다.")
						)])
					else:
						var diary="전쟁이 끝났다."
						if f.get("wave",false): diary+="\n기차가 떠날 때 사람들이 손을 흔들었다. 나도 흔들었다."
						diary+="\n"+("이번엔 내가 형을 찍어 줘야지." if f.wish=="photo" else "형한테 바다까지 기차로 몇 시간 걸리는지 물어봐야지.")
						tell([journal(diary),go(9,"square")])
				"window":
					if s==1:
						s=2
						g.stage.set_window(true)
						tell([func():g.stage.set_window(false),["train_view","bridge"]])
					else:
						s=4
						g.sfx("train")
						tell(["확성기/반복합니다. 오늘 낮 열두 시를 기해 전선 전역에서 전투가 중지됐습니다.","역무원/끝났어요! 전쟁 끝났습니다!",ask("승강장 쪽 창문",["창을 열고 손 흔들기","가만히 앉아 있기"],func(i):
							f.wave=i==0
							g.stage.set_window(i==0)
							g.sfx("applause")
							tell([["train_view","platform"],"에밀/이제 집에 가면 형도 오겠네."])
						)])
				"photo":
					if s<4:tell(["에밀/저 사람들도 기차 타러 가나 봐."])
					else:
						s=5
						tell([ask("형을 만나면",["이번엔 내가 형을 찍어 줘야지.","바다까지 기차로 몇 시간 걸릴까?"],func(i):f.wish="photo" if i==0 else "sea")])

func travel_prep():
	var opts=["급식 받기","식수 채우기","가는 길 묻기","잠시 쉬기"]
	for item in f.prep:opts.erase(item)
	if f.prep.size()>=2:
		g.ui.toast("트럭이 곧 떠난다.")
		return
	opts.append("이제 됐다")
	tell([ask("출발 준비",opts,func(i):
		if i<opts.size()-1:
			f.prep.append(opts[i])
			match opts[i]:
				"급식 받기":give("식량")
				"식수 채우기":give("물")
				"가는 길 묻기":f.route=true
				"잠시 쉬기":f.tired=false
			travel_prep()
	)])

func home_options():
	if d==9:g.stage.home_options(self)

func home(id):
	if d==9:g.stage.home_action(self,id)

func waypoint():
	if d==3: return g.third.waypoint()
	if d==4 and g.fourth:return g.fourth.waypoint()
	if d==5: return g.fifth.waypoint()
	if d==6 and p in ["cabin","school","grave"]:return six.waypoint()
	if d==7 and p=="station": return g.stage.get_node("Day07").waypoint()
	if d==8 and p=="train":return g.stage.guide08()
	var pos=g.player.position
	if d==9 and p in ["square","flat"]:return g.stage.guide_home(self)
	if p=="trail" and g.target=="cloth" and pos.x<14:
		g.pts["bend"]=Vector3(16,0,7.6)
		return "bend"
	if p=="market" and d==2 and g.pts.has("local") and not f.get("water_help",false):
		if f.get("carry_water",false):
			g.goal="배급소에 물 전하기"
			return "local" if pos.x< -12 else "west"
		if f.get("canteen",false):
			g.goal="큰길 건너 우물에서 물 긷기"
			return "well" if pos.x> -12 else "southwest"
		if f.get("water_request",false):
			g.goal="배급소 수레에서 물통 찾기"
			return "can"
	if p=="market" and d==2 and s==2 and not f.get("checked_store",false):
		g.goal="선반 살피기   ·   빈손으로 돌아가도 된다"
		return "store"
	if p=="market" and not g.in_house and g.target in ["mountain","rock"] and pos.z<-3 and f.open!="":
		return "door"
	return g.target

func walk(_dt):
	if d==3: return g.third.walk(_dt)
	if d==4 and g.fourth:return g.fourth.walk(_dt)
	if d==5: return g.fifth.walk(_dt)
	if d==6 and p in ["cabin","school","grave"]:return six.walk()
	if d==7 and p=="station": return g.stage.get_node("Day07").walk()
	if d==8 and p=="train":return g.stage.walk08(_dt)
	var pos=g.player.position
	if p=="market" and not g.in_house:
		if d==2 and s==1 and absf(pos.x-g.pts.door.x)<1.1 and pos.z<g.pts.door.z-0.65:s=2
		if d==2 and s==2 and pos.z>2.5:f.checked_store=true
		if d==5 and pos.z<-1.3 and s==0:s=1
		if f.get("fetch",false):
			g.target="inside"
			g.goal="문 안쪽에서 배낭 찾기"
			if not f.left:f.fetch=false
		var id="school" if d==5 else ("rock" if d==3 else "mountain")
		if id in g.actions and pos.distance_to(g.pts[id])<1.5 and not f.get("fetch",false):
			depart()
			return true
	if d==9 and p in ["square","flat"]:
		return g.stage.walk_home(self)
	return false
