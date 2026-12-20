extends RefCounted

const Contact=preload("res://continuity/hand_contact.gd")
const UP=Vector3.UP
const HOME=Vector3(-1.34,0,3.31)
const HIDE=Vector3(-2,0,-6.95)
const GATE=Vector3(.18,0,-4.44)
const BEFORE=8
var g
var r
var f
var stage
var hero
var mother
var man
var coat
var sack
var packet
var crop=[]
var cords=[]
var linen=[]
var lift=0.0
var knock=0.0
var rap=0.
var holding=""
var night
var walking=false
var walked_from=Vector3.ZERO
var grip=0.
var tap_error=0.
var max_tap_error=0.
var max_gate_error=0.
var gate_error=0.
var taps=0
var gate_clearance=10.
var picking=0.
var pickup=Vector3.ZERO
var carried
var hand_error=0.
var rope_error=0.
var food_error=0.
var hook_error=0.
var bending=0.
var sweeping=false
var follow_food=false
const TAP=Vector3(.325,1.37,-4.949)
var sleeve=0.0
var target_hand=Vector3.ZERO
var packet_stow=0.
var scarf_point=Vector3.ZERO
var heel=0.
var motion_clock=0.
var clock=0.0
var motion
var handling=""
var coat_blend=0.
var gathered=0
var release_food=0.
var bowl
var scarf

var clasp=0.
var tread=0.
var walk_delta=0.
var taken=false
var broom_error=0.
var coat_error=0.
var shade=""
var fold=0.
var release_origin=Vector3.ZERO
var support_weight=0.
var open_palm=0.
var raid_duck=0.
var goal_age=0.
var last_goal=""


func setup(game):
	g=game
	r=g.r
	f=r.flags
	stage=g.stage
	motion=preload("res://core/day04_motion.gd").new(g)
	walked_from=g.player.position
	hero=g.hero
	match r.place:
		"cabin":
			if r.step>=10:
				# Match the first shot of the threshold before the transition fades up.
				g.player.place_at(Vector3(-.128,.003,3.293),0.)
				camera(Vector3(.603,.236,2.375),Vector3(-.121,.172,3.242),32.5)
				g.sun.light_energy=.08
				g.env.ambient_light_color=Color("7295b4")
				g.env.ambient_light_energy=.38
				f.blast=true
				return
			mother=g.spawn("anna","anna",Vector3(1.78,0,2.58),.69)
			g.anna=mother
			mother.gear("none",true)
			g.player.place_at(Vector3(-.21,0,.48),-2.5 if not f.has("d4_morning") else (PI if r.step==1 else PI/2))
			space_out()
			make_coat()
			coat.position=Vector3(-3.163,.868,1.39)
			coat.rotation.y=PI/2
			if r.step==1:holding="coat"
			scarf=mother.make_scarf()
			stage.add_child(scarf)
			scarf.visible=false
		"market":
			# Old market saves contain a store step, not the new trade state.
			if not f.get("d4_trade",false):
				r.step=0
				f.coat=true
				f.d4_hook=true
				f.left=false
				f.open=""
				save_step(0)
			mother=g.spawn("anna","anna",HOME if r.step else Vector3(-1.73,0,7.67),-.2)
			g.anna=mother
			mother.gear("anna",false)
			space_out()
			man=g.spawn("neighbor","man",Vector3(.18,0,-5.48),PI)
			man.visible=false
			make_coat()
			make_food()
			washing()
			if r.step==0:
				holding="coat"
			else:
				stage._layers.gate.rotation.y=0.
				coat.visible=false
				packet.visible=false
				if r.step==1:
					holding="crop"
					lift=1
					g.player.place_at(Vector3(.12,0,-1.23),PI)
					gathered=6
				else:
					g.player.place_at(Vector3(0,0,4.2),PI)
					for food in crop:food.visible=false
		"crater":
			night=preload("res://core/day04_night.gd").new(g)
			if r.step==BEFORE and f.get("blast",false):save_step(0,true)
			if r.step==BEFORE:
				mother=g.spawn("anna","anna",Vector3(-1.12,0,12),0)
				g.anna=mother
				mother.gear("anna",false)
				make_sack()
				return
			f.blast=true
			g.spawn("body","anna",g.pts.body,.85).gear("none",false)
			g.bag=hero.make_bag("anna")
			stage.add_child(g.bag)
			# Already thrown into the brambles by the impact. Keep the same
			# transform through the flight, resume and morning search.
			g.bag.position=g.pts.bag
			for i in 6:
				potato(Vector3(sin(4*i)*1.23,.071,2+i*1.43),i)
			night.prepare()

func save_step(step,both=false):
	r.step=step
	r.checkpoint()
	if not r.save_game() or (both and not r.save_game()):g.ui.toast("저장할 수 없습니다.")

