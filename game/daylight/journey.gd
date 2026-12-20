extends RefCounted

## November 18. The old cabin steps 0, 1, 2 and 10 keep their original meaning.
## The spring is a separate playable place, with the same save / retry mechanism.
enum { DOWNHILL, LOOK, PICK_UP, UPHILL, PROMISE, FIRST_TREE, SECOND_TREE }
const PATH = preload("res://daylight/path.gd")
const VESSELS = preload("res://daylight/water.gd")
const Contact = preload("res://continuity/hand_contact.gd")
const TREE_LINES = {
	PROMISE: ["안나/무거우니까 엄마 줘.","에밀/저 나무까지만 내가 들게."],
	FIRST_TREE: ["안나/다 왔는데?","에밀/저 위에 있는 나무 말한 건데."],
	SECOND_TREE: [.45,"안나/이 산에 나무가 참 많네."]
}
var g
var props
var convoy
var shots
var drip_time := 0.
var pace := 0.
var exchange := 0.
var _trail: Array[Vector3] = []
var _metres := PackedFloat64Array()
var f:
	get: return g.r.flags
var s:
	get: return g.r.step
var z:
	get: return g.player.position.z

func _init(game):
	g=game
	shots=preload("res://daylight/shots.gd").new(game)

func leave():
	_trail=[]
	_metres.clear()
	props=null
	convoy=null
	drip_time=0.
	pace=0.
	exchange=0.

func attach():
	props=VESSELS.new()
	g.stage.add_child(props)
	props.mount(g)
	if g.r.place=="cabin":
		g.pts.kettle=VESSELS.POT-Vector3.UP*.82
		g.pts.fetch=g.pts.exit
		g.pts.pass_table=Vector3(1.61,0,.26)
		g.pts.aisle=Vector3(.36,0,.96)
		if s in [1,2,3,4,5]:
			g.anna.position=VESSELS.WAIT_OUT if s==3 else VESSELS.BY_TABLE
			g.anna.rotation.y=PI
			g.cast.last.anna=g.anna.position
		return
	# The day bag stays at the hut. Anna takes the empty pail down.
	g.hero.gear("none",false)
	g.anna.gear("none",true)
	convoy=preload("res://daylight/convoy.gd").new()
	g.stage.add_child(convoy)
	convoy.mount(g.stage)
	if s>=PICK_UP:convoy.finish()
	if s>=LOOK:props.fill(1.)
	if s in [LOOK,PICK_UP]:props.park(props.base+VESSELS.LANDING)
	# path.gd samples the slope at uniform z intervals. Cache the 3D lengths once.
	_trail=g.stage.trail_route
	_metres.resize(_trail.size())
	var total:=0.
	for i in _trail.size():
		g.cast.path.add_point(_trail[i])
		if i>0:total+=_trail[i-1].distance_to(_trail[i])
		_metres[i]=total
	g.cast.route=g.cast.path.get_closest_offset(g.player.position)
	g.cast.lead=g.cast.route
	if s==DOWNHILL:
		g.anna.position=g.stage.track(minf(z+2.5,PATH.PUMP_Z-.63),-1.09)
	elif s==LOOK:
		g.anna.position=props.base+Vector3(-.75,0.,-.63)
	elif s==PICK_UP:
		g.anna.position=g.pts.lookout+Vector3(-1.19,0,0)
	elif z<171.:
		g.anna.position=abreast()
	else:
		g.anna.position=g.stage.track(z+1.2,-1.13)
	g.anna.rotation.y=g.stage.heading(z,s==DOWNHILL or s==LOOK)
	g.cast.last.anna=g.anna.position
	g.player.speed_scale=.93 if s<UPHILL else .83
	g.anna.animate(0.,0.,"idle")
	g.hero.animate(0.,0.,"idle")
	after_actors(0.)

func weather():
	g.lighting("amber" if s>=UPHILL else ("midday" if s>=LOOK or z>125. else "canopy"))
	g.ambience.tune("")

func resume_at():
	match s:
		DOWNHILL:
			var pos=clampf(float(f.get("spring_z",3.9)),3.9,174.)
			return [g.stage.track(pos),g.stage.heading(pos,true)]
		LOOK:return [g.pts.pump_base+Vector3(.92,0,-.5),PI+.12]
		PICK_UP:return [g.pts.lookout,.38]
		_:
			var pos=clampf(float(f.get("spring_z",180.4)),2.5,180.4)
			return [g.stage.track(pos),g.stage.heading(pos,false)]

