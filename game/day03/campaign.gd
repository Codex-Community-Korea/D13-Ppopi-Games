extends RefCounted
const Contact=preload("res://continuity/hand_contact.gd")
# Only the November 19 route owns these stage numbers.
var rock
var timber
var g
var r:
	get:return g.r
var f:
	get:return r.flags
var q:
	get:return g.player.position
var a:
	get:return g.anna
var w:
	get:return g.stage
var trail=[]
var pace=0.
var held=false
var seated=false
var approaching=false
var silence=0.
var holding_time=0.
var baker_time=0.
var loose_pack
var extra_delay=0.
var gate_cam=false
var knocking=0.
var handle_gap=0.
var control_speed=0.
var knock_gap=0.
var knock_count=0
var stitch=0.
var previous_mask=1
var strides=0

func clear_scene():
	trail.clear()
	pace=0.
	held=false
	seated=false
	approaching=false
	silence=0.
	holding_time=0.
	baker_time=0.
	loose_pack=null
	extra_delay=0.
	gate_cam=false
	knocking=0.
	handle_gap=0.
	control_speed=0.
	rock=null
	timber=null
	knock_gap=0.
	knock_count=0
	stitch=0.
	strides=0

func rattle():
	strides+=1
	if strides%3==1:g.ambience.fx("knock",-25,.72+strides%4*.065)

func prepare():
	if not f.has("d3"):
		f.d3=true
		f.extra_wood=bool(f.get("extra_wood",f.get("stolen",false)))
		f.left=false
		f.trip=0
		r.step=0
		if r.place=="market":
			if f.extra_wood:r.take("장작 묶음")
			if f.get("gotwood",false):r.take("나뭇조각")
			f.gotwood=false
			f.backstreet=false
	if not f.has("extra_wood"):f.extra_wood=false

func carrying():
	return r.place=="market" and r.step in [2,4] and not f.has("d3_drop")

func cargo():
	var label=""
	if f.get("coat",false):label+="\n안나의 가방에 이웃의 외투가 있다."
	if f.get("gotwood",false):label+="\n오늘 밤 쓸 마른 자투리"
	if f.get("extra_wood",false):label+="  ·  장작 한 묶음"
	return label

func save(anchor=false):
	f.d3_pos=[q.x,q.z,g.player._yaw,a.position.x,a.position.z]
	f.d3_area=r.place
	if anchor:r.checkpoint()
	if not r.save_game():g.ui.toast("저장할 수 없습니다.")

func populate():
	previous_mask=g.player.collision_mask
	match r.place:
		"cabin":
			if w.evening:
				a.position=Vector3(-2.54,0,1.39)
				a.rotation.y=PI/2
				hang_sock()
				g.player.facing=1.4
				g.env.ambient_light_energy=.27
				g.sun.light_energy=.09
				return
			a.position=Vector3(-2.07,0,-1.71)
			a.rotation.y=-2.
			loose_pack=g.hero.make_bag("emil")
			w.add_child(loose_pack)
			loose_pack.position=g.pts.satchel+Vector3.UP*.17
			loose_pack.rotation.x=-PI/2
			if r.step>0:
				loose_pack.hide()
				g.hero.gear("emil",false)
				hang_sock()
		"market":
			g.spawn("baker","baker",g.pts.baker,1.42)
			timber=preload("res://day03/timber.gd").new(g)
			timber.packed=r.step==5
			a.position=Vector3(-1,0,-5.64)
			if r.step>0:
				w.outer.push("quiet")
				w.outer.tick(4.)
			if r.step>=4:
				w.swing(1.)
				held=r.step==4 and not f.get("d3_clear",false)
				holding_time=2.
			if r.step==5:
				baker_time=5.
				g.npcs.baker.position=Vector3(6.08,0,-57.1)
			sync()
		"trail":
			rock=preload("res://day03/rock.gd").new(g)
			a.position=Vector3(1.12,0,12.53)
			if r.step==1:
				seated=true
				silence=4.
	if f.get("d3_area","")==r.place:
		var b=f.d3_pos
		g.player.place_at(Vector3(b[0],0,b[1]),b[2])
		a.position=Vector3(b[3],0,b[4])
	if seated:rock.restore()
	if held:
		hold_leaf(1.)
		a.animate(0.,0.,"reach")
		after_pose()
	for id in g.npcs:
		var actor=g.npcs[id]
		var body=StaticBody3D.new()
		body.collision_layer=4
		body.collision_mask=0
		var shell=CollisionShape3D.new()
		shell.shape=CapsuleShape3D.new()
		shell.shape.radius=.37
		shell.shape.height=1.6
		shell.position.y=.82
		body.add_child(shell)
		actor.add_child(body)
	g.player.collision_mask=previous_mask|4
	g.last_pos.anna=a.position
	trail.append(q)
	# Reload restores the current load and the last safe rack independently.
	if f.get("d3_area","")!=r.place:save(true)

