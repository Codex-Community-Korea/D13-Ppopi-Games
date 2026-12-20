extends Node3D

signal restart_campaign
var entering_campaign=false
var restoring_campaign=false
var notes=preload("res://core/field_notes.gd").new()
var note_layer=CanvasLayer.new()


const PLACES = {"trail":"valley","cabin":"valley","market":"valley","crater":"valley","school":"journey","grave":"journey","station":"journey","train":"journey","square":"home","flat":"home","shore":"home"}
const TITLES = ["", "다리 너머", "처음 내려가는 마을", "마른 장작", "문턱에 신발을 두 번", "이름", "열일곱 걸음", "밤기차", "창가 자리", "집에 가기"]
const ACTOR=preload("res://art/actor.gd")
var r=preload("res://state/record.gd").new()
var health=preload("res://core/conditions.gd").new()
var third=preload("res://day03/campaign.gd").new()
var fifth=preload("res://daylight/alone.gd").new(self)
var plot=preload("res://core/script.gd").new()
var scene_ui=preload("res://core/frame.gd").new()
var ambience=preload("res://core/score.gd").new()
var ui=preload("res://story/hud.gd").new()
var player=preload("res://player/emil.gd").new()
var cut_cam=Camera3D.new()
var stage
var fourth
var field
var hero
var anna
var guard
var bag
var npcs:Dictionary={}
var last_pos:Dictionary={}
var pts:Dictionary={}
var env=Environment.new()
var sun=DirectionalLight3D.new()
var forced_pose=""
var grief
var mini
var bundle
var visit_left=0.0
var in_house:bool:
	get:return r.day==3 and r.place=="market" and r.step>=10
var mode="boot"
var queue:Array=[]
var choice
var choice_limit=-1.0
var memory_layer=CanvasLayer.new()
var memory
var elapsed=0.0
var seconds=-1.0
var current=""
var actions:Dictionary={}
var goal=""
var target=""
var fail_request=false
var night=false
var paused=false
var intro_day=0
var has_started=false
var muted=false
var input_block=0.0
var forced_view=false
var speed=1.0
var throw_cd=0.0
var ambient_lines:Array=[]
var ambient_timer=0.0
var bag_menu=false
var gesture
var roam_since=0.0
var read_index=0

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
	hero=preload("res://art/emil.gd").new()
	player.add_child(hero)
	hero.setup("emil")
	add_child(cut_cam)
	add_child(ambience)
	add_child(ui)
	memory_layer.layer=1
	add_child(memory_layer)
	add_child(scene_ui)
	scene_ui.prepare(self)
	health.r=r
	third.g=self
	plot.g=self
	plot.r=r
	plot.six.g=self
	ui.chosen.connect(_choose)
	player.footstep.connect(_footstep)
	note_layer.layer=3
	add_child(note_layer)
	note_layer.add_child(notes)
	if entering_campaign:
		scene_ui.close_menu()
		if restoring_campaign:
			intro_day=r.day
			transition(r.day,r.place,r.step,true)
		else:
			intro_day=2
			transition(3,"cabin")
	else:title()

func _footstep(fast):
	if mode=="walk" and r.day==3 and r.place=="trail":third.rattle()
	if mode=="walk": ambience.fx("step", -16 if fast else -20,randf_range(0.83,1.14))

func _light(place,day):
	night=place in ["market","house"] or (place=="crater" and day==4) or (day==3 and (place=="trail" or (place=="cabin" and r.step==2)))
	if day==5 and (place=="school" or (place=="cabin" and r.step==10)): night=true
	var inside=place in ["flat","train","cabin","school","house"]
	var warm=place in ["flat","square","station"]
	var sea=place=="shore"
	var sky=Sky.new()
	var mat=ProceduralSkyMaterial.new()
	var horizon=Color("576683") if night else (Color("f3dfbb") if warm else Color("b6b9b5"))
	mat.sky_top_color=Color("10172e") if night else (Color("677d91") if warm else Color("445766"))
	mat.sky_horizon_color=horizon
	mat.ground_horizon_color=horizon
	mat.ground_bottom_color=Color("404147")
	mat.sun_angle_max=12
	sky.sky_material=mat
	env.background_mode=Environment.BG_SKY
	env.sky=sky
	env.background_energy_multiplier=0.35 if night else 0.88
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("8cacdc") if night else (Color("d1c6bc") if inside else Color("c9d5dc"))
	env.ambient_light_energy=0.52 if night else (0.61 if inside else 0.66)
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=1.06
	if place=="cabin" and day in [3,4,6] and not night and r.step<10:
		env.ambient_light_color=Color("b7cddd")
		env.ambient_light_energy=.58
	env.fog_enabled=not inside
	env.fog_density=0.023 if night else (0.004 if sea else (0.007 if warm else 0.015))
	env.fog_light_color=horizon
	env.fog_light_energy=0.21 if night else 0.8
	env.fog_sky_affect=0.17
	sun.rotation_degrees=Vector3(-15,-25,0) if sea else Vector3(-34,-35,0)
	sun.light_color=Color("a8c5ff") if night else (Color("ffdfa6") if warm or sea else Color("ffebcc"))
	sun.light_energy=0.46 if night else (0.46 if inside else (0.9 if warm else 0.56))
	sun.shadow_enabled=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=27.
	sun.shadow_bias=0.065

