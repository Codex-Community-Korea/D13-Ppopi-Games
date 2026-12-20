extends RefCounted

# This director owns only November 21. Persistent state stays in Record.
var g
var r:
	get: return g.r
var f:
	get: return r.flags
var plot:
	get: return g.plot
var touch_weight=0.
var picking=false
var ledger=false
var nod=0.
var cue=[]
var distance_left=0.
var sitting=[]
var settle=0.
var envelope=false
var photo=false
var hand_error={}
var scarf_grip=Vector3(2.42,1.53,3.54)
var stepping=false
var speed=0.
var notes
var old_mask=1
var street=preload("res://core/day05_route.gd").new()
var loading = false
var route = preload("res://encounter/footpath.gd").new()
const Contact=preload("res://continuity/hand_contact.gd")
const CART = Vector3(3.38,0,7.42)
const HALL=Vector3(-.52,0,-3.67)
const DESK=Vector3(1.35,0,1.61)
const AISLE=Vector3(-7.93,0,-3.69)

# Use the November camera position on the legacy controller. Run after
# Emil's update on each physics tick so the spring can still retract freely.
class NovemberView extends Node:
	var body
	var eye=1.19
	var old_priority=0
	func _exit_tree():
		if is_instance_valid(body) and is_instance_valid(body._arm):body._arm.process_physics_priority=old_priority
	func _physics_process(dt):
		var arm=body._arm
		eye=lerpf(eye,.79 if body.crouched else 1.19,1.-exp(-12.*dt))
		arm.position.y=eye
		arm.spring_length=lerpf(arm.get_hit_length(),3.98,1.-exp(-11.*dt))

func _init(game):
	g = game

func save():
	r.checkpoint()
	if not r.save_game(): g.ui.toast("저장할 수 없습니다.")

func enter(place):
	if place=="market":
		for key in ["d5_fork","d5_mill","d5_front"]:f.erase(key)
	if place=="crater":
		f.d4_hook=true
		f.scarf=false
		_keep_matches()
	if place=="cabin" and r.step==10:
		f.d5_return_at_dawn=true
		f.d5_burial="school_back"

func _keep_matches():
	if not f.get("d4_matches",false) or "성냥" in r.items or "성냥" in f.get("cache",[]):return
	if not r.give("성냥"):
		var stored=f.get("cache",[])
		stored.append("성냥")
		f.cache=stored

# Old saves may be before the door, after wedging it, or already in school.
# Keep the original contents and upgrades. Never grant a consumed stove item.
func normalize():
	var old_gate=f.get("open","")!="" or f.get("left",false) or f.get("fetch",false) or f.get("day05_leave",false)
	if r.place=="crater" or (f.get("day05_leave",false) and "stove" not in f.get("tasks",[])):
		_keep_matches()
	f.open=""
	f.left=false
	f.fetch=false
	f.day05_leave=false
	if r.place!="crater" or r.step>=2:f.anna_bag=true
	if r.place=="school":
		if f.get("ring",false):r.step=2
		if r.step>=1:f.anna_registered=true
	if (r.place=="school" and r.step>=2) or (r.place=="cabin" and r.step==10):
		f.anna_registered=true
		f.ring=true
		f.d5_burial="school_back"
		f.d5_return_at_dawn=true
	# In older entries 'scarf' meant Anna was wearing it. On November 21
	# only the completed transfer from the hook counts as carried.
	var packed=r.place=="cabin" and r.step==10 and f.get("scarf",false) and not f.get("d4_hook",true)
	f.scarf=packed
	f.d4_hook=not packed
	if old_gate:g.equipment()
	return r.place=="market" and (old_gate or r.step>0)

func detach():
	if is_instance_valid(notes):
		notes.queue_free()
		notes=null
		g.player.collision_mask=old_mask
	street.notes=null