func begin(restore):
	if not restore:
		g.note.caption("02    /    18 NOV 1944","물이 있는 곳","벌목꾼의 집  ·  남쪽 비탈","10 : 52")
		g.hear([1.13,"안나/돌에 이끼 낀 데는 밟지 마.","에밀/엄마도."])
	elif s==DOWNHILL:
		for cue in [[24.,"dry"],[57.,"smoke"],[87.,"crust"],[127.,"share"],[164.,"found_pump"]]:
			if z>=cue[0]:g.plot.once(cue[1])
	elif s==SECOND_TREE:
		for cue in [[97.,"carry"],[56.,"pretend"],[16.,"nearly"]]:
			if z<=cue[0]:g.plot.once(cue[1])

func morning(id):
	match id:
		"pantry":
			g.tell([["film","pantry"],["wait",.6],"에밀/엄마, 먹을 게 하나도 없어.","안나/그럼 물이라도 좀 마시자. 주전자에 남은 거 있니?",
				func():
					g.cast.settle("table")
					g.cast.route_inside[-1]=VESSELS.BY_TABLE
					g.r.step=5
					g.checkpoint()
			])
		"kettle":
			g.tell([["film","pour"],"에밀/한 방울도 안 나와.","안나/어제 올라오면서 펌프 하나 봤어.",
				func():
					g.cast.orders.anna=Vector3(.75,0.,-2.22)
					g.cast.route_inside=[Vector3(.52,0.,-1.1),Vector3(.02,0.,.74),VESSELS.WAIT_OUT],
				"에밀/내가 갔다 올게.","안나/길도 모르면서. 같이 가자.",
				func():
					g.r.step=3
					g.player.place_at(g.player.position,PI)
					g.checkpoint()
			])
		"fetch":
			g.tell([["film","fetch_pail"],g.plot.go(2,"spring")])

func afternoon():
	g.tell([["film","dry"],"에밀/이제 차 소리 안 난다.","안나/그럼 슬슬 챙겨 볼까?",
		func():
			g.r.step=1
			g.note.caption("02    /    18 NOV 1944","해 질 무렵","숲속 벌목꾼의 집","17 : 08")
			g.checkpoint()
	])

func inside_guide():
	var p=g.player.position
	if s==5 and p.x>2.31 and p.z>.12:return "pass_table"
	if s in [2,3] and p.x>1.14 and p.z<1.26:return "aisle"
	return g.target

func update():
	# A journal page or the title screen can interrupt a walking exchange.
	# Restore only unsaid words, including the short pause before the second tree.
	var remaining=int(f.get("tree_talk",0))
	if remaining>0 and s in TREE_LINES and g.walks.is_empty():
		g.hear(TREE_LINES[s].slice(-remaining))
	match s:
		DOWNHILL:g.task("pump","엄마와 함께 물 길어 오기","펌프 손잡이 내리기","흙길을 따라 비탈 아래로 내려가세요.")
		LOOK:g.task("lookout","비탈 아래 도로 살펴보기","울타리 너머 살펴보기","엔진 소리가 나는 쪽",1.26)
		PICK_UP:g.task("lift","물을 담은 양동이 챙기기","양동이 들어 올리기")
		_:g.task("threshold","물을 들고 오두막으로 돌아가기","오두막에 들어가기","왔던 길을 따라 올라가세요.",1.34)

func guide():
	if s==LOOK or s==PICK_UP:
		if z<PATH.PUMP_Z+.8 and s==LOOK and g.player.position.x<-.22:
			g.pts.water_turn=g.stage.track(PATH.PUMP_Z+.62,.58)
			return "water_turn"
		if z>PATH.PUMP_Z-.2 and s==PICK_UP and g.player.position.x<-.25:
			g.pts.water_turn=g.stage.track(PATH.PUMP_Z-.45,.28)
			return "water_turn"
		return g.target
	var target_z: float=g.pts[g.target].z
	if absf(z-target_z)<7.1:return g.target
	g.pts.water_turn=g.stage.track(move_toward(z,target_z,6.45))
	return "water_turn"

