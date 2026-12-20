extends RefCounted
const Contact=preload("res://continuity/hand_contact.gd")

# Both seat fronts face down the trail (+Z). Feet stay at the approach marks.
const MOTHER=Vector3(-1.54,0,-16.13)
const EMIL=Vector3(-2.49,0,-16.13)
const PAD=Vector3(-2.04,.526,-15.99)
const BAG=Vector3(-3.06,.025,-15.57)
var g
var mother=0.
var boy=0.
var glance=0.
var listening=0.
var reach=0.
var bend=0.
var walking=false
var pad
var pack
var speaker=""
var mother_turn=PI-.22
var boy_turn=PI+.22

func _init(game):
	g=game

func front(seat,yaw):
	return seat+Vector3.FORWARD.rotated(Vector3.UP,yaw)*.392

func direction(actor,angle):
	if actor==g.hero:
		g.player.facing=angle
		actor.rotation.y=angle
	else:actor.rotation.y=angle

func animate_over(duration,fn):
	var t=g.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_method(fn,0.,1.,duration)
	await t.finished
	fn.call(1.)

func turn(actor,angle):
	var old=actor.rotation.y
	var span=absf(angle_difference(old,angle))
	if span<.035:return
	await animate_over(.15+.155*span,func(t):direction(actor,lerp_angle(old,angle,t)))

func stride(actor,dest,speed):
	var node=g.player if actor==g.hero else actor
	var diff=dest-node.position
	if diff.length()<.06:return
	await turn(actor,atan2(-diff.x,-diff.z))
	await g.third.walk_to(node,dest,speed)

func load_pad():
	pad=g.anna.make_bag("anna")
	g.stage.add_child(pad)
	pad.rotation.x=-PI/2
	pad.scale=Vector3(1.,1.,.78)
	pad.position=PAD
	g.anna.gear("none",true)

func restore():
	load_pad()
	mother=1.
	g.anna.position=MOTHER
	direction(g.anna,mother_turn)
	g.anna.animate(0.,0.,"sit")

func settle(actor,t):
	var is_mother=actor==g.anna
	var seat=MOTHER if is_mother else EMIL
	var yaw=mother_turn if is_mother else boy_turn
	var node=actor if is_mother else g.player
	node.position=front(seat,yaw).lerp(seat,t)
	if is_mother:mother=t
	else:boy=t
	# Tween updates run after the normal pose pass. Solve at the new root this frame.
	pose(actor,t,-1 if is_mother else 1)

func pose(actor,t,side):
	if t<=0. and actor.previous!="sit":return
	var dip=sin(PI*t)
	var height=lerpf(.842,.553 if side<0 else .629,t)-.024*dip
	actor.pelvis.position=Vector3(0,height,0)
	actor.torso.rotation.x=-.07-(.086 if side<0 else .24)*t-.43*dip+.008*sin(actor.clock*2.)
	var facing=glance*t
	var active=speaker==actor.kind
	actor.torso.rotation.y=side*.17*facing
	actor.head.rotation.y=side*(.74*facing+.12*t)+.032*sin(actor.clock*1.17)
	actor.head.rotation.x=.27*dip+t*(-.08+.16*listening+.028*sin(actor.clock*(4. if active else 1.8)))
	actor.head.rotation.z=side*t*(.046+.08*listening)
	for i in 2:
		var sign_x=2*i-1
		var advance=.392*t/actor.actor_scale-sign_x*.03
		var angles=actor._joint(height-.084,advance,.39,.37)
		actor.hip[i].rotation=Vector3(angles.x,0,sign_x*.025)
		actor.leg[i].rotation=Vector3(angles.y,0,0)
		actor.boot[i].rotation=Vector3(-angles.x-angles.y,-sign_x*.063,-actor.hip[i].rotation.z)
		actor.upper[i].rotation=Vector3(-.14+.59*t+.35*dip,0,sign_x*.14)
		actor.lower[i].rotation=Vector3(.22+.66*t,0,0)

		var weight=smoothstep(.34,.97,t)
		if weight<=0.:continue
		var axis=actor.global_basis
		var target=actor.leg[i].global_position+axis.z*.104+Vector3.UP*.092
		var finger=(-axis.z-axis.x*sign_x*.34).normalized()
		if side<0 and i==0:
			# Anna braces on the free outer edge of the stone.
			target=Vector3(-1.235,.566,-16.078)
			finger=Vector3(.52,0,.85).normalized()
		elif side<0:
			weight*=1.-reach
		var x=Vector3.UP*sign_x
		if side>0:
			# Rest on the slope of the padded trousers just above the kneecap.
			target=actor.leg[i].global_position+axis.z*.06+Vector3.UP*.134
			x=(Vector3.UP+finger*.39).normalized()*sign_x
			finger=(finger-Vector3.UP*.39).normalized()
		var y=-finger
		Contact.reach(actor,i,target,Basis(x,y,x.cross(y)),weight,Contact.anchor(actor,i,"palm"))