func arrive():
	match r.place:
		"cabin":
			if r.step>=10:
				stage.boot_scene=true
				g.sequence([["boots"],["d4","desk"],wet_page,g.plot.journal(""),["go",5,"crater",0]])
			elif not f.get("d4_morning",false):
				f.d4_morning=true
				f.extra_wood=f.get("extra_wood",false)
				f.coat=f.get("coat",true)
				g.ui.toast("11월 20일 아침   ·   산속 오두막")
				f.fire=true
				save_step(0)
				camera(Vector3(-2.07,1.49,2.98),Vector3(.68,.84,1.52),51)
				g.sequence(["안나/에밀, 신발은 밖에서 털고 들어오랬지.","에밀/저거 엄마 건데? 여기, 굽 떨어진 데 봐.",["d4","heel"],"안나/……그러네. 내가 쓸어야겠다.","에밀/엄마, 외투 다 기웠어?","안나/응. 식탁에 뒀어.",release_view])
			else:g.hear(["11월 20일 아침   ·   산속 오두막"])
		"market":
			if r.step==0:
				g.ui.toast("11월 20일 저녁   ·   제빵소 옆 안뜰")
				g.sequence([["d4","fence"],["d4","alley"],"안나/빵집 옆 초록 대문이야. 엄마는 여기서 기다릴게.",release_view])
		"crater":
			if r.step==BEFORE:
				camera(Vector3(1.23,1.67,15.12),Vector3(-.58,1.12,11),46)
				g.sequence([["d4","homeward"],"에밀/엄마, 감자 몇 개였지?","안나/여섯 개. 큰 건 네 몫이야.","에밀/세 개씩이야. 큰 것도 나눠.",["d4","wait_up"],"안나/오늘은 양말 안 내려가니?","에밀/응. 오늘은 엄마랑 나란히 걷잖아.",["d4","raid"],["go",4,"crater",0]])
			elif r.step==0:
				g.sequence([["d4","recover"],func():act("body")])
			else:
				# Existing crater 1 checkpoints have already recorded the loss.
				g.sequence([["d4","return_alone"],["go",4,"cabin",10]])

func wet_page():
	var drops=preload("res://core/day04_ink.gd").new()
	g.ui.card.add_child(drops)
	drops.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.tree_exiting.connect(drops.queue_free,CONNECT_ONE_SHOT)
	g.input_block=1.45

func options():
	match r.place:
		"cabin":
			if r.step==0:g.plot.goal("coat","기운 외투 챙기기","식탁에서 외투 챙기기")
			elif r.step==1:g.plot.goal("exit","엄마와 나가기","외투를 돌려주러 마을로 가기")
			if r.step<10 and not f.get("swept",false):g.plot.extra("broom","진흙 쓸기")
		"market":
			match r.step:
				0:g.plot.goal("gate","초록 대문 두드리기","초록 대문 집에 외투 돌려주기")
				1:g.plot.goal("sack","엄마와 합류하기","빨랫줄 아래로 엄마에게 돌아가기")
				2:g.plot.goal("mountain","산길로 들어서기","엄마와 오두막으로 돌아가기")

func waypoint():
	return g.target

func catalog():
	var goods=[]
	if f.get("coat",false):goods.append("기운 외투")
	if f.get("d4_potatoes",0)>0:goods.append("감자 여섯 개")
	return goods

func can_interact(id):
	if id=="sack":return g.player.position.z>=3.32
	if id=="mountain":return mother.position.z>=7.52 and g.player.position.z>=9.6
	return true

func act(id):
	match id:
		"broom":g.sequence([["d4","sweep"]])
		"coat":g.sequence([["d4","collect"],"에밀/엄마, 마지막 성냥도 부러졌어.","안나/어제 빵집에 부탁해 뒀어. 감자랑 같이 주실 거야.",release_view])
		"exit":g.sequence([["d4","doorstep"],"안나/목도리가 다 젖었네. 여기 걸어 두자.",["d4","hang"],["go",4,"market",0]])
		"gate":
			g.sequence([["d4","knock"],["d4","open"],"에밀/엄마가 소매 안쪽까지 기웠어요.",
				"이웃/고맙다. 약속한 감자랑 성냥도 좀 챙겨 놨어.",["d4","receive"]])
		"sack":g.sequence([["d4","receive"]])
		"mountain":
			f.d4_returned=true
			f.scavenged=true
			g.sequence([["go",4,"crater",BEFORE]])
		"body":
			# Never replay the loss on resume, even if interrupted mid-shot.
			f.d4_thorns=true
			save_step(1,true)
			g.sequence([["d4","recognise"],["wait",1.55],"에밀/엄마.",func():g.mourning(1),["wait",2.05],"에밀/……엄마?",func():g.mourning(2),["wait",2.7],"에밀/엄마, 나 좀 봐.",func():g.mourning(3),["wait",6.58],"에밀/엄마…….",["d4","flight"],["go",4,"cabin",10]])

func walk(dt):
	clock+=dt
	if last_goal!=g.goal:
		last_goal=g.goal
		goal_age=0.
	goal_age+=dt
	var p=g.player.position
	if r.place=="market":
		if r.step==1 and p.z>=3.54 and absf(p.x)<1.55:
			act("sack")
			return true
		if r.step==2:
			# Stay on the bakery side. If Emil crosses her line she waits a pace behind.
			var gap=absf(p.x-HOME.x)
			var dest=Vector3(HOME.x,0,clampf(p.z-lerpf(1.03,.56,smoothstep(.44,.97,gap)),HOME.z,10.5))
			if dest.z>mother.position.z:
				var remaining=dest.z-mother.position.z
				var pace=minf(3.43,remaining*5.)
				tread=move_toward(tread,pace,dt*7.6)
				mother.position=mother.position.move_toward(dest,tread*dt)
			else:tread=0.
			if p.z>=10.15 and absf(p.x)<2 and mother.position.z>8.9:
				act("mountain")
				return true
	return false

