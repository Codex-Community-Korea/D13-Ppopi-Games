extends Node
## The station owns all day-seven actions. Stable checkpoints are safe to replay.
const Contact=preload("res://continuity/hand_contact.gd")
signal frame_start

const SEAT = Vector3(10.44,.02,-9.68)
const START = Vector3(.15,.003,36.24)
const Booth=preload("res://journey/day07_booth.gd")
const NOTE = "리다, 우린 역 건너 이발소에 있어.\n아빠가.\n\n그 아래, 꾹꾹 눌러 쓴 글씨.\n아빠, 나 왔어. 거기 갈게."
var g
var r
var f
var plot
var pts
var driver
var life=preload("res://journey/day07_life.gd").new()
var job="crouch"
var joined=false
var seen_fork=false
var road=""
var route_length=0.0
var strap_weight=0.0
var ticket_weight=0.0
var basin_weight=0.0
var slip
var pickup=0.0
var carrying=0.0
var passing=false
var to_pocket=false
var bowl
var pace=0.0
var sit=0.0
var active=""
var pocket=0.0
var pump_weight=0.0
var pump_down=0.0
var drinking=0.0
var soup=0.0
var serving=0.0
var handoff=0.0
var held_cup
var cup_rest=Vector3.ZERO
var last_foot=0.0

func _enter_tree():
	get_tree().process_frame.connect(_tick)

func _exit_tree():
	get_tree().process_frame.disconnect(_tick)

func _tick():
	if not g or g.paused: return
	frame_start.emit()

func setup(game):
	g=game
	r=g.r
	f=r.flags
	plot=g.plot
	pts=g.pts
	# Only the station changes the afternoon light. The train creates its own sky.
	g.env.ambient_light_color=Color("b8c7dc")
	g.env.ambient_light_energy=.67
	g.env.fog_density=.0105
	g.env.fog_light_color=Color("b9b2a2")
	g.env.tonemap_exposure=.92
	g.sun.light_energy=.55
	g.sun.rotation_degrees=Vector3(-21,-54,0)
	g.sun.light_color=Color("ffdfb6")
	Booth.build(g.stage)
	for label in g.stage.find_children("*","Label3D",true,false):
		label.font=g.ui.sans
	_clock(16,5)
	slip=g.stage.get_node("Slip")
	slip.position=Booth.STACK
	slip.rotation.y=PI/2
	slip.visible=r.step==0 and not f.get("ticket",false)
	bowl=g.stage.get_node("Bowl")
	pts.merge({
		"court_exit":Vector3(-1.42,0,-6.33), "rear7":Vector3(6.36,0,-10.94),
		"side7":Vector3(3.61,0,-5.1),
		"west7":Vector3(-1.23,0,-6.86), "east7":Vector3(3.42,0,-6.86),
		"fork":Vector3(0,0,33.1), "bank":Vector3(-2.38,0,31.35),
		"road":Vector3(6,0,31.35), "water":Vector3(6.4,0,5.9),
		"bend7":Vector3(-2.38,0,-1.36), "bend7r":Vector3(6,0,-1.36),
		"merge7":Vector3(1,0,-3.4), "aisle":Vector3(1,0,-5.1),
		"board":Vector3(8.88,0,-5.94), "entry7":Vector3(6.36,0,-5.1),
		"inside7":Vector3(6.36,0,-9.95), "train":Vector3(7.88,0,-10.06),
		"platform":Booth.VISITOR
	},true)
	driver=g.spawn("driver","man",Vector3(2.15,0,37.9),PI)
	g.spawn("seller","clerk",Booth.CLERK,PI)
	g.spawn("cook","baker",Vector3(6.55,.02,-12.46),PI)
	life.setup(self)
	g.stage.get_node("EveningTrain").visible=false
	if r.step>0 or f.get("ticket",false):
		r.step=1
		f.ticket=true
		joined=true
		if f.get("d7_boarding",f.get("d7_dawn",false)):
			_night_light()
			g.player.place_at(SEAT+Vector3.FORWARD*.37,0)
			sit=1.0
			g.stage.get_node("EveningTrain").position.x=0.0
			g.stage.get_node("EveningTrain").show()
			_bench_view()
		elif f.get("d7_note",false):
			g.player.place_at(Vector3(8.5,.03,-5.18),.92)
		else:
			g.player.place_at(Booth.VISITOR,-1.55)
	elif f.get("d7_joined",false):
		joined=true
		g.player.place_at(pts.merge7,0)
	elif f.get("d7_farewell",false):
		g.player.place_at(pts.water if f.get("d7_pump",false) else START,0)
	else:
		g.player.place_at(Vector3(1.12,.01,36.68),-2.44)
		_view(Vector3(-1.24,1.46,36.29),Vector3(1.79,1.05,37.38),40)

