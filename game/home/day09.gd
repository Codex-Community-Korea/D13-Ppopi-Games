extends "ending09.gd"

# Transient staging belongs to the region. Only completed interactions reach the save.
const SKETCH="학교 뒷문 왼쪽 큰 나무에서 앞으로 열한 걸음.\n왼쪽으로 꺾어서 여섯 걸음. 내 걸음으로 센 거야.\n\n안쪽이라 잘 안 보여. 엄마 이름을 찾아봐."
var cast_turn=0.
var hold_bag=0.
var outside=0.
var pencil
var writing=0.
var pen_grip=0.
var pen_up=0.
var address=[]
var door_outside
var bundle
var bag_at_door
var room
var family_time=-1.
var embrace=0.
var mother_body
var latch_weight=0.
var latch_error=-1.
var latch_opened=false
var crowd_bus=""
var square_mix=-1.

func populate_home(g):
	host=g
	g.ui.set_meta("day09_print",true)
	g.env.tonemap_exposure=.96 if room else .92
	g.env.ambient_light_energy=.54 if room else .58
	if not room:
		g.env.fog_light_color=Color("bab5a6")
		g.env.fog_light_energy=.61
		g.sun.light_energy=.78
	process_priority=12
	set_process(true)
	var r=g.r
	var f=r.flags
	for obsolete in ["flag","d9_picked","d9_wave","d9_arcade","notice"]:f.erase(obsolete)
	if room:
		f.erase("returning")
		# A legacy open-letter checkpoint resumes at the interruption, never
		# with a death notice in the inventory or the journal.
		if r.step>=3 and not f.get("d9_called",false):
			r.step=2
			f.d9_mail=true
			f.d9_sorted=2
		if not f.get("d9_mail",false):
			var cover=CanvasLayer.new()
			cover.layer=5
			add_child(cover)
			var shade=ColorRect.new()
			shade.color=Color("080d10")
			cover.add_child(shade)
			shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			return
		bag_at_door=g.hero.make_bag("anna",f.get("repaired",false))
		add_child(bag_at_door)
		bag_at_door.position=V(1.55,.01,4.48)
		bag_at_door.rotation.y=PI*.75
		_pile(2 if r.step>=2 else int(f.get("d9_sorted",0)))
		if r.step>=3:mail[2].hide()
		match r.step:
			0:
				g.player.place_at(V(1.08,0,4.31),-PI*.44)
				bag_at_door.position.y=.56
				hold_bag=1.
				carry_left=1.
				_shot(g,V(.52,1.43,2.55),V(1.3,.97,4.42),49)
			1:
				if f.get("d9_sorted",0)>0:g.player.place_at(DESK,0.)
				else:
					carry_left=1.
					g.player.place_at(g.pts.spawn,0.)
			2:
				g.player.place_at(DESK,0.)
				_bundle()
			_:
				g.player.place_at(V(-.39,0,.21),PI)
				_bundle()
		return
	if not f.get("returning",false):
		f.erase("notice")
		if r.step!=0:r.step=0
		_pile(0)
		if f.get("d9_mail",false):
			g.player.place_at(V(-34.49,0,-16.927),-PI*.5)
			exchange=1.
			carry_left=1.
		elif f.get("d9_lane",false):
			g.player.place_at(V(-32.86,0,-14.8),.62)
		return
	f.d9_called=true
	f.d9_mail=true
	_body_at(g.pts.family,.28)
	mother_body=_body_at(g.pts.family+V(0,0,.82),.27)
	var returning_son=g.spawn("son","soldier",g.pts.family,PI)
	returning_son.get_node("Torch").hide()
	g.spawn("mother","woman",g.pts.family+V(0,0,.82),0)
	if f.get("d9_family",false) or r.step>0:
		g.npcs.mother.position.z=g.pts.family.z+.44
		mother_body.position.z=g.pts.family.z+.44
		g.last_pos.mother=g.npcs.mother.position
		embrace=1.
		f.d9_family=true
	if r.step>0:
		f.d9_crossed=true
		r.step=2
		g.player.place_at(V(-9.15,0,5.48),PI)
	elif f.get("d9_crossed",false):g.player.place_at(V(-9.62,0,-3.87),PI)

func _body_at(where,radius):
	var body=StaticBody3D.new()
	add_child(body)
	var shape=CollisionShape3D.new()
	shape.shape=CapsuleShape3D.new()
	shape.shape.radius=radius
	shape.shape.height=1.48
	body.add_child(shape)
	body.position=where+V(0,.74,0)
	return body

