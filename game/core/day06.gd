extends RefCounted

const Contact=preload("res://continuity/hand_contact.gd")
var apron_parts:Array[Node3D]=[]
var funeral
var ride

# Shared game and record stay alive across all three sets.
const WORDS := ["하나","둘","셋","넷","다섯","여섯","일곱","여덟","아홉","열","열하나."]
const STRIDES := 17
const PACE := 0.70
const BEAT := 0.62
const TREE := Vector3(-0.95, 0, 3.7)
const TURN := 11
const BEND := TREE + Vector3.FORWARD * TURN * PACE
const END := BEND + Vector3.LEFT * (STRIDES-TURN) * PACE
const POST := END + Vector3.FORWARD * PACE
const DIRECTIONS := "학교 뒷문을 지나 큰 나무 옆에서 열한 걸음.\n왼쪽으로 여섯 걸음 더 가면 엄마가 계셔. 모두 열일곱 걸음."

static func on_path(stride:float) -> Vector3:
	return TREE + Vector3.FORWARD*minf(stride,TURN)*PACE + Vector3.LEFT*maxf(0,stride-TURN)*PACE

const BED := Vector3(-8.66, 0, -6.31)
const REACH := {"table":1.42,"ring":1.02,"grave":1.5,"tree":0.95,"truck":1.5}
var old_mask := 1
var action := ""
var contact_error := 0.0
var carrying := false
var offered: Node3D
var approach_speed := 0.0
var blade:Node3D
var digging := 0.0
var lowering := 0.0
var cloth_grip := 0.0
var bier:Node3D
var bearing:=false
var stoop:=0.0
var grip:=0.0
var cloth_tail:Node3D
var cloth_grab:=Vector3.ZERO
var g
var r:
	get: return g.r
var f: Dictionary:
	get: return r.flags
var plot:
	get: return g.plot
var cloth: Node3D
var photo: Sprite3D
var handing := ""
var steps := 0

func save(step: int):
	r.step = step
	r.checkpoint()
	if not r.save_game():
		g.ui.toast("저장할 수 없습니다.")

func populate():
	funeral=null
	ride=null
	apron_parts.clear()
	old_mask = g.player.collision_mask
	approach_speed = 0.0
	blade = null
	carrying=false
	offered=null
	digging = 0.0
	lowering = 0.0
	cloth_grip = 0.0
	bier=null
	bearing=false
	grip=0
	stoop=0
	handing = ""
	action = ""
	steps = 0
	photo = null
	cloth = null
	match r.place:
		"cabin":
			if r.step == 0:
				_table()
				f.anna_bag = true
				f.anna_registered = true
				f.scarf = true
				f.ring = true
		"school":
			_space(g.npcs.clerk)
			_prepare_apron(g.npcs.clerk)
			g.pts.hall = Vector3(-0.4,0,-3.46)
			g.pts.doorway = Vector3(-3.4,0,-3.46)
			g.pts.aisle = Vector3(BED.x,0,-3.46)
			g.pts.ring = BED
			if r.step == 1:
				g.player.place_at(BED,-PI/2)
				f.scarf=false
				_camera(Vector3(-9.33,1.59,-4.81),Vector3(-8.28,0.71,-6.22),44)
			if r.step>0 or f.get("d6_welcome",false):
				lowering=1
				g.npcs.clerk.position=Vector3(-6.48,0,-4.51)
				g.npcs.clerk.rotation.y=0
				g.last_pos.clerk=g.npcs.clerk.position
			bier=g.stage.get_node("AnnaBier")
			_make_scarf()
		"grave":
			g.pts.tree = TREE
			g.pts.turn = BEND
			g.pts.grave = END
			# Grave is the standing point. The post itself is one pace ahead.
			g.pts.lane = Vector3(TREE.x,0,2.75)
			g.pts.court = Vector3(0,0,7.23)
			g.pts.bypass = Vector3(6.82,0,7.18)
			g.pts.truck = Vector3(8.82,0,8.42)
			g.pts.man = Vector3(0.28,0,3.36)
			g.spawn("man","man",g.pts.man,PI/2)
			g.spawn("driver","man",Vector3(9.78,0,8.72),PI/2)
			_space(g.npcs.man)
			_space(g.npcs.driver)
			# Keep the original 0..5 save meanings. 6 and 7 precede boarding.
			if f.get("map",false) and r.step < 4: r.step = 4
			elif f.get("marker",false) and r.step == 0: r.step = 1
			if r.step>0 or f.get("d6_sign",false):
				f.d6_buried=true
			if r.step==0 and f.get("d6_sign",false):
				offered=_pass_prop("sign",false)
				carrying=true
				g.player.place_at(Vector3(-0.86,0,3.46),0)
			elif r.step==0:
				if f.get("d6_buried",false):
					g.player.place_at(Vector3(-0.86,0,4.72),0)
				else:
					_gate_setup()
			if r.step > 0:
				f.marker = true
				g.stage._marker.visible = true
			if r.step >= 4:
				f.map = true
				f.d6_steps = STRIDES
			if r.step == 5:
				f.route = true
				f.d6_driver = true
				if not f.has("prep"): f.prep = []
			match r.step:
				1,3,4: g.player.place_at(END,-PI/2 if r.step != 3 else 0.0)
				2: g.player.place_at(Vector3(-0.92,0,4.7),0)
				5,6: g.player.place_at(g.pts.truck,PI/2)
				7: g.player.place_at(Vector3(5.39,0,7.76),PI)
			ride=preload("res://core/day06_ride.gd").new()
			ride.prepare(self)
			_spade()