func pose(id,action):
	return life.pose(id,action)

func _save():
	r.checkpoint()
	if not r.save_game(): g.ui.toast("저장할 수 없습니다.")

func arrive():
	if f.get("d7_boarding",f.get("d7_dawn",false)):
		plot.tell([["day07","rise"],plot.go(8,"train")])
	elif r.step==0 and not joined and not f.get("d7_farewell",false):
		plot.tell(["11월 23일   ·   16:00   제분소 마당",["day07","stand"],
			"운전사/얘, 잠깐. 등 좀 돌려 봐.",["day07","strap"],
			"운전사/끈이 꼬였네. 이러고 걸으면 어깨 다 까져.",["day07","thanks"],
			"에밀/어제 재워 주셔서 고맙습니다.","운전사/그래. 잘 가라.",["day07","wheel"]])
	elif r.step==1:
		g.hear(["11월 23일   ·   대합실     20:20 개찰"])

func options():
	var q=g.player.position
	if r.step==0:
		var label="매표소 창구에서 표 받기"
		if not joined:
			if road=="": label="역으로 가는 길 고르기"
			elif road=="road": label="큰길로 역까지 가기"
			else: label="둑길 따라 역까지 가기"
		plot.goal("platform","승차권 받기",label)
		if not joined or not Booth.in_front(q): g.actions.erase("platform")
		if not f.get("d7_pump",false) and q.x<8.1: plot.extra("pump","물 마시고 물통 채우기")
		if not joined: plot.extra("wheel","둑길 살피기")
	else:
		if not f.get("d7_note",false):
			plot.goal("board","쪽지 읽기","대합실 게시판으로 가기")
			if q.z< -6.65: g.actions.erase("board")
		else:
			plot.goal("train","열차 기다리기","대합실 난로 옆으로 가기")
			if q.z> -6.65: plot.extra("board","쪽지 다시 읽기")
			if q.z< -11.35 or q.x>9.23: g.actions.erase("train")

# The arrow points at the next clear corner. The number includes all
# remaining segments to the active objective, even while walking back.
func waypoint():
	var q=g.player.position
	var route=_route(q)
	route_length=0.0
	for id in route:
		route_length+=q.distance_to(pts[id])
		q=pts[id]
	return route[0]

func _route(q:Vector3)->Array:
	if r.step==0:
		if q.z>31.35:
			var high=q.x>1.6 or (q.x>-.9 and not f.get("route",false))
			var path=["road","water","bend7r","merge7","platform"] if high else ["bank","bend7","merge7","platform"]
			if q.z>33.1 and q.x<3 and q.distance_to(pts.fork)>.11:
				path.push_front("fork")
			elif q.distance_to(pts[path[0]])<.12:
				path.pop_front()
			return path
		if q.z> -1.36:
			var bend="bend7" if q.x<1.3 else "bend7r"
			if bend=="bend7r" and q.z>6.02: return ["water","bend7r","merge7","platform"]
			if q.distance_to(pts[bend])>.115: return [bend,"merge7","platform"]
		if q.z> -3.4 and q.distance_to(pts.merge7)>.12 and absf(q.x-1)>.1: return ["merge7","platform"]
		# Coming back from behind the booth, clear the post at (5,-6.34)
		# along a level aisle before angling back towards the window.
		if q.z< -6.93 and q.x<-.55: return ["west7","platform"]
		if q.z< -9.24 and q.x<6.15: return ["rear7","entry7","side7","platform"]
		if q.z< -6.6 and q.x>7.05: return ["inside7","entry7","side7","platform"]
		if q.z< -5.23 and q.x>5: return ["entry7","side7","platform"]
		if q.x>2.67 and q.z< -6.93: return ["east7","platform"]
		if q.x>3.72 and q.z< -4.36: return ["side7","platform"]
		return ["platform"]
	var note=f.get("d7_note",false)
	var path=["inside7","train"] if note else ["board"]
	if q.z< -6.57 and q.x<-.55:
		return ["court_exit","aisle","entry7"]+path
	if q.z< -9.24 and q.x<6.15:
		return ["rear7","train"] if note else ["rear7","entry7","board"]
	if q.x<5 and q.z< -6.14:
		return ["side7" if q.x>2.67 else "aisle","entry7"]+path
	if not note:
		if q.z< -6.65:
			return ["inside7","entry7","board"] if q.x>7.05 else ["entry7","board"]
		return ["entry7","board"] if q.x<6.18 else ["board"]
	# Room for a running turn from the board without reselecting the entrance.
	if q.z> -8 and (q.x>6.46 or q.x<5.53):
		return ["entry7","inside7","train"]
	if q.z> -9.78 and q.x<7.1: return ["inside7","train"]
	return ["train"]

