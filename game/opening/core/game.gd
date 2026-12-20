extends Node3D

signal next_chapter(record, restoring)
var start_fresh=false

const ACTOR=preload("res://art/actor.gd")
const REGIONS={"trail":"forest","cabin":"shelter","market":"village"}
var player=preload("res://player/emil.gd").new()
var r=preload("res://state/record.gd").new()
var ambience=preload("res://opening/core/score.gd").new()
var ui=preload("res://opening/story/hud.gd").new()
var scene_ui=preload("res://core/frame.gd").new()
var note=preload("res://core/field_notes.gd").new()
var plot=preload("res://core/campaign.gd").new()
var director=preload("res://core/direction.gd").new()
var cast=preload("res://core/company.gd").new()
var water=preload("res://daylight/journey.gd").new(self)
var cut_cam=Camera3D.new()
var frame=CanvasLayer.new()
var pages=CanvasLayer.new()
var env=Environment.new()
var sun=DirectionalLight3D.new()
var sky_audio
var mode="boot"
var stage
var field
var hero
var anna
var guard
var pts={}
var faces={}
var sequence=[]
var memory
var on_answer
var timer=0.0
var line_delay=0.0
var walks=[]
var next_walk=0.0
var block=0.0
var missed=false
var muted=false
var thrown=0.0
var gesture
var elapsed=0.0
var reading=false
var lookat_tween
var phase=""
var in_pause=false
var prev_mode=""
var target=""
var prompt=""
var marker=""
var auto_radius=0.0
var near=false
var still=0.0
var since_tip=0.0
var aim_help=0.0
var moving_to=""
var walking_point=Vector3.ZERO
var launch=0.0
var _end_screen=false

func _ready():
	add_child(preload("res://continuity/draw_budget.gd").new())
	for pair in [["left",KEY_A],["right",KEY_D],["forward",KEY_W],["back",KEY_S],["crouch",KEY_CTRL],["sprint",KEY_SHIFT]]:
		if InputMap.has_action(pair[0]):continue
		InputMap.add_action(pair[0])
		var key=InputEventKey.new()
		key.physical_keycode=pair[1]
		InputMap.action_add_event(pair[0],key)
	var world=WorldEnvironment.new()
	world.environment=env
	add_child(world)
	add_child(sun)
	add_child(player)
	hero=load("res://art/emil.gd").new()
	player.add_child(hero)
	hero.setup("emil")
	add_child(cut_cam)
	add_child(ambience)
	add_child(ui)
	pages.layer=1
	add_child(pages)
	frame.layer=3
	add_child(frame)
	frame.add_child(note)
	add_child(scene_ui)
	scene_ui.prepare(self)
	sky_audio=load("res://core/atmosphere.gd").new()
	add_child(sky_audio)
	sky_audio.bind(self)
	plot.g=self
	cast.g=self
	director.g=self
	ui.chosen.connect(select_option)
	player.footstep.connect(footfall)
	if start_fresh:
		mode="menu"
		call_deferred("play_new")
	else:call_deferred("title")

func footfall(fast):
	if mode=="walk":ambience.fx("step",-16 if fast else (-24 if player.crouched else -19),randf_range(.85,1.16))

func sfx(key):
	if key in ["plane","boots","siren","bread","creak"]:
		sky_audio.boost(key)
	else:
		if key=="blast":sky_audio.boost("blast")
		if key=="knock":sky_audio.boost("knock")
		ambience.fx(key)

func lighting(id):
	phase=id
	sky_audio.change(r.place,r.day,id)

func clear_scene():
	water.leave()
	cast.reset()
	if is_instance_valid(lookat_tween):lookat_tween.kill()
	close_memory()
	for root_node in [field,stage]:
		if is_instance_valid(root_node):
			remove_child(root_node)
			root_node.queue_free()
	hero.visible=true
	player.visible=false
	field=null
	stage=null
	anna=null
	guard=null
	faces.clear()
	pts.clear()
	walks.clear()
	next_walk=0
	note.clean()
	ui.clear_panel()
	ui.toast("")
	sequence.clear()
	on_answer=null
	missed=false
	timer=0
	reading=false
	thrown=0
	in_pause=false
	target=""
	marker=""
	near=false
	still=0
	since_tip=0
	phase=""
	_end_screen=false
	cut_cam.h_offset=0
	cut_cam.v_offset=0
	player.camera.h_offset=0
	player.camera.v_offset=0

