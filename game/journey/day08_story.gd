extends CanvasLayer
## This layer alone keeps receiving Esc while its scene and the coach are paused.
## The common controller owns dialogue, the inventory and the two save slots.
var c
var g
var r
var date_label:Label
var hold:ColorRect
var hint:Label
var elapsed:=0.0
var bridge_idle:=0.0
var last_mode:=""
var chosen_at:=-1
var active:=false
var cut:ColorRect
var hint_seconds:=0.0

func setup(stage):
	c=stage
	g=c.g
	r=c.r
	layer=7
	process_mode=Node.PROCESS_MODE_ALWAYS
	var screen:=Control.new()
	add_child(screen)
	g.scene_ui.full(screen)
	screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hint=g.scene_ui.label(screen,"Space   장면 넘기기       Esc   일시정지",Vector2(36,25),16,Color("dccfb6"),g.ui.sans)
	hint.add_theme_constant_override("outline_size",4)
	hint.add_theme_color_override("font_outline_color",Color("15202790"))
	hint.hide()
	cut=ColorRect.new()
	screen.add_child(cut)
	g.scene_ui.full(cut)
	cut.color=Color("0d1116")
	cut.mouse_filter=Control.MOUSE_FILTER_IGNORE
	cut.hide()
	hold=ColorRect.new()
	screen.add_child(hold)
	g.scene_ui.full(hold)
	hold.color=Color("0b111ae3")
	var box:=VBoxContainer.new()
	hold.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.grow_horizontal=Control.GROW_DIRECTION_BOTH
	box.grow_vertical=Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override("separation",26)
	for row in [["11월 24일   ·   창가 자리",24],["잠시 멈춤",36],["Esc   계속하기       R   개찰구부터 다시 시작       T   제목 화면",19]]:
		var line=g.scene_ui.label(box,row[0],Vector2.ZERO,row[1],Color("e9dec7"),g.ui.sans)
		line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		if row[1]==24:date_label=line
	hold.hide()

func _process(_dt):
	if not is_instance_valid(c) or not active:return
	if g.mode=="train_view" and not g.paused:hint_seconds+=_dt
	hint.visible=g.mode=="train_view" and not hold.visible and not c.quick and hint_seconds<4.8
	if g.mode=="choose" and r.step==2 and not g.paused and not g.bag_menu:
		bridge_idle+=_dt
		if bridge_idle>10 and chosen_at<0:
			g._choose(0)
	if g.mode!=last_mode:
		last_mode=g.mode
		if g.mode=="choose":chosen_at=-1

func _input(event):
	if not active or g.mode in ["transition","menu","end"] or r.day!=8 or r.place!="train":return
	if hold.visible:
		get_viewport().set_input_as_handled()
		if event is InputEventKey and event.pressed and not event.echo:
			match event.keycode:
				KEY_ESCAPE,KEY_ENTER:pause08(false)
				KEY_R,KEY_T:
					pause08(false)
					active=false
					g.queue.clear()
					g.choice=null
					g.ui.clear_panel()
					if event.keycode==KEY_R:g.restart()
					else:g.title()
		return
	if g.paused or g.bag_menu or g.mode in ["journal","atlas"]:return
	if g.mode=="choose":
		if event is InputEventKey or event is InputEventMouseButton or (event is InputEventMouseMotion and event.relative.length()>2):chosen_at=1
		if g.input_block>0 and (event is InputEventMouseButton or event is InputEventKey) and event.pressed:
			get_viewport().set_input_as_handled()
			return
	if not event is InputEventKey or not event.pressed or event.echo:return
	if event.keycode==KEY_ESCAPE and (g.mode!="walk" or r.step!=0):
		pause08(true)
		get_viewport().set_input_as_handled()
	elif event.keycode==KEY_SPACE and g.mode=="train_view":
		if g.input_block<=0:c.skip_shot()
		get_viewport().set_input_as_handled()
	elif event.keycode==KEY_TAB and g.mode=="train_view":
		c.remind08()
		get_viewport().set_input_as_handled()

func pause08(value):
	date_label.text="11월 23일   ·   밤기차" if g.intro_day==7 else "11월 24일   ·   창가 자리"
	hold.visible=value
	g.paused=value
	get_tree().paused=value
	if not value:g.input_block=.18

func _exit_tree():
	if is_instance_valid(hold) and hold.visible:
		get_tree().paused=false
		g.paused=false

func save(step:int):
	r.step=step
	elapsed=0
	if not r.save_game():g.ui.toast("저장할 수 없습니다.")