func limit_speed():
	if r.place=="market" and r.step>0:return .69
	return 1.0


func prop(parent,pos,size,tint,round_shape=false):
	var node=MeshInstance3D.new()
	var mesh
	if round_shape:
		mesh=SphereMesh.new()
		mesh.radial_segments=10
		mesh.rings=5
	else:mesh=BoxMesh.new()
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(tint)
	mesh.material=mat
	node.mesh=mesh
	parent.add_child(node)
	node.position=pos
	node.scale=size
	return node

func group():
	var node=Node3D.new()
	stage.add_child(node)
	return node

# Player movement and scripted turns can occur after animate(). Keep the
# load on Emil's transform until the recipient starts to lift it. The
# player persists across maps, so release these nodes with their own stage.
func attach_load(node):
	if node.get_parent()==hero:return
	node.reparent(hero)
	stage.tree_exiting.connect(node.queue_free,CONNECT_ONE_SHOT)

func make_coat():
	coat=group()
	# Emil carries the coat on a folded cloth. After the exchange it holds the potatoes.
	if r.place=="market":
		bowl=group()
		attach_load(bowl)
		for i in 11:
			var x=(i-5)*.037
			var edge=pow(absf(x)/.185,3.)
			var piece=prop(bowl,Vector3(x,.039*edge,0.),Vector3(.041,.021,.254+.012*sin(i)),"77796e" if i in [1,9] else "a69a81")
			piece.rotation.z=.46*edge*signf(x)
		for i in [-1,1]:
			prop(bowl,Vector3(0,.024,i*.12),Vector3(.38,.012,.061),"978973").rotation.x=-i*.64
	for i in 4:
		prop(coat,UP*i*.036,Vector3(.438-i*.009,.046,.305),"593d31" if i<2 else "694b3d")
	for sign_x in [-1,1]:
		prop(coat,Vector3(sign_x*.107,.14,0),Vector3(.16,.042,.304),"835946").rotation.y=.17*sign_x
		prop(coat,Vector3(sign_x*.057,.175,-.068),Vector3(.066,.038,.158),"95674f").rotation.y=-.5*sign_x
		for i in 7:prop(coat,Vector3(.122*sign_x,.163,.02+i*.015),Vector3(.01,.005,.006),"b38b60")
	for i in 3:
		prop(coat,Vector3(0,.16,.115-i*.063),Vector3(.024,.012,.024),"b99b6c",true)

func make_sack():
	sack=group()
	prop(sack,Vector3(0,-.14,0),Vector3(.41,.32,.28),"876442",true)
	for i in 12:
		var angle=i*PI/6
		prop(sack,Vector3(.19*cos(angle),-.055,.124*sin(angle)),Vector3(.045,.17,.109),"ae8d5b").rotation.y=-angle

func potato(pos,i):
	var node=prop(stage,pos,Vector3(.113,.089,.082),["bc8d54","a47843","d6a96b"][i%3],true)
	node.rotation=Vector3(.45*i,.72*i,.2*i)
	return node

func make_food():
	make_sack()
	bowl.visible=r.step<2
	prop(stage,Vector3(.61,.982,-5.39),Vector3(.414,.052,.62),"714b33")
	prop(stage,Vector3(.68,.48,-5.55),Vector3(.081,.96,.082),"553824")
	packet=prop(stage,Vector3(.505,1.03,-5.59),Vector3(.092,.026,.061),"f1d5a2")
	for i in 6:crop.append(potato(Vector3(.457+.113*(i%3),1.052,-5.26-.117*floori(i/3.0)),i))

func washing():
	for i in 2:
		cords.append(prop(stage,Vector3.ZERO,Vector3.ONE,"b49d77"))
		for j in 4:
			var cloth=group()
			for k in 6:
				prop(cloth,Vector3((k-2.5)*.084,-.24,(k%2)*.018),Vector3(.09,.48,.02),["acaa9c","7b8184","a3998d","786b62"][j])
			for side in [-1,1]:prop(cloth,Vector3(side*.17,0,0),Vector3(.028,.085,.043),"896448")
			linen.append(cloth)

func palms(actor):
	return actor.hands[0].global_position.lerp(actor.hands[1].global_position,.5)

func cradle(actor):
	for i in 2:
		actor.upper[i].rotation=Vector3(.42,0,.036*(i*2-1))
		actor.lower[i].rotation=Vector3(1.46,.09*(i*2-1),0)

func palm(actor,i):
	var hand=actor.hands[i]
	return hand.global_position-hand.global_basis.y*.087

func carry_pose(actor,point,level=1.,span=.164):
	var forward=-actor.global_basis.z
	for i in 2:
		var side=i*2-1
		var aim_at=point+actor.global_basis.x*span*side
		touch(actor,i,aim_at,(forward+UP*.29-actor.global_basis.x*side*.34).normalized(),level)

# Local -Y follows the fingers. Set the palm normal too, so the hand does
# not roll as the elbow swings or the cloth tips into the sack.
func contact_pose(actor,i,point,fingers,normal,anchor,weight=1.):
	var x=normal.normalized()*(1-2*i)
	var y=-fingers.slide(x).normalized()
	return Contact.reach(actor,i,point,Basis(x,y,x.cross(y)),weight,anchor)