func populate():
	ledger=false
	var from_gate=normalize()
	picking=false
	envelope=false
	photo=false
	sitting.clear()
	stepping=false
	touch_weight=0.
	cue=[]
	distance_left=0.
	nod=0.
	scarf_grip=Vector3(2.42,1.53,3.54)
	notes=preload("res://core/day05_notes.gd").new()
	g.ui.add_child(notes)
	old_mask=g.player.collision_mask
	g.player.collision_mask|=4
	apply_light()
	route.clear()
	loading = r.place=="crater" and r.step<2
	match r.place:
		"crater":
			if r.step==0:
				camera(Vector3(-4.42,1.6,-14.88),Vector3(-3.54,1.02,-19.75),42)
			if r.step>=2:
				g.player.place_at(Vector3(-3.9,0,-2.87),PI)
				g.stage.get_node("stretcher").position.y=0.
			var axis = Vector3.BACK.rotated(Vector3.UP,.41)
			g.npcs.resident.position = CART - axis*1.81
			g.npcs.resident.rotation.y = PI+.41
			g.spawn("porter","woman",CART+axis*1.81,.41)
			g.pts.resident = g.npcs.resident.position
			var soldier=g.spawn("checkpoint","soldier",Vector3(2.35,0,11.5),.25)
			# Daylight. Keep the prop in his grip, but switch off beam and lens.
			var torch=soldier.get_node_or_null("Torch")
			if torch:
				for child in torch.get_children():child.hide()
				for i in torch.mesh.get_surface_count():
					var lens=torch.get_surface_override_material(i)
					if lens is StandardMaterial3D and lens.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED:
						var dark=lens.duplicate()
						dark.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL
						dark.albedo_color=Color("4f5452")
						dark.emission_enabled=false
						torch.set_surface_override_material(i,dark)
			for id in ["resident","porter","checkpoint"]:
				block_actor(id)
		"cabin":
			camera(Vector3(-1.66,1.65,-.42),Vector3(.7,1.25,2.9),57)
			var pack = g.hero.make_bag("anna")
			g.stage.add_child(pack)
			pack.position = Vector3(2.74,0,3.37)
			pack.rotation.y = PI
		"market":
			street.setup(g,notes,from_gate)
			for id in ["guard","post","lookout"]:block_actor(id)
		"school":
			# The shared factory creates the morning attendant. Remove him before
			# the first visible frame. Day six still uses its own factory unchanged.
			var clerk=g.npcs.get("clerk")
			g.npcs.erase("clerk")
			g.last_pos.erase("clerk")
			g.pts.erase("clerk")
			if is_instance_valid(clerk):clerk.free()
			g.pts.ring=Vector3(-8,0,-4.73)
			if r.step==1:g.player.place_at(Vector3(1.35,0,1.61),.81)
			if r.step>=2:
				g.stage.packet.hide()
				g.player.place_at(Vector3(-7.95,0,-4.31),-1.94)
	if g.player.ARM_LENGTH<3.9:
		var view=NovemberView.new()
		view.body=g.player
		view.process_physics_priority=1
		view.old_priority=g.player._arm.process_physics_priority
		g.player._arm.process_physics_priority=2
		g.stage.add_child(view)
		g.player._pitch=-.166
		g.player._orbit()
		g.player._arm.spring_length=3.98

func block_actor(id):
	var body = StaticBody3D.new()
	body.collision_layer=4
	body.collision_mask=0
	var shape = CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.radius = .31
	shape.shape.height = 1.6
	body.add_child(shape)
	g.stage.add_child(body)
	body.position = g.npcs[id].position + Vector3.UP*.8
	body.name = id+"Block"

func apply_light():
	if r.place=="market":
		g.env.fog_density=.020
		g.env.fog_light_color=Color("52657d")
		g.env.fog_light_energy=.25
		g.env.ambient_light_color=Color("a3c0e4")
		g.env.ambient_light_energy=.53
		g.env.tonemap_exposure=1.11
		g.sun.light_color=Color("abc9f7")
		g.sun.light_energy=.50
		g.sun.rotation_degrees=Vector3(-37,-145,0)
	elif r.place=="crater":
		g.env.fog_density=.012
		g.env.ambient_light_color=Color("b8c3c0")
		g.env.ambient_light_energy=.46
		g.sun.light_color=Color("f6d6a5")
		g.sun.light_energy=.54
		g.sun.rotation_degrees=Vector3(-18,-116,0)

func arrive():
	var place={"crater":"벌목길 비탈","market":"마을 어귀","school":"시장 뒤 학교","cabin":"산속 오두막"}[r.place]
	var hour={"crater":"07:28","market":"20:46","school":"21:02","cabin":"21:41" if r.step==10 else "11:15"}[r.place]
	if r.place=="market" and f.get("d5_front",false):place="제빵소 앞"
	elif r.place=="market" and f.get("d5_mill",false):place="제분소 앞"
	if r.place=="crater" and r.step==0:plot.tell([["fifth","ridge"]])
	if r.place=="cabin":
		plot.tell([["fifth","inside_home"]])
		if r.step==10 and f.scarf:finish_night()
	notes.caption("05","이름",place,"1944. 11. 21    "+hour)