func arrive():
	active=true
	if r.step in [4,12,13]:c._radio_music()
	if r.step==5:g.ambience.quiet_music()
	match r.step:
		0:
			g.sfx("train")
			g.hear(["11월 23일   20:20   ·   승강장","차장     승차권 보여 주세요."])
		1:g.hear(["20:30   ·   열차가 움직이기 시작했다."])
		2,7:g.hear(["오전   ·   상류 철교"])

func options():
	g.player.locked=r.step!=0 or g.mode!="walk"
	if r.step==0:g.plot.goal("gate","승차권 내밀기","차장에게 승차권 보여 주기")
	elif r.step==1:g.plot.goal("window","가죽 고리 당기기","떠나는 역 바라보기")

func walk(dt):
	elapsed+=dt
	match r.step:
		0:
			if g.player.global_position.distance_to(g.pts.gate)>.71:return false
			act("gate")
		8:g.sequence([["coach08","board"],func():save(6)])
		6:g.sequence([["coach08","sit"],func():save(1)])
		1:
			if elapsed<4.8:return false
			depart(false)
		2:
			bridge_idle=0
			g.sequence([g.plot.ask("철교를 건너는 동안",["강변 바라보기","약도 펴 보기","눈 붙이기","먹을 것 찾기"],_bridge_choice)])
		7:g.sequence([["coach08","river"],"에밀/엄마랑 나도 저 길로 걸었는데.",func():save(3)])
		3:
			g.ambient_lines.clear()
			g.sequence([["coach08","stop"],"확성기/……오늘 낮 열두 시를 기해……",
				# Commit the announcement in the same advance() that displays it.
				_heard,"확성기/반복합니다. 오늘 낮 열두 시를 기해 전선 전역에서 전투가 중지됐습니다."])
		9:g.sequence([["coach08","runner"],"역무원/끝났어요! 전쟁 끝났습니다!",func():save(10)])
		10:g.sequence([g.plot.ask("승강장 쪽 창문",["창을 열고 손 흔들기","가만히 듣기"],_wave)])
		11:g.sequence([["coach08","release"],"에밀/이제 형도 집에 올 수 있겠다.",func():save(4)])
		4:g.sequence([["coach08","picture"],"에밀/형은 셋까지 센다더니 꼭 둘에 찍었지.",func():save(13)])
		13:g.sequence([g.plot.ask("형이 돌아오면",["이번엔 내가 형을 찍어 줘야지.","바다까지 기차로 얼마나 걸리는지 물어봐야지."],_wish)])
		12:_response()
		5:g.sequence([g.plot.journal(_entry()),["coach08","sleep"],g.plot.go(9,"square")])
	return true

func _heard():
	save(9)
	g.input_block=.65

func act(id):
	if g.mode!="walk":return
	if r.step==0 and id=="gate":
		g.ambient_lines.clear()
		g.ui.toast("")
		g.sequence([["coach08","punch"],func():save(8),["look","ticket","차장","표 돌려드릴게요. 이 칸에 타세요."]])
	elif r.step==1 and id=="window":
		depart(true)

func depart(pull:bool):
	g.sequence([["coach08","morning" if pull else "passing"],
		["coach08","bridge_time"],func():save(2)])

func _bridge_choice(i):
	if r.step!=2:return
	match i:
		0:save(7)
		1:g.sequence([g.plot.note("열일곱 걸음",g.plot.six.DIRECTIONS+"\n\n형한테도 이 길을 알려 줘야지."),func():save(3)])
		2:
			r.flags.tired=false
			c.rest=true
			g.sequence([["coach08","nap"],func():save(3)])
		3:g.sequence([["coach08","snack"],func():save(3)])

func _wave(i):
	if r.step!=10:return
	r.flags.wave=i==0
	save(11)

func _wish(i):
	if r.step!=13:return
	r.flags.wish="photo" if i==0 else "sea"
	# The line and camera change in this very input event. Commit both the
	# decision and its entry before the next frame can return to the title.
	g.plot.journal(_entry())
	save(12)
	_response()

func _entry():
	var diary:="전쟁이 끝났다."
	if r.flags.get("wave",false):diary+="\n기차가 떠날 때 사람들이 손을 흔들었다. 나도 흔들었다."
	return diary+"\n"+("이번엔 내가 형을 찍어 줘야지. 셋까지 다 세고." if r.flags.get("wish","sea")=="photo" else "형한테 바다까지 기차로 몇 시간 걸리는지 물어봐야지.")

func _response():
	var photo:bool=r.flags.get("wish","sea")=="photo"
	c.respond(photo)
	var line:="에밀/형, 가만있어 봐. 이번엔 내가 찍을게." if photo else "에밀/형, 바다 가는 기차도 창가에 앉을 수 있어?"
	g.sequence([line,["coach08","photograph" if photo else "sea"],["coach08","evening"],func():save(5)])