func support_cloth(weight=1.,withdraw=Vector3.ZERO):
	var frame=bowl.global_basis.orthonormalized()
	for i in 2:
		var side=2*i-1
		var target=bowl.to_global(Vector3(.156*side,.011,.023))+withdraw
		var normal=frame*Vector3(-.39*side,1.,0.)
		var fingers=frame*Vector3(-.16*side,0.,-1.)
		# Emil's fingers curl up from the palm. Put their pads on the
		# underside of the raised side seam, including during the fold.
		contact_pose(hero,i,target,fingers,normal,Vector3(-.036*side,-.127,-.005),weight)

func hold_coat(weight):
	for i in 2:
		var side=2*i-1
		var seam=coat.to_global(Vector3(side*.217,.048,.014))
		var error=contact_pose(hero,i,seam,-coat.global_basis.z,-coat.global_basis.x*side,Vector3(-.034*side,-.127,0.),weight)
		if weight>=.999:coat_error=maxf(coat_error,error)

func receive_coat(weight):
	for i in 2:
		var side=2*i-1
		var edge=coat.to_global(Vector3(-side*.217,.056,-.052))
		contact_pose(man,i,edge,-man.global_basis.z,-man.global_basis.x*side,Vector3(-side*.027,-.14,0.),weight)

func hold_line(point,reach):
	var anchor=Contact.anchor(mother,1,"grip")
	contact_pose(mother,1,point,UP,Vector3.FORWARD,anchor,reach)
	mother.set_grip(smoothstep(.435,.55,lift))

func held_at(actor):
	return actor.to_global(Vector3(0,actor.pelvis.position.y+.152,-.407))

func look_at_people():
	var dt=walk_delta
	if r.place=="cabin" and mother:
		var aim_at=hero.head.global_position
		if handling=="heel" or sweeping:aim_at=Vector3(.84,.11,3.0)
		if handling=="hang":aim_at=motion.HOOK
		motion.face(mother,aim_at,dt)
		if handling in ["collect","sweep","heel","hang"] or g.mode=="dialog":
			var focus=mother.head.global_position
			if handling=="collect":focus=coat.position if not holding else Vector3(-3.14,.89,.82)
			if sweeping or handling=="heel":focus=Vector3(.75,.19,3.28)
			motion.face(hero,focus,dt)
	elif r.place=="market":
		var focus=hero.head.global_position
		if handling=="pour":focus=sack.position
		if r.step<2 or handling=="leave":
			motion.face(mother,focus,dt)
		if man.visible:
			var target=hero.head.global_position
			if grip>0.:target=stage._layers.gate.to_global(Vector3(1.18,1.12,-.077))
			elif handling in ["open","sleeve"]:target=coat.global_position
			elif handling=="receive":target=pickup if picking>.2 else held_at(hero)
			motion.face(man,target,dt)
		if handling in ["receive","sleeve","open","pour","leave","knock"]:
			var target=man.head.global_position
			if handling in ["open","sleeve"]:target=coat.global_position
			if handling=="receive":target=held_at(hero)
			if handling=="pour":target=sack.position
			if handling=="leave":target=mother.head.global_position
			motion.face(hero,target,dt)
	elif r.place=="crater" and mother:
		var facing_raid=handling=="raid"
		var road=Vector3(4,3.,-.5)
		motion.face(mother,road if facing_raid else hero.head.global_position,dt,.94 if not walking else .28)
		motion.face(hero,road if facing_raid else mother.head.global_position,dt,.89 if not walking else .24)

func carried_layers():
	var state=holding if g.player._close and g.mode=="walk" else ""
	if state==shade:return
	shade=state
	var layer=1 << (g.player.BODY_VIEW_LAYER-1)
	if coat:
		for mesh in coat.get_children():mesh.layers=layer if state=="coat" else 1
	if bowl:
		for mesh in bowl.get_children():mesh.layers=layer if state in ["coat","crop"] else 1
		for mesh in crop:mesh.layers=layer if state=="crop" else 1