func overlay():
	if not is_instance_valid(notes):return

	notes.in_play=g.mode=="walk"
	notes.words=""
	notes.speak=""
	notes.is_cut=g.mode in ["fifth","latch","waiting"]
	if g.mode=="fifth" and not cue.is_empty():
		notes.speak=cue[0]
		notes.words=cue[1]
	if g.mode=="dialog" and g.ui.kind==g.ui.PanelKind.LINE:
		g.ui.card.hide()
		notes.speak=g.ui.headline
		notes.words=g.ui.prose
		notes.is_cut=true
	if g.mode in ["transition","choose","journal","menu"] or g.ui.kind==g.ui.PanelKind.PAGE:
		notes.film=0.
		notes.is_cut=false

func display(direction,prompt,threat):
	if not is_instance_valid(notes):return
	notes.task(g.goal)
	notes.danger=threat
	notes.remaining=ceili(g.seconds)
	notes.prompt=prompt
	notes.aim(g.player.camera,g.pts[direction],g.player.position)
	if r.place!="trail":notes.metres=distance_left
	if g.target=="body" and notes.metres<2.1:notes.metres=0.
	

func options():
	match r.place:
		"crater":
			match r.step:
				0: plot.goal("body","나무 아래 살피기","쓰러진 나무 옆에서 엄마 찾기")
				1: plot.goal("bag","가시에서 끈 풀기","엄마 가방 챙기기")
				_: plot.goal("resident","엄마 소식 묻기","수레 옆 주민에게 묻기")
		"market":
			plot.goal("corner","제빵사에게 다가가기",street.task())
		"school":
			match r.step:
				0: plot.goal("ledger","명부 읽기","복도 등불 옆 명부 살피기")
				1: plot.goal("ring","엄마 곁에 앉기","2B 교실 칠판 아래로 가기")
				_: plot.goal("exit","오두막으로 돌아가기","엄마 목도리 가지러 가기")
		"cabin":
			if r.step==10:
				plot.goal("hook","목도리를 엄마 가방에 넣기","못에 걸린 목도리 챙기기")
			else:
				plot.extra("cache","짐 정리하기")
				if plot.tasks()>0:
					plot.extra("stove","난로 살피기")
					plot.extra("bed","눈 붙이기")
					if has_food(): plot.extra("table","끼니 챙기기")
					plot.extra("window","집 손보기")
				if not f.get("thread",false): plot.extra("hook","실패에 실 감기")
				plot.goal("exit","밤까지 기다렸다가 출발하기","해가 지면 학교로 떠나기")

func has_food():
	for food in ["감자","식량"]:
		if food in r.items or food in f.get("cache",[]): return true
	return false

func finish_night():
	var shots=[]
	if not f.scarf:shots.append(["fifth","scarf"])
	shots.append_array([["fifth","photo"],"에밀/형한테는 내가 얘기해야 되는데.",
		func():plot.tell([plot.journal("내일 동이 트면 학교 뒷문에서 만나기로 했다.\n엄마는 학교 뒤 공동묘지에 모신다.\n\n목도리는 엄마 가방 맨 위에 넣었다."),plot.go(6,"cabin")])])
	plot.tell(shots)

func act(id):
	match r.place:
		"crater":
			match id:
				"body":
					r.step=1
					plot.tell([["fifth","empty"],"에밀/엄마……?",["fifth","thorns"],"에밀/가방은 저기 있는데.",["fifth","return_view"]])
				"bag":
					plot.tell([["fifth","bag"],["fifth","cart"]])
				"resident":
					plot.tell([["fifth","talk"],"에밀/저기요. 저희 엄마 못 보셨어요?","주민/어디서 마지막으로 봤니?","에밀/저 나무 옆이요. 어젯밤엔 거기 계셨는데…….",
						"주민/쓰러진 나무 옆에 계시던 분? 날 밝자마자 우리가 모셔 갔어.","에밀/어디로요?","주민/시장 뒤 학교야. 가족들이 찾을 수 있게 한곳에 모시고 있어.",
						["fifth","road"],"군인/수레만 지나갑니다. 길 비우세요.",["fifth","return"],"주민/해 지고 빵집으로 와. 제빵사한테 말해 둘게.","주민/학교 복도에 명부가 있어. 거기서 찾아보렴.",["fifth","uphill"],plot.go(5,"trail")])
		"cabin":
			if id=="hook" and r.step==10:
				finish_night()
			elif id=="hook":
				f.thread=true
				g.sfx("paper")
				g.ui.toast("엉킨 실을 풀어 실패에 감았다.")
			elif id=="exit":
				plot.tell([["fifth","leave_bag"],plot.go(5,"market")])
			else: plot.cabin_action(id)
		"market":
			if id=="corner":street.invite()
		"school":
			if id=="ledger" and r.step==0:
				plot.tell([["fifth","ledger"],
					plot.note("11월 21일    수습 명부","벌목길      성명 미상      2B\n벌목길      안나 바우어    2B\n벌목길      성명 미상      2B\n\n유품은 각 자리의 봉투에 넣어 두었습니다.\n유가족은 내일 동틀 무렵 학교 뒷문에 모여 주세요.\n학교 뒤 공동묘지에 모실 예정입니다."),
					["fifth","find_room"]])
			elif id=="ring" and r.step==1:
				plot.tell([["fifth","nod"],["fifth","lift_ring"],["look","ring","","엄마의 결혼반지다."],
					["fifth","pocket"],"에밀/엄마, 목도리 가져올게. 아침에 다시 올게.",
					func():
						r.step=2
						f.ring=true
						f.d5_burial="school_back"
						f.d5_return_at_dawn=true
						release_view()
						save()
				])
			elif id=="exit" and r.step>=2:
				plot.tell([["fifth","homeward"],plot.go(5,"cabin",10)])