func walk():
	var q=g.player.position
	life.advance()
	if r.step==0:
		if not seen_fork and q.z<33.85 and not joined and not f.get("d7_pump",false):
			seen_fork=true
			g.hear(["약도 뒤에 적어 뒀다. 물레방아를 지나 왼쪽." if f.get("route",false) and "물" in r.items else "왼쪽 둑길이 가깝다. 오른쪽 큰길엔 펌프가 있다."])
		if q.z<32.6 and q.z>0 and not joined:
			road="bank" if q.x<1.35 else "road"
		if not joined and q.z< -2.4:
			joined=true
			g.ambient_lines.clear()
			g.ui.toast("")
			plot.tell([["day07","clock"],plot.note("11월 23일   16:05   역 앞","종착역행   15:30   18:00\n두 시각 모두 붉은 줄이 그어져 있다.\n\n오늘 20:10   열차 들어옴\n20:20   개찰     20:30   출발"),"역무원/종착역까지 가실 분은 이쪽으로 오세요.",_joined])
			return true
	elif not f.get("d7_note",false):
		var passes_notice=q.distance_to(pts.board)<1.95 and q.z> -6.65
		var enters_hall=q.x>5.4 and q.x<7.56 and q.z< -6.25 and q.z> -7.45
		if passes_notice or enters_hall:
			act("board")
			return true
	return false

func _joined():
	g.player.camera.make_current()
	f.d7_joined=true
	_save()

func act(id):
	if g.mode!="walk": return
	match id:
		"wheel": g.ui.toast("둑길도 큰길도 역 앞에서 만난다.")
		"pump":
			if not f.get("d7_pump",false): plot.tell([["day07","pump"]])
		"platform":
			if not joined or r.step!=0 or not Booth.in_front(g.player.position): return
			plot.tell([["day07","counter"],"에밀/오늘 가요?","역무원/응. 여덟 시 반에 막차가 한 대 있어.",
				"역무원/일행은?","에밀/저 혼자예요.","역무원/이름이 뭐니?","에밀/에밀 바우어예요.",
				["day07","issue"],["look","ticket","역무원","여덟 시 이십 분부터 표를 봐. 잃어버리지 않게 잘 넣어 둬."],
				func():_back_to_walk(-1.55)])
		"board":
			if r.step!=1: return
			plot.tell([["day07","note"],plot.note("가족을 찾습니다",NOTE),_leave_board])
		"train":
			if not f.get("d7_note",false): return
			plot.tell([["day07","shelter"],"주민/밤차 기다리니? 난로 옆에 앉으렴.",
				"주민/저녁 수프 나눠 주느라 그릇이 다 떨어졌네.",
				plot.ask("대합실   ·   저녁 배식",["그릇을 씻고 수프 먹기","물 마시고 물통 채우기","난로 옆에서 쉬기"],_rest)])

func _leave_board():
	_back_to_walk(.95)
	f.d7_note=true
	_save()

func _water():
	f.dehydrated=false
	if "물" in r.items or r.give("물"): g.ui.toast("물을 마시고 물통을 채웠다.")
	else: g.ui.toast("가방이 꽉 차서 물만 마셨다.")

func _rest(i):
	var lines=[]
	if i==0:
		lines.append_array(["에밀/제가 씻을게요.",["day07","wash"],"주민/고맙다. 이건 네 몫이야.",["day07","soup"],g.health.eat])
	elif i==1:
		lines.append_array(["주민/끓여 둔 물이야. 더 마셔도 돼.",["day07","water"],_water])
	else: lines.append("에밀/여기 좀 앉아 있을게요.")
	lines.append_array([["day07","sit"],["day07","night"],"11월 23일   ·   20:10   대합실",["day07","arrival"],
		"역무원/종착역행 열차가 들어왔습니다. 승차권을 준비해 주세요.",
		plot.journal("내 이름으로 표를 받았다.\n리다는 아빠를 만났겠지."),
		["day07","boarding"],["day07","rise"],plot.go(8,"train")])
	plot.tell(lines)