func animate():
	carried_layers()
	motion_clock+=walk_delta
	motion.pose()
	look_at_people()
	if r.place=="cabin":
		if r.step>=10:return
		if heel>0.:
			mother.hip[1].rotation.x+=.34*heel
			mother.leg[1].rotation.x-=1.02*heel
			mother.torso.rotation.z-=.11*heel
		if handling=="hang" and knock>0.:
			var anchor=Contact.anchor(mother,1,"grip")
			hook_error=contact_pose(mother,1,scarf_point,UP,Vector3.BACK,anchor,knock)
			if scarf.visible:scarf.position=mother.hands[1].to_global(anchor)
		if bending>0:
			hero.torso.rotation.x-=.27*bending
			hold_coat(bending)
		if sweeping:
			hero.torso.rotation.x-=.19*clasp
			var broom=stage._layers.broom
			var hand=broom.to_global(Vector3(1.236,.971,3.675))
			hero.torso.rotation.y-=.54*clasp*clampf((hand.x-.91)/.31,0.,1.)
			var error=touch(hero,1,hand,(hand-hero.upper[1].global_position).normalized(),clasp)
			if clasp>.999:broom_error=maxf(broom_error,error)
			if holding!="coat":
				var second=broom.to_global(Vector3(1.319,1.21,3.684))
				var gap=touch(hero,0,second,(second-hero.upper[0].global_position).normalized(),clasp)
				if clasp>.999:broom_error=maxf(broom_error,gap)
		if holding=="coat" and sweeping:
			attach_load(coat)
			coat.global_position=hero.to_global(Vector3(-.29,1.0,-.32))
			coat.global_rotation.y=hero.rotation.y
			touch(hero,0,coat.global_position,hero.global_basis.x,.99)
		elif holding=="coat":
			attach_load(coat)
			coat.global_position=held_at(hero)
			coat.global_rotation.y=hero.rotation.y
			hold_coat(1.)
		return
	if r.place=="crater":
		if mother!=null:
			hero.torso.rotation.x-=.51*raid_duck
			mother.torso.rotation.x-=.22*raid_duck
			sack.position=held_at(mother)
			sack.rotation.y=mother.rotation.y
			carry_pose(mother,sack.position)
		else:night.pose()
		return
	if holding=="coat":
		var point=held_at(hero)-hero.global_basis.x*.071*knock
		# Clear the closed leaf with the front edge of the folded coat.
		point.z=maxf(point.z,-4.778-.11*smoothstep(0.,.62,stage._layers.gate.rotation.y))
		attach_load(coat)
		bowl.global_position=point-UP*.03
		bowl.global_rotation.y=hero.rotation.y
		var lift_coat=smoothstep(.34,1.,coat_blend)
		coat.global_position=(point+UP*.023).lerp(held_at(man),lift_coat)+UP*.095*sin(PI*lift_coat)
		coat.global_rotation.y=hero.rotation.y
		support_cloth()
		if coat_blend>0.:receive_coat(smoothstep(0.,.34,coat_blend))
	elif handling=="open" and not taken:receive_coat(1.)
	if holding in ["crop","receiving","pour"]:
		bowl.visible=true
		var center=held_at(hero)+UP*(.117*release_food-.03)-hero.global_basis.z*.054*release_food
		var tilt=Basis.from_euler(Vector3(-.65*release_food,hero.rotation.y,0.))
		# Fold above the near lip. Let go before the wrists would enter the bag.
		if fold>0.:
			center=center.lerp(sack.position+hero.global_basis.z*.093+UP*.073,fold)
			tilt=tilt.scaled_local(Vector3.ONE.lerp(Vector3(.42,.5,.45),fold))
		bowl.global_transform=Transform3D(tilt,center)
		support_cloth()
		for i in gathered:
			if crop[i].visible and crop[i].get_parent()!=bowl:
				crop[i].reparent(bowl)
				crop[i].global_position=food_pos(i)
	elif support_weight>0.:
		var withdraw=release_origin-bowl.global_position+hero.global_basis.z*.14*(1.-support_weight)
		support_cloth(support_weight,withdraw)
	if knock>0:
		var mark=TAP+Vector3.BACK*.082*(1.-rap)
		tap_error=contact_pose(hero,1,mark,UP,Vector3.BACK,Contact.anchor(hero,1,"knuckle"),knock)
	if grip>0:
		var leaf=stage._layers.gate
		gate_error=touch(man,0,leaf.to_global(Vector3(1.18,1.12,-.077)),leaf.basis.z,grip)
		if grip>=.999:max_gate_error=maxf(max_gate_error,gate_error)
	if taken:
		coat.position=man.to_global(Vector3(.272,1.01,-.251))
		coat.rotation=Vector3(.21,man.rotation.y-PI/2,-.31)
		touch(man,1,coat.position-UP*.027,UP,1.)
	if sleeve>0:
		man.torso.rotation.x-=.17*sleeve
		touch(man,0,coat.position+Vector3(.063,.165,.035),Vector3.DOWN,sleeve)
		touch(man,1,coat.position-UP*.027,UP,1.)
	if open_palm>0:
		var packet_hand=hero.to_global(Vector3(.227,1.118,-.386).lerp(Vector3(.152,1.08,-.172),packet_stow))
		contact_pose(hero,1,packet_hand,-hero.global_basis.z,UP,Contact.anchor(hero,1,"palm"),open_palm)
	if picking>0:
		# Leave room for the object between the curled fingers and the palm.
		var grip_center=Vector3(.037,-.079,0.) if carried==packet else Vector3(.062,-.091,0.)
		hand_error=contact_pose(man,0,target_hand,Vector3.BACK,Vector3.DOWN,grip_center,picking)
		if follow_food:carried.position=man.hands[0].to_global(grip_center)
	if packet_stow>0:
		packet.position=hero.hands[1].to_global(Contact.anchor(hero,1,"palm"))+UP*.014
	cradle(mother)
	sack.rotation.y=mother.rotation.y
	mother.upper[1].rotation.x=lerpf(.42,2.75,lift)
	mother.lower[1].rotation.x=lerpf(1.46,.29,lift)
	sack.position=palms(mother).lerp(mother.hands[0].global_position,lift)
	var grab=Vector3(-1.13,1.74,2.92)
	if lift>0:
		var reach=minf(1.,lift*2.3)
		grab=grab.lerp(Vector3(-1.13,1.88,3.13),smoothstep(.44,1.,lift))
		hold_line(grab,reach)
	else:
		mother.set_grip(0.)
	for i in 2:
		var end=Vector3((2*i-1)*2.85,2.29,2.8)
		var rope=cords[i]
		rope.position=grab.lerp(end,.5)
		rope.look_at(end)
		rope.scale=Vector3(.019,.019,end.distance_to(grab))
		if lift>.45:
			var point=mother.hands[1].to_global(Contact.anchor(mother,1,"grip"))
			rope_error=maxf(rope_error,point.distance_to(rope.to_global(Vector3(0,0,.5))))
		for j in 4:
			# Keep the centre passage free of hanging fabric.
			var t=(.15+j*.247) if i==0 else (.53+j*.131)
			linen[i*4+j].position=grab.lerp(end,t)
			linen[i*4+j].rotation=Vector3(.05*sin(motion_clock*1.48+j),0.,atan2(end.y-grab.y,absf(end.x-grab.x))*(2*i-1))