func _destroy_region():
	if is_instance_valid(stage) and stage.get_script()==preload("res://day03/stage.gd"):
		player.hands_full=false
		player.collision_mask=third.previous_mask
		third.clear_scene()
	if fourth:player.set_collision_mask_value(3,false)
	fifth.detach()
	if is_instance_valid(stage) and stage.has_meta("day06"):
		plot.six.cleanup()
	for node in [stage,field]:
		if is_instance_valid(node):
			remove_child(node)
			node.queue_free()
	stage=null
	fourth=null
	field=null
	anna=null
	guard=null
	bag=null
	npcs.clear()
	last_pos.clear()
	pts={}

func _region(place,day,flags):
	_destroy_region()
	_light(place,day)
	if day==3:
		stage=preload("res://day03/stage.gd").new()
	elif day==4 and place in ["cabin","market","crater"]:
		stage=preload("res://valley/day04.gd").new()
		stage.before_raid=place=="crater" and r.step==8 and not flags.get("blast",false)
	elif day==5 and place=="trail":
		stage=preload("res://daylight/path.gd").new()
	elif day==5 and place=="market":
		stage=preload("res://valley/day05_village.gd").new()
	elif day==5 and place=="school":
		stage=preload("res://journey/day05.gd").new()
	elif day==5 and place in ["crater","cabin"]:
		stage=preload("res://valley/day05.gd").new()
	else:
		stage=load("res://journey/day08.gd" if day==8 and place=="train" else "res://encounter/house.gd" if place=="house" else "res://"+PLACES[place]+"/region.gd").new()
	add_child(stage)
	stage.build(place,day,flags)
	if day==6 and place in ["cabin","school","grave","station"]:plot.six.light(place)
	pts=stage.points.duplicate()
	if place=="trail" and day==1 and ResourceLoader.exists("res://home/portrait.gd"):
		load("res://home/portrait.gd").mount(stage,Vector3(-2.25,1.48,13.13),0.81,1.14)

func spawn(id,kind,pos,angle=PI):
	var man
	match kind:
		"baker": man=preload("res://art/baker.gd").new()
		"anna": man=preload("res://art/anna.gd").new()
		"soldier": man=preload("res://art/sentry.gd").new()
		_: man=ACTOR.new()
	stage.add_child(man)
	man.setup(kind)
	if kind=="soldier" and id in ["checkpoint","post"]:man.post_detail()
	if kind=="baker":man.serving=false
	man.position=pos
	man.rotation.y=angle
	npcs[id]=man
	last_pos[id]=pos
	return man

func equipment():
	var pack="emil"
	if r.day>=6 or (r.day==5 and r.place=="crater" and r.step>=2): pack="anna"
	if r.place in ["cabin","flat"] or (r.place=="crater" and r.day==5 and r.step<2) or (r.day==5 and r.flags.get("left",false)): pack="none"
	if r.day==9 and r.place=="square" and r.flags.get("returning",false):pack="none"
	hero.gear(pack,false,r.flags.get("repaired",false))

func _populate():
	var day=r.day
	var p=r.place
	var f=r.flags
	var back=p=="square" and f.get("returning",false)
	var pos=pts.return_spawn if back else pts.spawn
	if day not in [4,5] and p=="market" and f.get("backstreet",false) and not in_house:
		pos=pts.house+Vector3(-1,0,0)
		f.backstreet=false
	player.place_at(pos,PI if back else stage.yaw)
	player.camera.make_current()
	player.visible=true
	hero.visible=true
	equipment()
	hero.set_mood("sad" if day>=5 or (day==4 and f.get("blast",false)) else "auto")
	if day==4 and p in ["cabin","market","crater"]:
		fourth=preload("res://core/day04.gd").new()
		fourth.setup(self)
		return
	if in_house:
		anna=spawn("anna","anna",pts.spawn+Vector3(-1.2,0,-1.2),0)
		anna.gear("anna",true)
		return
	if day<=4 and p!="crater" and not (p=="cabin" and r.step>=10):
		anna=spawn("anna","anna",pos+Vector3(-1,0,0.5),0)
		anna.gear("none" if p=="cabin" else "anna",true)
	if day==3:
		third.populate()
		return
	if day==1 and p=="trail":
		for i in range(6):
			var id="refugee"+str(i+1)
			if pts.has(id):spawn(id,["woman","man","boy","clerk","man","woman"][i],pts[id],0)
	if p=="market":
		guard=spawn("guard","soldier",pts.patrol_a)
		if day<5: spawn("baker","baker",pts.baker)
		if day in [2,4] and pts.has("local"): spawn("local","woman",pts.local,-PI/2)
	if p=="crater":
		if r.step<2:
			bag=hero.make_bag("anna")
			stage.add_child(bag)
			bag.position=pts.bag
		if day==5: spawn("resident","man",pts.resident)
	if p=="school": spawn("clerk","baker" if f.get("helped",false) else ("woman" if f.get("water_help",false) else "clerk"),pts.clerk)
	if day==6 and p in ["cabin","school","grave"]:
		stage.set_meta("day06",true)
		plot.six.populate()
	if day==7 and p=="station":
		var station=preload("res://journey/day07.gd").new()
		station.name="Day07"
		stage.add_child(station)
		station.setup(self)
	elif day==6 and p=="station":
		spawn("driver","man",pts.mill+Vector3(-1.2,0,0))
	if day==8 and p=="train": stage.populate(self)
	elif p=="train": spawn("woman","woman",pts.woman,PI/2)
	if day==9 and p in ["square","flat"]:stage.populate_home(self)
	if p in ["trail","market","cabin"] and (anna!=null or guard!=null):
		field=preload("res://encounter/day05.gd").new() if day==5 and p=="market" else preload("res://encounter/field.gd").new()
		add_child(field)
		field.setup(day,pts,player,anna,guard)
		gesture=preload("res://core/struggle.gd").new()
		field.sound.connect(sfx)
		field.caught.connect(func(): fail_request=true)
	if p=="trail" and anna!=null: anna.position=pos+Vector3(0.9,0,-3)
	if p=="market" and f.get("open","")!="": field.restore_door(f.open, f.get("left",false))
	if day==5: fifth.populate()