func _view(eye,target,lens):
	g.cut_cam.position=eye
	g.cut_cam.fov=lens
	g.cut_cam.look_at(target)
	g.cut_cam.make_current()

func _back_to_walk(yaw):
	var facing=g.player.facing
	g.player.place_at(g.player.position,yaw)
	g.player.facing=facing
	g.player.camera.make_current()

func _wait(seconds):
	await create_tween().tween_interval(seconds).finished

func turn(actor,yaw):
	var prop="facing" if actor==g.player else "rotation:y"
	var start=actor.facing if actor==g.player else actor.rotation.y
	var diff=angle_difference(start,yaw)
	if absf(diff)<.03: return
	var tw=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(actor,prop,start+diff,.1+.17*absf(diff))
	await tw.finished

func _move(actor,where,speed):
	var start=actor.position
	var vec=where-start
	if vec.length()<.015: return
	var yaw=atan2(-vec.x,-vec.z)
	await turn(actor,yaw)
	var t=0.0
	var duration=vec.length()/speed+.1
	while t<duration:
		await frame_start
		var dt=get_process_delta_time()
		var next=minf(t+dt,duration)
		var fraction=next/duration
		var at=start+vec*(fraction-.105*sin(TAU*fraction))
		if actor!=g.player and g.mode=="walk" and at.distance_to(g.player.position)<.75 and at.distance_to(g.player.position)<actor.position.distance_to(g.player.position):
			continue
		if actor==g.player:
			pace=actor.position.distance_to(at)/maxf(dt,.001)
			last_foot+=pace*dt
			if last_foot>.68:
				last_foot-=.68
				g.ambience.fx("step",-21,.93)
		actor.position=at
		t=next
	await frame_start
	if actor==g.player: pace=0.0

func _to(where,yaw):
	await _move(g.player,where,1.46)
	await turn(g.player,yaw)

func _clock(hour,minute):
	g.stage.get_node("Hour").rotation.z=-TAU*(hour+minute/60.0)/12.0
	g.stage.get_node("Minute").rotation.z=-TAU*minute/60.0

# Solve toward the palm without changing bone lengths. Game refreshes
# the base pose before this stage child applies the temporary gesture.
func _reach(actor,side,point,weight):
	var upper=actor.upper[side]
	var lower=actor.lower[side]
	var hand=actor.hands[side]
	var a=upper.global_position
	var length_a=a.distance_to(lower.global_position)
	var length_b=lower.global_position.distance_to(hand.global_position)
	var aim=a.direction_to(point)
	var wrist=point-aim*.101*actor.actor_scale
	var d=clampf(a.distance_to(wrist),absf(length_a-length_b)+.001,length_a+length_b-.001)
	var along=(length_a*length_a-length_b*length_b+d*d)/(2*d)
	var bend=Vector3.DOWN.slide(aim).normalized()
	var elbow=a+aim*along+bend*sqrt(maxf(0,length_a*length_a-along*along))
	_align(upper,lower.global_position,elbow,weight)
	_align(lower,hand.global_position,wrist,weight)
	_align(hand,hand.to_global(Vector3.DOWN*.101),point,weight)

func _align(link,tip,target,weight):
	var pivot=link.global_position
	if pivot.distance_squared_to(tip)<.000001 or pivot.distance_squared_to(target)<.000001: return
	var swing=Quaternion(pivot.direction_to(tip),pivot.direction_to(target))
	# Apply rotation in parent space. Avoid accumulating scale in a hand
	# when the parent character uses a non-unit scale.
	var parent=link.get_parent().global_basis.orthonormalized()
	var delta=Basis(Quaternion.IDENTITY.slerp(swing,weight))
	link.basis=(parent.transposed()*delta*parent*link.basis).orthonormalized()

