extends RefCounted

# Only alive in the day-four mountain region. The shared player stays locked.
const UP=Vector3.UP
const FALL=Vector3(.64,0.,6.15)
const BEND=Vector3(-3.76,0.,-14.18)
const RIDGE=Vector3(-3.73,0.,-20.8)
var g
var d:
	get:return g.fourth
var prone=false
var awake=0.
var raising=-1.
var panic=0.
var glance=0.
var footfalls=0
var impact=Vector3.ZERO
var bomb
var phase=""

func _init(game):
	g=game

func prepare():
	g.r.flags.d4_potatoes=0
	if g.r.step==0:
		g.player.place_at(FALL,0.)
		prone=true
		g.env.tonemap_exposure=.29
		d.camera(FALL+Vector3(1.1,1.28,1.75),FALL+Vector3(.08,.19,0),43)
	else:
		g.r.flags.d4_thorns=true
		var past=g.r.flags.get("d4_rest",false)
		g.player.place_at(Vector3(-3.62,0,-17.94) if past else d.HIDE,0.)
		panic=1.
		if past:follow_ridge()
		else:face_back()

# Keep a single visible descent and a single sound/flash at the point of impact.
func raid():
	phase="incoming"
	var plane=AudioStreamPlayer.new()
	g.stage.add_child(plane)
	plane.stream=load("res://core/weather/plane.ogg")
	plane.volume_db=-23
	plane.play()
	g.stage.create_tween().tween_property(plane,"volume_db",-5.,2.65)
	var anna=d.mother
	var eye=Vector3(1.04,1.22,10.06)
	var target=Vector3(-.59,1.22,5.36)
	d.camera(eye,target,44)
	await d.wait(.8)
	g.ambience.fx("whistle",-14,.86)
	await d.ease_to(1.22,func(k):
		anna.rotation.y=lerp_angle(-.54,.14,k)
		d.motion.set_facing(lerp_angle(.57,.94,k))
		d.camera(eye-Vector3(0,.25,0)*k,target+UP*.81*k,44+6*k))
	impact=anna.global_position+Vector3(-.54,.035,-.52)
	bomb=d.group()
	d.prop(bomb,Vector3.ZERO,Vector3(.207,.76,.207),"3f4343",true)
	d.prop(bomb,UP*.24,Vector3(.185,.077,.185),"bf985c",true)
	for i in 2:
		var vane=d.prop(bomb,UP*.328,Vector3(.325,.206,.024),"535357")
		vane.rotation.y=i*PI*.5
	var light=OmniLight3D.new()
	g.stage.add_child(light)
	light.light_color=Color("ffcf8c")
	light.omni_range=3.5
	light.light_energy=.84
	light.shadow_enabled=false
	# +Y is the tail. The nose leads on a downward accelerating arc.
	var descent=g.stage.create_tween()
	descent.tween_method(func(k):
		var left=1.-k
		bomb.position=impact+Vector3(-2.48*left,.375+4.75-2.15*k-2.6*k*k,-.52*left)
		bomb.rotation.z=atan2(2.48,2.15+5.2*k)
		light.position=bomb.position+Vector3(.31,.23,.55)
		if k>.31 and phase=="incoming":
			phase="falling"
			g.ui.show_line("안나","에밀!",false)
		d.raid_duck=smoothstep(.42,1.,k)
		anna.rotation.y=lerp_angle(.14,-1.34,smoothstep(.25,1.,k))
		d.camera(eye-Vector3(0,.25,.29*k),target+UP*(.81-1.06*k*k),50.),0.,1.,1.13)
	await descent.finished
	# Store the post-impact checkpoint in both slots before revealing the flash.
	d.f.blast=true
	d.f.d4_potatoes=0
	d.save_step(0,true)
	phase="impact"
	bomb.hide()
	g.ui.clear_panel()
	g.ambience.silence()
	g.sfx("blast")
	plane.stop()
	light.position=impact+UP*.71
	light.omni_range=10.
	light.light_energy=31.
	var dust=g.stage._puffs(impact,Color("826044"),.78,18,.78)
	dust.preprocess=0.
	dust.explosiveness=.94
	dust.initial_velocity_min=2.8
	dust.initial_velocity_max=6.1
	dust.one_shot=true
	dust.restart()
	var at=target-UP*.25
	var shock=g.stage.create_tween()
	shock.tween_method(func(k):
		var force=(1.-k)*(1.-k)
		light.light_energy=31.*force
		d.camera(eye+Vector3(.17*sin(k*25.)*force,-.25+.18*sin(34.*k)*force,.45*k-.29),at+UP*(sin(32.*k)*.41*force-.39*k),50.+8.*k)
		g.cut_cam.rotate_object_local(Vector3.BACK,-.19*k),0.,1.,.38)
	await d.wait(.067)
	g.scene_ui.pulse()
	await g.scene_ui.dim(1.,.26)
	await d.wait(1.22)