func food_pos(i):
	return bowl.to_global(Vector3((i%3-1)*.11,.058+.007*(i%2),-.05+.10*floori(i/3.0)))

func camera(eye,at,lens=42):
	g.cut_cam.position=eye
	g.cut_cam.fov=lens
	g.cut_cam.look_at(at)
	g.cut_cam.make_current()

func release_view():
	handling=""
	g.player.camera.make_current()

func ease_to(seconds,callback):
	var tween=stage.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(callback,0.,1.,seconds)
	await tween.finished

func wait(seconds):
	await stage.get_tree().create_timer(seconds).timeout

func line_up(pos,angle):
	await motion.walk(pos)
	await motion.turn(angle)
	g.player.velocity=Vector3.ZERO

func play(action):
	handling=action
	match action:
		"heel":
			camera(Vector3(-.77,.78,1.26),Vector3(1.38,.36,2.69),44)
			await ease_to(.62,func(k):heel=k)
			await wait(.62)
			await ease_to(.49,func(k):heel=1.-k)
			camera(Vector3(-1.93,1.43,3.16),Vector3(.71,.98,1.42),50)
			g.player._yaw=PI/2
			g.player._orbit()
		"sweep":
			await sweep()
		"collect":
			if g.player.position.x> -2.:await motion.walk(Vector3(-1.72,0,1.22))
			camera(Vector3(-1.92,1.61,2.69),Vector3(-2.96,1.11,1.26),43)
			await line_up(Vector3(-2.596,0,1.278),PI/2)
			await ease_to(.56,func(k):bending=k)
			var start=coat.position
			g.sfx("paper")
			await ease_to(.58,func(k):
				coat.position=start.lerp(held_at(hero),k)+UP*.068*sin(PI*k))
			bending=0.
			holding="coat"
			f.coat=true
			save_step(1)
			await wait(.31)
			camera(Vector3(-2.81,1.38,.27),Vector3(-3.14,.89,.82),34)
			await wait(.76)
			g.player._yaw=PI
			g.player._orbit()
		"doorstep":
			camera(Vector3(-1.15,1.54,-.42),Vector3(1.,1.1,2.74),52)
			await line_up(Vector3(.14,0,2.58),-1.79)
		"hang":
			await hang_scarf()
		"fence":
			# Start at the chopped ends, then turn into the same lit bakery yard.
			await ease_to(1.41,func(k):
				camera(Vector3(-1.64,1.56,9.86-.48*k),Vector3(2.61-.84*k,1.04,6.49-.49*k),44))
		"alley":
			camera(Vector3(1.84,1.63,8.12),Vector3(-3.41,1.33,4.1),48)
			var start=mother.position
			await ease_to(2.66,func(k):
				mother.position=start.lerp(HOME,k)
				mother.rotation.y=-.12-2.52*smoothstep(.86,1.,k)
				camera(Vector3(1.84,1.63,8.12).lerp(Vector3(1.92,1.64,6.7),k),Vector3(-3.41,1.33,4.1).lerp(Vector3(-2.63,1.26,3.31),k),48))
			await wait(.52)
		"knock":
			await line_up(GATE,0)
			camera(Vector3(.89,1.57,-3.81),Vector3(.27,1.31,-4.77),43)
			await ease_to(.34,func(k):knock=k)
			for i in 3:
				await ease_to(.15,func(k):rap=k)
				animate()
				max_tap_error=maxf(max_tap_error,tap_error)
				taps+=1
				if i==0:g.ambience.fx("knock",-9)
				await ease_to(.128,func(k):rap=1.-k)
			await ease_to(.31,func(k):knock=1.-k)
			animate()
			await wait(.17)
		"open":
			camera(Vector3(-.73,1.45,-2.87),Vector3(.08,1.22,-5.07),44)
			await open_gate()
			camera(Vector3(-.57,1.57,-3.99),Vector3(.23,1.26,-5.09),54)
			await ease_to(1.12,func(k):coat_blend=k)
			coat.reparent(stage)
			stage.tree_exiting.disconnect(coat.queue_free)
			f.coat=false
			holding="receiving"
			g.sfx("paper")
			await wait(.38)
		"receive":await receive()
		"homeward":await homeward()
		"wait_up":await wait_up()
		"raid":await night.raid()
		"recover":await night.recover()
		"recognise":await recognise()
		"flight":await flight()
		"return_alone":await night.return_alone()
		"desk":
			stage.boot_scene=false
			await motion.sit_at_table()
	if action not in ["collect","open","sleeve","pour","homeward","wait_up","raid"]:handling=""