func _exit_tree():
	if is_instance_valid(ambience):ambience.stop_all()

func _notification(what):
	if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and mode=="walk" and not paused and has_started:
		pause_screen()

func title():
	set_mode("menu")
	paused=false
	has_started=false
	queue.clear()
	ui.clear_panel()
	ui.toast("")
	ui.hud(0,"","",0,-1,"")
	player.visible=false
	_region("shore",0,{})
	cut_cam.position=Vector3(0,1.65,5)
	cut_cam.look_at(Vector3(0,1.15,-4))
	cut_cam.fov=57
	cut_cam.make_current()
	ambience.change("shore",0)
	scene_ui.menu(r.has_save())
	scene_ui.dim(0,0.7)

func play_new():
	if mode!="menu": return
	scene_ui.close_menu()
	if restart_campaign.has_connections():
		set_mode("transition")
		restart_campaign.emit()
		return
	r.reset()
	intro_day=0
	go(1,"trail")

func resume_game():
	if mode!="menu": return
	if not r.load_game():
		ui.toast("기록을 찾을 수 없습니다.")
		return
	scene_ui.close_menu()
	intro_day=r.day
	transition(r.day,r.place,r.step,true)

func go(day,place,step=0):
	queue.push_back(["go",day,place,step])
	if mode in ["walk","menu"]: advance()

func transition(day,place,step=0,restoring=false):
	set_mode("transition")
	notes.clean()
	ui.clear_panel()
	ui.toast("")
	ui.hud(0,"","",0,-1,"")
	scene_ui.guide.hide()
	ambient_lines.clear()
	ambient_timer=0
	await scene_ui.dim(1,0.42)
	seconds=-1
	throw_cd=0
	fail_request=false
	roam_since=0
	forced_pose=""
	forced_view=false
	var side_trip=place=="market" and day==3 and (step>=10 or in_house)
	if not restoring:
		r.enter(day,place,step)
		if (place=="cabin" and step==0) or (day==5 and place=="crater") or day==7:health.dawn(day)
		if day==5: fifth.enter(place)
		if place=="market" and not side_trip:
			r.flags.open=""
			r.flags.left=false
			r.flags.scavenged=false
			r.flags.trip=0
		if place=="cabin" and step==0: r.flags.tasks=[]
		if place!="market" or day in [4,5]:
			r.checkpoint()
		if not side_trip:
			var stored=r.save_game()
			if stored:notes.saved=2.2
			# Start the backup from the same story so it never restores a previous run.
			if stored and day==1 and place=="trail":stored=r.save_game()
			if not stored:ui.toast("저장할 수 없습니다.")
	if day==3: third.prepare()
	_region("house" if in_house else place,day,r.flags)
	_populate()
	seconds=240.0 if place=="market" and day not in [3,4] else -1.0
	has_started=true
	if day==5 and place=="trail":
		ambience.silence()
		ambience.stop_all()
	elif day==3 and place=="cabin" and r.step<2:ambience.silence()
	else:ambience.change("station" if day==8 and place=="train" and step in [0,6,8,9,10,11] else place,day)
	if day==6 and place=="station":
		await scene_ui.card(day,"17:40   ·   제분소 마당")
	elif day==7 and place=="station" and intro_day!=day:
		intro_day=day
		await scene_ui.card(day,"16:00   ·   제분소 마당")
	elif day==8 and place=="train" and step in [0,8,6,1]:
		# The existing train checkpoints start with the previous evening's ticket check.
		intro_day=7
	elif intro_day!=day:
		intro_day=day
		await scene_ui.card(day,TITLES[day])
	await get_tree().physics_frame
	await scene_ui.dim(0,0.55)
	plot.arrive()
	advance()