func arrive():
	match r.place:
		"cabin":
			g.hear(["1944년 11월 22일   ·   새벽   오두막"])
		"school":
			if r.step==1: _depart_school()
			else:g.hear(["11월 22일   ·   이른 아침   학교 뒷문"])
		"grave":
			g.hear(["11월 22일   ·   아침   학교 뒤 공동묘지" if r.step < 4 else "11월 22일   ·   오후   학교 운동장"])
			if bearing:plot.tell([["day06","gate"]])
			elif r.step in [5,6,7]:plot.tell([["day06","depart"],plot.go(6,"station")])
			elif r.step == 3: draw()
			elif r.step == 4 and not f.get("d6_home",true): home_clue()
		"station":
			plot.tell([["day06","mill"],plot.journal("오늘 밤은 제분소에서 잔다. 내일은 역까지 걸어간다.\n\n큰 나무에서 열한 걸음, 왼쪽으로 여섯.\n모두 열일곱 걸음.\n형은 나보다 보폭이 크니까 좀 덜 가야 된다."),plot.go(7,"station")])

func options():
	match r.place:
		"cabin":
			if r.step == 0: plot.goal("table","엄마 가방 열기","식탁에서 엄마 가방 챙기기")
			else: plot.goal("exit","오두막 떠나기","학교 뒷문으로 가기")
			if f.get("cache",[]): plot.extra("cache","통 위의 물건 챙기기")
		"school":
			if r.step == 0: plot.goal("ring","목도리 둘러 드리기","교실 안 엄마 곁으로 가기")
			else: plot.goal("exit","함께 나가기","엄마를 모시고 뒷문으로 가기")
		"grave":
			match r.step:
				0: plot.goal("grave","팻말 세우기","안쪽 왼편에서 엄마 팻말 세우기")
				1: plot.goal("man","길 묻기","큰 나무 옆 인부에게 길 묻기")
				2: plot.goal("tree","걸음 세기","큰 나무 오른쪽에 서기")
				3: plot.goal("grave","약도 펼치기","걸음 수 적기")
				4: plot.goal("truck","운전사에게 묻기","뒷문 밖 트럭에서 집에 갈 길 묻기")

# Pick an actual corner for the arrow, but measure the whole remaining path.
# Rebuild from position each tick so walking back and reloading use the same route.
func _path(q:Vector3):
	var to=g.target
	if r.place=="school":
		if to=="ring":
			if q.x>-2.2 and (q.z>-3.25 or q.z< -4.74):return ["hall","doorway","aisle",to]
			if q.x>-3.0:return ["doorway","aisle",to]
			if q.x>BED.x+.16:return ["aisle",to]
		elif to=="exit":
			if q.x< -3.3 and q.z< -3.60:return ["aisle","hall",to]
			if q.x< -.69:return ["hall",to]
	if r.place=="grave":
		if to=="grave":
			if q.z>6.6:return ["gate","tree","turn",to]
			if q.z>3.95:return ["tree","turn",to]
			if q.z>BEND.z+.16 and q.x>TREE.x-.55:return ["turn",to]
		if to in ["man","truck"]:
			var path=[]
			if q.x<TREE.x-.28 and q.z< -2.30:path.append("turn")
			if q.z<2.4:path.append("lane")
			if to=="truck":
				if q.z<5.6:path.append("gate")
				if q.z<7.0 and q.x<1.8:path.append("court")
				if q.x<6.52:path.append("bypass")
			path.append(to)
			return path
	return [to]

func waypoint():
	var q:Vector3=g.player.position
	var path:Array=_path(q)
	if r.place=="grave" and path[0]=="grave":
		g.goal="표시된 자리에 엄마 팻말 세우기" if r.step==0 else "약도 펼치기"
	if path.size()>1 and g.mode=="walk" and not g.paused:
		var metres:=0.0
		for point in path:
			var next:Vector3=g.pts[point]
			metres+=q.distance_to(next)
			q=next
		# game._process calls notes.aim after waypoint, resetting the number
		# to the first leg. Keep its projected arrow and supply this day's sum.
		_route_readout.call_deferred(g.stage,g.target,metres)
	return path[0]

func _route_readout(stage,target,metres):
	if not is_instance_valid(g) or not is_instance_valid(stage) or stage!=g.stage:return
	if r.day==6 and g.mode=="walk" and g.target==target and not g.paused:
		g.notes.metres=metres

func walk():
	var q: Vector3 = g.player.position
	if r.place == "school" and r.step == 0 and not f.get("d6_welcome",false) and (q.z < 1.35 or q.x < -2.5):
		f.d6_welcome = true
		plot.tell([["day06","greet"],func():save(0)])
		return true
	if r.place=="cabin" and r.step==0 and q.distance_to(g.pts.table)<1.13:
		act("table")
		return true
	if r.place == "school" and r.step == 0 and q.distance_to(BED)<0.65:
		act("ring")
		return true
	if r.place != "grave": return false
	if r.step == 0 and q.distance_to(g.pts.grave)<0.74:
		act("grave")
		return true
	if r.step == 0 and not f.get("d6_sign",false) and q.z < 5.0:
		f.d6_sign = true
		plot.tell(["인부/에밀이지? 어머니 팻말 여기 있다.",["day06","sign"],func():save(0),"에밀/제가 세우고 올게요."])
		return true
	if r.step == 1 and q.z > 1.7 and absf(q.x)<2.0:
		act("man")
		return true
	if r.step == 2 and q.distance_to(TREE) < 0.68:
		act("tree")
		return true
	if r.step == 4 and (q.distance_to(g.pts.truck) < 1.42 or q.x>8.42 and q.z>6.48 and q.z<9.7):
		act("truck")
		return true
	return false

