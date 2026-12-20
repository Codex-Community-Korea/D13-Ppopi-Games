extends CanvasLayer

const CONTROLS="W A S D      이동         마우스      둘러보기\nShift      달리기         Ctrl      웅크리기 / 일어서기\nE      조사 · 대화 · 다음 장         숫자 키      선택\nQ 또는 우클릭      돌 던지기         Space      밀치기\nI      가방      J      일기      Tab      목표 / 지도         Esc      일시 정지\nM      소리      F11      전체 화면      H      조작법\n\n금빛 마름모를 따라가세요. 방향이 헷갈리면 Tab을 누르세요."
var g
var guide=Node2D.new()
var screen=Control.new()
var shade=ColorRect.new()
var fade=ColorRect.new()
var letter=SystemFont.new()
var gothic=SystemFont.new()
var latin=SystemFont.new()
var pins=[]
var flashing=false
var menu_layer
var menu_focus
var tween:Tween
var about
var ver=0

func prepare(game):
	g=game
	layer=4
	letter.font_names=PackedStringArray(["Noto Serif KR","바탕","Batang","Malgun Gothic"])
	gothic.font_names=PackedStringArray(["Malgun Gothic","맑은 고딕"])
	latin.font_names=PackedStringArray(["Georgia","Times New Roman"])
	var film=CanvasLayer.new()
	film.layer=1
	g.add_child(film)
	film.add_child(shade)
	full(shade)
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var shader=Shader.new()
	shader.code="""shader_type canvas_item;
	void fragment() {
		vec2 p=UV-vec2(.5);
		float v=dot(p,p);
		float grain=fract(52.982*fract(dot(floor(FRAGCOORD.xy)+mod(floor(TIME*14.),30.),vec2(.06711,.005837))));
		COLOR=vec4(.013,.019,.026,.02+grain*.044+v*v*1.75);
	}"""
	shade.material=ShaderMaterial.new()
	shade.material.shader=shader
	film.add_child(guide)
	guide.draw.connect(draw_guide)
	add_child(screen)
	full(screen)
	screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	full(fade)
	fade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	fade.color=Color("080d10")

func full(c):
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func box(parent,pos,dimens,col):
	var rect=ColorRect.new()
	parent.add_child(rect)
	rect.position=pos
	rect.size=dimens
	rect.color=col
	rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return rect

func label(parent,txt,pos,sz,col,font,width=0):
	var l=Label.new()
	parent.add_child(l)
	l.text=txt
	l.add_theme_font_override("font",font)
	l.add_theme_font_size_override("font_size",sz)
	l.add_theme_color_override("font_color",col)
	l.add_theme_constant_override("outline_size",0)
	l.position=pos
	if width>0:
		l.size.x=width
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	return l

func menu(saved):
	close_menu()
	menu_layer=Control.new()
	screen.add_child(menu_layer)
	full(menu_layer)
	var dark=ColorRect.new()
	menu_layer.add_child(dark)
	full(dark)
	var sh=Shader.new()
	sh.code="""shader_type canvas_item;
	void fragment(){
	float x=smoothstep(.0,.78,UV.x);
	COLOR=vec4(.022,.049,.063,clamp(.83-.87*x+.20*smoothstep(.52,1.,UV.y),.0,.94));}"""
	dark.material=ShaderMaterial.new()
	dark.material.shader=sh
	dark.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var base=Control.new()
	menu_layer.add_child(base)
	base.anchor_left=0.082
	base.anchor_top=0.5
	base.offset_top=-242
	var sand=Color("dbc79e")
	var ivory=Color("f4efdf")
	box(base,Vector2(3,11),Vector2(31,1),sand)
	label(base,"1 9 4 4      /      늦 가 을",Vector2(50,0),15,sand,latin)
	label(base,"우리는",Vector2(-3,48),58,ivory,letter)
	label(base,"승리했습니다.",Vector2(-3,121),58,ivory,letter)
	var controls=VBoxContainer.new()
	base.add_child(controls)
	controls.position=Vector2(2,271)
	controls.add_theme_constant_override("separation",5)
	if saved: menu_button(controls,"이어하기",g.resume_game)
	menu_button(controls,"첫날부터 시작",confirm_restart if saved else g.play_new)
	menu_button(controls,"조작 방법",menu_help)
	menu_button(controls,"끝내기",func():get_tree().quit())
	menu_focus=controls.get_child(0)
	menu_focus.grab_focus()
	var credit=label(menu_layer,"P P O P I    G A M E S",Vector2.ZERO,13,Color("d1cdbf"),latin)
	credit.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	credit.position=Vector2(106,screen.size.y-53)
	var hint=label(menu_layer,"F11    전체 화면       M    소리",Vector2.ZERO,14,Color("dfd9ca"),gothic)
	hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.position=screen.size-Vector2(265,54)