func title():
	clear_scene()
	ui.layer=2
	note.show()
	set_mode("menu")
	sky_audio.change("",0,"")
	var sk=Sky.new()
	var mat=ProceduralSkyMaterial.new()
	mat.sky_top_color=Color("445766")
	mat.sky_horizon_color=Color("d3c7ae")
	mat.ground_horizon_color=mat.sky_horizon_color
	mat.ground_bottom_color=Color("404147")
	sk.sky_material=mat
	env.sky=sk
	env.background_mode=Environment.BG_SKY
	env.background_energy_multiplier=.84
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c9d5dc")
	env.ambient_light_energy=.63
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=1.06
	env.fog_enabled=true
	env.fog_density=.004
	env.fog_light_color=Color("f1dab1")
	env.fog_light_energy=.78
	env.fog_sky_affect=.17
	sun.rotation_degrees=Vector3(-15,-25,0)
	sun.light_color=Color("ffdfa6")
	sun.light_energy=.89
	sun.shadow_enabled=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=27.
	sun.shadow_bias=.065
	stage=preload("res://home/shore.gd").new()
	add_child(stage)
	stage.create()
	view(Vector3(0,1.65,5),Vector3(0,1.15,-4),57)
	ambience.tune("promise",-10)
	ambience.air=ambience.start("res://air/ocean.ogg",-12)
	scene_ui.menu(r.has_save())
	scene_ui.dim(0,.62)

func play_new():
	if mode!="menu":return
	scene_ui.close_menu()
	r.reset()
	r.flags={"cloth":"","fire":false,"camp":true}
	start(1,"trail",0)

func resume_game():
	if mode!="menu":return
	if not r.load_game():return
	scene_ui.close_menu()
	if r.day>=3:
		set_mode("loading")
		next_chapter.emit(r,true)
	else:
		start(r.day,r.place,r.step,true)

func checkpoint():
	r.checkpoint()
	var ok=r.save_game()
	note.saved=2.65 if ok else 0
	if not ok:note.reminder("저장할 수 없습니다.",6)

func start(day,place,step=0,restore=false):
	if mode=="menu":ambience.fade_out(ambience.air)
	set_mode("loading")
	await scene_ui.dim(1,.44)
	clear_scene()
	if day==2 and place=="market" and step in [7,8]:
		r.flags.bread=true
		r.flags.fire=true
		place="cabin"
		step=10
		restore=false
	if not restore:r.enter(day,place,step)
	if place=="cabin":r.flags.scarf=true
	var file=REGIONS.get(place,"")
	if place=="trail" and step==0:file="crossing"
	stage=preload("res://daylight/path.gd").new() if place=="spring" else load("res://valley/"+file+".gd").new()
	add_child(stage)
	stage.build(place,day,r.flags)
	pts=stage.points.duplicate()
	if place=="trail" and step!=0:
		var house=load("res://valley/hut.gd").mount(stage,pts.cabin_origin)
		house.set_door(false)
	var turn=stage.yaw
	var pos=pts.spawn
	if place=="cabin" and step==0:
		# Clear the door behind the boom. In the morning, look across the
		# room from the sleeping area, keeping Anna in Emil's line of sight.
		pos=Vector3(-.31,0,1.69) if day==1 else Vector3(-.91,0,1.34)
		turn=0. if day==1 else -1.52
	if (restore and not (place=="cabin" and step==0)) or (place=="trail" and step>0):
		var entrance=plot.resume_at()
		pos=entrance[0]
		turn=entrance[1]
	player.place_at(pos,turn)
	player.visible=true
	player.camera.make_current()
	player.speed_scale=1.0
	hero.rotation.y=turn
	hero.gear("none" if place=="cabin" else "emil",false,false if day==2 else r.flags.get("sewn",false))
	cast.populate(restore)
	if day==2 and place in ["spring","cabin"]:water.attach()
	plot.weather()
	if not restore:
		checkpoint()
		if day==1 and place=="trail":r.save_game()
	await get_tree().physics_frame
	await get_tree().physics_frame
	if place=="cabin" and day==2 and step==0 and not restore:await director.morning()
	if not restore and day==1 and place=="trail" and step==0:
		await preload("res://day01/opening.gd").run(self)
	else:
		await scene_ui.dim(0,.9)
	elapsed=0
	set_mode("acting")
	plot.begin(restore)
	advance()

func retry():
	r.restore()
	start(r.day,r.place,r.step,true)

func set_mode(state):
	mode=state
	note.in_play=mode=="walk"
	player.locked=mode!="walk" or cast.fixed_hero
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if mode in ["menu","choose","pause","end"] else Input.MOUSE_MODE_CAPTURED
	if mode!="walk":
		note.prompt=""
		note.danger=0
	if mode in ["choose","item","page"]:
		note.is_cut=false
		note.film=0
	if mode in ["walk","loading","menu","end"]:
		note.is_cut=false
		reading=false