func remaining_route_metres(person:Vector3, waypoint:Vector3, goal:Vector3) -> float:
	# Use the same waypoint as the diamond, including the short detour around the pump.
	return _leg_metres(person,waypoint)+_leg_metres(waypoint,goal)

func _leg_metres(a:Vector3, b:Vector3) -> float:
	# Nearby turns and the final approach are walked directly, off the centre line.
	if absf(a.z-b.z)<=7.1 or _metres.size()<2:return a.distance_to(b)
	var low:=a if a.z<b.z else b
	var high:=b if a.z<b.z else a
	var start:=_trail[0].z
	var stride:=_trail[1].z-start
	var first:=maxi(0,ceili((low.z-start)/stride))
	var last:=mini(_metres.size()-1,floori((high.z-start)/stride))
	if first>=last:return a.distance_to(b)
	return low.distance_to(_trail[first])+(_metres[last]-_metres[first])+_trail[last].distance_to(high)

func _save_at(location,step):
	g.r.step=step
	f.spring_z=location
	g.checkpoint()

func _tree(step):
	f.tree_talk=TREE_LINES[step].size()
	_save_at(z,step)
	g.hear(TREE_LINES[step])

func crossing():
	if s==DOWNHILL:
		if z>24. and g.plot.once("dry"):
			g.hear(["에밀/비 그쳤다며. 또 떨어지는데?","안나/잎에 고였던 거야."])
		if z>57. and g.plot.once("smoke"):
			g.hear(["에밀/엄마, 왼쪽에 지붕들 보여?","안나/응. 굴뚝에 연기가 나네."])
		if z>87. and g.plot.once("crust"):
			g.hear(["에밀/엄마, 형은 빵 먹을 때 꼭 양쪽 끝부터 잘랐잖아.","안나/네가 딱딱한 데는 안 먹으니까.","에밀/형은 그게 제일 맛있댔는데?"])
		if z>127. and g.plot.once("share"):
			g.hear(["안나/너 학교 가고 나면 형도 빵 한가운데만 파먹었어.","에밀/……형도 그랬어?","안나/그래. 엄마만 맨날 껍데기 먹었지."])
		if z>125. and g.phase!="midday":g.lighting("midday")
		if z>164. and g.plot.once("found_pump"):
			g.hear(["안나/에밀아, 저기 있다. 돌바닥 위에."])
			g.note.recall()
		if z>183.4 and g.plot.once("past_pump"):
			g.note.reminder("엄마가 기다리는 펌프에서 물을 길으세요.")
			g.note.recall()
		for stop in [44.,94.,151.]:
			if z>=stop and f.get("spring_z",0.)<stop:_save_at(stop,DOWNHILL)
	elif s==LOOK and z>=189.02:
		g.choose("lookout")
		return true
	elif s>=UPHILL:
		if f.get("tree_talk",0)>g.walks.size():
			if g.walks.is_empty():f.erase("tree_talk")
			else:f.tree_talk=g.walks.size()
			_save_at(z,s)
		if s==UPHILL and z<=165.: _tree(PROMISE)
		elif s==PROMISE and z<PATH.LOWER_TREE-.31:_tree(FIRST_TREE)
		elif s==FIRST_TREE and z<PATH.UPPER_TREE-.31:_tree(SECOND_TREE)
		if s==SECOND_TREE:
			if z<97. and g.plot.once("carry"):
				g.hear(["안나/넌 어릴 때도 그랬어. 저 나무까지만 업어 달라고.","에밀/형한테?","안나/응. 업히자마자 자는 척하고."])
			if z<56. and g.plot.once("pretend"):
				g.hear(["에밀/형은 내가 진짜 자는 줄 알았을걸.","안나/글쎄. 집 앞에만 오면 형이 꼭 그랬는데.","안나/에밀아, 이제 눈 떠도 돼."])
			for stop in [89.,41.,12.]:
				if z<stop and f.get("spring_z",INF)>stop:_save_at(stop,SECOND_TREE)
			if z<16. and g.plot.once("nearly"):
				g.note.recall()
				g.hear(["에밀/엄마, 문 좀 열어 줘."])
			if z<=1.64 and absf(g.player.position.x)<1.58:
				g.choose("threshold")
				return true
	return false