func pose():
	var h=g.hero
	if prone:
		# Supine, head uphill, one knee bent. Keep the pack beneath the shoulders.
		h.pelvis.position=Vector3(0,.175,0)
		h.pelvis.rotation=Vector3(PI*.5,PI*.5,0.)
		h.torso.rotation=Vector3(-.027-.012*sin(h.clock*2.),.017,.012)
		h.head.rotation=Vector3(.06-.16*awake,-.32-.67*awake,.08)
		for i in 2:
			var side=2*i-1
			h.hip[i].rotation=Vector3(.092+.28*i,-.15*side,.124*side)
			h.leg[i].rotation=Vector3(-.29-.53*i,0.,0.)
			h.boot[i].rotation=Vector3(-.18,-.27*side,0.)
			h.upper[i].rotation=Vector3(-.17,-.15*side,side*(.48+.36*i))
			h.lower[i].rotation=Vector3(-.04+.21*awake,.08,side*(.28+.43*i))
			h.hands[i].rotation=Vector3(0.,side*1.08,0.)
		h.expression(1.-awake,.78,.22,0.,.42,Vector2(-.21,.14))
	elif raising>=0.:
		d.motion.brace(raising)
		h.expression(.12,.87,.48,0.,.28,Vector2(-.29,-.35))
	elif panic>0.:
		h.expression(0.,.98,.68+.17*sin(h.clock*7.),0.,.09,Vector2(.41*glance,-.21))
		h.head.rotation.y+=glance*.89
		h.head.rotation.x+=.23 if phase=="alarm" else -.12*panic
		h.torso.rotation.y+=.32*glance
		h.torso.rotation.x-=.09*panic

func recover():
	phase="ground"
	g.sfx("ring")
	await d.wait(.74)
	g.sfx("breath")
	await d.ease_to(1.52,func(k):
		awake=k-.52*(1.-smoothstep(.0,.21,absf(k-.65)))
		g.env.tonemap_exposure=.29+.32*k
		d.camera(FALL+Vector3(1.1-.19*k,1.28-.53*k,1.75-.57*k),FALL+Vector3(.08+.36*k,.19,0),43.-6.*k))
	# View from the ground. The horizon levels before the body resolves.
	phase="sight"
	g.hero.hide()
	var lens=FALL+Vector3(.55,.31,-.08)
	var focus=g.npcs.body.torso.to_global(Vector3(0,.33,0.))
	var direction=(focus-lens).normalized()
	await d.ease_to(3.12,func(k):
		var eye=lens+Vector3(-.09*k,.16*k,0.)
		var look=direction.rotated(UP,-1.03*(1.-k))+UP*.46*pow(1.-k,2.)
		d.camera(eye,eye+look,62.-33.*smoothstep(.23,1.,k))
		g.cut_cam.rotate_object_local(Vector3.BACK,-1.12*(1.-k))
		g.env.tonemap_exposure=.61+.45*k-.31*(1.-smoothstep(.0,.09,absf(k-.25))))
	await d.wait(.85)
	phase="rise"
	g.ambience.fx("breath",-9,.85)
	prone=false
	raising=0.
	await d.ease_to(.66,func(k):
		d.camera(lens+Vector3(-.09,.16+.29*k,-.25*k),focus,29.+8.*k))
	g.hero.show()
	await d.ease_to(1.23,func(k):
		raising=k
		d.camera(FALL+Vector3(1.42,.85+.83*k,1.53),FALL+Vector3(-.48,.51+.36*k,-1.81),48.))
	raising=-1.
	phase="approach"
	await d.motion.walk(Vector3(.36,0,1.48),2.24)