func view(from,to,fov=49.):
	g.cut_cam.position=from
	g.cut_cam.look_at(to)
	g.cut_cam.fov=fov
	g.cut_cam.make_current()

func arrive():
	match r.place:
		"cabin":
			if w.evening:
				g.ambience.quiet_music()
				view(Vector3(-1.15,1.76,2.64),Vector3(-2.84,1.09,1.33),42)
				g.sequence([["day03","evening"],
					g.plot.journal("엄마랑 산 중턱에서 좀 쉬었다.\n\n가만히 있으니까 마을 시계 소리가 여기까지 들렸다."),
					func():finish(),g.plot.go(4,"cabin")])
				return
			g.hear(["1944년 11월 19일   ·   아침   ·   오두막"])
			if r.step==0:
				view(Vector3(-2.51,1.57,1.98),Vector3(-3.32,.91,1.33),44)
				var bread=f.get("supper",0)==1
				g.sequence(["안나/수건에 싸 둔 빵, 따뜻한 물에 불려 놨어." if bread else "에밀/엄마, 수건에 빵 부스러기 남았어.",
					"에밀/두 조각이 이렇게 커졌어?" if bread else "안나/살살 털어. 찻잔에다.",
					func():view(Vector3(-.82,1.62,.53),Vector3(-2.57,1.22,-1.63)),
					"안나/양말 한 짝은 또 어디 갔어?","에밀/두 짝 다 거기 뒀는데.",
					func():g.player.camera.make_current()])
		"market":
			g.hear(["11월 19일   ·   저녁   ·   "+(("제빵소 뒷문" if q.z< -49. else "제분소 옆길") if r.step==0 else "제빵소 뒤뜰")])
		"trail":
			g.ambience.quiet_music()
			g.hear(["11월 19일   ·   밤   ·   산 중턱"])

func options():
	var task=g.plot.goal
	match r.place:
		"cabin":
			if r.step==0:task.call("satchel","가방 들어 보기","가방 밑에서 양말 찾기")
			else:task.call("exit","엄마와 나가기","빵집에 마른 장작을 얻으러 가기")
		"market":
			match r.step:
				0:task.call("door","두 번 두드리기","파란 간판을 지나 빵집 뒷문으로 가기")
				1,3:task.call("wood","긴 장작 들기" if r.step==3 else "장작 들기","수레에서 긴 장작 들기" if r.step==3 else "수레에서 장작 들기")
				2,4:
					if f.has("d3_drop"):
						task.call("ground","다시 들기","내려놓은 장작 다시 들기")
					else:
						g.target="first" if r.step==2 else "second"
						g.goal="초록 문 왼쪽, 등불 아래에 장작 놓기" if r.step==2 else "문 안쪽 금색 받침대에 긴 장작 놓기"
						if q.distance_to(g.pts[g.target])<1.56 and (q.z> -59.82 if r.step==2 else q.z< -61.1):
							g.actions[g.target]="여기에 장작 쌓기"
				5:
					task.call("out","산길로","엄마와 함께 뒤뜰 나가기")
					if extra_delay>.34:g.actions.wood="수레에 돌려놓기" if f.extra_wood else "장작 한 묶음 더 챙기기"
		"trail":
			if r.step==0 and not approaching:
				g.goal="흰 줄 두 개가 있는 나무까지 오르기"
				g.target="rise"
			elif seated:
				g.actions.rock="엄마 옆에 앉기"
				if silence>4.5 or q.z< -19.4:
					g.goal="바위에서 엄마와 쉬기"
					g.target="rock"