func act(id):
	if not g.actions.has(id): return
	match id:
		"cache":
			var stock: Array = f.cache.duplicate()
			stock.append("그대로 두기")
			plot.tell([plot.ask("엄마 가방에 넣기",stock,func(i):
				if i < stock.size()-1 and plot.give(stock[i]):
					f.cache.erase(stock[i])
					save(r.step)
			)])
		"table":
			var line = "엄마 가방 하나면 되겠다." if r.items else "생각보다 가볍네."
			plot.tell([["day06","table"],["day06","photo"],"에밀/"+line,func():save(1)])
		"exit":
			if r.place=="school":_depart_school()
			else:plot.tell([plot.go(6,"school")])
		"ring":
			_depart_school(true)
		"grave":
			if r.step == 0:
				plot.tell([["day06","plant"],["day06","rows"]])
			elif r.step == 3: draw()
		"man":
			plot.tell(["에밀/다음에도 저 문으로 들어오면 돼요?","인부/그래. 학교 뒷문은 늘 열어 놔.","에밀/종이 좀 있어요? 형한테 길을 그려 주려고요.",["day06","paper"],"인부/이 연필도 가져가. 저 큰 나무부터 세면 되겠다.",func():save(2)])
		"tree":
			plot.tell([["day06","count"],draw])
		"truck":
			if r.step!=4:return
			plot.tell(["라디오/……휴전 협상이 막바지에 접어들어…….","에밀/전쟁 끝나면 군인들도 바로 집에 와요?","운전사/한꺼번엔 못 오겠지. 누구 기다리니?","에밀/형이요. 형이 먼저 집에 가면 아무도 없는데.","운전사/어제부터 상류 철교로 기차가 다녀. 제분소에서 역까진 걸어가야 해.",func():save(6),["day06","depart"],plot.go(6,"station")])

func draw():
	plot.tell([["draw_map"],func():
		f.map = true
		f.d6_steps = STRIDES
		f.d6_home = false
		save(4)
		home_clue()
	])

func home_clue():
	plot.tell(["에밀/형한테 부치려면…… 부대 주소가 뭐였지?","에밀/엄마가 맨날 썼는데.","에밀/집 앞 우편함에 형 편지가 와 있을지도 몰라.","에밀/엄마, 다녀올게. 다음엔 형이랑 같이 올게.",func():
		f.d6_home = true
		f.d6_bye = true
		save(4)
		light("grave")
		g.hear(["11월 22일   ·   오후   학교 운동장"])
	])


func _make_scarf():
	var scene=g.stage
	var sheet:PackedVector3Array=bier.get_node("AnnaSheet").mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	cloth=Node3D.new()
	bier.add_child(cloth)
	# Fit the wool to the actual surface of the sheet, with short overlapping folds.
	for panel in 3:
		var band=scene._part("Wool"+str(panel),Vector3.ZERO)
		var across:=panel==0
		for i in (13 if across else 11):
			var column:int=2+i if across else (5 if panel==1 else 10)
			var row:float=5.75 if across else 6.1+i*0.37
			var pos:=sheet[floori(row)*17+column].lerp(sheet[ceili(row)*17+column],fposmod(row,1.0))
			var normal:=sheet[floori(row)*17+column+1]-sheet[floori(row)*17+column-1]
			var slope:=sheet[(floori(row)+1)*17+column]-sheet[floori(row)*17+column]
			var tilt:=Vector3(-atan2(slope.y,slope.z),0,atan2(normal.y,normal.x))
			var color:=0xb69164 if not across and i==9 else (0x80362e if i%2 else 0x863a31)
			var size:=Vector3(maxf(0.086,normal.length()*0.68),0.038,0.128) if across else Vector3(0.105,0.035,0.056)
			scene._box(pos+Vector3.UP*(0.025 if across else 0.043),size,color,"cloth",tilt)
			if panel==1 and i==6:cloth_grab=pos+Vector3(-0.05,0.044,0)
		scene._flush()
		band.reparent(cloth,false)
		if panel==1:cloth_tail=band
	cloth.visible=r.place=="grave" or r.step>0

func pose(id,normal,dt:float):
	if id=="driver" and ride and ride.seated:return "sit"
	if funeral and id in ["clerk","bearer"]:
		var crouching:=1.0 if funeral.bend>=.5 else 0.0
		g.npcs[id].duck=clampf(crouching+(funeral.bend-crouching)*exp(minf(14.0*dt,1.0)),0.0,1.0)
		return "crouch" if crouching else "idle"
	if bearing and id in ["bearer","clerk"]:
		# animate() eases duck toward the selected pose. Compensate that single
		# easing step so both shoulders follow the board even at 30 fps.
		var target:=1.0 if stoop>=0.5 else 0.0
		g.npcs[id].duck=clampf(target+(stoop-target)*exp(minf(14.0*dt,1.0)),0.0,1.0)
		return "crouch" if target>0 else normal
	if id == handing: return "reach"
	if id=="man" and digging>0.3: return "crouch"
	if id=="clerk" and (lowering>0.1 or r.step>0):return "crouch"
	return normal

func _pause(seconds:float):
	await g.get_tree().create_timer(seconds).timeout

func _frame(at:Vector3, yaw:float, eye:Vector3, focus:Vector3):
	g.ui.toast("")
	if action in ["paper","sign"] and g.player.position.x>0.0:
		await _approach(Vector3(-0.82,0,4.54 if action=="sign" else 2.57))
	await _approach(at)
	await face(yaw)
	g.player.place_at(at,yaw)
	g.hero.rotation.y = yaw
	g.cut_cam.fov = 44
	g.cut_cam.position = eye
	g.cut_cam.look_at(focus)
	g.cut_cam.make_current()
	await _pause(0.18)