func view(pos,point,lens=46):
	cut_cam.position=pos
	cut_cam.fov=lens
	cut_cam.near=.04
	cut_cam.look_at(point)
	cut_cam.make_current()

func follow_cam():
	if is_instance_valid(lookat_tween):lookat_tween.kill()
	player.camera.make_current()

func look_shot(id):
	if id in stage.shots:
		var shot=stage.shots[id]
		view(shot[0],shot[1],shot[2])

func hear(lines):
	walks.append_array(lines)

func say(line):
	var halves=line.split("/",true,1)
	note.speak=halves[0] if halves.size()>1 else ""
	note.words=halves[-1]
	if note.speak=="안나":cast.expression(line)

func stop_talk():
	walks.clear()
	next_walk=0
	note.words=""

func task(id,title,text="",hint="",distance=0):
	target=id
	marker=id
	prompt=text
	auto_radius=distance
	note.task(title,hint)
	near=false
	still=0
	since_tip=0

func choose(id):
	block=.18
	stop_talk()
	set_mode("acting")
	plot.act(id)
	advance()

func tell(lines):
	sequence.append_array(lines)

func book(lines):
	stop_talk()
	reading=true
	tell(lines)
	advance()

func close_memory():
	if is_instance_valid(memory):
		memory.hide()
		memory.queue_free()
		memory=null

func show_item(id):
	memory=preload("res://opening/story/remembrance.gd").new()
	pages.add_child(memory)
	memory.show_item(id)
	sfx("paper")

func advance():
	note.words=""
	close_memory()
	ui.clear_panel()
	timer=0
	block=.14
	while not sequence.is_empty():
		var cmd=sequence.pop_front()
		if cmd is Callable:
			set_mode("acting")
			cmd.call()
			continue
		if cmd is String:
			set_mode("line")
			say(cmd)
			timer=clampf(1.66+note.words.length()*.082,2.3,5.3)
			return
		match cmd[0]:
			"go":
				start(cmd[1],cmd[2],cmd[3])
				return
			"ask":
				set_mode("choose")
				on_answer=cmd[3]
				ui.show_choices(cmd[1],cmd[2])
				return
			"item":
				set_mode("item")
				show_item(cmd[1])
				ui.show_line(cmd[2],cmd[3])
				return
			"page":
				set_mode("page")
				ui.short_cut="Esc    닫기" if reading else ""
				ui.page_action="다음 장" if reading and sequence else "덮기"
				ui.show_page(cmd[1],cmd[2])
				sfx("paper")
				return
			"wait":
				set_mode("wait")
				timer=cmd[1]
				return
			"cut":
				note.is_cut=true
			"film":
				set_mode("film")
				note.is_cut=true
				await director.play(cmd[1])
				set_mode("acting")
				continue
			"end":
				ending()
				return
	if cast.fixed_hero:look_shot("table")
	elif not reading:follow_cam()
	set_mode("walk")
	plot.update()
	update_target()

func select_option(index):
	if mode=="pause":
		handle_pause(index)
		return
	if mode!="choose":return
	set_mode("acting")
	ui.clear_panel()
	var action=on_answer
	on_answer=null
	action.call(index)
	advance()

func ending():
	if mode=="loading":return
	set_mode("loading")
	stop_talk()
	note.clean()
	await scene_ui.dim(1,1.1)
	next_chapter.emit(r,false)

func _exit_tree():
	if is_instance_valid(ambience):ambience.stop_all()

func _notification(what):
	if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and mode in ["walk","line"] and not in_pause:pause_screen()

func pause_screen():
	if in_pause or mode not in ["walk","line","wait"]:return
	prev_mode=mode
	in_pause=true
	set_mode("pause")
	note.hide()
	ui.show_choices("잠시 쉬기",["계속하기","저장한 곳부터 다시","제목 화면으로","게임 종료"])

func handle_pause(i):
	if _end_screen:
		if i==1:get_tree().quit()
		else:title()
		return
	in_pause=false
	note.show()
	ui.clear_panel()
	if i==0:
		block=.18
		set_mode(prev_mode)
	elif i==1:retry()
	elif i==2:title()
	else:get_tree().quit()