func arrive_home(g):
	var r=g.r
	if room:
		if not r.flags.get("d9_mail",false):
			r.flags.d9_lane=true
			r.flags.erase("d9_sorted")
			g.sequence([["go",9,"square",0]])
			return
		if r.step==0:
			g.sequence([["day09","homecoming"],"에밀/형?",["wait",1.4],"에밀/나 왔어.",["day09","listen"]])
		elif r.step==2:
			g.sequence(_overheard_outside())
		return
	var back=r.flags.get("returning",false)
	if back:
		if not r.flags.get("d9_crossed",false):g.sequence([["day09","cross"]])
		else:g.hear(["11월 25일   ·   오후     중앙광장"])
	else:
		g.hear(["11월 25일   ·   정오 무렵     집 앞 골목" if r.flags.get("d9_lane",false) else "1944년 11월 25일   ·   정오     고향 역 앞 큰길"])
	square_mix=-11 if back else -14
	roar=g.ambience.start("res://audio/crowd.wav",square_mix)
	if is_instance_valid(roar):
		roar.reparent(self)
		if back:_muffle_crowd()
		roar.play()
	if back and is_instance_valid(g.ambience.music):
		create_tween().tween_property(g.ambience.music,"volume_db",-14.,1.2)

func _muffle_crowd():
	crowd_bus="Square09_"+str(get_instance_id())
	AudioServer.add_bus()
	var channel=AudioServer.bus_count-1
	AudioServer.set_bus_name(channel,crowd_bus)
	distance_filter=AudioEffectLowPassFilter.new()
	distance_filter.cutoff_hz=17400.
	AudioServer.add_bus_effect(channel,distance_filter)
	roar.bus=crowd_bus

func _exit_tree():
	if is_instance_valid(host) and is_instance_valid(host.ui):host.ui.remove_meta("day09_print")
	if crowd_bus.is_empty():return
	var channel=AudioServer.get_bus_index(crowd_bus)
	if channel>0:AudioServer.remove_bus(channel)

func home_options(t):
	var g=t.g
	var p=g.player.position
	if room:
		if t.s==1:
			for id in ["photo","desk","bed","sewing"]:
				t.extra(id,{"photo":"카메라 가방 보기","desk":"공책 읽기","bed":"침대 밑 보기","sewing":"옷소매 살펴보기"}[id])
		match t.s:
			0,1:t.goal("letter","우편물 읽기","식탁에서 편지 읽기")
			_:t.goal("exit","현관문 열기","광장으로 나가 형 찾기")
		if p.distance_to(g.pts[g.target])>1.31 or (g.target=="letter" and (p.z< -1.14 or p.x>.06)):
			g.actions.erase(g.target)
	elif not t.f.get("returning",false):
		if t.f.get("d9_mail",false):t.goal("house","집에 들어가기","현관문 열기")
		elif t.f.get("d9_lane",false):t.goal("mailbox","우편물 꺼내기","현관 왼쪽 우편함 살펴보기")
		else:
			t.goal("lane","집으로 가기","연단 왼쪽 골목으로 집에 가기" if p.z<16 else "집에 가기")
			if t.f.get("wish","")=="photo" and not t.f.get("d9_studio",false):t.extra("studio","사진관 유리 들여다보기")
	else:
		t.goal("chair","앉아서 기다리기","광장 가장자리에서 형 기다리기")
		if p.distance_to(g.pts.chair)>1.27 or p.z>6.53:g.actions.erase("chair")
		if not t.f.get("d9_family",false):t.extra("reunion","잠시 멈추기")