func set_mode(next):
	mode=next
	notes.in_play=next=="walk" and not paused
	if next in ["menu","walk","transition","end"]:bag_menu=false
	player.locked=mode!="walk" or paused
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if paused or mode in ["menu","choose","end"] else Input.MOUSE_MODE_CAPTURED
	if mode!="walk":
		scene_ui.guide.hide()
		ui.hud(0,"","",0,-1,"")

func sequence(lines):
	queue.append_array(lines)
	if mode=="walk": advance()

func advance():
	if is_instance_valid(memory):
		memory.hide()
		memory.queue_free()
		memory=null
	ui.clear_panel()
	choice_limit=-1
	input_block=0.12
	while not queue.is_empty():
		var cmd=queue.pop_front()
		if cmd is Callable:
			set_mode("acting")
			cmd.call()
			continue
		if cmd is String:
			var chunks=cmd.split("/",true,1)
			set_mode("dialog")
			if r.day==9 and r.place in ["flat","square"]:input_block=.38
			ui.show_line(chunks[0] if chunks.size()>1 else "",chunks[-1])
			return
		match cmd[0]:
			"day03":
				set_mode("waiting")
				await third.scene(cmd[1])
			"route":
				set_mode("journal")
				memory=preload("res://story/atlas.gd").new()
				memory_layer.add_child(memory)
				memory.chart("route",intro_day,pts,player.position,player.facing,r.flags)
				sfx("paper")
				return
			"look":
				set_mode("dialog")
				memory=preload("res://journey/day08_ticket.gd").new() if r.day==8 and r.place=="train" and cmd[1]=="ticket" and stage.hole.visible else preload("res://story/remembrance.gd").new()
				memory_layer.add_child(memory)
				memory.show_item(cmd[1])
				ui.show_line(cmd[2],cmd[3])
				sfx("paper")
				return
			"page","entry":
				set_mode("journal" if cmd[0]=="entry" else "dialog")
				ui.page_action="덮기"
				ui.short_cut=""
				if mode=="journal":
					if queue:ui.page_action="다음 장"
					ui.short_cut="J  /  Esc    일기장 닫기"
				elif bag_menu:
					if queue:ui.page_action="짐 살피기"
					ui.short_cut="I  /  Esc    가방 닫기"
				elif queue and queue.front() is Array and queue.front()[0]=="page":
					ui.page_action="다음 장"
				if r.day==9 and r.place in ["flat","square"] and mode=="dialog" and not bag_menu:
					input_block=1.65 if cmd[2]==plot.NOTICE else .84
					if cmd[2]==plot.NOTICE:ui.page_action="일기장 펼치기"
				ui.show_page(cmd[1],cmd[2])
				sfx("paper")
				return
			"ask":
				set_mode("choose")
				choice=cmd[3]
				choice_limit=cmd[4] if cmd.size()>4 else -1.0
				ui.show_choices(cmd[1],cmd[2])
				return
			"go":
				transition(cmd[1],cmd[2],cmd[3])
				return
			"d4":
				set_mode("waiting")
				await fourth.play(cmd[1])
			"wait":
				set_mode("waiting")
				await get_tree().create_timer(cmd[1]).timeout
				if r.day==9:input_block=.15
			"flash":
				set_mode("waiting")
				ambience.silence()
				sfx("blast")
				await scene_ui.flash()
			"boots":
				set_mode("waiting")
				var boots=preload("res://art/threshold.gd").new()
				stage.add_child(boots)
				await boots.play(self)
				boots.queue_free()
			"fifth":
				set_mode("fifth")
				await fifth.film(cmd[1])
				input_block=.16
			"latch":
				set_mode("latch")
				await preload("res://core/latch.gd").play(self)
			"train_view":
				set_mode("train_view")
				await stage.train_view(self,cmd[1])
			"coach08":
				if r.day==8 and r.place=="train":
					set_mode("train_view")
					await stage.shot(cmd[1])
			"day06":
				if r.day==6:
					set_mode("waiting")
					await plot.six.direct(cmd[1])
			"draw_map":
				set_mode("sketch")
				mini=preload("res://state/sketch.gd").new()
				add_child(mini)
				mini.finished.connect(_sewn,CONNECT_ONE_SHOT)
				mini.begin(r.day==6 and r.place=="grave")
				return
			"sew":
				set_mode("sewing")
				mini=preload("res://state/sewing.gd").new()
				add_child(mini)
				mini.finished.connect(_sewn,CONNECT_ONE_SHOT)
				mini.begin(cmd[1])
				return
			"day07":
				if r.day==7 and r.place=="station":
					set_mode("acting")
					await stage.get_node("Day07").play(cmd[1])
			"day09":
				if r.day==9 and r.place in ["flat","square"]:
					set_mode("waiting")
					await stage.direct_home(self,cmd[1])
					input_block=.16
			"end":
				finale()
				return
	set_mode("walk")
	refresh()