func animate():
	if walking:return
	if g.mode=="dialog":
		speaker="anna" if g.ui.headline=="안나" else "emil"
	pose(g.anna,mother,-1)
	pose(g.hero,boy,1)
	if reach>0. and is_instance_valid(pad):
		g.anna.torso.rotation.z+=.32*reach
		g.anna.torso.rotation.y-=.36*reach
		g.third.touch(g.anna,pad.position+Vector3(.15,.073,-.10),Vector3.DOWN,reach)
	if bend>0. and is_instance_valid(pack):
		g.third.touch(g.hero,pack.position+Vector3(0,.36,0),Vector3.DOWN,bend)

func sit_anna():
	var a=g.anna
	await turn(a,mother_turn)
	var old=a.packs.anna.global_transform
	load_pad()
	var final=pad.global_transform
	g.ambience.fx("paper",-17,.77)
	await animate_over(.87,func(t):
		pad.global_transform=old.interpolate_with(final,t)
		pad.position+=Vector3(-.21,.09,.26)*sin(PI*t)
		reach=smoothstep(.04,.47,t))
	g.third.seated=true
	await animate_over(1.03,func(t):
		reach=1.-smoothstep(.06,.94,t)
		settle(a,t))
	g.ambience.fx("paper",-18,.7)

func rest():
	var player=g.player
	var actor=g.hero
	var pos=player.position
	# Approach around the end of the stone, never across Anna's knees.
	if pos.z< -15.94:
		if pos.x> -1.51:
			await stride(actor,Vector3(-.87,0,-15.),1.52)
		else:
			await stride(actor,Vector3(-3.52,0,pos.z),1.58)
			await stride(actor,Vector3(-3.52,0,-15.1),1.58)
	if player.position.x> -2.08:
		await stride(actor,Vector3(-2.33,0,-14.76),1.55)
	g.third.view(Vector3(-3.57,1.54,-12.7),Vector3(-2.04,.93,-16.04),43)
	await stride(actor,front(EMIL,boy_turn),1.38)
	await turn(actor,boy_turn)
	# Take the pack off over the outer shoulder. Use its actual world transform.
	var start=actor.packs.emil.global_transform
	pack=actor.make_bag("emil")
	g.stage.add_child(pack)
	actor.gear("none",true)
	var final=Transform3D(Basis(Vector3.UP,PI-.39),BAG)
	g.forced_pose="crouch"
	g.ambience.fx("paper",-16,.87)
	await animate_over(.96,func(t):
		pack.global_transform=start.interpolate_with(final,t)
		pack.position+=Vector3(-.19,.08,.24)*sin(t*PI)
		bend=smoothstep(.08,.48,t)*(1.-smoothstep(.79,1.,t)))
	g.ambience.fx("knock",-22,.69)
	g.forced_pose="idle"
	await animate_over(.36,func(t):reach=t)
	g.ambience.fx("paper",-16,.83)
	await animate_over(.66,func(t):
		pad.position=PAD.lerp(Vector3(EMIL.x,.519,-15.99),t)
		reach=1.-smoothstep(.43,1.,t))
	g.forced_pose="sit"
	await animate_over(1.05,func(t):settle(actor,t))
	await animate_over(.68,func(t):
		glance=t
		g.cut_cam.position=Vector3(-3.57,1.54,-12.7).lerp(Vector3(-2.58,1.29,-13.00),t)
		g.cut_cam.look_at(Vector3(-2.02,.93-.17*t,-16.04)))
	g.ambience.fx("paper",-19,.83)

func bell():
	speaker=""
	g.ambience.fx("chime",-9,.8)
	await g.third.pause(.28)
	await animate_over(.86,func(t):
		glance=1.-t
		listening=t)
	await g.third.pause(.96)

func look_back():
	await animate_over(.61,func(t):
		glance=t
		listening=1.-t)

func leave():
	speaker=""
	await animate_over(.49,func(t):glance=1.-t)
	g.third.view(Vector3(-3.94,1.64,-12.66),Vector3(-2.08,.92,-16.),47)
	await animate_over(1.42,func(t):
		settle(g.hero,1.-smoothstep(0.,.71,t))
		settle(g.anna,1.-smoothstep(.26,1.,t)))
	g.forced_pose=""
	g.third.seated=false
	# Cut on the sound of shouldering their bags to the same path just uphill.
	g.ambience.fx("paper",-15,.81)
	await g.scene_ui.dim(1,.44)
	walking=true
	pack.hide()
	pad.hide()
	g.hero.gear("emil",true)
	g.anna.gear("anna",true)
	g.player.position=Vector3(-3.17,0,-17.98)
	g.anna.position=Vector3(-2.14,0,-17.4)
	g.last_pos.anna=g.anna.position
	direction(g.hero,0.)
	direction(g.anna,.09)
	g.third.view(Vector3(-3.22,1.51,-14.32),Vector3(-2.94,1.09,-19.51),43)
	g.scene_ui.dim(0,.47)
	g.third.control_speed=1.31
	var steps=g.create_tween().set_parallel()
	steps.tween_property(g.player,"position",Vector3(-3.17,0,-20.73),2.1)
	steps.tween_property(g.anna,"position",Vector3(-2.33,0,-19.79),1.74).set_delay(.36)
	for delay in [.23,.89,1.55]:
		steps.tween_callback(func():g.ambience.fx("step",-17,1.06)).set_delay(delay)
		steps.tween_callback(func():g.ambience.fx("step",-14,.77)).set_delay(delay+.32)
	await steps.finished
	g.third.control_speed=0.