func guide_home(t):
	var g=t.g
	var pos=g.player.position
	var route=[]
	if g.target=="letter":
		if pos.z<-.79 and absf(pos.x)>1.14:route.append("west_rug" if pos.x<0 else "east_rug")
		elif pos.z<.01 and pos.x>.06:route.append("east_rug" if pos.x>1.55 and pos.z<-.21 else "near_rug")
	elif g.target=="lane":
		if pos.z>17:route.append("street")
		if pos.z> -7. and pos.x< -11.:route.append("studio_lane")
		if pos.z> -9.45:
			route.append("corner" if pos.x< -8.5 else "aisle")
	elif g.target in ["house","mailbox"]:
		# A player can turn back towards the plaza after the cut.
		if pos.x> -16. and pos.z> -8.95:
			route.append("corner")
		if pos.x> -19.:route.append("alley")
		if pos.x> -26.6:route.append("bend9")
	elif g.target=="chair":
		if pos.z>6.49:
			if pos.x< -8.15:route.append("seat_side")
			route.append("seat_front")
		elif pos.z< -6. and pos.x< -11.:
			if pos.x< -28.4:route.append("bend9")
			if pos.x< -21.:route.append("alley")
			route.append("corner")
	route.append(g.target)
	# Project the actual corner and count the walkable legs up to the next cut.
	route_metres=-1.
	if route.size()>1:
		route_metres=pos.distance_to(g.pts[route[0]])
		for i in range(1,route.size()):
			route_metres+=g.pts[route[i-1]].distance_to(g.pts[route[i]])
	return route[0]

var route_metres=-1.

func walk_home(t):
	var g=t.g
	var pos=g.player.position
	if room:
		if t.s==1 and "letter" in g.actions and pos.distance_to(g.pts.letter)<.93:
			home_action(t,"letter")
			return true
		return false
	if not t.f.get("returning",false):
		if not t.f.get("d9_lane",false):
			if not t.f.get("d9_view",false) and pos.x> -11. and pos.z> -11 and pos.z< -4.2:
				t.f.d9_view=true
				t.tell([["day09","square_view"]])
				return true
			if pos.z<16 and not t.f.get("d9_square",false):
				t.f.d9_square=true
				g.hear(["중앙광장     ·     연단 왼쪽 주택가"])
				g.ambience.fx("applause",-11)
			if pos.x< -13.1 and pos.z< -7.85:
				home_action(t,"lane")
				return true
		elif not t.f.get("d9_mail",false):
			if pos.distance_to(g.pts.mailbox)<1.04 or pos.distance_to(g.pts.house)<.89:
				home_action(t,"mailbox")
				return true
		elif pos.distance_to(g.pts.house)<.91:
			home_action(t,"house")
			return true
		return false
	if not t.f.get("d9_family",false) and pos.distance_to(g.pts.reunion)<1.82:
		home_action(t,"reunion")
		return true
	if pos.distance_to(g.pts.chair)<.96 and pos.z<6.53:
		home_action(t,"chair")
		return true
	return false

func _overheard_outside():
	return [["day09","interrupt"],"창밖의 아이/야, 어디 가?","다른 아이/광장에! 군인들이 돌아왔대!","창밖의 아이/같이 가! 나도 볼래!",["day09","keep"]]

func home_action(t,id):
	var g=t.g
	match id:
		"studio":
			t.f.d9_studio=true
			t.tell([["day09","studio"],"에밀/이젠 저 발판 없이도 되겠다.",["day09","back"]])
		"lane","mailbox":t.tell([["day09",id]])
		"house":t.tell([["day09","threshold"],t.go(9,"flat")])
		"desk":t.tell([t.note("수학 공책","11월 9일\n다음 두 삼각형이 합동임을 증명하시오.\n\n풀이")])
		"photo":t.tell([["day09","camera_bag"],"에밀/필름이 아직 네 통이나 있네.",["day09","back"]])
		"bed":t.tell(["에밀/바람 좀 넣어야겠다."])
		"sewing":t.tell(["에밀/한쪽만 다 줄였네."])
		"letter":
			match t.s:
				0,1:
					var lines=[]
					if t.f.get("d9_sorted",0)==0:
						lines.append_array([["day09","first"],t.note("사진관에서 온 엽서    ·    11월 19일","바우어 댁에\n\n맡기신 사진이 다 나왔습니다.\n세 장 모두 잘 나왔어요.\n\n찾으러 오실 때 보관증을 가져와 주세요."),["day09","next"]])
					lines.append_array([["day09","second"],t.note("카를의 편지    ·    11월 23일 배달","11월 10일, 로젠항에서\n\n엄마, 아침마다 갈매기 소리에 깨요. 창문만 열면 바다가 보여요. 에밀한테 자랑 좀 해 주세요.\n\n참, 제 카메라는 만지지 말라고 해 주세요.\n\n카를 올림"),["day09","put_letter"]])
					if t.f.get("wish","")=="photo":
						lines.append_array([["day09","camera_bag"],"에밀/이번엔 내가 찍어 줄게. 셋까지 다 세고."])
					else:
						lines.append_array([["day09","window"],"에밀/로젠항 갈 때도 창가에 앉아야지."])
					lines.append_array([["day09","write"],t.note("형에게 보낼 약도",SKETCH)])
					lines.append_array(_overheard_outside())
					t.tell(lines)
		"exit":t.tell([["day09","exit"],t.go(9,"square")])
		"reunion":
			t.f.d9_family=true
			family_time=0.
			t.tell([["day09","family"],"어머니/가만있어 봐. 얼굴 좀 보자.",["day09","back"]])
		"chair":
			if g.mode!="walk" or sitting:return
			_commit(g,2)
			_wait_for_karl(g)