func hear_steps():
	phase="search"
	# Footsteps tighten and grow louder. No lamp, silhouette or voice.
	for beat in [[.58,-16.,.88],[.52,-14.,.99],[.49,-12.,.90],[.46,-10.,1.02],[.39,-8.,.93],[.36,-6.,.97]]:
		await d.wait(beat[0])
		g.ambience.fx("gravel",beat[1],beat[2])
		footfalls+=1
	await d.wait(.24)

func break_away(retreat):
	phase="alarm"
	g.player.place_at(Vector3(retreat.x,0,retreat.z),2.5)
	g.forced_pose="crouch"
	g.hero.animate(0.,0.,"crouch")
	panic=1.
	g.ambience.fx("breath",-7,1.14)
	glance=.71
	await d.ease_to(.83,func(k):
		glance=.71+.11*k
		d.camera(g.player.position+Vector3(-.31,1.01,1.38-.17*k),g.player.position+UP*.94,36.))
	glance=0.
	d.camera(Vector3(2.86,1.93,-4.17),Vector3(-1.9,.6,-.76),53)
	await d.motion.turn(.12)
	phase="break"
	var start=g.player.position
	g.forced_pose="run"
	d.walking=true
	# One acceleration, no stop at the old hide/control handoff.
	var dash=g.stage.create_tween()
	dash.tween_method(func(k):
		var u=k*k/.32 if k<.16 else k-.08
		g.player.position=start.lerp(d.HIDE,u/.92)
		d.camera(Vector3(2.86,1.93,-4.17-5*k),Vector3(-1.54,.88,-.93-4.71*k),53),0.,1.,1.91)
	await dash.finished
	d.save_step(1)
	await return_alone()

func follow_ridge():
	var p=g.player.position
	d.camera(p+Vector3(-1.27,1.54,2.77),p+Vector3(.1,.84,-.41),47)

func face_back():
	var p=g.player.position
	d.camera(p+Vector3(1.45,1.22,-2.62),p+Vector3(0.,.94,0.),48.)

func return_alone():
	phase="ridge"
	panic=1.
	g.forced_pose="run"
	d.walking=true
	if g.player.position.z> -14.:
		var start=g.player.position
		var run=g.stage.create_tween()
		run.tween_method(func(k):
			g.player.position=start.lerp(BEND,k)
			d.motion.set_facing(lerp_angle(.23,.0,smoothstep(.77,1.,k)))
			glance=sin(PI*k)
			face_back(),0.,1.,1.91)
		await run.finished
	phase="crest"
	g.ambience.fx("breath",-12,1.06)
	var from=g.player.position
	var cross=g.stage.create_tween()
	cross.tween_method(func(k):
		g.player.position=from.lerp(RIDGE,k)
		glance=.53*sin(PI*k)
		d.motion.set_facing(.025)
		follow_ridge(),0.,1.,from.distance_to(RIDGE)/3.71)
	await cross.finished
	# Cut across the unseen stretch of road. Carry the last steps over black.
	phase="cut"
	var last=g.stage.create_tween()
	last.tween_method(func(k):
		g.player.position=RIDGE+Vector3.FORWARD*.88*k
		follow_ridge(),0.,1.,.24)
	await g.scene_ui.dim(1.,.24)
	d.walking=false
	g.forced_pose=""
	panic=0.
	g.ambience.fx("step",-14,.98)
	await d.wait(.24)
	g.ambience.fx("step",-17,.93)
	await d.wait(.32)
	g.ambience.fx("door",-16,.85)