func waypoint():
	if r.place!="market":return g.target
	if r.step==0:
		if q.z> -7.3 and q.x<7.72:return "mill"
		if q.z> -27.75:return "turn"
		if q.z> -31 and q.x>1.05:return "square"
		if q.z> -42.8:return "row"
		if q.z> -49.15:return "bread"
		if q.x<8.36:return "corner"
		return "door"
	if r.step==5:
		if q.z< -60.78:return "passage"
		if q.z< -56.2:return "inside" if q.z< -59.1 else "door"
		return "out"
	if r.step==4 and not f.has("d3_drop") and q.z> -60.41:
		if q.z> -55.85:return "door"
		if q.x<8.12 and q.z< -58.46:return "inside"
		return "passage"
	if r.step in [1,2,3,4] and q.z> -55.85 and not f.has("d3_drop"):return "door"
	return g.target

func act(id):
	match id:
		"satchel":
			g.sequence([["day03","sock"],"안나/걔가 밤새 혼자 걸어갔나 보네.",
				"에밀/난로가 차가워.","안나/처마 밑에 둔 것도 다 젖었어. 내일은 마르겠지.",
				"에밀/어제 빵집 뒤에 장작 쌓여 있었잖아.","안나/그래. 조금만 얻을 수 있나 물어보자.",
				func():
					g.player.camera.make_current()
					hang_sock()
					r.step=1
					f.dry=true
					if f.get("supper",0)==1:g.health.eat()
					save(true)])
		"exit":g.sequence([g.plot.go(3,"market")])
		"door":g.sequence([["day03","knock"],"제빵사/어제 그 꼬마구나. 수레 좀 비워 줄래?",
			"에밀/저 꼬마 아닌데요.","제빵사/그래? 그럼 짧은 것부터 저기 등불 밑에 놔 줘.",
			func():
				r.step=1
				g.player.camera.make_current()
				save(true)])
		"wood","ground":
			if r.step==5:
				f.extra_wood=not f.extra_wood
				f.stolen=f.extra_wood
				timber.extra_action=true
				var lines=[["day03","extra"]]
				if f.extra_wood:lines.append("제빵사/얘, 그건 두고 가야지." if baker_time<3.3 else "안나/에밀, 그건 내일 쓰신대.")
				g.sequence(lines)
			else:g.sequence([["day03","lift"]])
		"put":g.sequence([["day03","drop"]])
		"first","second":
			if r.step==2:g.sequence([["day03","stack"],"안나/긴 건 문 안쪽 받침대에 놔. 엄마가 문 잡아 줄게."])
			else:g.sequence([["day03","stack"],["day03","gift"],"제빵사/이 자투린 가져가. 오늘 밤은 거뜬할 거야.",
				["day03","coat"],
				"제빵사/옆집에서 이 외투를 맡겼는데, 혹시 기워 주실 수 있어요?",
				"안나/어디 봐요. 아, 소매가 터졌네요. 내일 저녁에 갖다드릴게요.",
				"제빵사/저기 초록 대문 집이에요. 삯은 감자로 주신대요.",
				["day03","secure"],"제빵사/얘, 수레에 남은 건 내일 쓸 거야. 그건 놔두렴.",
				func():save(true)])
		"out":
			g.health.warm()
			g.sequence([g.plot.go(3,"trail")])
		"rock":
			g.sequence([["day03","rest"],
				"안나/여기 앉으니까 좀 낫지?","에밀/응. 아까부터 신발 좀 벗고 싶었어.",
				"안나/발 아파?","에밀/아니. 양말이 자꾸 내려가.",
				"안나/아침에 도망갔던 그 녀석?","에밀/응. 또 가려고 해.",
				["day03","clock"],"에밀/엄마, 저거 마을 시계야?","안나/응. 여기까지 들리네.",
				["day03","look_back"],"에밀/아까 엄마 발소리가 갑자기 안 나서……",
				"안나/그래서 엄마 기다린 거야?","에밀/……양말 때문이라니까.",
				"안나/그래. 그럼 양말 좀 기다려 주자.",["wait",.84],["day03","home"],
				func():f.d3_home=true,g.plot.go(3,"cabin",2)])

func finish():
	for key in ["d3","d3_area","d3_home","d3_pos","d3_drop","d3_look","d3_sign","d3_turn","d3_clear"]:
		f.erase(key)
	f.trip=0

func hang_sock():
	w.sock.rotation.x=0.
	w.sock.position=Vector3(-3.26,1.17,-1.63)