func _commit(g,step):
	g.r.step=step
	g.r.checkpoint()
	if not g.r.save_game():g.ui.toast("저장할 수 없습니다.")

func _door(g):
	await _walk_to(g,V(.855,0,5.68),PI)
	g.forced_pose="reach"
	await create_tween().tween_property(self,"latch_weight",1.,.36).finished
	await get_tree().process_frame
	await get_tree().process_frame
	latch_opened=true
	g.sfx("door")
	var turn=create_tween().set_trans(Tween.TRANS_SINE)
	turn.tween_property(room.door,"rotation:y",-1.49,.74)
	await _pause(.038)
	await create_tween().tween_property(self,"latch_weight",0.,.14).finished
	g.forced_pose=""
	await turn.finished

func _cut_across(g,at,heading,eye,look):
	# The ellipsis only moves the player under an opaque transition.
	await g.scene_ui.dim(1,.24)
	g.player.place_at(at,heading)
	_shot(g,eye,look,49)
	await g.scene_ui.dim(0,.28)

func direct_home(g,cue):
	cue_name=cue
	cue_time=0.
	g.ui.toast("")
	var f=g.r.flags
	match cue:
		"studio":
			_shot(g,V(-12.29,1.57,-3.03),V(-14.5,1.47,-3.62),41)
			await _pause(.68)
		"lane":
			_shot(g,V(-17.49,1.63,-9.66),V(-12.81,1.2,-10.55),46)
			await _walk_to(g,g.player.position+V(-1.57,0,0),PI*.5)
			await _cut_across(g,V(-31.98,0,-13.8),.7,V(-30.34,1.64,-13.62),V(-33.81,1.22,-17.25))
			await _walk_to(g,V(-32.86,0,-14.8),.62)
			f.d9_lane=true
			g.player.camera.make_current()
			_commit(g,0)
		"mailbox":
			await _collect(g)
			f.d9_mail=true
			f.d9_lane=true
			_commit(g,0)
		"cross":
			_shot(g,V(-27.51,1.69,-13.09),V(-32.6,1.05,-15.),48)
			await _walk_to(g,V(-31.41,0,-13.08),-2.04)
			await _cut_across(g,V(-9.62,0,-5.73),PI,V(-10.46,2.07,-.19),V(-2.46,2.63,-12.99))
			g.cut_cam.fov=58.
			await _walk_to(g,V(-9.62,0,-3.87),PI)
			g.player.camera.make_current()
			f.d9_crossed=true
			g.hear(["11월 25일   ·   오후     중앙광장"])
			_commit(g,0)
		"threshold":
			_shot(g,V(-30.73,1.64,-15.86),V(-32.58,1.26,-17.26),44)
			await _walk_to(g,V(-32.57,0,-16.91),0)
			await _ease("outside",1.,.4)
			await _pause(.09)
			g.sfx("door")
			var pull=create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
			pull.tween_property(door_outside,"rotation:y",-.31,.59)
			pull.tween_property(g.player,"position:z",-16.47,.59)
			await pull.finished
		"homecoming":
			_home_title(g)
			await _pause(.27)
			g.forced_pose="crouch"
			await create_tween().set_trans(Tween.TRANS_SINE).tween_property(bag_at_door,"position:y",.014,.54).finished
			g.ambience.fx("step",-12,.75)
			await _ease("hold_bag",0.,.28)
			g.forced_pose=""
			await _pause(.28)
			_shot(g,V(2.29,1.64,2.64),V(.69,1.21,4.06),44)
			await _walk_to(g,g.pts.spawn,0)
			await _pause(.31)
		"listen":
			var photo=f.get("wish","")=="photo"
			_shot(g,V(-.68,1.6,4.73),V(1.19 if photo else 0.,1.32,.44),50)
			await _ease("cast_turn",1.,.55)
			await _pause(1.02)
			await _ease("cast_turn",0.,.34)
			g.player.camera.make_current()
			_commit(g,1)
		"camera_bag":
			_shot(g,V(3.52,1.61,-2.91),V(5.,1.18,-4.55),36)
			await _pause(.74)
		"window":
			_shot(g,V(-1.57,1.43,-3.8),V(0,2.02,-6.3),44)
			await _pause(.76)
		"square_view":
			# Identical lens and light. The return journey reverses Emil's direction.
			_shot(g,V(-10.46,2.07,-.19),V(-2.46,2.63,-12.99),58)
			await _pause(1.56)
			g.player.camera.make_current()
		"first":
			await _put_stack(g)
			await _read_page(g,0)
		"next":
			await _rest_page(g)
			f.d9_sorted=1
			_commit(g,1)
		"second":
			await _walk_to(g,DESK,0.)
			await _read_page(g,1)
		"put_letter":
			await _rest_page(g)
		"write":
			_bundle(true)
			_shot(g,V(.024,1.452,-1.924),V(-.49,.956,-1.475),38)
			await _walk_to(g,V(-.53,0,-.941),0.)
			await _ease("pen_grip",1.,.56)
			await _ease("pen_up",1.,.45)
			g.sfx("paper")
			await _ease("writing",1.,1.39)
			await _pause(.29)
			await _ease("pen_up",0.,.43)
			await _ease("pen_grip",0.,.54)
		"interrupt":
			f.d9_sorted=2
			_commit(g,2)
			await _read_page(g,2)
			g.ambience.fx("applause",-21)
			await _ease("listen",1.,.31)
			_shot(g,V(.55,1.56,-1.94),V(-.57,1.212,-1.142),43)
			await _pause(.2)
		"keep":
			await _pause(.23)
			await _ease("listen",0.,.24)
			g.sfx("paper")
			await _ease("tuck",1.,.66)
			await _ease("page_reach",0.,.27)
			page_index=-1
			await _turn_to(g,PI)
			await _walk_to(g,V(-.39,0,.21),PI)
			f.d9_called=true
			g.player.camera.make_current()
			_commit(g,4)
		"exit":
			_shot(g,V(-.76,1.43,4.95),V(.69,1.19,5.96),41)
			await _door(g)
			f.returning=true
		"family":
			_shot(g,V(-7.756,1.441,1.164),V(-7,1.315,1.42),76)
			await _pause(1.27)
		"back":
			if family_time>0. and embrace==0.:
				if family_time<2.32:await _pause(2.32-family_time)
				var step=create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
				step.tween_property(g.npcs.mother,"position:z",g.pts.family.z+.44,.69)
				step.tween_property(mother_body,"position:z",g.pts.family.z+.44,.69)
				step.tween_property(self,"embrace",1.,.84)
				await step.finished
				await _pause(.89)
			g.player.camera.make_current()