func walk(dt):
	var pos=g.player.position
	if r.place=="crater" and r.step==0 and (pos.distance_to(g.pts.body)<2.15 or pos.z>.48):
		act("body")
		return true
	if r.place=="school" and r.step==0 and (pos.z<-.58 or pos.distance_to(DESK)<.26):
		act("ledger")
		return true
	if r.place!="market" or g.field.grabbed or g.fail_request:return false
	return street.walk(dt)

func waypoint():
	var pos=Vector3(g.player.position.x,0,g.player.position.z)
	var dest=g.pts[g.target]
	var extra=0.
	if r.place=="market":
		dest=street.destination()
		extra=street.beyond(dest)
	elif r.place=="crater":
		if g.target=="body":
			var ridge=Vector3(-3.76,0,-14.18)
			var bend=Vector3(-2,0,-6.95)
			if pos.z< -14.65:
				extra=ridge.distance_to(bend)+bend.distance_to(dest)
				dest=ridge
			elif pos.z< -7.46:
				extra=bend.distance_to(dest)
				dest=bend
		elif g.target=="bag":dest=Vector3(-4.42,0,-2.84)
		elif g.target=="resident":dest+=Vector3(-.7,0,-.48)
	elif r.place=="school":
		if g.target=="ledger":dest=DESK
		elif g.target=="ring":
			if pos.x> -1.68 and pos.z> -3.04:
				extra=HALL.distance_to(AISLE)+AISLE.distance_to(dest)
				dest=HALL
			elif pos.x> -7.16:
				extra=AISLE.distance_to(dest)
				dest=AISLE
		elif g.target=="exit" and pos.x< -1.22:
			extra=HALL.distance_to(dest)
			dest=HALL
	distance_left=pos.distance_to(dest)+extra
	if g.current==g.target:return g.target
	var next=route.waypoint(g.get_world_3d().direct_space_state,pos,dest,g.get_process_delta_time())
	if next.distance_to(pos)<.1 or next==g.pts[g.target]:return g.target
	if next!=dest:distance_left=pos.distance_to(next)+next.distance_to(dest)+extra
	g.pts.day05_turn=next
	return "day05_turn"

func release_view():
	route.clear()
	g.player.velocity=Vector3.ZERO
	g.player._yaw=g.player.facing
	g.player._orbit()
	g.player.camera.make_current()

func camera(eye,focus,lens=46):
	g.cut_cam.position=eye
	g.cut_cam.fov=lens
	g.cut_cam.look_at(focus)
	g.cut_cam.make_current()

func pause(t):
	await g.get_tree().create_timer(t).timeout

func pose(id):
	if loading and id in ["resident","porter"]: return "reach"
	if id=="checkpoint" and g.cut_cam.current: return "reach"
	return "idle"

func turn(who,yaw):
	var hero=who==g.player
	var start=who.facing if hero else who.rotation.y
	var duration=absf(angle_difference(start,yaw))/4.35
	if duration<.025:return
	var time=0.
	while time<duration:
		await g.get_tree().process_frame
		time+=g.get_process_delta_time()
		var next=lerp_angle(start,yaw,smoothstep(0.,duration,time))
		if hero:who.facing=next
		else:who.rotation.y=next