func _unhandled_input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		var key=e.keycode if e.keycode else e.physical_keycode
		match key:
			KEY_F11:
				var win=get_window()
				win.mode=Window.MODE_WINDOWED if win.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
				return
			KEY_M:
				muted=not muted
				AudioServer.set_bus_mute(0,muted)
				ui.toast("소리 꺼짐" if muted else "소리 켜짐")
				return
			KEY_ESCAPE:
				if in_pause:handle_pause(0)
				elif reading:sequence.clear();advance()
				elif mode in ["page","item"]:advance()
				elif mode in ["walk","line","wait"]:pause_screen()
				return
		if block>0:return
		if reading and key in [KEY_J,KEY_H]:
			sequence.clear()
			advance()
			return
		if key in [KEY_E,KEY_ENTER,KEY_SPACE,KEY_KP_ENTER] and mode in ["line","page","item"]:
			advance()
			return
		if mode!="walk":return
		match key:
			KEY_TAB:note.recall();since_tip=0
			KEY_E:
				update_target()
				if near and target!="":choose(target)
			KEY_Q:throw_rock()
			KEY_H:scene_ui.show_help()
			KEY_J:
				var entries=[]
				for j in range(r.entries.size()-1,-1,-1):entries.append(["page","11월 %d일"%(17+j),r.entries[j]])
				if r.flags.get("photo",false):entries.append(["page","사진 뒷면","형이 돌아오면 셋이서.\n이번에는 바다에서."])
				if entries.is_empty():entries=[["page","11월 17일","오늘은 아직 아무것도 적지 않았다."]]
				book(entries)
	if e is InputEventMouseButton and e.pressed and block<=0:
		if e.button_index==MOUSE_BUTTON_LEFT and mode in ["line","item","page"]:advance()
		elif mode=="walk":
			if e.button_index==MOUSE_BUTTON_RIGHT:throw_rock()
			if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func throw_rock():
	if guard!=null and thrown<=0 and not field.grabbed and not missed:
		gesture.prepare(self)
		thrown=1.55

func update_target():
	if mode!="walk" or target=="" or not pts.has(target):return
	var loc=pts[target]
	var d=player.position.distance_to(loc)
	var reach=2.24
	if r.place=="cabin":reach=1.62
	if target=="door":reach=2.05
	if target=="baker":reach=2.58
	if target=="cabin":reach=1.54
	if target=="pantry":reach=1.36
	if target=="bread":reach=1.47
	if target=="kettle":reach=1.22
	if target=="pump" or target=="lift":reach=1.63
	near=d<=reach and prompt!=""
	note.prompt=prompt if near else ""
	marker=plot.guide()
	var at=pts.get(marker,loc)
	if marker=="companion":at=anna.position
	if marker=="route":at=cast.visible_turn()
	if marker!="":
		note.aim(player.camera,at,player.position)
		if r.day==1 and r.place=="trail" and marker=="route":
			note.metres=cast.remaining_route_metres()
		elif r.day==2 and r.place=="spring" and marker=="water_turn":
			note.metres=water.remaining_route_metres(player.position,at,loc)
	else:note.metres=0

func _physics_process(dt):
	if mode=="walk" and is_instance_valid(field):
		field.tick(dt,player.crouched,player.running)
	elif mode=="line" and plot.watching_road>0 and is_instance_valid(field):
		field.tick(dt,true,false)
		plot.pan_road()

func _process(dt):
	if mode in ["menu","boot","loading","end","pause"]:return
	if mode=="film":return
	cast.animate(dt)
	if water.props!=null:water.after_actors(dt)
	block-=dt
	thrown-=dt
	if mode in ["line","wait"]:
		timer-=dt
		if timer<=0:advance()
		return
	if mode!="walk":return
	if missed:
		set_mode("failed")
		stop_talk()
		note.failure="길이 막혔다."
		await get_tree().create_timer(1.7).timeout
		retry()
		return
	elapsed+=dt
	launch+=dt
	since_tip+=dt
	still=still+dt if player.velocity.length()<.23 else 0
	next_walk-=dt
	if next_walk<=0:
		if walks:
			var what=walks.pop_front()
			if what is float or what is int:next_walk=what;note.words=""
			else:
				say(what)
				next_walk=clampf(1.37+note.words.length()*.078,2.35,4.5)
		else:note.words=""
	if is_instance_valid(field):note.danger=field.threat
	if plot.crossing(dt):return
	update_target()
	if auto_radius>0 and target in pts and player.position.distance_to(pts[target])<auto_radius:
		choose(target)
		return
	if since_tip>18 and still>4 and note.prompt=="":
		note.reminder("Tab     목표와 방향 보기",3.0)
		since_tip=0