func _return():
	action = ""
	g.forced_pose = ""
	handing = ""
	g.ui.clear_panel()
	g.player.camera.make_current()

func direct(beat):
	action = beat
	match beat:
		"greet":await _guide()
		"escort":await _escort()
		"gate":await _burial()
		"mill":await arrival_yard()
		"table":
			await _frame(Vector3(-2.61,0,1.19),PI/2,Vector3(-3.44,1.94,0.5),Vector3(-3.02,0.96,1.05))
			g.forced_pose = "reach"
			await _pause(0.6)
			for item in ["scarf","ring"]:
				var detail=preload("res://story/remembrance.gd").new()
				g.memory_layer.add_child(detail)
				detail.show_item(item)
				g.sfx("paper")
				await _line("에밀","목도리는 꺼내기 쉽게 맨 위에." if item=="scarf" else "엄마 반지는 이쪽에 넣고.",2.32)
				detail.queue_free()
		"photo":
			g.ui.show_line("에밀","형이랑 엄마랑 나. 사진도 같은 주머니에 넣어야지.",false)
			var tuck = g.create_tween()
			tuck.tween_interval(0.72)
			tuck.tween_property(photo,"position",Vector3(-2.87,1.0,1.02),0.48)
			tuck.tween_property(photo,"position",Vector3(-2.76,0.95,1.06),0.4)
			await tuck.finished
			photo.hide()
			g.sfx("paper")
			await _pause(0.9)
			_return()
		"sign","paper":
			await _frame(Vector3(-0.86,0,3.46),-PI/2,Vector3(-0.74,1.33,5.92),Vector3(-0.22,1.04,3.44))
			handing = "man"
			offered = _pass_prop(beat)
			g.forced_pose = "reach"
			await _pause(0.52)
			if beat=="paper": g.sfx("paper")
			g.ui.show_line("인부","안나 바우어. 맞지?" if beat=="sign" else "여기. 종이가 좀 구겨졌어.",false)
			await _pause(1.65)
			if beat=="sign":
				carrying=true
			else:offered.queue_free()
			g.forced_pose=""
			handing=""
			await _pause(0.36)
			_return()
		"wrap":
			await _frame(BED,-PI/2,Vector3(-9.33,1.59,-4.81),Vector3(-8.28,0.71,-6.22))
			g.forced_pose = "crouch"
			await _pause(0.49)
			cloth.position += Vector3(-0.16,0.14,-0.03)
			cloth_tail.position.z=-0.10
			cloth.show()
			cloth_grip=1.0
			var lower=g.create_tween()
			lower.tween_property(cloth,"position",Vector3.ZERO,0.94).set_trans(Tween.TRANS_SINE)
			await lower.finished
			await _line("에밀","엄마, 이쪽이 짧네.",1.9)
			var even=g.create_tween()
			even.tween_property(cloth_tail,"position:z",0.0,0.83).set_trans(Tween.TRANS_SINE)
			await even.finished
			await _pause(0.92)
			var release=g.create_tween()
			release.tween_property(self,"cloth_grip",0.0,0.69)
			await release.finished
			await _line("에밀","……이제 됐다.",1.9)
			await _pause(1.64)
			g.forced_pose=""
			await _pause(0.66)
			f.scarf = false
			save(1)
		"plant":
			await _frame(END+Vector3.FORWARD*0.125,0,END+Vector3(1.94,1.29,.96),g.stage._marker.position+Vector3(0,.86,.28))
			g.forced_pose = "reach"
			if carrying:
				carrying=false
				var reach=g.create_tween()
				reach.tween_property(offered,"position",POST+Vector3.UP*0.22,0.52).set_trans(Tween.TRANS_SINE)
				await reach.finished
				offered.hide()
			else:await _pause(0.38)
			g.stage.place_marker()
			await _pause(0.32)
			g.sfx("gravel")
			f.marker = true
			save(1)
			await _pause(0.65)
			g.forced_pose=""
			await _pause(0.56)
			await _line("에밀","엄마, 나야.",2.15)
			await _pause(1.25)
		"rows":
			g.cut_cam.position = Vector3(-2.7,2.64,0.56)
			g.cut_cam.look_at(Vector3(-4.06,0.82,-5.9))
			g.cut_cam.fov = 54
			g.cut_cam.make_current()
			await _pause(1.25)
			await face(-PI/2)
			await _line("에밀","다 똑같이 생겼네.",1.87)
			await _line("에밀","형이 여길 어떻게 찾지?",2.3)
			g.player.place_at(g.player.position,-PI/2)
			_return()
		"count": await count()
		"depart":
			g.ui.toast("")
			g.player.crouched=false
			if r.step==6:await _line("운전사","저 밀가루 싣는 것 좀 도와줄래? 제분소까지 태워 줄게.",3.43)
			await ride.depart(self)