func menu_button(parent,txt,cb):
	var b=Button.new()
	parent.add_child(b)
	b.text="       "+txt
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size=Vector2(222,43)
	b.add_theme_font_override("font",letter)
	b.add_theme_font_size_override("font_size",21)
	for k in ["normal","hover","focus","pressed"]:
		b.add_theme_stylebox_override(k,StyleBoxEmpty.new())
	b.add_theme_color_override("font_color",Color("c7c9c6"))
	b.add_theme_color_override("font_hover_color",Color("fff3d8"))
	b.add_theme_color_override("font_focus_color",Color("fff3d8"))
	var dot=box(b,Vector2(4,19),Vector2(7,7),Color("e6c798"))
	dot.rotation=PI/4
	dot.hide()
	b.focus_entered.connect(func():dot.show())
	b.focus_exited.connect(func():dot.hide())
	b.mouse_entered.connect(func():b.grab_focus())
	b.pressed.connect(cb)

func close_menu():
	if is_instance_valid(menu_layer):
		menu_layer.hide()
		menu_layer.queue_free()
	menu_layer=null

func confirm_restart():
	if not is_instance_valid(menu_layer) or is_instance_valid(about):return
	about=Control.new()
	menu_layer.add_child(about)
	full(about)
	var bg=box(about,Vector2.ZERO,screen.size,Color(0.027,0.047,0.055,0.91))
	full(bg)
	var panel=VBoxContainer.new()
	about.add_child(panel)
	panel.add_theme_constant_override("separation",12)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position=(screen.size-Vector2(490,268))/2
	label(panel,"첫날부터 다시 시작할까요?",Vector2.ZERO,31,Color("f5e3c3"),letter)
	label(panel,"지금까지 저장한 이야기가 지워집니다.\n",Vector2.ZERO,19,Color("d1d4d2"),gothic)
	menu_button(panel,"돌아가기",close_help)
	var back=panel.get_child(-1)
	menu_button(panel,"처음부터 시작",func():
		close_help()
		g.play_new()
	)
	back.grab_focus()

func menu_help():
	if not is_instance_valid(menu_layer):return
	about=Control.new()
	menu_layer.add_child(about)
	full(about)
	var bg=box(about,Vector2.ZERO,screen.size,Color(0.027,0.047,0.055,0.95))
	full(bg)
	var card=Control.new()
	about.add_child(card)
	card.anchor_left=0.5
	card.anchor_top=0.5
	card.position=(screen.size-Vector2(630,420))/2
	label(card,"조작 방법",Vector2.ZERO,32,Color("e3cc9c"),letter)
	var txt=label(card,CONTROLS,Vector2(0,82),18,Color("eee9df"),gothic)
	txt.add_theme_constant_override("line_spacing",11)
	menu_button(card,"돌아가기",close_help)
	card.get_child(-1).position=Vector2(0,398)
	card.get_child(-1).grab_focus()

func _input(event):
	if is_instance_valid(about) and event.is_action_pressed("ui_cancel"):
		close_help()
		get_viewport().set_input_as_handled()

func close_help():
	if is_instance_valid(about):about.queue_free()
	about=null
	if is_instance_valid(menu_focus):menu_focus.grab_focus()