func _choose(i):
	if mode!="choose": return
	set_mode("acting")
	ui.clear_panel()
	var cb=choice
	choice=null
	choice_limit=-1
	cb.call(i)
	advance()

func refresh():
	actions.clear()
	target=""
	goal=""
	plot.options()
	if is_instance_valid(field) and field.grabbed:
		goal="스페이스바로 밀치기"
	player.speed_scale=health.multiplier()
	if fourth:player.speed_scale*=fourth.limit_speed()
	current=player.nearest(pts,actions.keys())
	if fourth and not fourth.can_interact(current):current=""
	if r.day==5 and not fifth.in_reach(current): current=""
	if r.day==6 and r.place in ["cabin","school","grave"]:
		plot.six.limit_reach()

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F11:
				var win=get_window()
				win.mode=Window.MODE_WINDOWED if win.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
				return
			KEY_M:
				muted=not muted
				AudioServer.set_bus_mute(0,muted)
				ui.toast("소리 꺼짐" if muted else "소리 켜짐")
				return
		if input_block>0: return
		if mode=="atlas":
			if event.keycode in [KEY_ESCAPE,KEY_TAB,KEY_E]:advance()
			return
		if mode=="menu":
			if is_instance_valid(scene_ui.about):return
			if event.keycode==KEY_ENTER:
				# A focused menu button receives ui_accept on key release.
				if r.day==9 and get_viewport().gui_get_focus_owner() is Button:return
				if r.has_save(): resume_game()
				else: play_new()
			return
		if bag_menu and event.keycode in [KEY_I,KEY_ESCAPE]:
			choice=null
			queue.clear()
			advance()
			return
		if mode=="journal" and event.keycode in [KEY_ESCAPE,KEY_J]:
			queue.clear()
			advance()
			return
		if mode in ["dialog","journal"] and event.keycode in [KEY_E,KEY_ENTER,KEY_ESCAPE,KEY_SPACE]:
			advance()
			return
		if mode=="choose" and event.keycode==KEY_ESCAPE and paused: unpause(); return
		if mode!="walk": return
		match event.physical_keycode:
			KEY_ESCAPE: pause_screen()
			KEY_E:
				if fail_request or (guard!=null and field.grabbed):return
				refresh()
				if current!="":
					var id=current
					input_block=0.15
					plot.act(id)
					if mode=="walk": refresh()
			KEY_G:
				if r.day==3 and third.carrying() and not fail_request:
					input_block=.15
					third.act("put")
			KEY_TAB: map_screen()
			KEY_J: journal()
			KEY_I: inventory()
			KEY_Q: throw_stone()
			KEY_SPACE:
				if guard!=null: field.shove()
			KEY_H: scene_ui.show_help()
	if event is InputEventMouseButton and event.pressed and mode=="walk":
		if event.button_index==MOUSE_BUTTON_RIGHT: throw_stone()
		if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED: set_mode("walk")

func pause_screen():
	if paused or mode!="walk": return
	paused=true
	sequence([["ask","잠시 쉬기",["돌아가기","조작 방법","이번 구간 다시 시작","제목 화면으로","게임 종료"],func(i):
		paused=false
		if i==1: sequence([["page","조작 방법",scene_ui.CONTROLS]])
		if i==2: call_deferred("restart")
		if i==3: call_deferred("title")
		if i==4: get_tree().quit()
	]])

func unpause():
	paused=false
	queue.clear()
	advance()

func restart():
	if mode=="transition": return
	fail_request=false
	r.restore()
	queue.clear()
	if not r.save_game():ui.toast("저장할 수 없습니다.")
	transition(r.day,r.place,r.step,true)

func map_screen():
	notes.recall()
	if r.day==3:
		ui.toast(goal if goal!="" else "엄마가 바위에서 잠시 쉬고 있다.")
		return
	if fourth:
		fourth.goal_age=0.
		ui.toast("")
		return
	if r.day==5:
		fifth.notes.recall()
		return
	if r.day==6 and r.place in ["cabin","school","grave"]:
		plot.six.reminder()
		return
	if r.day==8 and r.place=="train":
		stage.remind08()
		return
	if in_house or r.place not in ["trail","market","station","flat","square"]:
		ui.toast("여기서는 지도를 펼칠 수 없다.")
		return
	set_mode("atlas")
	ui.toast("")
	memory=preload("res://story/atlas.gd").new()
	memory_layer.add_child(memory)
	memory.chart(r.place,r.day,pts,player.position,player.facing,r.flags)
	sfx("paper")

func journal():
	var pages=[["route"]]
	for idx in range(r.entries.size()-1,-1,-1):
		pages.append(["entry","11월 %d일"%(17+idx) if idx!=3 else "",r.entries[idx]])
	if r.flags.get("notice",false): pages.push_front(["entry","전사 통지서",plot.NOTICE])
	if pages.size()==1: pages.append(["entry","11월 17일"," "])
	sequence(pages)