func count():
	steps = 0
	g.set_mode("waiting")
	await _frame(TREE,0,TREE+Vector3(0.7,1.35,2.44),TREE+Vector3(0,0.7,0))
	g.set_mode("counting")
	g.hero.animate(0,0,"idle")
	for i in STRIDES:
		if i==TURN:
			# Hold the eleventh footfall as he turns, then start a new count.
			g.hero.animate(0,0,"idle")
			var pivot=g.create_tween().set_trans(Tween.TRANS_SINE)
			pivot.tween_property(g.hero,"rotation:y",PI/2,.49)
			await pivot.finished
		var elapsed := 0.0
		while elapsed < BEAT:
			await g.get_tree().process_frame
			var dt: float = minf(g.get_process_delta_time(), BEAT-elapsed)
			elapsed += dt
			var stride: float = i+elapsed/BEAT
			var k := stride/STRIDES
			var at := on_path(stride)
			g.hero.rotation.y = PI/2 if i>=TURN else 0.
			g.player.position = at
			# One half-cycle per contact, independent of frame rate and actor scale.
			g.hero.step = PI*(stride-dt/BEAT)
			g.hero.animate(dt,g.hero.actor_scale*1.33/(2.0*BEAT),"walk")
			var depth := smoothstep(0.12,0.95,k)
			g.cut_cam.position = at+Vector3(0.7+sin(PI*k)*1.13,1.35+depth*1.94,2.44+depth*1.32)
			g.cut_cam.look_at(at+Vector3(-0.48*smoothstep(10,12,stride),0.7,-depth*0.85))
		steps += 1
		g.ambience.fx("step",-18.5,0.91 if steps%2 else 0.86)
		var group_step=i if i<TURN else i-TURN
		var word=WORDS[group_step]+("." if i==STRIDES-1 else "")
		g.ui.show_line("에밀",word,false)
	g.hero.animate(0,0,"idle")
	await _pause(1.15)
	var turn=g.create_tween()
	turn.tween_property(g.hero,"rotation:y",0.0,0.68).set_trans(Tween.TRANS_SINE)
	await turn.finished
	g.player.place_at(END,0)
	save(3)
	_return()


func cleanup():
	g.player.collision_mask = old_mask
	funeral=null
	ride=null

func _space(actor:Node3D):
	var body := StaticBody3D.new()
	body.collision_layer = 4
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.37
	capsule.height = 1.62
	shape.shape = capsule
	shape.position.y = 0.81
	body.add_child(shape)
	actor.add_child(body)
	g.player.collision_mask |= 4

func limit_reach():
	if g.current == "": return
	var reach: float = REACH.get(g.current,1.8)
	if g.player.position.distance_to(g.pts[g.current]) > reach:
		g.current = ""

func light(place:String):
	if place == "cabin":
		g.env.ambient_light_color = Color("a1afc9")
		g.env.ambient_light_energy = 0.43
	elif place=="grave":
		g.env.fog_density=0.009
		g.env.ambient_light_energy=0.51
		g.sun.light_energy=0.48
		if r.step < 4:return
		g.sun.rotation_degrees = Vector3(-22,-68,0)
		g.sun.light_color = Color("ffdcaa")
	elif place == "station":
		g.sun.rotation_degrees = Vector3(-9,-76,0)
		g.sun.light_color = Color("fcb072")
		g.sun.light_energy = 0.42
		g.env.ambient_light_color = Color("9ba2bd")
		g.env.ambient_light_energy = 0.42
		g.env.sky.sky_material.sky_top_color = Color("303957")
		g.env.sky.sky_material.sky_horizon_color = Color("daa184")

func _table():
	var pack = g.hero.make_bag("anna")
	g.stage.add_child(pack)
	pack.position = Vector3(-3.41,0.96,0.27)
	pack.rotation.y = PI/2
	# Crop the in-game keepsake to a small print lying on the actual table.
	var surface := SubViewport.new()
	surface.size = Vector2i(1280,720)
	surface.disable_3d = true
	surface.render_target_update_mode = SubViewport.UPDATE_ONCE
	g.stage.add_child(surface)
	var paper = preload("res://story/remembrance.gd").new()
	surface.add_child(paper)
	paper.item = "photo"
	photo = Sprite3D.new()
	g.stage.add_child(photo)
	photo.texture = surface.get_texture()
	photo.region_enabled = true
	photo.region_rect = Rect2(335,66,610,386)
	photo.pixel_size = 0.00039
	photo.position = Vector3(-3.10,0.89,1.02)
	photo.rotation = Vector3(-PI/2,PI/2,0)

func _pass_prop(beat:String,animate:=true) -> Node3D:
	var scene = g.stage
	var prop: Node3D
	if beat == "sign":
		prop = scene._marker.duplicate()
		scene.add_child(prop)
		prop.position = Vector3(0,0.19,3.48)
		prop.show()
	else:
		prop = scene._part("PaperAndPencil",Vector3(0,1.03,3.5))
		scene._box(Vector3.ZERO,Vector3(0.24,0.015,0.17),0xead7b1,"cloth")
		scene._box(Vector3(0,0.015,0),Vector3(0.14,0.011,0.012),0x7d4a31)
		scene._flush()
	if not animate:return prop
	var pass_item = g.create_tween()
	pass_item.tween_property(prop,"position:x",-0.4,0.57).set_trans(Tween.TRANS_SINE)
	return prop

func reminder():
	var where = {"cabin":"새벽   오두막","school":"이른 아침   학교","grave":"아침   학교 뒤 공동묘지" if r.step < 4 else "오후   학교 운동장"}
	g.ui.toast("11월 22일   ·   "+where[r.place]+"   ·   "+g.goal)