func _process(dt):
	if not g or g.paused: return
	# The parent just aimed the shared marker at waypoint(). Supply this
	# station's path length without moving the marker or the interaction point.
	if g.mode=="walk" and g.notes.in_play and g.notes.metres>0 and route_length>0:
		g.notes.metres=route_length

	life.animate(dt)
	if sit>0: _seat_pose()
	if strap_weight>0:
		_reach(driver,1,g.hero.strap.to_global(Vector3(.099,.424,.143)),strap_weight)
	if pickup>0 or ticket_weight>0:
		var clerk=g.npcs.seller
		var grip=Booth.STACK+Vector3.FORWARD*Booth.EDGE
		var lifted=grip.lerp(Vector3(1.13,1.225,-7.61),carrying)
		var reach=lifted.lerp(Booth.PASS+Vector3.FORWARD*Booth.EDGE,ticket_weight)
		var weight=maxf(pickup,ticket_weight)*(1.0-pocket)
		Contact.aim(clerk,1,reach,reach-clerk.upper[1].global_position,weight,"grip")
		life.watch_point(clerk,reach,weight,.5)
	if ticket_weight>0:
		var pocket_at=g.hero.torso.to_global(Vector3(.114,.317,-.139))
		var paper_at=(Booth.PASS+Vector3.BACK*Booth.EDGE).lerp(pocket_at,pocket)
		Contact.aim(g.hero,1,paper_at,paper_at-g.hero.upper[1].global_position,ticket_weight,"grip")
	if passing:
		var holder=g.hero if to_pocket else g.npcs.seller
		var edge=Booth.EDGE if to_pocket else -Booth.EDGE
		slip.rotation.z=pocket*1.31
		slip.position=holder.hands[1].to_global(Contact.anchor(holder,1,"grip"))+slip.basis.x*edge
	if ticket_weight>0:
		life.watch_point(g.hero,slip.global_position,ticket_weight,.55)
	if basin_weight>0:
		_reach(g.hero,1,bowl.position+Vector3(.116,0,.025),basin_weight)
		_reach(g.hero,0,bowl.position+Vector3(-.116,0,.025),basin_weight)
	if pump_weight>0:
		var lever=g.stage.get_node("PumpHandle")
		lever.rotation.z=-.37*pump_down
		var target=lever.to_global(Vector3(.505,-.551,0))
		g.hero.torso.rotation.x-=pump_weight*.34+pump_down*.23
		g.hero.pelvis.position.y-=pump_weight*.14+pump_down*.095
		for i in 2:
			var angles=g.hero._joint(g.hero.pelvis.position.y-.084,.013,.39,.37)
			g.hero.hip[i].rotation.x=angles.x
			g.hero.leg[i].rotation.x=angles.y
			g.hero.boot[i].rotation.x=-angles.x-angles.y
		_reach(g.hero,1,target,pump_weight)
		g.stage.get_node("WaterStream").scale.y=clampf(pump_down*5,.001,1.0)
	if held_cup: _drinks()
	elif serving>0 or handoff>0: _meal()

func _seat_pose():
	# Interpolate from Emil's last standing pose down to the slats. Avoid
	# changing actor scale or the standing capsule during the locked scene.
	var a=g.hero
	var u=sit
	a.pelvis.position.y=lerpf(a.pelvis.position.y,.559,u)
	a.pelvis.position.z=.37*u
	a.torso.rotation.x=lerpf(a.torso.rotation.x,-.17-.08*sin(u*PI),u)
	a.head.rotation.x-=.13*u
	# The cast face has a single pivot for the head and both eyes. Close
	# the lids, leaving the eyes and their shader in their normal space.
	# Animate() posed a standing coat before this externally directed sit.
	# Match the cast sit fold without writing its persistent slouch state.
	var fold=a.torso.find_blend_shape_by_name("Fold0")
	if fold>=0:
		a.torso.set_blend_shape_value(fold,.765*u)
		for key in ["Fold-1","Fold1"]:
			var side_fold=a.torso.find_blend_shape_by_name(key)
			if side_fold>=0:
				a.torso.set_blend_shape_value(side_fold,a.torso.get_blend_shape_value(side_fold)*(1.0-u))
	for i in 2:
		var side=2*i-1
		var length=a.pelvis.position.y-.084
		var advance=(.392-.036*side)*u
		var angles=a._joint(length,advance,.39,.37)
		a.hip[i].rotation.x=angles.x
		a.leg[i].rotation.x=angles.y
		a.boot[i].rotation.x=-angles.x-angles.y
		a.upper[i].rotation.x=lerpf(a.upper[i].rotation.x,.4,u)
		a.lower[i].rotation.x=lerpf(a.lower[i].rotation.x,.96,u)