func receive():
	# Cut on the rustle of cloth. Also accept the old checkpoint where
	# Emil was carrying six individual potatoes back to his mother.
	await g.scene_ui.dim(1.,.24)
	g.sfx("paper")
	f.coat=false
	f.d4_trade=true
	f.d4_matches=true
	f.d4_potatoes=6
	holding=""
	handling=""
	taken=false
	lift=0.
	gathered=0
	man.hide()
	stage._layers.gate.rotation.y=0.
	coat.hide()
	bowl.hide()
	packet.hide()
	for item in crop:item.hide()
	mother.position=HOME
	mother.rotation.y=PI
	g.player.place_at(Vector3(0,0,4.2),PI)
	save_step(2)
	release_view()
	await g.scene_ui.dim(0.,.29)

func flight():
	# He reaches under her shoulder once before the sound interrupts him.
	var scene=g.grief
	var body=g.npcs.body
	scene.set_process(false)
	var from_hand=scene.to_local(hero.hands[1].global_position)
	var shoulder=scene.to_local(body.torso.to_global(Vector3(-.11,.41,.09)))
	var eye=scene.to_global(Vector3(1.54,.721,.74))
	camera(eye,scene.to_global(Vector3(-.19,.48,-.235)),42)
	await ease_to(1.46,func(k):
		var effort=smoothstep(.64,1.,k)
		hero.torso.rotation.x=-1.05+.14*effort
		body.torso.rotation.x=.026-.067*effort
		scene._hand(1,from_hand.lerp(shoulder,minf(1.,k*1.52))+UP*.035*effort,1.,0.,0.)
		camera(eye+UP*.07*k,scene.to_global(Vector3(-.19,.48,-.235)),42))
	g.ambience.fx("gravel",-11,.9)
	await wait(.56)
	g.ambience.fx("gravel",-10,1.09)
	scene.set_process(true)
	g.mourning(4)
	# Keep the camera on Emil as the steps get closer in the dark.
	await night.hear_steps()
	var retreat=hero.global_position
	scene.set_process(false)
	g.mourning(5)
	await night.break_away(retreat)

func space_out():
	var body=StaticBody3D.new()
	var shape=CollisionShape3D.new()
	var capsule=CapsuleShape3D.new()
	capsule.radius=.54
	capsule.height=1.62
	shape.shape=capsule
	shape.position=UP*.81
	body.collision_layer=4
	body.collision_mask=0
	body.add_child(shape)
	mother.add_child(body)
	g.player.set_collision_mask_value(3,true)

func stride(dt,speed):
	walk_delta=dt
	var travel=g.player.position.distance_to(walked_from)
	if walking:motion.pace(travel)
	motion.mother_steps()
	walked_from=g.player.position
	return minf(5.,travel/maxf(dt,.001)) if walking else speed

# Rotate the existing joints without changing bone length.
func touch(actor,index,point,normal,weight):
	var shoulder=actor.upper[index]
	var elbow=actor.lower[index]
	var wrist=actor.hands[index]
	var origin=shoulder.global_position
	var a=origin.distance_to(elbow.global_position)
	var b=elbow.global_position.distance_to(wrist.global_position)
	var offset=point-normal*.107*wrist.global_basis.y.length()-origin
	var axis=offset.normalized()
	var length=clampf(offset.length(),absf(a-b)+.001,a+b-.001)
	var projection=(a*a-b*b+length*length)/(2*length)
	var side=actor.global_basis.x*(1 if index else -1)
	var bend=(Vector3.DOWN+side*.48).slide(axis).normalized()
	var joint=origin+axis*projection+bend*sqrt(maxf(0.,a*a-projection*projection))
	aim(shoulder,elbow.global_position-origin,joint-origin,weight)
	aim(elbow,wrist.global_position-elbow.global_position,origin+axis*length-elbow.global_position,weight)
	aim(wrist,-wrist.global_basis.y,normal,weight)
	return (wrist.global_position-wrist.global_basis.y*.107).distance_to(point)

func aim(node,dir,target,k):
	var arc=Quaternion(dir.normalized(),target.normalized())
	# Work in the parent's orthonormal frame. Repeated world/local conversions
	# otherwise leave shear in the wrists that compounds with each new pose.
	var frame=node.get_parent().global_basis.orthonormalized()
	var delta=frame.transposed()*Basis(Quaternion.IDENTITY.slerp(arc,k))*frame
	node.basis=(delta*node.basis).orthonormalized()

func open_gate():
	var leaf=stage._layers.gate
	man.visible=true
	man.position=Vector3(.30,0,-5.49)
	await ease_to(.47,func(k):grip=k)
	animate()
	g.sfx("door")
	await ease_to(1.13,func(k):
		leaf.rotation.y=k*1.52
		man.position=leaf.to_global(Vector3(1.,0,-.49))
		man.rotation.y=PI+leaf.rotation.y
		var local=leaf.to_local(man.position)
		gate_clearance=minf(gate_clearance,absf(local.z)))
	await ease_to(.23,func(k):grip=1-k)
	# Step around the free edge of the gate and into the light.
	for dest in [Vector3(-1.08,0,-6.62),Vector3(-.34,0,-6.64),Vector3(.18,0,-5.48)]:
		var start=man.position
		var angle=man.rotation.y
		var dir=dest-start
		await ease_to(.55,func(k):
			man.position=start.lerp(dest,k)
			man.rotation.y=lerp_angle(angle,atan2(-dir.x,-dir.z),minf(1,2*k)))
	var end_angle=man.rotation.y
	await ease_to(.27,func(k):man.rotation.y=lerp_angle(end_angle,PI,k))