# Apply contact after the existing idle/walk pose. Keep bone lengths intact.
func contact():
	if carrying:
		offered.position=g.hero.to_global(Vector3(0.22,0.16,-0.39))
		offered.rotation.y=g.hero.global_rotation.y
		_touch(g.hero,1,offered.position+Vector3.UP*0.79,1)
		return
	if g.forced_pose == "": return
	var weight: float = g.hero.arm_weight
	match action:
		"photo","table":
			if is_instance_valid(photo) and photo.visible:
				_touch(g.hero,1,photo.global_position+Vector3(0.085,0,0.02),weight)
		"sign","paper":
			if is_instance_valid(offered):
				var point := offered.position + (Vector3(0,0.76,0) if action=="sign" else Vector3.ZERO)
				_touch(g.npcs.man,1,point+Vector3(0.08,0.09,0),weight)
				_touch(g.hero,1,point+Vector3(-0.08,0,0),weight)
		"wrap":
			if cloth.visible and cloth_grip>0:
				_touch(g.hero,0,cloth_tail.to_global(cloth_grab),cloth_grip)
		"plant":
			var marker: Vector3 = offered.position if is_instance_valid(offered) and offered.visible else g.stage._marker.position
			_touch(g.hero,1,marker+Vector3(0.11,0.94,0.075),weight)

# The rig scale belongs to the actor root. A global basis write feeds any
# rounding/shear back into the next pose because animate() only resets angles.
func _align(link:Node3D, before:Vector3, after:Vector3, weight:float):
	if before.is_zero_approx() or after.is_zero_approx() or weight<=0:return
	var parent:Basis=link.get_parent_node_3d().global_basis.orthonormalized()
	var start:Vector3=(parent.transposed()*before).normalized()
	var end:Vector3=(parent.transposed()*after).normalized()
	var turn:=Quaternion.IDENTITY.slerp(Quaternion(start,end),clampf(weight,0,1))
	link.basis=Basis((turn*link.quaternion).normalized())

func _turn(link,child,target:Vector3,weight:float):
	_align(link,child.global_position-link.global_position,target-link.global_position,weight)

func _touch(actor,index:int,target:Vector3,weight:float):
	var arm = actor.upper[index]
	var elbow = actor.lower[index]
	var hand = actor.hands[index]
	var origin: Vector3 = arm.global_position
	var a: float = origin.distance_to(elbow.global_position)
	var b: float = elbow.global_position.distance_to(hand.global_position)
	var palm: float = hand.global_basis.y.length()*0.107
	var dir := origin.direction_to(target)
	if dir.is_zero_approx() or a+b<0.073:return
	var dist := clampf(origin.distance_to(target)-palm,0.07,a+b-0.002)
	var offset := (a*a-b*b+dist*dist)/(2*dist)
	var bend: Vector3 = (Vector3.DOWN+actor.global_basis.x*0.57*(2*index-1)).slide(dir).normalized()
	if bearing:
		bend=(actor.global_basis.z+actor.global_basis.x*0.26*(2*index-1)).slide(dir).normalized()
	_turn(arm,elbow,origin+dir*offset+bend*sqrt(maxf(0,a*a-offset*offset)),weight)
	_turn(elbow,hand,origin+dir*dist,weight)
	_align(hand,-hand.global_basis.y,dir,weight)
	if actor==g.hero:contact_error = (hand.global_position-hand.global_basis.y*0.107).distance_to(target)


func _line(speaker:String,words:String,duration:float):
	g.ui.show_line(speaker,words,false)
	await _pause(duration)
	g.ui.clear_panel()

func face(yaw:float):
	var angle:float=g.player.facing
	var final:float=angle+angle_difference(angle,yaw)
	if absf(final-angle)<0.03:return
	var turn=g.create_tween()
	turn.tween_property(g.player,"facing",final,0.16+0.11*absf(final-angle)).set_trans(Tween.TRANS_SINE)
	await turn.finished

func _approach(mark:Vector3):
	var start:Vector3=g.player.position
	var flat:=Vector3(mark.x,start.y,mark.z)
	var delta:=flat-start
	if delta.length()<0.045:return
	await face(atan2(-delta.x,-delta.z))
	var duration:=maxf(0.23,delta.length()/1.43)
	var t:=0.0
	var next_step:=0.53
	while t<duration:
		await g.get_tree().process_frame
		var dt:float=g.get_process_delta_time()
		t=minf(t+dt,duration)
		var u:=t/duration
		var point:=start.lerp(flat,0.58*u+0.42*smoothstep(0,1,u))
		approach_speed=point.distance_to(g.player.position)/maxf(0.001,dt)
		g.player.position=point
		if start.distance_to(point)>=next_step:
			next_step+=0.7
			g.ambience.fx("step",-23,0.91)
	approach_speed=0.0

func _spade():
	var scene=g.stage
	blade=scene._part("Spade",Vector3(0.76,0.04,2.91))
	scene._box(Vector3(0,0.126,0),Vector3(0.21,0.25,0.035),0x4c5051,"steel")
	scene._stem(Vector3(0,0.2,0),Vector3(0,1.23,0),0.044,0x785034,"tube","wood")
	scene._box(Vector3(0,1.23,0),Vector3(0.24,0.056,0.057),0x71503c)
	scene._flush()

func work(dt:float):
	if ride:ride.pose(self)
	if funeral:
		funeral.pose(self)
		return
	if bearing:
		_bearers()
		return
	if r.place=="school":
		if r.step>0 or lowering>0:
			var clerk=g.npcs.clerk
			var at:=Vector3(-6.37,0.32,-5.10)
			if clerk.kind=="baker":
				_drape(clerk)
				Contact.aim(clerk,1,at,Vector3(0,-1,-0.35),clerk.duck,"tip")
			else:_touch(clerk,1,at,clerk.duck)
		return
	if not is_instance_valid(blade):return
	var active:bool=g.player.position.distance_to(g.pts.man)>3.15 and handing==""
	digging=move_toward(digging,1.0 if active else 0.0,dt*2.6)
	var worker=g.npcs.man
	var cycle:=sin(float(g.elapsed)*2.45)
	var lift:=0.5+0.5*cycle
	var direction:Vector3=blade.position-worker.position
	var yaw:=atan2(-direction.x,-direction.z)
	if digging>0:
		worker.rotation.y=lerp_angle(worker.rotation.y,yaw,minf(1,dt*5.5*digging))
	blade.rotation=Vector3(0.09+digging*(0.14+0.12*lift),yaw,0.0)
	blade.position.y=0.03+0.095*digging*lift
	if digging>0.01:
		worker.torso.rotation.x-=digging*(0.11+0.06*cycle)
		_touch(worker,0,blade.to_global(Vector3(-0.052,0.54,0)),digging)
		_touch(worker,1,blade.to_global(Vector3(0.058,1.23,0)),digging)

