extends "res://day01/set.gd"

const BOARD = "653e2c"
const LEATHER = "36453f"
const EDGE = "3c261f"
const BRASS = "99673c"
var near_trees
var far_trees
var stanchions
var dust := []
var reflection
var glow_strength

func _row():
	var group=preload("res://day01/set.gd").new()
	add_child(group)
	return group

func build(_notes):
	rng.seed=1117
	illuminate("788896","ffd7a2","c6b999",.024,"afc0d8",.38,"ffd197",.66,V(-17,-78.,0),8.)
	light.shadow_bias=.038
	light.shadow_normal_bias=.86
	light.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	horizon("6a8091","c9c4a8","fedda1","ffe1a3",V(-1,.17,.5),.45)
	light_at(V(.52,1.67,-.68),"ffd3a4",.42,2.16)
	glow_strength=light_at(V(-.54,1.53,-.37),"ffd397",.17,1.37)
	b(.29,-.04,0,2.19,.08,5.,EDGE)
	b(.29,2.29,0,2.19,.12,5.,BOARD)
	b(-.754,.394,0,.17,.792,6.,BOARD)
	b(-.754,2.07,0,.17,.51,6.,BOARD)
	b(.3,1.14,1.66,2.1,2.28,.22,BOARD)
	for j in 22:
		b(.238,.08+j*.094,1.51,2.11,.091,.13,tone(BOARD,.15))
	for z in [-2.06,-1.36,.49,1.59]:
		b(-.751,1.31,z,.18,1.1,.135,BOARD)
		b(-.638,1.3,z,.057,1.11,.041,BRASS)
	for y in [.77,1.69,1.79]:
		b(-.656,y,0,.122,.066,5.,EDGE)
		b(-.59,y+.026,0,.029,.017,5.,BRASS)
	for z in [-1.24,.37]:
		b(-.647,1.24,z,.047,.91,.06,EDGE)
		b(-.613,1.37,z,.028,.376,.025,BRASS)
		for y in [1.26,1.51]:
			cyl(-.585,y,z,.017,.03,.017,"dbad62",0,0,PI*.5)
		b(-.608,.94,z,.05,.226,.04,BRASS)
	for z in [-.97,-.67,-.21,.12]:
		b(-.662,1.744,z,.017,.048,.046,"b69769")
	b(-.615,.785,-.45,.29,.056,1.99,"815337")
	b(-.615,.748,-.45,.27,.023,1.98,EDGE)
	# Seat backs rake away from the actors' shoulders.
	b(.013,.23,0,1.36,.456,.71,EDGE)
	b(.017,.465,-.061,1.28,.065,.5,LEATHER)
	b(.016,.934,.225,1.33,.894,.124,LEATHER,0,.13)
	b(.016,1.393,.283,1.38,.093,.164,EDGE,0,.13)
	b(.016,1.334,.207,1.29,.063,.08,"71513d",0,.13)
	for x in [-.65,.69]:
		b(x,.89,.21,.07,.96,.15,BOARD,0,.13)
		b(x,.683,-.073,.09,.093,.55,"795038")
		cyl(x,.55,-.302,.068,.26,.068,BRASS)
	for i in 11:
		var x=-.57+i*.114
		b(x,.944,.145,.008,.794,.023,"2e3a33",0,.13)
		for j in 3:orb(x,.7+j*.227,.095+j*.031,.021,.021,.016,"634836")
	# Luggage rests above the next row.
	for x in [-.5,1.1]:
		b(x,1.65,.94,.039,.055,1.14,BRASS)
		span(V(x,1.66,.41),V(x,2.17,.68),.034,BRASS)
	for i in 8:span(V(-.52,1.69,.38+i*.135),V(1.13,1.69,.38+i*.135),.03,BRASS)
	_case(-.11,.65,.17,"77553a")
	_case(.673,.61,-.1,"6a4731")
	for i in 20:
		var at=V(randf2(-.52,.55),randf2(.94,1.71),randf2(-.44,.26))
		var w=randf2(.002,.006)
		dust.append([veil(at,Vector2.ONE*w,"ffe7bb",.7,0),at])
	reflection=veil(V(-.56,1.44,-.02),Vector2(1.02,1.02),"ffd590",.2,0)
	_scenery()
	finish()