func pockets():
	var labels=["가족사진"]
	var views=[["look","photo","","형은 사진을 찍어 줄 때마다 셋까지 세겠다고 하고 둘에 찍었다."]]
	if r.day==5: views[0]=["page","가족사진 뒷면","형은 셋까지 센다고 하고 둘에 찍었다."]
	if r.day==6:views[0]=["page","사진 뒷면","엄마와 형과 나.\n형이 돌아오면 셋이 바다에 가기로 했다."]
	if r.day==9 and r.place in ["flat","square"]:
		views[0]=["page","사진 뒷면","형이 돌아오면 셋이서.\n이번에는 바다에서."]
	if r.flags.get("ring",false):
		labels.append("결혼반지")
		views.append(["look","ring","","엄마는 설거지할 때도 이걸 안 뺐다."])
	if r.flags.get("scarf",false):
		labels.append("목도리")
		views.append(["look","scarf","","다 말랐다."])
	if r.flags.get("map",false):
		labels.append("약도")
		views.append(["page","형에게 보낼 약도",plot.six.DIRECTIONS])
	if r.flags.get("ticket",false):
		labels.append("승차권")
		var caption="오늘 밤 여덟 시 반에 떠나는 기차다." if r.day==7 else "창가에 앉았다."
		if r.day==8 and r.place=="train":caption="아까 매표소에서 받은 표다." if r.step==0 else "한쪽에 작은 구멍이 났다."
		views.append(["look","ticket","",caption])
	if r.flags.get("notice",false):
		labels.append("전사 통지서")
		views.append(["page","안나 바우어 님께",plot.NOTICE])
	labels.append("닫기")
	sequence([["ask","안주머니",labels,func(i):
		if i<views.size():sequence([views[i]])
	]])

func inventory():
	bag_menu=true
	var keep=PackedStringArray(["가족사진"])
	for pair in [["ring","결혼반지"],["scarf","목도리"],["map","약도"],["ticket","승차권"],["notice","통지서"]]:
		if r.flags.get(pair[0],false): keep.append(pair[1])
	var cargo="  ·  ".join(r.items) if r.items else "비어 있다."
	if fourth:
		var things=r.items+fourth.catalog()
		if things:cargo="  ·  ".join(things)
		if r.flags.get("d4_matches",false):keep.append("종이에 싼 성냥")
	if r.day==5 and r.flags.get("left",false): cargo="문 아래 두고 왔다."
	elif "장작 묶음" in r.items:cargo+="\n장작이 무거워서 빨리 걷기 힘들다."
	if r.day==3: cargo+=third.cargo()
	var pages=[["page","%s      %d / %d"%["엄마 가방" if r.day>=6 else "배낭",r.used(),r.capacity()],cargo+"\n\n안주머니\n"+"  ·  ".join(keep)+"\n\n"+health.describe()]]
	var available=health.use_options()
	if r.day==9 and r.place=="square" and r.flags.get("returning",false):
		pages[0]=["page","안주머니","  ·  ".join(keep)]
		available=[]
	var labels=[]
	for item in available:labels.append(item+" 쓰기")
	labels.append_array(["안주머니 열기","닫기"])
	pages.append(["ask","짐 살피기",labels,func(i):
		if i<available.size():
			health.consume(available[i])
			ui.toast(health.describe())
		elif i==available.size():pockets()
	])
	sequence(pages)

func throw_stone():
	if guard!=null and throw_cd<=0 and not field.grabbed:
		gesture.prepare(self)
		throw_cd=1.4

func sfx(id):
	if id=="shove" and guard!=null:gesture.repel(self)
	ambience.fx(id)

func hear(lines):
	ambient_lines.append_array(lines)
	ambient_timer=0

func _physics_process(dt):
	if mode!="walk": return
	if field!=null:
		var held=field.grabbed
		field.tick(dt,player.crouched,player.running)
		if not held and field.grabbed:r.flags.hurt=true
		player.locked=field.grabbed