func _guide():
	var clerk=g.npcs.clerk
	g.ui.toast("")
	g.cut_cam.position=Vector3(-1.32,1.5,1.45)
	g.cut_cam.look_at(Vector3(0.63,1.19,-1.09))
	g.cut_cam.fov=51
	g.cut_cam.make_current()
	await _line("주민","왔구나. 아직 안 늦었어.",2.1)
	await _line("주민","어제 이름 적어 둔 데 있지? 그 옆 교실이야.",2.75)
	for mark in [Vector3(0.84,0,-3.46),Vector3(-6.48,0,-3.46),Vector3(-6.48,0,-4.51)]:
		var diff:Vector3=mark-clerk.position
		var angle:=atan2(-diff.x,-diff.z)
		var turn=g.create_tween()
		turn.tween_property(clerk,"rotation:y",clerk.rotation.y+angle_difference(clerk.rotation.y,angle),0.32)
		await turn.finished
		var move=g.create_tween()
		move.tween_property(clerk,"position",mark,diff.length()/1.68)
		if mark.x<0:
			g.cut_cam.position=Vector3(-5.6,1.68,-1.52)
			g.cut_cam.look_at(clerk.position+Vector3.UP)
			while move.is_running():
				await g.get_tree().process_frame
				g.cut_cam.look_at(clerk.position+Vector3.UP)
			continue
		await move.finished
	lowering=1
	await _pause(1.15)
	_return()

func arrival_yard():
	# Keep the existing establishing shot, then close the gap on foot.
	var driver=g.npcs.driver
	var start:Vector3=driver.global_position
	var stop:=Vector3(-0.87,0,40.95)
	var toward:=atan2(start.x-stop.x,start.z-stop.z)
	var walk=g.create_tween()
	walk.tween_property(driver,"rotation:y",driver.rotation.y+angle_difference(driver.rotation.y,toward),0.42)
	walk.tween_property(driver,"global_position",stop,2.08).set_trans(Tween.TRANS_SINE)
	for i in 4:
		await _pause(0.75 if i==0 else 0.41)
		g.ambience.fx("step",-22,0.91 if i%2 else 0.84)
	await face(0.69)
	await _pause(0.32)
	_camera(Vector3(-1.66,1.57,43.72),Vector3(-0.37,1.34,41.68),43)
	await _line("운전사","오늘은 제분소에서 자고 가렴.",2.33)
	await face(1.14)
	_camera(Vector3(-0.41,1.57,44.1),Vector3(-2.33,1.45,38.72),51)
	await _line("운전사","저기 불 켜진 방이야.",2.14)
	await face(0.69)
	_camera(Vector3(-2.91,1.6,43.24),Vector3(-0.37,1.14,41.45),43)
	await _line("에밀","내일 역에 가려면 어디로 가요?",2.51)
	await _line("운전사","물레방아 지나 왼쪽이야. 내일 나갈 때 다시 알려 줄게.",3.26)
	# Close day six on the same lit window the driver pointed out.
	await g.scene_ui.dim(1,.42)
	g._light("market",6)
	_camera(Vector3(-2.51,2.15,41.66),Vector3(-7.32,1.91,37.76),42)
	await g.scene_ui.dim(0,.44)
	await _pause(.7)
	action=""

# Keep the two pairs of hands on the same board as the sheet and scarf.
const RAIL_HEIGHT:=0.295
const RAIL_END:=1.40
const CARRY_HEIGHT:=0.47
const FOLLOW:=2.66

func _depart_school(wrap:=false):
	var parts:Array=[["day06","escort"],plot.go(6,"grave")]
	if wrap:parts.push_front(["day06","wrap"])
	plot.tell(parts)

func _camera(eye:Vector3,focus:Vector3,fov:float):
	g.cut_cam.position=eye
	g.cut_cam.look_at(focus)
	g.cut_cam.fov=fov
	g.cut_cam.make_current()

func _prepare_apron(actor):
	if actor.kind!="baker":return
	for piece in actor.torso.get_children():
		if piece.name in ["Skirt","Pocket","Binding","Binding_001"]:
			apron_parts.append(piece)

func _drape(actor):
	# These panels share Chest's origin. Pivot below the bib, keeping the hem
	# with the thighs instead of swinging it behind the hips as the torso bends.
	var hinge:=Vector3(0,0.107,-0.18)
	# Leave room for the leading knee as the carriers step forward.
	var stride:=absf(actor.legs[0].rotation.x-actor.legs[1].rotation.x)*0.5
	var hang:=Basis(Vector3.RIGHT,1.36*actor.duck+0.46*stride)
	var drape:=Transform3D(hang,hinge-hang*hinge)
	for piece in apron_parts:piece.transform=drape