func _bench_view():
	_view(Vector3(11.67,1.38,-12.02),Vector3(10.22,.94,-9.92),50)

func _night_light():
	g._light("market",7)
	for lamp in get_tree().get_nodes_in_group("court_lamp_7"): lamp.light_energy=.34
	_clock(20,10)
	life.night()
	g.stage.get_node("Soup").hide()

func _blend(key,value,duration):
	var t=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await t.tween_property(self,key,value,duration).finished

func _sip(id):
	held_cup=g.stage.get_node(id)
	cup_rest=held_cup.position
	await _blend("handoff",1.0,.48)
	await _blend("drinking",1.0,.58)
	await _wait(.74)
	await _blend("drinking",0.0,.55)
	await _blend("handoff",0.0,.39)
	held_cup=null

func _drinks():
	var cup=held_cup
	var lean=handoff*(1-drinking)*(.44 if active=="pump" else .12)
	g.hero.torso.rotation.x-=lean
	var target=g.hero.head.to_global(Vector3(.009,.044,-.209))
	cup.position=cup_rest.lerp(target,drinking)
	cup.rotation.x=1.04*drinking
	_reach(g.hero,1,cup.position+Vector3(.059,0,.02),handoff)

func _meal():
	var dish=life.ladle
	dish.position=Vector3(6.98,1.15,-11.84).lerp(Vector3(6.73,1.18,-11.71),handoff)
	dish.position.y+=.1*sin(PI*handoff)
	dish.position=dish.position.lerp(g.hero.head.to_global(Vector3(0,.045,-.242)),soup)
	dish.rotation.x=.35*soup
	# Emil receives the two sides, leaving the back rim to the server.
	var palms=Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)
	for i in 2:
		var at=dish.position+Vector3((i*2-1)*.153,-.008,.005)
		Contact.reach(g.hero,i,at,palms,handoff,Contact.anchor(g.hero,i,"grip"))
	if serving>0: life.hold_dish(serving)
	life.watch_point(g.hero,dish.global_position,maxf(handoff,serving)*(1.0-soup),.46)