func sync():
	g.player.hands_full=carrying()
	w.rack_light.visible=carrying()
	if carrying():w.rack_light.position=timber.SHELVES[0 if r.step==2 else 1]
	w.shoulders.collision_layer=4 if r.step==4 and carrying() else 0
	f.trip=r.step if not f.has("d3_drop") else r.step-1
	for i in 2:
		var obj=w.wood[i]
		var phase=2+i*2
		obj.visible=true
		obj.rotation.y=0.
		if r.step<phase:
			obj.position=timber.on_cart(i)
			obj.rotation.y=-PI/2
		elif r.step>phase:
			obj.position=timber.SHELVES[i]
		elif f.has("d3_drop"):
			obj.position=Vector3(f.d3_drop[0],.02,f.d3_drop[1])
			obj.rotation.y=f.d3_drop[2]
			g.pts.ground=obj.position
	w.wood[2].visible=true
	w.wood[2].position=timber.on_cart(2)
	w.wood[2].rotation.y=-PI/2
	timber.arrange()
	w.coat.visible=not timber.packed
	w.coat.position=Vector3(11.66,.905,-57.52)
	if carrying():timber.pose()

func palms(actor):
	return (actor.hands[0].global_position+actor.hands[1].global_position)*.5

func pose(id,original):
	if id=="anna":
		if seated or (r.place=="cabin" and w.evening):return "sit"
		if held:return "walk" if w.opening>0 and w.opening<1 else "reach"
		if r.place=="market" and r.step>=1:return "walk" if original=="walk" else "idle"
	if id=="baker" and timber.face_baker:return original
	return original

func after_pose():
	if not is_instance_valid(a):return
	if r.place=="trail" and rock!=null:
		rock.animate()
		return
	if r.place=="cabin" and w.evening:
		var thread=w.coat.position+Vector3(.088,.188,.081)
		touch(a,thread+Vector3(.127,.192,.052)*stitch,Vector3(-.8,-.6,0),1.)
		a.head.rotation.x-=.18
		return
	if r.place!="market":return
	timber.pose()
	timber.attach_packs()
	if knocking>0.:
		knock_gap=touch(g.hero,g.pts.door+Vector3(-.095,1.32,.065),Vector3.FORWARD,knocking)
	var grasp=smoothstep(.0,.42,holding_time) if held else 0.
	a.set_grip(grasp)
	if held:
		var handle=w.leaf.to_global(Vector3(1.74,1.262,.166))
		var basis=w.leaf.global_basis*Basis(Vector3.UP,Vector3.BACK,Vector3.RIGHT)
		handle_gap=Contact.reach(a,1,handle,basis,grasp,Contact.anchor(a,1,"grip"))
# November 18 direction.touch, adapted to either actor and the existing skeleton.
func turn_link(link,child,point,weight):
	var before=link.global_position.direction_to(child.global_position)
	var after=link.global_position.direction_to(point)
	link.global_basis=Basis(Quaternion.IDENTITY.slerp(Quaternion(before,after),weight))*link.global_basis

func touch(actor,point,normal,weight,index=1):
	var arm=actor.upper[index]
	var elbow=actor.lower[index]
	var hand=actor.hands[index]
	var origin=arm.global_position
	var u=origin.distance_to(elbow.global_position)
	var v=elbow.global_position.distance_to(hand.global_position)
	var wrist=point-normal*hand.global_basis.y.length()*.107
	var axis=origin.direction_to(wrist)
	var dist=clampf(origin.distance_to(wrist),.072,u+v-.002)
	var along=(u*u-v*v+dist*dist)/(2*dist)
	var bend=(Vector3.DOWN+actor.global_basis.x*.57*(2*index-1)).slide(axis).normalized()
	var mid=origin+axis*along+bend*sqrt(maxf(0,u*u-along*along))
	turn_link(arm,elbow,mid,weight)
	turn_link(elbow,hand,origin+axis*dist,weight)
	var turn=Quaternion(-hand.global_basis.y.normalized(),normal)
	hand.global_basis=Basis(Quaternion.IDENTITY.slerp(turn,weight))*hand.global_basis
	return (hand.global_position-hand.global_basis.y*.107).distance_to(point)

func hold_leaf(amount):
	w.swing(amount)
	a.rotation.y=w.leaf.rotation.y
	a.position=w.leaf.to_global(Vector3(1.566,0,.665))