func sweep():
	camera(Vector3(-1.17,1.33,1.91),Vector3(.97,.75,3.24),47)
	await line_up(Vector3(1.106,0,3.176),-2.96)
	var broom=stage._layers.broom
	sweeping=true
	await ease_to(.46,func(k):clasp=k)
	var grip_point=Vector3(1.236,.971,3.675)
	var ready=Vector3(.859,.971,3.505)
	await ease_to(.52,func(k):
		broom.position=(ready-grip_point)*k)
	for i in 2:
		g.ambience.fx("paper",-19,.81+.08*i)
		await ease_to(.94,func(k):
			var shift=sin(PI*k)
			var arc=Basis(Vector3.FORWARD,.318*shift)
			var toe=arc*(Vector3(.93,.025,3.64)-grip_point)
			var grip_at=Vector3(ready.x-.128*shift,.036-toe.y,ready.z-.055*shift)
			broom.transform=Transform3D(arc,grip_at-arc*grip_point))
	await ease_to(.52,func(k):broom.position=(ready-grip_point)*(1.-k))
	f.swept=true
	await ease_to(.45,func(k):clasp=1.-k)
	sweeping=false
	save_step(r.step)
	g.player._yaw=PI/2 if not r.step else PI
	g.player._orbit()
	release_view()

func hang_scarf():
	camera(Vector3(.66,1.58,1.55),Vector3(2.22,1.41,3.32),45)
	var start=mother.position
	await ease_to(.42,func(k):mother.rotation.y=lerp_angle(.69,-2.31,k))
	await ease_to(.92,func(k):
		mother.position=start.lerp(Vector3(2.58,0,3.32),k)
		mother.rotation.y=lerp_angle(-2.31,-PI,smoothstep(.62,1.,k)))
	var neck=mother.torso.to_global(Vector3(.036,.48,-.121))
	scarf_point=neck
	await ease_to(.43,func(k):knock=k)
	await ease_to(.12,func(k):mother.set_grip(.76*k))
	mother.gear("none",false)
	scarf.scale.y=.84
	scarf.visible=true
	animate()
	g.sfx("paper")
	await ease_to(.9,func(k):
		scarf_point=neck.lerp(motion.HOOK,k)-Vector3(.057,0.,.067)*sin(PI*k)
		mother.set_grip(.76)
		scarf.scale=Vector3(1.+.35*k,.84+1.76*k,1.))
	animate()
	f.d4_hook=true
	stage._layers.scarf.visible=true
	scarf.visible=false
	await ease_to(.13,func(k):mother.set_grip(.76*(1.-k)))
	await ease_to(.6,func(k):knock=1.-k)
	await wait(.27)
	await ease_to(.67,func(k):mother.rotation.y=lerp_angle(PI,1.17,k))
	camera(Vector3(-1.41,1.44,.34),Vector3(1.13,1.21,3.36),48)
	await motion.turn(PI)
	await wait(.36)

func homeward():
	g.ui.toast("11월 20일 밤   ·   오두막으로 가는 산길")
	walking=true
	await ease_to(3.66,func(k):
		g.player.position.z=12-4.5*k
		mother.position.z=12-4.16*k
		camera(Vector3(1.23,1.67,15.12-4.5*k),Vector3(-.58,1.12,11-4.5*k),46))
	walking=false
	await motion.turn(.84)
	await ease_to(.44,func(k):mother.rotation.y=-.76*k)
	camera(Vector3(-1.67,1.58,5.16),Vector3(-.58,1.15,7.69),40)

func wait_up():
	camera(Vector3(-3.13,1.56,4.33),Vector3(-.55,1.04,7.18),45)
	await motion.turn(0.)
	walking=true
	await ease_to(1.94,func(k):
		g.player.position.z=7.5-2.09*smoothstep(0.,.86,k)
		mother.position.z=7.84-2.4*smoothstep(.16,1.,k)
		mother.rotation.y=-.76*(1.-smoothstep(.0,.2,k))
		camera(Vector3(-3.13+.63*k,1.56,4.33-1.43*k),Vector3(-.55,1.14,7.18-1.95*k),45))
	walking=false
	await motion.turn(.57)
	await ease_to(.46,func(k):mother.rotation.y=-.54*k)
	await wait(.54)

func recognise():
	# Link the heel seen by the door to the shoe beneath the trunk.
	var shoe=g.npcs.body.boot[1].global_position
	camera(shoe+Vector3(1.04,.48,1.22),shoe+Vector3(-.07,.11,.0),34)
	g.ambience.fx("breath",-11,.85)
	await wait(1.14)
	var body=g.npcs.body
	var stance=body.global_transform*Transform3D(Basis(UP,PI*.5),Vector3(.46,0,-.442))
	var start=stance*Vector3(-.24,0,.79)
	camera(Vector3(2.72,1.69,2.39),Vector3(-.67,.67,.15),49)
	if g.player.position.z< -.71:
		if g.player.position.x< -1.8:
			await motion.walk(Vector3(.41,0,minf(-1.43,g.player.position.z)),1.7)
		await motion.walk(Vector3(.5,0,.1),1.55)
	elif g.player.position.x< -.8:
		await motion.walk(Vector3(maxf(-2.14,g.player.position.x),0,1.32),1.32)
		await motion.walk(Vector3(.29,0,1.21),1.32)
	await line_up(start,stance.basis.get_euler().y)
	g.mourning(0)
	g.sfx("breath")