func home_pose(_g,_id,action,_dt):
	return action

func _bundle(blank=false):
	bundle=preload("kit.gd").new()
	add_child(bundle)
	bundle.b(0,0,0,.355,.005,.27,"d7c597")
	bundle.b(.025,.004,0,.001,.001,.269,"ab9367")
	bundle.b(.079,.005,.075,.059,.001,.04,"655d51")
	for i in 11:
		bundle.b(.036,.005,.097-.014*i,.006,.002,.008,"585e55")
	for i in 6:
		bundle.b(.021-.014*i,.005,-.043,.008,.002,.006,"585e55")
	for col in 3:
		for row in 3:
			bundle.b(-.092+.034*col,.006,-.074+.03*row,.014,.001,.011,"987757")
	bundle.b(-.058,.007,-.044,.018,.001,.016,"544532")
	pencil=preload("kit.gd").new()
	bundle.add_child(pencil)
	pencil.beam(V(0,0,-.017),V(0,0,-.142),.014,.014,"a56a34")
	pencil.beam(Vector3.ZERO,V(0,0,-.017),.006,.006,"3e3731")
	pencil.flush()
	pencil.position=V(.117,.014,.089)
	pencil.rotation.y=-.16
	for i in 11:
		var line=preload("kit.gd").new()
		bundle.add_child(line)
		line.b(-.143+i*.014,.006,.058-.002*(i%2),.01,.001,.009,"483b2f")
		line.flush()
		line.visible=not blank
		address.append(line)
	bundle.flush()
	bundle.position=V(-.45,.854,-1.59)