func open_store():
	# Emil is beside the cart, outside the door sweep. Finish the reach before pulling.
	await walk_to(a,Vector3(9.506,0,-59.985),2.1)
	a.rotation.y=0.
	held=true
	holding_time=0.
	var t=g.create_tween()
	t.tween_property(self,"holding_time",.45,.45)
	await t.finished
	await g.get_tree().process_frame
	if handle_gap>.045:
		held=false
		g.ui.toast("안나가 문을 잡을 자리를 비워 주자.")
		return false
	g.sfx("door")
	var pull=g.create_tween()
	pull.tween_method(hold_leaf,0.,1.,1.28)
	await pull.finished
	hold_leaf(1.)
	return true

func walk(dt):
	match r.place:
		"market":
			w.outer.tick(dt)
			if r.step==0:
				follow(dt)
				if q.z< -26.5 and not f.get("d3_turn",false):
					f.d3_turn=true
					save(true)
					g.hear(["에밀     여기서 왼쪽이지?","안나     응. 파란 간판 보이면 오른쪽."])
				if q.z< -47.5 and not f.get("d3_sign",false):
					f.d3_sign=true
					save(true)
					g.hear(["안나     앞문은 닫혔네. 어제 그 뒷문으로 가자."])
			elif r.step<=3:
				if a.position.z> -56.2:
					move_anna(Vector3(9.32,0,-56.43),dt,2.48)
				else:move_anna(Vector3(9.51,0,-59.97),dt,2.48)
			elif r.step==4:
				if held:
					if w.opening>=1. and q.z< -61.48 and carrying():
						f.d3_clear=true
						held=false
						g.player.camera.make_current()
						gate_cam=false
					elif not gate_cam and q.z< -58.7 and q.z> -60.7 and absf(q.x-9)<1.4:
						gate_cam=true
						view(Vector3(9.65,2.03,-56.34),Vector3(8.76,1.18,-60.07),57)
					elif gate_cam and (q.z> -58.13 or absf(q.x-9)>1.75):
						gate_cam=false
						g.player.camera.make_current()
				else:move_anna(Vector3(7.25,0,-58.08),dt,1.8)
			else:
				baker_time+=dt
				var b=g.npcs.baker
				var dest=Vector3(6.08,0,-57.1)
				if b.position.distance_to(dest)>.05 and q.distance_to(b.position)>.77:
					b.position=b.position.move_toward(dest,dt*1.56)
					b.rotation.y=1.48
				if q.distance_to(g.pts.wood)<1.35 and g.player.velocity.length()<.6:
					extra_delay+=dt
				else:extra_delay=0.
				if a.position.z< -59.45:move_anna(Vector3(9.63,0,-59.31),dt,1.84)
				elif q.z> -58.7:move_anna(Vector3(8.58,0,-56.21),dt,1.84)
				if q.z> -54.45:
					act("out")
					return true
		"trail":
			if r.step==0 and not approaching:
				follow(dt)
				if q.z< -13.7:
					approaching=true
					g.goal=""
					g.target=""
					g.sequence(["안나/여기 잠깐 쉬었다 갈까?"])
					return true
			elif approaching:
				silence+=dt
				if silence>.7:
					var mark=rock.front(rock.MOTHER,rock.mother_turn)
					if q.distance_to(mark)<.81:
						if silence>2.5:
							g.goal="엄마가 앉을 수 있게 옆으로 비켜서기"
							g.pts.side=Vector3(-2.83,0,-15.21)
							g.target="side"
						return false
					move_anna(mark,dt,1.69)
					if a.position.distance_to(mark)<.045:
						g.sequence([["day03","sit_anna"]])
						return true
			else:silence+=dt
			if q.z< -19.45 and not f.get("d3_look",false):
				f.d3_look=true
				g.player._yaw=PI
				g.player.facing=PI
				g.ambience.fx("paper",-14,.71)
	return false

func follow(dt):
	if trail.is_empty() or trail.back().distance_to(q)>.34:trail.append(q)
	while trail.size()>1 and a.position.distance_to(trail.front())<.32:trail.pop_front()
	if trail.size()>4 or a.position.distance_to(q)>1.94:
		move_anna(trail.front(),dt,4.85 if trail.size()>7 else 2.52)