func _case(x,z,yaw,tint):
	place_at(x,1.85,z,yaw)
	b(0,0,0,.635,.28,.398,tint)
	for s in [-1.,1.]:
		b(s*.21,0,0,.037,.29,.41,"4f3022")
		b(s*.21,.014,-.21,.043,.052,.022,BRASS)
	b(0,.01,-.228,.147,.033,.027,EDGE)
	end()

func _scenery():
	far_trees = _row()
	near_trees = _row()
	stanchions = _row()
	b(-21.,-5.67,0,38.,4.45,170.,"6f7863")
	for k in 19:
		orb(-53.,-7.,-20.+5.1*k,19,randf2(23,36),18,"627179")
	for k in 160:
		far_trees.pine(randf2(-30,-18),-7.,randf2(-72,53),randf2(6.1,12.3),"364854")
	for k in 36:
		near_trees.pine(randf2(-16,-9),-4.,randf2(-64,33),randf2(4.4,7.15),"414e48")
	for k in range(-5,3):
		var z=k*16.15
		stanchions.cyl(-5.2,1,z,.235,11.,.235,"453328")
		stanchions.b(-5.2,3.41,z,1.53,.152,.14,"594733")
		stanchions.wire(V(-5.2,3.22,z),V(-5.2,3.22,z+16.15),.47,.028,"3c3030")
	for group in [near_trees,far_trees,stanchions]:
		group.finish()
		for mesh in group.get_children():
			if mesh is GeometryInstance3D:mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func sit(host):
	host.hero.gear("none",false)
	host.anna.gear("none",true)
	host.hero.global_position=position+V(-.264,.0,0)
	host.anna.global_position=position+V(.258,.0,0)
	host.anna.rotation.y=.15
	host.hero.rotation.y=-.055
	for actor in [host.anna,host.hero]:actor.animate(0.,0.,"sit")

func frame(t,host,dt):
	clouds.set_shader_parameter("sky_clock",t)
	for group in [near_trees,far_trees,stanchions]:group.position.z=t*10.4
	var lift=smoothstep(.97,2.71,t)
	var look=smoothstep(1.93,3.58,t)
	var mother=smoothstep(2.7,4.08,t)
	var rock=.013*sin(4.19*t)+.004*sin(12.1*t)
	for actor in [host.anna,host.hero]:
		actor.animate(dt,0.,"sit")
		actor.torso.rotation.z+=rock
		actor.torso.rotation.x+=.011*cos(4.19*t)
	var emil=host.hero
	var anna=host.anna
	emil.expression(1.-smoothstep(.78,1.21,t),.17,.08,0.,.16,Vector2.ZERO)
	emil.torso.rotation.x+=lerpf(-.12,.096,lift)
	emil.head.rotation.x+=lerpf(-.24,.32,lift)
	emil.head.rotation.y-=.93*look
	emil.torso.rotation.y-=.29*look
	emil.head.rotation.z+=.14*(1.-lift)-.057*look
	anna.torso.rotation.x+=.12
	anna.torso.rotation.y+=.17*mother
	anna.head.rotation.y+=.08+.84*mother
	anna.head.rotation.x+=.079+.18*(1.-mother)-.061*sin(PI*smoothstep(4.1,4.84,t))
	var ridge=pow(maxf(0.,cos(4.04*t-.61)),12.)
	light.light_energy=.61-.38*ridge
	glow_strength.light_energy=.11-.063*ridge
	for i in dust.size():
		dust[i][0].position=dust[i][1]+V(.05*sin(t+i),.035*cos(t*.85-i),0)
	var u=.66*clampf(t/5.6,0.,1.)+.34*smoothstep(0.,5.6,t)
	var eye=V(.83-.72*u,1.285+.081*u,-1.54+.18*u)
	var center=V(-.18+.141*u,1.159+.048*u,-.066)
	host.view(position+eye,position+center,29.6+2.6*u)
	host.cut_cam.rotate_object_local(Vector3.BACK,-.37*rock)