func approach(mark,yaw=0.,who=null):
	if who==null:who=g.player
	var origin=who.position
	var distance=origin.distance_to(mark)
	var delta=mark-origin
	if distance>.06:
		await turn(who,atan2(-delta.x,-delta.z))
		var rate=1.78 if who==g.player else 1.55
		var duration=distance/rate+.2
		var ramp=minf(.2,duration*.45)
		var time=0.
		stepping=who==g.player
		while time<duration:
			await g.get_tree().process_frame
			var dt=g.get_process_delta_time()
			time=minf(time+dt,duration)
			var travel=time-.5*ramp
			if time<ramp:travel=time*time/(2.*ramp)
			elif time>duration-ramp:travel=duration-ramp-pow(duration-time,2.)/(2.*ramp)
			var next=origin.lerp(mark,travel/(duration-ramp))
			speed=who.position.distance_to(next)/maxf(.001,dt)
			who.position=next
			if who==g.npcs.get("lookout"):g.stage.get_node("lookoutBlock").position=next+Vector3.UP*.8
		stepping=false
	await turn(who,yaw)

func weight(amount,duration):
	var motion=g.create_tween().set_trans(Tween.TRANS_SINE)
	motion.tween_property(self,"touch_weight",amount,duration)
	await motion.finished

func joints():
	var a=g.hero
	return [a.pelvis,a.torso,a.head,a.hip[0],a.hip[1],a.leg[0],a.leg[1],a.boot[0],a.boot[1],a.upper[0],a.upper[1],a.lower[0],a.lower[1],a.hands[0],a.hands[1]]