func _process(dt):
	input_block-=dt
	throw_cd-=dt
	if mode=="choose" and choice_limit>0:
		ui.decision_time(choice_limit)
		choice_limit-=dt
		if choice_limit<=0: _choose(-1)
	if not has_started: return
	elapsed+=dt
	if mode!="counting" and not is_instance_valid(grief):_animate(dt)
	if r.day==5: fifth.overlay()
	if mode!="walk": return
	roam_since+=dt
	ambient_timer-=dt
	if ambient_timer<=0 and ambient_lines:
		ui.toast(ambient_lines.pop_front())
		ambient_timer=3.35
	if seconds>0: seconds=maxf(0,seconds-dt)
	refresh()
	if plot.walk(dt): return
	if fail_request or seconds==0:
		var timed_out=seconds==0
		fail_request=false
		seconds=-1
		sequence([["ask","순찰에 붙잡혔다." if not timed_out else "통금 시간이 지났다.",["다시 시작"],func(_i): call_deferred("restart")]])
		return
	var direction=plot.waypoint()
	var threat=field.threat if guard!=null else 0.0
	var prompt=actions.get(current,"")
	if guard!=null and field.grabbed: prompt=""; goal="Space로 밀치고 Shift로 달리기"
	if r.day==5:
		fifth.display(direction,prompt,threat)
		return
	var load_label="%d / %d"%[r.used(),r.capacity()]
	if r.flags.get("left",false):load_label="배낭을 문에 끼워 뒀다"
	elif "장작 묶음" in r.items:load_label+="    무거움"
	notes.in_play=mode=="walk" and not paused
	var hauling=r.day==3 and third.carrying()
	notes.task(goal,"G   바닥에 잠시 내려놓기" if hauling else "")
	if seconds>0:notes.detail="통금까지   %d:%02d     %s" % [int(seconds/60),int(seconds)%60,load_label]
	notes.prompt=prompt
	notes.danger=threat
	if hauling:
		var cam=get_viewport().get_camera_3d()
		notes.hauling=true
		if direction==target:
			# Aim at the free end if the centre of the shelf is behind Emil.
			var spot=stage.rack_light.global_position
			if cam.is_position_in_frustum(spot):
				var dx=cam.unproject_position(spot).x-cam.unproject_position(player.position+Vector3.UP).x
				if absf(dx)<70.:
					spot.x+=.61*signf(cam.global_basis.x.x)*(-1. if dx<0 else 1.)
			notes.place_guide(cam,spot,player.position,.58,.03)
			notes.metres=player.position.distance_to(pts[target])
		else:notes.aim(cam,pts[direction],player.position)
	elif r.day==6 and r.place=="grave" and direction=="grave":
		# Walk to the near side, point to the actual post one pace beyond it.
		notes.place_guide(get_viewport().get_camera_3d(),stage._marker.global_position,player.position,.68,.09)
		notes.metres=player.position.distance_to(pts.grave)
	elif r.day==6 and r.place=="grave" and direction in ["turn","lane","court","bypass"]:
		notes.aim(player.camera,pts[direction],player.position,.22)
	elif pts.has(direction) and goal!="":notes.aim(player.camera,pts[direction],player.position)
	else:notes.metres=0

func _logs(on):
	if is_instance_valid(bundle): bundle.visible=on
	if not on or is_instance_valid(bundle):return
	bundle=Node3D.new()
	hero.add_child(bundle)
	for i in range(5):
		var piece=MeshInstance3D.new()
		var log_mesh=CylinderMesh.new()
		log_mesh.radial_segments=9
		log_mesh.top_radius=0.055
		log_mesh.bottom_radius=0.065
		log_mesh.height=0.58+i*0.027
		var timber=StandardMaterial3D.new()
		timber.albedo_color=Color("704930").lightened(i*0.055)
		log_mesh.material=timber
		piece.mesh=log_mesh
		bundle.add_child(piece)
		piece.position=Vector3(0.0,1.05+(i%2)*0.112,-0.263-0.099*(i/2))
		piece.rotation=Vector3(0.1*i,0,PI*0.5+i*0.015)