func act(id):
	match id:
		"pump":
			g.tell([["film","pump"],"안나/어머, 신발 다 젖었네.","에밀/어제 겨우 말렸는데…….",
				"안나/이따 난롯가에 놓자. 금방 마를 거야.",func():g.anna.set_mood("smile"),
				["wait",.91],"에밀/잠깐, 무슨 소리야?","안나/이리 와 봐. 저 아래.",
				func():
					g.r.step=LOOK
					g.player.place_at(g.player.position,PI+.25)
					g.note.caption("02    /    18 NOV 1944","한낮","공동 펌프  ·  제분소 마을 위쪽","11 : 47")
					g.checkpoint()
			])
		"lookout":
			g.tell([["film","inspect"],
				"에밀/저기까지 내려가면 먹을 게 있을까?","안나/어제 다리 오기 전에 빵집 봤지?",
				"에밀/파란 간판? 그럼 지금 가자.","안나/……차가 좀 뜸해지면 가자.",
				"에밀/그때면 빵집 문 닫을 텐데.","안나/뒤에 살림집이 붙어 있더라. 부탁이라도 해 봐야지.",
				func():
					f.saw_checkpoint=true
					g.r.step=PICK_UP
					g.player.place_at(g.player.position,.38)
					g.checkpoint()
			])
		"lift":
			g.tell([["film","lift"],
				func():
					g.player.speed_scale=.83
					g.lighting("amber")
					g.note.caption("02    /    18 NOV 1944","저 나무까지만","벌목길  ·  오두막으로","13 : 26")
					_save_at(g.player.position.z,UPHILL)
			])
		"threshold":
			g.tell([["film","return_water"],func():
				f.water_home=true
				f.fire=true
				f.erase("spring_z")
				f.erase("tree_talk"),
				g.plot.go(2,"cabin",4)])

func film(id):
	await shots.play(id)

func abreast() -> Vector3:
	# Keep the pail on the outside. Offset along the bend instead of along the world x axis.
	var forward:Vector3=g.stage.track(z-1.6)-g.stage.track(z+1.6)
	forward.y=0.
	forward=forward.normalized()
	var right:=forward.cross(Vector3.UP)
	var side:Vector3=g.player.position+forward*(1.04+exchange*.55)-right*1.26
	var x:float=g.stage.center(side.z)
	var clear:float=lerpf(1.34,2.32,smoothstep(1.,3.45,absf(side.z-PATH.UPPER_TREE)))
	return g.stage.track(side.z,clampf(side.x-x,-clear,1.27))

func escort(dt):
	if g.mode!="walk":
		g.cast.aim(g.anna,g.player.position,dt)
		return
	var player=g.player
	var a=g.anna
	var toward_hut: bool=s>=PICK_UP
	var at: float=clampf(z,1.1,189.8)
	var ahead := 2.6 if not toward_hut else 1.27
	var destination: Vector3=g.stage.track(at+ahead,-1.09)
	if s==DOWNHILL:
		if z>171.: destination=g.stage.track(minf(z+3.,PATH.PUMP_Z-.66),-1.87)
	elif s==LOOK:
		# Keep to the downhill side until the full pail and pump are behind us.
		# Replanning from Emil's position here sent Anna back across the pump.
		if a.position.z<PATH.PUMP_Z+.84 and a.position.x<-.45:
			destination=g.stage.track(PATH.PUMP_Z+1.02,-1.82)
		else:
			destination=g.stage.track(188.55,.38)
	elif s==PICK_UP:
		destination=g.stage.track(minf(z+.91,188.67),.84)
	elif z<12.:
		destination=g.stage.track(maxf(1.35,z-2.07),-1.02)
	elif z<173.:
		destination=destination.lerp(abreast(),1.-smoothstep(168.,173.,z))
	if s>=UPHILL and a.position.z>PATH.PUMP_Z-.38 and destination.z<PATH.PUMP_Z-.38 and a.position.x<-.55:
		destination=g.stage.track(PATH.PUMP_Z+.24,.16)
	var diff: Vector3=destination-a.position
	diff.y=0.
	var gap:=diff.length()
	pace=move_toward(pace,clampf(gap*2.94,0.,2.22 if s==LOOK else 5.54),dt*11.)
	if gap>.046:
		g.cast.aim(a,destination,dt*1.77)
		a.position+=diff.normalized()*minf(gap,pace*dt)
	else:
		g.cast.aim(a,player.position,dt*.88)
	a.position.y=g.stage.ground_at(a.position.x,a.position.z)
	g.cast.route=g.cast.path.get_closest_offset(player.position)