func film(beat):
	g.player.running=false
	g.player.velocity=Vector3.ZERO
	if g.player.crouched:
		g.player.want_low=false
		g.player._set_posture(false)
	match beat:
		"ridge":
			await approach(Vector3(-3.75,0,-18.23),PI)
			release_view()
		"uphill":
			camera(Vector3(-3.2,1.74,7.2),Vector3(.74,1.1,3.6),51)
			var start=g.player.position
			await turn(g.player,0.)
			await approach(start+Vector3.FORWARD*1.76)
			return
		"threshold":
			# The intermediate stretch lies beyond the playable section of trail.
			# Continue up the same centre line after the cut, facing the same door.
			await g.scene_ui.dim(1.,.34)
			g.player.place_at(g.stage.track(5.4),0.)
			g.hero.rotation.y=0.
			var home=g.pts.cabin_origin
			camera(home+Vector3(-3.91,2.01,7.76),home+Vector3(0,1.32,1.64),51)
			g.ambience.fx("step",-19,.96)
			await g.scene_ui.dim(0.,.35)
			await approach(g.stage.track(1.11),0.)
			await g.scene_ui.dim(1.,.27)
			g.sfx("door")
			return
		"inside_home":
			await approach(Vector3(0,0,1.32),-2.31 if r.step==10 else PI/2)
			release_view()
		"empty":
			var delta=g.pts.body-g.player.position
			await turn(g.player,atan2(-delta.x,-delta.z))
			camera(Vector3(.96,1.85,-2.58),g.pts.body+Vector3.UP*.32,52)
			await pause(.85)
			return
		"thorns":
			var delta=g.pts.bag-g.player.position
			await turn(g.player,atan2(-delta.x,-delta.z))
			camera(Vector3(-2.83,1.05,-2.03),g.pts.bag+Vector3.UP*.31,38)
			await pause(.56)
			return
		"return_view":
			g.player._yaw=g.player.facing
			g.player._orbit()
		"bag":
			await approach(Vector3(-4.53,0,-2.82),PI/2)
			g.forced_pose="crouch"
			camera(Vector3(-5.96,.89,-1.79),g.bag.position+Vector3.UP*.28)
			picking=true
			var take=g.create_tween()
			take.tween_property(self,"touch_weight",1.,.65)
			await take.finished
			g.sfx("paper")
			var lift=g.create_tween()
			lift.tween_property(g.bag,"position",g.bag.position+Vector3(.2,.32,0),.38)
			await lift.finished
			picking=false
			touch_weight=0.
			g.bag.queue_free()
			g.forced_pose=""
			f.anna_bag=true
			r.step=2
			g.equipment()
		"cart":
			camera(Vector3(-.95,2.05,9.5),CART+Vector3.UP*1.15,53)
			var stretcher=g.stage.get_node("stretcher")
			loading=true
			await pause(.56)
			var lower=g.create_tween()
			lower.set_trans(Tween.TRANS_SINE)
			lower.tween_property(stretcher,"position",Vector3.ZERO,.82)
			await lower.finished
			g.sfx("gravel")
			await pause(.32)
			loading=false
			await pause(.52)
			save()
		"talk":
			var delta=g.npcs.resident.position-g.player.position
			await turn(g.player,atan2(-delta.x,-delta.z))
			camera(CART+Vector3(-3.23,1.65,-.58),g.npcs.resident.position+Vector3(-.36,1.31,-.38),48)
			await pause(.36)
			return
		"road":
			camera(Vector3(.1,1.7,8.45),Vector3(2.4,1.25,11.7))
			await pause(.35)
			return
		"return":
			camera(CART+Vector3(-3.23,1.65,-.58),g.npcs.resident.position+Vector3(-.36,1.31,-.38),48)
			var delta=g.player.position-g.npcs.resident.position
			await turn(g.npcs.resident,atan2(-delta.x,-delta.z))
			await pause(.2)
			return
		"welcome":
			var baker=g.npcs.lookout
			var meet=Vector3(8.77,0,-52.68)
			camera(Vector3(11.06,1.6,-51.93),Vector3(9.31,1.24,-53.28),48)
			var between=baker.position-meet
			await approach(meet,atan2(-between.x,-between.z))
			await turn(baker,atan2(between.x,between.z))
			cue=["제빵사","에밀아. 기다리고 있었어."]
			await pause(1.68)
			var tilt=g.create_tween().set_trans(Tween.TRANS_SINE)
			tilt.tween_property(self,"nod",.29,.33)
			tilt.tween_property(self,"nod",.09,.34)
			cue=[]
			await tilt.finished
			cue=["제빵사","학교까지 같이 가자."]
			camera(Vector3(10.85,1.69,-50.84),Vector3(9.08,1.26,-54.27),51)
			await turn(baker,.43)
			await approach(Vector3(9.05,0,-55.89),0.,baker)
			cue=[]
			nod=0.
			# Keep a stride between them across the open threshold.
			var escort=g.create_tween()
			escort.tween_method(func(at):
				baker.position=at
				g.stage.get_node("lookoutBlock").position=at+Vector3.UP*.8,
				baker.position,Vector3(9.05,0,-59.58),2.32).set_trans(Tween.TRANS_SINE)
			await approach(Vector3(9.03,0,-56.42),0.)
			return
		"ledger":
			# Approach from the corridor or around the desk if the player passed it.
			camera(Vector3(-1.65,1.78,2.85),Vector3(1.11,1.,.58),53)
			if g.player.position.z<1.43:
				if g.player.position.x>.2:
					await approach(Vector3(.08,0,g.player.position.z),PI)
				await approach(Vector3(.08,0,1.63),-PI/2)
			await approach(DESK,0.)
			ledger=true
			var look=g.create_tween().set_trans(Tween.TRANS_SINE)
			look.tween_property(self,"nod",.34,.42)
			await look.finished
			await pause(.41)
			camera(Vector3(1.35,1.39,.65),Vector3(1.35,.89,.42),35)
			await pause(1.24)
			return
		"find_room":
			f.anna_registered=true
			r.step=1
			ledger=false
			nod=0.
			camera(Vector3(.12,1.54,.28),Vector3(-2.29,1.92,-2.47),42)
			await turn(g.player,.58)
			await pause(.58)
			release_view()
			save()
		"nod":
			await approach(Vector3(-7.95,0,-4.31))
			camera(Vector3(-9.61,1.49,-3.43),Vector3(-7.92,.67,-4.61),46)
			g.forced_pose="crouch"
			await pause(.65)
			var tilt=g.create_tween()
			tilt.tween_property(self,"nod",.37,.36)
			tilt.tween_property(self,"nod",.18,.41)
			await tilt.finished
			g.sfx("breath")
			await pause(.65)
			return
		"lift_ring":
			camera(Vector3(-7.1,.89,-4.32),Vector3(-7.76,.48,-4.71),35)
			envelope=true
			await weight(1.,.62)
			g.sfx("paper")
			var lift=g.create_tween().set_trans(Tween.TRANS_SINE)
			lift.tween_property(g.stage.packet,"position",Vector3(-7.74,.63,-4.76),.63)
			await lift.finished
			await pause(.45)
			return
		"pocket":
			camera(Vector3(-6.96,1.18,-4.19),Vector3(-7.95,.84,-4.48),49)
			nod=0.
			g.forced_pose=""
			var put=g.create_tween().set_trans(Tween.TRANS_SINE)
			put.tween_property(g.stage.packet,"position",Vector3(-7.78,1.04,-4.69),.33).set_ease(Tween.EASE_OUT)
			put.tween_property(g.stage.packet,"position",Vector3(-7.92,1.01,-4.46),.47)
			await put.finished
			g.sfx("paper")
			g.stage.packet.hide()
			await weight(0.,.32)
			envelope=false
			await turn(g.player,-2.57)
			camera(Vector3(-6.41,1.56,-2.16),Vector3(-7.92,1.12,-4.66),48)
			return
		"homeward":
			camera(Vector3(1.47,1.81,5.12),Vector3(0,1.12,9.31),47)
			await approach(Vector3(0,0,9.08),PI)
			await g.scene_ui.dim(1.,.32)
			g.sfx("door")
			return
		"leave_bag":
			camera(Vector3(1.29,1.24,1.82),Vector3(2.58,.96,3.4),55)
			await pause(.62)
			await g.scene_ui.dim(1.,.34)
			g.sfx("door")
			return
		"scarf":
			await approach(Vector3(2.58,0,2.99),PI)
			camera(Vector3(1.49,1.46,2.29),Vector3(2.42,1.43,3.5))
			g.forced_pose="reach"
			await weight(1.,.56)
			await pause(.14)
			g.sfx("paper")
			var pull=g.create_tween().set_trans(Tween.TRANS_SINE)
			pull.tween_method(fold_scarf,0.,1.,.39)
			await pull.finished
			camera(Vector3(.9,1.13,2.05),Vector3(2.61,.81,3.24),51)
			var fold=g.create_tween().set_trans(Tween.TRANS_SINE)
			fold.tween_method(fold_scarf,1.,2.,1.15)
			await fold.finished
			g.stage.get_node("scarf").hide()
			f.scarf=true
			f.d4_hook=false
			g.sfx("paper")
			await weight(0.,.36)
			g.forced_pose=""
			await pause(.57)
		"photo":
			camera(Vector3(-.1,2.14,-1.64),Vector3(.5,1.,1.6),60)
			await approach(Vector3(-1.85,0,-.09),PI/2)
			camera(Vector3(-.95,1.68,2.99),Vector3(-2.78,.91,1.22),47)
			await approach(Vector3(-2.68,0,-.09),PI)
			await approach(Vector3(-2.68,0,.59),PI/2)
			for bone in joints():sitting.append(bone.transform)
			settle=0.
			g.forced_pose="sit"
			var sit=g.create_tween().set_trans(Tween.TRANS_SINE)
			sit.tween_property(self,"settle",1.,.99)
			sit.parallel().tween_property(g.player,"position",Vector3(-2.32,0,.59),.99)
			await sit.finished
			sitting.clear()
			await pause(.56)
			camera(Vector3(-3.45,1.76,-.34),Vector3(-2.86,.92,.77),44)
			photo=true
			g.stage.get_node("keepsake").show()
			await weight(1.,.57)
			g.sfx("paper")
			f.photo=true
			var printout=g.stage.get_node("keepsake")
			var slide=g.create_tween().set_trans(Tween.TRANS_SINE)
			slide.tween_property(printout,"position",Vector3(.012,0.,-.21),.63)
			await slide.finished
			await weight(0.,.38)
			photo=false
			await pause(.98)
			camera(Vector3(-.95,1.68,2.99),Vector3(-2.78,.91,1.22),47)
			return
	g.player.camera.make_current()