func _animate(dt):
	var v=player.velocity.slide(Vector3.UP).length() if mode=="walk" else 0.0
	if r.day==3 and third.control_speed>0.:v=third.control_speed
	if fourth:v=fourth.stride(dt,v)
	if r.day==5 and mode=="fifth" and fifth.stepping:v=fifth.speed
	if r.day==7 and r.place=="station" and mode!="walk":
		v=stage.get_node("Day07").pace
	var pose="idle"
	if r.day==6 and r.place in ["grave","school","cabin"]: v=maxf(v,plot.six.approach_speed)
	if r.day==7 and r.place=="station":v=maxf(v,plot.six.approach_speed)
	if player.crouched: pose="crouch"
	elif v>0.12: pose="run" if player.running else "walk"
	if r.day==8 and r.place=="train" and stage.has_method("cast08") and stage.actor_speed>0:
		v=stage.actor_speed
		pose="walk"
	if forced_pose!="": pose=forced_pose
	if not forced_view: hero.rotation.y=player.facing
	if r.day==9 and r.place in ["flat","square"] and forced_pose=="walk":v=stage.walk_rate
	hero.animate(dt,v,pose)
	if r.day==8 and r.place=="train" and stage.has_method("cast08"):
		stage.cast08(dt)
		return
	for id in npcs:
		var npc=npcs[id]
		var vel=npc.position.distance_to(last_pos[id])/maxf(dt,0.001)
		last_pos[id]=npc.position
		var action="walk" if vel>0.12 else "idle"
		if r.day==7 and r.place=="station":
			action=stage.get_node("Day07").pose(id,action)
		elif id.begins_with("refugee"): action="idle"
		elif id=="anna" and field!=null and field.holding_door: action="reach"
		elif id=="anna" and not fourth and player.crouched: action="crouch"
		elif id=="body": action="dead"
		elif r.day==9 and r.place in ["square","flat"]:
			action=stage.home_pose(self,id,action,dt)
		elif id=="woman": action="sit"
		elif id=="baker" and r.day==3 and third.timber.face_baker:pass
		elif r.day==5 and id in ["post","lookout"]:
			if id=="lookout" and fifth.street.alarm:
				if fifth.street.stop_time>1.5:action="crouch"
				elif fifth.street.stop_time>.63:action="reach"
		elif r.day==5 and id in ["porter","checkpoint","resident","clerk"] and (mode=="fifth" or fifth.loading or fifth.ledger or id in ["porter","checkpoint"]):
			if vel<=.12:action=fifth.pose(id)
		elif id=="clerk" and r.day==6 and r.place=="school" and (plot.six.action=="greet" or plot.six.lowering>0):pass
		elif id=="driver" and r.day==6 and r.place=="station":
			var look=player.global_position-npc.global_position
			npc.rotation.y=lerp_angle(npc.rotation.y,atan2(-look.x,-look.z),minf(1,dt*3.5))
		elif not fourth and id not in ["guard","anna","mother","son"] and player.position.distance_to(npc.position)<3.5:
			var dir=player.position-npc.position
			npc.rotation.y=lerp_angle(npc.rotation.y,atan2(-dir.x,-dir.z),minf(1,dt*3.5))
		if r.day==3: action=third.pose(id,action)
		if r.day==6 and r.place in ["school","grave"]:
			action=plot.six.pose(id,action,dt)
		npc.animate(dt,minf(vel,5.0),action)
	if r.day==3: third.after_pose()
	if fourth:fourth.animate()
	if r.day==5: fifth.contact()
	if r.day==6 and r.place in ["cabin","school","grave"]:
		plot.six.work(dt)
		plot.six.contact()
	if guard!=null and mode=="walk":gesture.update(self,dt)

func line_view():
	stage.next_in_line(cut_cam)
	cut_cam.position=Vector3(-10.83,1.84,4.04)
	cut_cam.look_at(Vector3(-9.45,1.12,6.85))
	cut_cam.fov=38
	cut_cam.make_current()

func _sewn():
	mini.queue_free()
	mini=null
	set_mode("acting")
	advance.call_deferred()

func mourning(beat):
	if beat==0:
		grief=preload("res://art/grief.gd").new()
		stage.add_child(grief)
		grief.begin(self)
	elif beat==5:
		grief.end_scene()
		grief=null
	else: grief.beat(beat)

func finale():
	set_mode("end")
	forced_pose="sit"
	forced_view=true
	player.position=pts.chair
	hero.visible=true
	hero.rotation.y=0
	stage.seated_note(hero)
	cut_cam.position=pts.chair+Vector3(.306,1.59,-.188)
	cut_cam.look_at(pts.chair+Vector3(0,.743,-.294))
	cut_cam.fov=29
	cut_cam.make_current()
	await get_tree().create_timer(1.6).timeout
	var move=create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_method(func(k):
		cut_cam.position=pts.chair+Vector3(.306,1.59,-.188).lerp(Vector3(1.35,1.3,-2.2),k)+Vector3.RIGHT*.65*sin(PI*k)
		cut_cam.look_at(pts.chair+Vector3(0,.743,-.294).lerp(Vector3(0,1.06,0),k))
		cut_cam.fov=29+19*k
	,0.0,1.0,2.6)
	await move.finished
	ui.show_line("제3창구","다음 분.   ……루카스 베르거 씨.", false)
	await get_tree().create_timer(3.0).timeout
	ui.show_line("확성기","국민 여러분.", false)
	await get_tree().create_timer(1.9).timeout
	ui.show_line("확성기","우리는 승리했습니다.", false)
	stage.rise()
	if r.day==9:stage.victory(self)
	else:ambience.cheer()
	await get_tree().create_timer(3.1).timeout
	ui.clear_panel()
	var origin=cut_cam.position
	var fly=create_tween().set_trans(Tween.TRANS_SINE)
	fly.tween_method(func(k):
		cut_cam.position=origin.lerp(Vector3(1,26,20),k)
		cut_cam.look_at((pts.chair+Vector3.UP).lerp(Vector3(0,0,1),k))
	,0.0,1.0,10.0)
	await fly.finished
	await scene_ui.dim(1,2.2)
	await get_tree().create_timer(2.0).timeout
	if r.day==9:stage.fade_square()
	ambience.change("credits",0)
	await scene_ui.credits()
	player.visible=false
	_region("shore",0,{})
	cut_cam.position=Vector3(0,1.65,5)
	cut_cam.look_at(Vector3(0,1.15,-4))
	ambience.change("shore",0)
	if r.day==9:await get_tree().create_timer(1.65).timeout
	await scene_ui.dim(0,2)
	await get_tree().create_timer(6.0).timeout
	if r.day==9:
		forced_pose=""
		forced_view=false
	title()