# Solve the elbow with the palm included in the forearm, then align the
# knuckles along the wooden handle. This also works while the bail rotates.
func grasp_bar(actor, side:int, aim:Vector3, yaw:float, weight:float, pump=false) -> float:
	var shoulder:Vector3=actor.upper[side].global_position
	var elbow:Vector3=actor.lower[side].global_position
	var hand:Node3D=actor.hands[side]
	var anchor=Contact.anchor(actor,side,"grip")
	var frame=Basis(Vector3.UP,yaw)
	var pole=Vector3.DOWN if pump else frame.x*(2*side-1)+frame.z*.21
	var axis=shoulder.direction_to(aim)
	var upper=shoulder.distance_to(elbow)
	var fore=elbow.distance_to(hand.global_position)+absf(anchor.y)*hand.global_basis.y.length()
	var dist=clampf(shoulder.distance_to(aim),absf(upper-fore)+.001,upper+fore-.001)
	var along=(upper*upper-fore*fore+dist*dist)/(2.*dist)
	var joint=shoulder+axis*along+pole.slide(axis).normalized()*sqrt(maxf(0.,upper*upper-along*along))
	var dir=aim-joint
	var turn=atan2(dir.dot(frame.x),-dir.y)
	if actor==g.anna and side==0:
		if hand.get_blend_shape_count()==0:actor._build_grip(0)
		hand.set_blend_shape_value(0,.86*smoothstep(.58,.98,weight))
	if actor==g.hero:actor.set_grip(side,(.63 if pump else .78)*smoothstep(.58,1.,weight))
	return Contact.reach(actor,side,aim,frame*Basis(Vector3.BACK,turn),weight,anchor,pole)

func follow_bar(actor,side:int,sway:float,yaw:float=INF):
	var anchor=Contact.anchor(actor,side,"grip")
	props.hold_at(actor.hands[side].to_global(anchor),actor.rotation.y if is_inf(yaw) else yaw,sway)

func portage(actor, side: int, speed: float):
	# The bail follows the measured palm after IK. Swing stays small as the bucket fills.
	var sign_x:=1. if side==1 else -1.
	var bob:float=sin(actor.step*.97)*minf(1.,speed*.6)
	var down:float=actor.duck
	var offset:=Vector3(sign_x*(.389+.06*down),.769-.16*down+.017*bob,-.036-.20*down-.041*bob)
	var aim:Vector3=actor.to_global(offset)
	var feet:float=g.stage.ground_at(aim.x,aim.z) if g.r.place=="spring" else 0.
	aim.y=maxf(aim.y,feet+.591)
	grasp_bar(actor,side,aim,actor.rotation.y,1.)
	follow_bar(actor,side,bob*.069)

func after_actors(dt):
	if g.r.place!="spring":return
	props.boot(g.hero,1. if s>=LOOK or props.level>.99 else 0.)
	if s==DOWNHILL:
		var glance=smoothstep(56.,61.,z)*(1.-smoothstep(68.,73.,z))
		g.anna.head.rotation.y+=.77*glance
		g.hero.head.rotation.y+=.46*glance
	if s==DOWNHILL and props.level<.99:portage(g.anna,0,pace)
	if s>=UPHILL:portage(g.hero,1,g.player.velocity.length())
	var talking:bool=s in TREE_LINES and g.note.words!="" and z>104.
	exchange=move_toward(exchange,1. if talking else 0.,dt*2.32)
	if exchange>0.:
		var a=g.anna
		var to:Vector3=g.player.position-a.position
		var turn=wrapf(atan2(-to.x,-to.z)-a.rotation.y,-PI,PI)
		var yaw=clampf(turn,-1.96,1.96)*smoothstep(0.,1.,exchange)
		a.torso.rotation.y+=yaw*.34
		a.head.rotation.y+=yaw*.66
		a.head.rotation.z+=.053*exchange
		g.hero.head.rotation.y+=.45*exchange
	if s<=LOOK and not convoy.stopped:convoy.hear_from(z)
	if g.mode!="walk":return
	drip_time-=dt
	if drip_time<=0.:
		drip_time=2.3+fposmod(z*.227,3.8)
		if z>9. and z<169.:
			g.ambience.fx("leaf_drop",-22.,1.04+.14*sin(z))