func show_help():
	g.sequence([["page","조작 방법",CONTROLS]])

func dim(alpha,seconds):
	if tween and tween.is_valid(): tween.kill()
	tween=create_tween()
	tween.tween_property(fade,"modulate:a",float(alpha),seconds)
	await tween.finished

func card(day,title):
	var group=Control.new()
	add_child(group)
	group.position=screen.size/2
	label(group,"11월   %d일"%(day+16),Vector2(-300,-65),20,Color("d5bc8d"),letter,600)
	box(group,Vector2(-17,-15),Vector2(34,1),Color("a28b68"))
	label(group,title,Vector2(-350,9),34,Color("eee8da"),letter,700)
	group.modulate.a=0
	var t=create_tween()
	t.tween_property(group,"modulate:a",1.0,0.4)
	t.tween_interval(1.2)
	t.tween_property(group,"modulate:a",0,0.5)
	await t.finished
	group.queue_free()

func credits():
	var group=Control.new()
	add_child(group)
	group.position=screen.size/2
	label(group,"우리는 승리했습니다.",Vector2(-400,-55),43,Color("efe8da"),letter,800)
	label(group,"P P O P I    G A M E S      /      2 0 2 6",Vector2(-400,47),15,Color("d8bf95"),latin,800)
	var t=create_tween()
	group.modulate.a=0
	t.tween_property(group,"modulate:a",1,1.5)
	t.tween_interval(4.7)
	t.tween_property(group,"modulate:a",0,1.5)
	await t.finished
	group.queue_free()

func pulse():
	var fl=ColorRect.new()
	add_child(fl)
	full(fl)
	fl.color=Color("fff3de")
	fl.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var t=create_tween()
	t.tween_property(fl,"modulate:a",0,0.52)
	t.tween_callback(fl.queue_free)

func flash():
	pulse()
	await dim(1,0.25)
	await get_tree().create_timer(1.4).timeout

func markers(cam,pts,actions,target,current,pos):
	guide.visible=true
	pins.clear()
	var extent=screen.size
	var ids=actions.keys()
	if target!="" and not ids.has(target):ids.append(target)
	for id in ids:
		if not pts.has(id) or current==id:continue
		var p=pts[id]+Vector3.UP*1.38
		var dist=pos.distance_to(pts[id])
		var primary=id==target
		if not primary and dist>9:continue
		var behind=cam.is_position_behind(p)
		var u=cam.unproject_position(p)
		var limit=extent/2-Vector2(54,98)
		var v=u-extent/2
		if behind or abs(v.x)>limit.x or abs(v.y)>limit.y:
			if not primary:continue
			if behind:v=Vector2(signf(cam.to_local(p).x+0.001),0.16)
			v=v/maxf(abs(v.x)/limit.x,abs(v.y)/limit.y)
			u=v+extent/2
		pins.append([u,primary,dist])
	guide.queue_redraw()

func draw_guide():
	for pin in pins:
		var v=pin[0]
		var sand=Color("ffdda0")
		if pin[1]:
			var poly=PackedVector2Array([v+Vector2(-7,0),v+Vector2(0,-9),v+Vector2(7,0),v+Vector2(0,9),v+Vector2(-7,0)])
			guide.draw_polyline(poly,Color(0.05,0.04,0.03,0.56),3.8,true)
			guide.draw_polyline(poly,sand,1.55,true)
			guide.draw_circle(v,2,sand)
			if pin[2]>4.0:
				var meters="%dm"%roundi(pin[2])
				guide.draw_string_outline(gothic,v+Vector2(-28,26),meters,HORIZONTAL_ALIGNMENT_CENTER,56,14,4,Color("282421aa"))
				guide.draw_string(gothic,v+Vector2(-28,26),meters,HORIZONTAL_ALIGNMENT_CENTER,56,14,sand)
		else:
			guide.draw_circle(v,4.7,Color(0.08,0.09,0.09,0.72))
			guide.draw_circle(v,2.7,Color("f0ecdf"))