func _blocking(dt):
	var a=host.hero
	if hold_bag>0.:
		_grasp(a,1,bag_at_door.position+V(0,.345,0),hold_bag,"bag")
		_aim(a,bag_at_door.position,hold_bag)
	if outside>0.:
		var knob=door_outside.to_global(V(1.434,1.181,.266))
		_grasp(a,1,knob,outside,"outside")
		_aim(a,knob,.45*outside)
	if cast_turn>0.:
		_aim(a,V(5,1.2,-4.55) if host.r.flags.get("wish","")=="photo" else V(0,2.21,-6.1),cast_turn)
	_mail_pose(a)
	if pen_grip>0.:
		var tip=V(-.144+.145*writing,.007+.002*sin(74.*writing),.058+.004*sin(46.*writing))
		pencil.position=V(.117,.014,.089).lerp(tip,pen_up)
		pencil.position.y+=.073*sin(pen_up*PI)
		pencil.rotation=V(1.06*pen_up,-.16-1.61*pen_up,0)
		a.torso.rotation.x-=.56*pen_grip
		_pencil_grip(a,pencil.to_global(V(0,0,-.057)),pen_grip)
		var corner=bundle.to_global(V(-.174,.009,-.002))
		var error=_reach(a,0,corner,V(.031,-.489,-.871).normalized(),pen_grip,.148)
		if pen_grip>.999:contact.map=maxf(contact.get("map",0.),error)
		_aim(a,pencil.global_position,pen_grip)
		for i in address.size():address[i].visible=writing*address.size()>i
	if host.npcs.has("mother"):
		var mother=host.npcs.mother
		var son=host.npcs.son
		var bow=smoothstep(.18,1.3,family_time)*(1.-smoothstep(3.9,5.26,family_time))
		var lift=smoothstep(.3,1.3,family_time)*(1.-smoothstep(3.53,4.7,family_time))
		son.torso.rotation.x-=lerpf(.38*bow,.143,embrace)
		son.torso.rotation.z+=.147*embrace
		mother.torso.rotation.z+=.123*embrace
		_aim(son,mother.eyes.global_position,.77)
		_aim(mother,son.eyes.global_position,.86)
		for i in 2:
			var cheek=son.head.to_global(V((1-2*i)*.101,.061,-.077))
			var shoulder=son.upper[1-i].global_position+V((2*i-1)*.032,.018,-.054)
			_grasp(mother,i,cheek.lerp(shoulder,embrace),maxf(lift,embrace),"family")
			if embrace>0.:
				var back=mother.upper[1-i].global_position+V((1-2*i)*.045,-.122,.052)
				_grasp(son,i,back,embrace,"embrace")
		if family_time>0. and family_time<3.3:
			_aim(a,mother.eyes.global_position,smoothstep(.0,.48,family_time)*(1.-smoothstep(2.5,3.3,family_time)))
	if host.mode=="walk" and not room and host.r.flags.get("returning",false):
		_aim(a,host.pts.family+V(0,1.33,.45),.41*smoothstep(7.,2.,host.player.position.distance_to(host.pts.family)))

func _pencil_grip(actor,point,weight):
	# Anchor the barrel by the thumb, keeping the palm clear of the graphite.
	var fingers=V(-.54,-.35,-.85).normalized()
	var basis_at_tip=Basis(Quaternion(Vector3.DOWN,fingers))*Basis(Vector3.UP,.81)
	var pinch=V(-.019,-.095,-.04)
	_reach(actor,1,point-basis_at_tip*pinch,fingers,weight,0.)
	var palm=actor.hands[1]
	palm.global_basis=palm.global_basis.orthonormalized().slerp(basis_at_tip,weight)
	palm.basis=palm.basis.orthonormalized()
	if weight>.999:contact.pencil=maxf(contact.get("pencil",0.),palm.to_global(pinch).distance_to(point))

func update_home(dt):
	cue_time+=dt
	if not is_instance_valid(host):return
	_frame_bars(dt)
	if latch_weight>0.:
		latch_error=_touch(room.door.to_global(V(1.52,1.09,-.23)),room.door.global_basis.z,latch_weight)
	if family_time>=0:family_time+=dt
	if host.mode=="walk" and route_metres>=0.:
		# The core HUD already projected the real corner. Preserve that bearing.
		host.notes.metres=route_metres
	if sitting:_sit_bones(sit_progress,host.pts.chair)
	_blocking(dt)
	if sitting:_lap_pose(host)