func play(beat):
	active=beat
	match beat:
		"stand":
			job="idle"
			await _wait(.46)
			await turn(driver,.66)
		"strap":
			await _move(g.player,Vector3(2.15,.01,37.19),1.05)
			await turn(driver,0)
			await turn(g.player,0)
			_view(Vector3(4.14,1.69,38.19),Vector3(2.16,1.29,37.41),36)
			job="reach"
			await _blend("strap_weight",1.0,.48)
			await frame_start
			g.ambience.fx("paper",-18,.75)
			await _wait(.22)
		"thanks":
			await _blend("strap_weight",0.0,.31)
			job="idle"
			await turn(g.player,PI)
			_view(Vector3(4.62,1.36,36.88),Vector3(2.15,1.27,37.61),35)
			await _wait(.25)
		"wheel":
			await turn(driver,PI)
			job="crouch"
			_view(Vector3(-1.14,1.61,36.22),Vector3(1.65,1.0,37.85),45)
			await _wait(.35)
			await _to(START,0)
			_back_to_walk(.12)
			f.d7_farewell=true
			_save()
		"pump":
			_view(Vector3(6.4,1.45,8.91),Vector3(8.1,.97,6),45)
			await _move(g.player,Vector3(7.18,.01,6.91),1.38)
			await _move(g.player,Vector3(9.14,.01,6.86),1.42)
			await _to(Vector3(9.09,.01,6.18),1.20)
			await _blend("pump_weight",1.0,.38)
			await _blend("pump_down",1.0,.49)
			await _blend("pump_down",0.0,.42)
			await _blend("pump_weight",0.0,.24)
			await _move(g.player,Vector3(8.8,.01,6.95),1.35)
			await _move(g.player,Vector3(7.18,.01,6.91),1.4)
			_view(Vector3(6.07,1.56,5.17),Vector3(7.44,1.09,6.2),47)
			await _to(Vector3(7.35,.01,6.41),0)
			await _sip("PumpCup")
			_water()
			f.d7_pump=true
			await _to(pts.water,0)
			_back_to_walk(0)
			_save()
		"clock":
			life.calling=true
			_view(Vector3(3.64,1.63,-5.51),Vector3(3.76,1.57,-8.9),44)
			await _wait(1.05)
		"counter":
			life.calling=true
			_view(Vector3(-.55,1.62,-3.93),Vector3(1.18,1.21,-7.58),42)
			await _to(Booth.VISITOR,-.16)
			await turn(g.npcs.seller,PI-.21)
			_view(Vector3(2.85,1.57,-5.76),Vector3(1.22,1.31,-7.43),39)
		"issue":
			var clerk=g.npcs.seller
			life.calling=false
			_view(Vector3(.32,1.56,-6.49),Vector3(1.04,1.18,-7.57),41)
			await turn(clerk,PI-.48)
			await _blend("pickup",1.0,.4)
			await frame_start
			passing=true
			g.sfx("paper")
			await _blend("carrying",1.0,.31)
			_view(Vector3(2.51,1.52,-6.16),Vector3(1.24,1.25,-7.43),39)
			await turn(clerk,PI-.12)
			await _blend("ticket_weight",1.0,.52)
			pickup=0.0
			await _wait(.29)
			g.sfx("paper")
			to_pocket=true
			await _blend("pocket",1.0,.53)
			passing=false
			slip.hide()
			await _blend("ticket_weight",0.0,.35)
			await turn(clerk,PI)
			f.ticket=true
			r.step=1
			_save()
		"note":
			await turn(g.player,atan2(g.player.position.x-8.9,g.player.position.z+6.57))
			_view(Vector3(8.62,1.68,-4.29),Vector3(8.91,1.5,-6.58),43)
			await _wait(.56)
		"shelter":
			_view(Vector3(5.16,1.69,-7.54),Vector3(7.29,1.07,-11.74),51)
			await _to(Vector3(7.13,.02,-10.12),.21)
		"wash":
			_view(Vector3(8.1,1.79,-10.21),Vector3(6.47,1.1,-11.9),43)
			life.washing=true
			await _to(Vector3(6.29,.02,-11.18),0)
			await _blend("basin_weight",1.0,.43)
			for at in [Vector3(6.2,1.065,-11.7),Vector3(6.38,1.085,-11.74),Vector3(6.3,1.12,-11.67),Vector3(6.29,1.1,-11.78)]:
				await create_tween().tween_property(bowl,"position",at,.34).finished
			await _blend("basin_weight",0.0,.32)
		"soup":
			await _to(Vector3(6.73,.02,-11.16),0)
			await _blend("serving",1.0,.42)
			await frame_start
			await _blend("handoff",1.0,.64)
			await _blend("serving",0.0,.3)
			await _blend("soup",1.0,.78)
			await _wait(.83)
			g.stage.get_node("Soup/Broth").hide()
			await _blend("soup",0.0,.61)
			await _blend("serving",1.0,.31)
			await _blend("handoff",0.0,.66)
			await _blend("serving",0.0,.42)
		"water":
			_view(Vector3(8.64,1.67,-12.12),Vector3(7.08,1.14,-11.34),41)
			life.washing=true
			await _to(Vector3(7.12,.02,-11.12),0)
			await _sip("TinCup")
		"sit":
			_view(Vector3(12.59,1.65,-12.65),Vector3(9.73,.97,-10.02),55)
			await _move(g.player,Vector3(7.84,.02,-9.91),1.35)
			await _to(SEAT+Vector3.FORWARD*.37,0)
			_bench_view()
			await _blend("sit",1.0,.84)
			g.sfx("stove")
			await _wait(.73)
		"night":
			await g.scene_ui.dim(1,.55)
			_night_light()
			g.health.warm()
			f.tired=false
			f.rested=true
			await g.scene_ui.dim(0,.62)
		"arrival":
			_view(Vector3(11.29,1.59,-8.33),Vector3(8.18,1.29,-15.9),58)
			g.sfx("train")
			var train=g.stage.get_node("EveningTrain")
			train.position.x=-51
			train.visible=true
			await create_tween().tween_property(train,"position:x",0.0,6.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).finished
			g.stage._steam(Vector3(8,.08,-15.18))
			await _wait(.6)
		"boarding":
			_bench_view()
			g.sfx("whistle")
			f.d7_boarding=true
			_save()
		"rise":
			await _blend("sit",0.0,.85)
			await turn(g.player,.62)
			await _wait(.24)
			# Leave this scene on the normal standing animation, after all overrides.
			g.hero.animate(0.0,0.0,"idle")
	active=""