func move_anna(dest,dt,speed):
	dest.y=0.
	var prev=a.position
	var delta=dest-prev
	if delta.length()<.022:return
	var next=prev.move_toward(dest,dt*speed)
	if next.distance_to(q)<.81:
		var side=Vector3(-delta.z,0,delta.x).normalized()
		if side.dot(prev-q)<0:side=-side
		if prev.distance_to(dest)<.1:return
		next=prev.move_toward(prev+side,dt*speed)
	a.rotation.y=lerp_angle(a.rotation.y,atan2(prev.x-next.x,prev.z-next.z),minf(1.,dt*11.))
	a.position=next
	pace+=prev.distance_to(next)
	if pace>.83:
		pace=0.
		g.ambience.fx("step",-16,.77)

func pause(seconds):
	await g.get_tree().create_timer(seconds).timeout

func pan(node,dest,duration):
	var t=g.create_tween()
	t.tween_property(node,"position",dest,duration).set_trans(Tween.TRANS_SINE)
	await t.finished

func walk_to(node,dest,speed):
	var diff=dest-node.position
	if diff.length()<.025:return
	if node==g.player:
		g.player.facing=atan2(-diff.x,-diff.z)
		control_speed=speed
	else:node.rotation.y=atan2(-diff.x,-diff.z)
	var motion=g.create_tween()
	motion.tween_property(node,"position",dest,diff.length()/speed)
	await motion.finished
	control_speed=0.

func scene(key):
	match key:
		"evening":
			g.ui.toast("11월 19일   ·   밤   ·   오두막")
			g.ambience.fx("stove",-15,.86)
			await pause(.65)
			g.ambience.fx("paper",-18,.72)
			var draw=g.create_tween()
			draw.tween_property(self,"stitch",1.,.67).set_trans(Tween.TRANS_SINE)
			draw.tween_property(self,"stitch",0.,.55).set_trans(Tween.TRANS_SINE)
			await draw.finished
			view(Vector3(-1.12,1.53,-.14),Vector3(-3.14,.91,-2.06),46)
			await pause(1.25)
		"sock":
			view(Vector3(1.34,1.16,-.08),g.pts.satchel+Vector3.UP*.18,46)
			await walk_to(g.player,Vector3(1.86,0,-.86),1.53)
			g.player.facing=-1.22
			g.forced_pose="crouch"
			await pause(.38)
			g.sfx("paper")
			await pan(loose_pack,palms(g.hero),.38)
			g.forced_pose="reach"
			await pan(loose_pack,loose_pack.position+Vector3(0,.64,0),.49)
			await pause(.43)
			loose_pack.hide()
			g.hero.gear("emil",false)
			g.forced_pose=""
		"knock":
			var door=g.pts.door
			view(door+Vector3(2.21,1.88,2.83),door+Vector3(0,1.26,.42))
			await walk_to(g.player,door+Vector3(-.27,0,.57),1.62)
			g.player.facing=0
			for i in 2:
				g.forced_pose="reach"
				var tap=g.create_tween()
				tap.tween_property(self,"knocking",1.,.25)
				await tap.finished
				knock_count+=1
				g.sfx("knock")
				var back=g.create_tween()
				back.tween_property(self,"knocking",0.,.18)
				await back.finished
				g.forced_pose=""
				await pause(.08)
			await pause(.32)
			g.sfx("door")
			w.outer.push("quiet")
			for i in 32:
				w.outer.tick(.026)
				await pause(.018)
			await walk_to(g.player,door+Vector3(.18,0,-1.46),2.1)
			g.player._yaw=0.
			g.ambient_lines.clear()
			g.ui.toast("")
			timber.face_each_other()
		"lift","drop","stack":await timber.carry(key)
		"gift":await timber.handoff()
		"extra":await timber.extra()
		"coat":
			# This coat was on the table when we came in.
			view(Vector3(10.86,1.61,-57.35),Vector3(11.66,.96,-57.52),42)
			await pause(.24)
		"secure":
			f.coat=true
			await g.scene_ui.dim(1.,.23)
			g.sfx("paper")
			w.coat.hide()
			timber.store_gift()
			g.player.camera.make_current()
			await pause(.23)
			await g.scene_ui.dim(0.,.31)
		"sit_anna":
			await rock.sit_anna()
			approaching=false
			silence=0.
			r.step=1
			save(true)
		"rest":await rock.rest()
		"clock":await rock.bell()
		"look_back":await rock.look_back()
		"home":await rock.leave()