func fold_scarf(t):
	var scarf=g.stage.get_node("scarf")
	var origin=Vector3(2.42,1.53,3.54)
	var lift=origin+Vector3(0,.09,-.19)
	if t<=1.:
		scarf_grip=origin.lerp(lift,t)
	else:
		var drop=t-1.
		scarf_grip=lift.lerp(Vector3(2.68,.325,3.37),drop)
		scarf.scale.y=lerpf(1.,.12,drop)
		if drop>.43:g.forced_pose="crouch"
	scarf.position=scarf_grip-origin*scarf.scale

func in_reach(id):
	if id=="": return false
	var pos=g.player.position
	var distance=pos.distance_to(g.pts[id])
	match id:
		"corner": return false
		"ledger": return pos.z>=1.41 and distance<2.13
		"hook": return distance<1.49 and pos.x<2.96
		"ring": return distance<1.28
		"bag": return pos.x> -5.4 and distance<1.47
		"resident": return distance<1.47
	return true

# November's direction.gd uses two links and a measured palm. Apply the
# same construction temporarily after animation on the nine-day cast.
func rotate_joint(joint,world_turn):
	# Change only local rotation. Reassigning a global basis on every
	# contact can compound numerical scale drift during long holds.
	var parent=joint.get_parent().global_basis.get_rotation_quaternion()
	joint.quaternion=(parent.inverse()*world_turn*parent*joint.quaternion).normalized()