func _bearers():
	for id in ["bearer","clerk"]:
		var actor=g.npcs[id]
		var end:=1.0 if id=="bearer" else -1.0
		actor.rotation.y=bier.rotation.y+PI
		actor.head.rotation.x-=0.16
		if actor.kind=="baker":_drape(actor)
		for hand in 2:
			var at:=Vector3(0.31*(1-2*hand),RAIL_HEIGHT,RAIL_END*end)
			if actor.kind=="baker":
				# Grip near the inner end, with fingertips curled over the rail.
				var anchor:=Contact.anchor(actor,hand,"grip")
				# One hand is closed, the other has separate fingertips. Keep the
				# thumb inside the rail and the fingertips against its outer edge.
				var side:=float(2*hand-1)
				var wrist:=Basis(Vector3.UP,0.50 if hand==0 else -0.75)*Basis(Vector3.RIGHT,-1.43)
				var basis:Basis=actor.global_basis*Basis(Vector3.BACK,side*0.40)*wrist
				var pole:Vector3=actor.global_basis*Vector3(side*0.38,0,1)
				at+=Vector3(-0.004,0.050,0.11) if hand==0 else Vector3(-0.048,0.042,0.11)
				Contact.reach(actor,hand,bier.to_global(at),basis,grip,anchor,pole)
			else:_touch(actor,hand,bier.to_global(at),grip)
	g.hero.head.rotation.x-=(0.39 if action=="resting" else 0.17)

func _line_up(center:Vector3,yaw:float,emil:Vector3,facing:float):
	bearing=true
	bier.position=center
	bier.rotation.y=yaw
	for id in ["bearer","clerk"]:
		var actor=g.npcs[id]
		var end:=1.0 if id=="bearer" else -1.0
		actor.position=bier.to_global(Vector3(0,0,end*RAIL_END))
		actor.position.y=0
		actor.rotation.y=yaw+PI
		actor.animate(0,0,"idle")
		g.last_pos[id]=actor.position
	g.player.place_at(emil,facing)
	g.hero.rotation.y=facing
	_bearers()

func _march(meters:float,follow:bool):
	var direction:Vector3=bier.basis.z
	var travel:=0.0
	var elapsed:=0.0
	var duration:=meters/1.06
	var foot:=0.34
	while elapsed<duration:
		await g.get_tree().process_frame
		var dt:float=g.get_process_delta_time()
		elapsed=minf(duration,elapsed+dt)
		var u:=elapsed/duration
		var next:=meters*(0.58*u+0.42*smoothstep(0,1,u))
		var change:=direction*(next-travel)
		bier.position+=change
		bier.position.y=CARRY_HEIGHT-0.014*sin(PI*next/0.68)*sin(PI*u)
		g.npcs.clerk.position+=change
		g.npcs.bearer.position+=change
		if follow:
			approach_speed=change.length()/maxf(0.001,dt)
			g.player.position+=change
		if next>=foot:
			g.ambience.fx("step",-22,0.83 if int(foot/0.68)%2 else 0.91)
			foot+=0.68
		travel=next
	approach_speed=0

func _escort():
	g.ui.toast("")
	await _line("주민","에밀아. 이제 어머니 모시고 나가자.",2.3)
	await g.scene_ui.dim(1,0.42)
	g.spawn("bearer","man",Vector3(-8,0,-4.3))
	# A short cut leaves space for the rear bearer between the board and chalk rail.
	_line_up(Vector3(-8,0,-5.68),0,BED,-PI/2)
	_camera(Vector3(-10.39,1.48,-4.28),Vector3(-8,0.82,-5.63),52)
	await g.scene_ui.dim(0,0.42)
	var lift=g.create_tween()
	lift.tween_property(self,"stoop",1.0,0.72).set_trans(Tween.TRANS_SINE)
	lift.parallel().tween_property(self,"grip",1.0,0.6).set_delay(0.23)
	lift.tween_interval(0.36)
	lift.tween_property(self,"stoop",0.0,1.04).set_trans(Tween.TRANS_SINE)
	lift.parallel().tween_property(bier,"position:y",CARRY_HEIGHT,1.04).set_trans(Tween.TRANS_SINE)
	await lift.finished
	await _pause(0.41)
	await _march(1.37,false)
	await g.scene_ui.dim(1,0.32)
	action="hallway"
	_line_up(Vector3(-0.38,CARRY_HEIGHT,2.55),0,Vector3(-0.38,0,2.55-FOLLOW),PI)
	_camera(Vector3(1.86,1.52,7.83),Vector3(-0.4,1.04,4.66),56)
	await g.scene_ui.dim(0,0.35)
	await _march(4.52,true)

func _gate_setup():
	var kind="baker" if f.get("helped",false) else ("woman" if f.get("water_help",false) else "clerk")
	g.spawn("clerk",kind,Vector3.ZERO)
	_prepare_apron(g.npcs.clerk)
	g.spawn("bearer","man",Vector3.ZERO)
	g.stage.get_node("AnnaEarth").hide()
	g.stage.get_node("BurialSoil").hide()
	var center:=Vector3(-0.79,CARRY_HEIGHT,7.72)
	bier=g.stage._bier(center)
	_make_scarf()
	grip=1.0
	_line_up(center,PI,Vector3(center.x,0,center.z+FOLLOW),0)
	_camera(Vector3(1.45,1.52,3.97),Vector3(-0.8,1,6.4),53)

func _burial():
	await _march(4.23,true)
	await g.scene_ui.dim(1,0.46)
	funeral=preload("res://core/day06_funeral.gd").new()
	await funeral.inter(self)
	funeral=null
	f.d6_buried=true
	save(0)
	_return()
	await g.scene_ui.dim(0,.45)