func aim(link,tip,mark,weight):
	var a=link.global_position.direction_to(tip.global_position)
	var b=link.global_position.direction_to(mark)
	var rot=Quaternion.IDENTITY.slerp(Quaternion(a,b),weight)
	rotate_joint(link,rot)

func reach(actor,side,mark,normal,weight,tip=.107):
	var arm=actor.upper[side]
	var elbow=actor.lower[side]
	var hand=actor.hands[side]
	var shoulder=arm.global_position
	var upper=shoulder.distance_to(elbow.global_position)
	var lower=elbow.global_position.distance_to(hand.global_position)
	var length=hand.global_basis.y.length()*tip
	var wrist=mark-normal*length
	var axis=shoulder.direction_to(wrist)
	var d=clampf(shoulder.distance_to(wrist),.07,upper+lower-.002)
	var along=(upper*upper-lower*lower+d*d)/(2*d)
	var bend=(Vector3.DOWN+actor.global_basis.x*(side-.5)).slide(axis).normalized()
	aim(arm,elbow,shoulder+axis*along+bend*sqrt(maxf(0.,upper*upper-along*along)),weight)
	aim(elbow,hand,shoulder+axis*d,weight)
	var turn=Quaternion(-hand.global_basis.y.normalized(),normal)
	rotate_joint(hand,Quaternion.IDENTITY.slerp(turn,weight))
	return (hand.global_position-hand.global_basis.y*tip).distance_to(mark)


func contact():
	if loading:
		var height=g.stage.get_node("stretcher").position.y
		for id in ["resident","porter"]:
			var worker=g.npcs[id]
			for side in 2:
				var point=worker.to_global(Vector3((side-.5)*1.02,1.195+height,-.41))
				var gap=reach(worker,side,point,worker.upper[side].global_position.direction_to(point),1.)
				hand_error[id]=maxf(gap,hand_error.get(id,0.))
	if not sitting.is_empty():
		var bones=joints()
		for i in bones.size():
			bones[i].transform=sitting[i].interpolate_with(bones[i].transform,settle)
		g.hero.torso.rotation.x-=.24*sin(PI*settle)
		for k in 2:
			var hip=g.hero.hip[k]
			var leg=g.hero.leg[k]
			var height=g.hero.pelvis.position.y-.084
			var slide=(.392-.057*(2*k-1))*settle
			var angles=g.hero._joint(height,slide,.39,.37)
			hip.rotation.x=angles.x
			leg.rotation.x=angles.y
			g.hero.boot[k].rotation.x=-angles.x-angles.y
	if nod>0.: g.hero.head.rotation.x-=nod
	if ledger:g.hero.torso.rotation.x-=.38*nod
	if touch_weight<=0.: return
	if picking:
		var grip=g.bag.to_global(Vector3.UP*.36)
		record_touch("anna",grip,Vector3.LEFT)
	elif envelope:
		var grip=g.stage.packet.global_position+Vector3(.075,.008,.041)
		record_touch("ring",grip,g.hero.upper[1].global_position.direction_to(grip))
	elif photo:
		var grip=g.stage.get_node("keepsake").to_global(Vector3(-3.0,.865,.926))
		# Lift the fingers over the edge both on approach and release.
		var extend=smoothstep(.42,1.,touch_weight)
		grip=Vector3(-2.886,.963,.841).lerp(grip,extend)
		grip.y+=.039*sin(PI*extend)
		g.hero.torso.rotation.x-=.136*touch_weight
		var palm=Basis(Vector3.BACK,-1.47)
		# The pad of the left middle finger rests on the raised print.
		var gap=Contact.reach(g.hero,0,grip,palm,smoothstep(0.,.52,touch_weight),Vector3(.038,-.13,-.006),Vector3(0,-.65,1))
		if touch_weight>.999:hand_error.photo=maxf(gap,hand_error.get("photo",0.))
	elif r.place=="cabin":
		record_touch("scarf",scarf_grip,g.hero.upper[1].global_position.direction_to(scarf_grip))

func record_touch(key,grip,normal,side=1):
	var error=reach(g.hero,side,grip,normal,touch_weight)
	if touch_weight>.999:
		hand_error[key]=maxf(error,hand_error.get(key,0.))
