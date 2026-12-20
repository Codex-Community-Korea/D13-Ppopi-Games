extends RefCounted

const Contact=preload("res://continuity/hand_contact.gd")

# The gameplay camera and the two actors stay alive across every cut.
var g
var film=""
var clock=0.0
var stats={}
var scene:
	get:return g.stage
var emil:
	get:return g.hero
var anna:
	get:return g.anna
var player:
	get:return g.player

func play(id):
	film=id
	clock=0
	match id:
		"raid":await raid()
		"shelter":await under_tree()
		"knock","shutter":await knock(id=="shutter")
		"latch":await latch()
		"seat":await seated()
		"family_out","family_in":
			if g.r.day==1 and g.r.place=="cabin":await family_print(id=="family_in")
		"pantry":await pantry()
		"bell":await bell()
		"home":await home()
		"pour","fetch_pail","pump","inspect","lift","return_water","dry","pack":await g.water.film(id)
	g.note.words=""
	film=""
	if is_instance_valid(anna):g.cast.last.anna=anna.position

func next():
	await g.get_tree().physics_frame
	var dt=g.get_physics_process_delta_time()
	clock+=dt
	return dt

func intertitle(title,caption,seconds):
	var layer=CanvasLayer.new()
	layer.layer=8
	g.add_child(layer)
	var plate=Control.new()
	layer.add_child(plate)
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plate.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for spec in [[title,47,g.note.serif,-58,Color("f5edda")],[caption,19,g.note.sans,38,Color("d3ba8d")]]:
		var l=Label.new()
		plate.add_child(l)
		l.text=spec[0]
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_override("font",spec[2])
		l.add_theme_font_size_override("font_size",spec[1])
		l.add_theme_color_override("font_color",spec[4])
		l.anchor_top=.5
		l.anchor_bottom=.5
		l.anchor_right=1.
		l.offset_top=spec[3]
		l.offset_bottom=spec[3]+80
	var hair=ColorRect.new()
	plate.add_child(hair)
	hair.set_anchors_preset(Control.PRESET_CENTER)
	hair.offset_left=-27
	hair.offset_right=27
	hair.offset_top=19
	hair.offset_bottom=20
	hair.color=Color("ab8a58")
	plate.modulate.a=0
	var t=g.create_tween()
	t.tween_property(plate,"modulate:a",1.,.54)
	t.tween_interval(seconds)
	t.tween_property(plate,"modulate:a",0.,.49)
	await t.finished
	layer.queue_free()

func morning():
	film="morning"
	await intertitle("둘째 날 아침","1944년 11월 18일     ·     오전 7시 35분",1.6)
	film=""

func raid():
	var people=g.cast.refugee
	var starts=[]
	for a in people:starts.append(a.position)
	var old=player.position
	var a0=anna.position
	var fragments=[]
	var debris=StandardMaterial3D.new()
	debris.albedo_color=Color("69513a")
	var rng=RandomNumberGenerator.new()
	rng.seed=1744
	for i in 34:
		var plank=MeshInstance3D.new()
		var shape=BoxMesh.new()
		shape.size=Vector3(rng.randf_range(.19,1.21),.067,rng.randf_range(.04,.15))
		shape.material=debris
		plank.mesh=shape
		plank.visible=false
		scene.add_child(plank)
		var velocity=Vector3(rng.randf_range(-5,5),rng.randf_range(3,8.5),rng.randf_range(-2.2,2.9))
		fragments.append([plank,velocity,rng.randf_range(-.05,.32)])
	var smoke=g.stage._puffs(Vector3(-2,0,12.2),Color("928274"),2.28,44,3.6)
	smoke.visible=false
	smoke.emitting=false
	g.sfx("plane")
	g.view(Vector3(-2.03,1.75,9.68),Vector3(.46,1.63,-6.4),54)
	var flags={}
	while clock<10.05:
		var dt=await next()
		if clock<2.25:
			g.cut_cam.position.z=9.68-clock*.66
			g.cut_cam.look_at(Vector3(.46,1.63+.88*sin(clock*1.32),-6.4))
			if clock>.69:g.say("피란민/비행기다! 엎드려!")
		elif not flags.has(0):
			flags[0]=true
			g.cast.air_raid()
			g.note.words=""
			g.view(Vector3(-3.21,2.78,7.05),Vector3(.51,.26,-3.75),59)
		elif clock>4.1 and not flags.has(1):
			flags[1]=true
			g.view(Vector3(4.61,2.21,5.93),Vector3(.1,1,12.53),61)
			g.say("피란민/다리가 끊겼어! 뒤로, 뒤로!")
			g.sfx("siren")
		elif clock>5.58 and not flags.has(2):
			flags[2]=true
			smoke.visible=true
			smoke.emitting=true
			smoke.restart()
			g.sfx("blast")
			g.cast.scene_flash()
			g.note.words=""
		elif clock>6.09 and not flags.has(3):
			flags[3]=true
			g.say("안나/에밀! 도로에서 벗어나! 숲으로!")
			g.view(Vector3(5.52,1.64,11.84),Vector3(1.39,.91,7.21),59)
		elif clock>8.34 and not flags.has(4):
			flags[4]=true
			g.view(Vector3(2.21,1.52,10.4),Vector3(8.2,1.72,8.92),62)
			g.say("에밀/엄마, 이쪽이야!")
		if clock>2.26 and clock<5.24:
			for chunk in fragments:
				var t=clock-2.38-chunk[2]
				chunk[0].position=Vector3(0,.31,-2.5)+chunk[1]*t+Vector3.DOWN*4.9*t*t
				chunk[0].rotation=Vector3(t*chunk[1].y,t*chunk[1].x,t*chunk[1].z)
				chunk[0].visible=t>0 and chunk[0].position.y> -4.77
		for i in people.size():
			var a=people[i]
			var age=clock-2.78-.154*i
			var origin=starts[i]
			var pace=0.0
			# Turn first, then accelerate away down the same side of the road.
			var goal=Vector3((-1.49 if i%2==0 else 1.53)+sin(i*3.87)*.24,0,32.9)
			if age>-.33:g.cast.aim(a,goal,dt*1.92)
			if age>0:
				var last=a.position
				var run_time=age*age/.62 if age<.31 else age-.155
				a.position=origin.move_toward(goal,run_time*(3.65-.15*i))
				pace=a.position.distance_to(last)/dt
				a.visible=a.position.z<28.5
			a.animate(dt,pace,"run" if pace>.04 else ("crouch" if clock>1.57 else "idle"))
		var speed=0.
		if clock>6.18:
			var t=clock-6.18
			var end=Vector3(12.0,1,9.89)
			var prev=player.position
			player.position=old.move_toward(end,t*3.87)
			player.position.y=scene.ground_at(player.position.x,player.position.z)
			anna.position=a0.move_toward(end+Vector3(0,0,-1.28),t*3.64)
			anna.position.y=scene.ground_at(anna.position.x,anna.position.z)
			g.cast.space_out()
			g.cast.aim(emil,end,dt*2)
			g.cast.aim(anna,end,dt*2)
			speed=player.position.distance_to(prev)/dt
			if clock<8.34:g.cut_cam.look_at(player.position+Vector3(.53,.87,-.38))
		var pose="run" if speed>1 else ("crouch" if clock>=1.67 else "idle")
		emil.animate(dt,speed,pose)
		anna.animate(dt,speed,pose)
		if clock>9.35 and not flags.has(5):
			flags[5]=true
			g.scene_ui.dim(1,.64)
	g.note.words=""
	g.cast.reset()
	stats.raid=true

func pose_nodes(actor):
	return [actor.pelvis,actor.torso,actor.head,actor.hip[0],actor.hip[1],actor.leg[0],actor.leg[1],actor.boot[0],actor.boot[1],actor.upper[0],actor.upper[1],actor.lower[0],actor.lower[1],actor.hands[0],actor.hands[1]]

func seated():
	g.cast.seat()
	var views=scene.shots.table
	g.view(views[0]+Vector3(-.45,.25,.22),views[1],49)
	var actors=[emil,anna]
	var seats=[g.pts.emil_table,g.pts.anna_table]
	var origins=[Vector3(-.44,0,-.27),Vector3(-.28,0,.27)]
	var initial=[[],[]]
	var low=[false,false]
	var stood=[false,false]
	var stages=[player,anna]
	while clock<2.82:
		var dt=await next()
		var sweep=smoothstep(0,2.82,clock)
		g.cut_cam.position=views[0]+Vector3(-.45,.25,.22)*(1-sweep)
		g.cut_cam.look_at(views[1].lerp(views[1]+Vector3.UP*.15,1-sweep))
		g.cut_cam.fov=49-2*sweep
		for i in 2:
			var a=actors[i]
			var t=clock-.27*i
			var near=smoothstep(.07,.87,t)
			var sit=smoothstep(1.05,2.13,t)
			var offset=origins[i]
			offset.x*=1-near
			offset.z*=1-sit
			stages[i].position=seats[i]+offset
			a.rotation.y=PI*i-.42*(1-near)
			if t<1.05:
				a.animate(dt,.66 if t>0 and t<.73 else 0.,"walk" if t>.0 and t<.73 else "idle")
				stood[i]=true
				continue
			var bones=pose_nodes(a)
			if initial[i].is_empty():
				for b in bones:initial[i].append(b.transform)
				if i==0:g.sfx("creak")
			a.animate(dt,0.,"sit")
			for j in bones.size():
				var joint=bones[j]
				joint.transform=initial[i][j].interpolate_with(joint.transform,sit)
			var knee=sin(PI*sit)
			a.torso.rotation.x-=.31*knee
			a.pelvis.position.y-=.037*knee
			for k in 2:
				a.hip[k].rotation.x+=.138*knee
				a.leg[k].rotation.x-=.207*knee
				a.boot[k].rotation.x+=.069*knee
			if sit>.99:low[i]=true
	stats.sit=stood[0] and stood[1] and low[0] and low[1]
	g.look_shot("table")

# Move the existing silver print and its backing together. The image and the
# diary flag survive the return to the pocket independently of the prop.
func family_print(stow:bool):
	var family=scene._layers.Family
	var rest=Transform3D(Basis(Vector3.UP,-1.183),g.pts.table+Vector3(-.25,.822,.07))
	var edge=Vector3(.133,.004,0.)
	var pocket_basis=Basis(Vector3.UP,Vector3.FORWARD,Vector3.LEFT)
	var grasp=Basis(Vector3.FORWARD,Vector3.RIGHT,Vector3.DOWN)
	var press=Basis(Vector3.UP,Vector3.BACK,Vector3.RIGHT)
	var pocket_hand=pocket_basis.transposed()*grasp
	var table_hand=rest.basis.transposed()*press
	var finger=_first_day_pad(press,Vector3.UP)
	var length=2.78
	var sound_played=false
	var nearest=INF
	var longest=0.
	g.view(Vector3(.46,1.93,-.05),Vector3(2.09,1.01,-1.35),45)
	while clock<length:
		var dt=await next()
		var t=clampf(length-clock if stow else clock,0.,length)
		var draw=smoothstep(.52,1.09,t)
		var rotate=smoothstep(.72,1.32,t)
		var lower=smoothstep(1.09,1.62,t)
		var slide=smoothstep(1.63,2.13,t)
		var withdraw=smoothstep(2.16,2.46,t)
		var release=smoothstep(2.43,length,t)
		var reach=smoothstep(0.,.49,t)*(1.-release)
		var lean=(.10*draw+.27*lower+.20*slide)*(1.-smoothstep(2.18,length,t))
		emil.animate(dt,0.,"sit")
		anna.animate(dt,0.,"sit")
		emil.torso.rotation.x-=lean
		emil.head.rotation.x+=lean*.65-.14*reach
		anna.head.rotation.x-=.11*draw
		var chest=emil.torso.to_global(Vector3(-.055,.324,-.145))
		var lifted=Vector3(1.82,1.127,-.735)
		var target=chest.lerp(lifted,draw)
		target=target.lerp(rest*edge+Vector3(.025,0,.202),lower)
		target=target.lerp(rest*edge,slide)
		var angle=pocket_basis.slerp(rest.basis,rotate)
		# Reveal from the edge held by the fingers as it clears the coat.
		var paper=Transform3D(angle,Vector3.ZERO)
		paper.basis.x*=maxf(.001,smoothstep(.52,1.04,t))
		paper.origin=target-paper.basis*edge
		family.transform=paper*rest.affine_inverse()
		if t>.52 and not g.r.flags.get("photo",false):g.r.flags.photo=true
		if not sound_played and (t<2.12 if stow else t>.52):
			g.sfx("paper")
			sound_played=true
		# Keep the hand tangent to the print throughout the turn.
		var hand_basis=angle*pocket_hand.slerp(table_hand,rotate)
		var goal=target+Vector3(.046,.085,.218)*withdraw
		var error=Contact.reach(emil,1,goal,hand_basis,reach,finger,Vector3(.78,-1.,.24))
		if t>.55 and t<2.16:
			nearest=minf(nearest,error)
			longest=maxf(longest,error)
		if stow and t<.52 and t+dt>=.52:
			for part in family.get_children():
				if part is MeshInstance3D:part.hide()
	# The shelter refreshes the layer visibility from the persistent flag.
	if stow:g.look_shot("table")
	family.transform=Transform3D.IDENTITY
	stats["family_in" if stow else "family_out"]=[nearest,longest]

func under_tree():
	var mark=g.pts.log
	var p0=player.position
	var a0=anna.position
	var dest=mark+Vector3(.17,0,.46)
	var beside=mark+Vector3(-.57,0,-.47)
	var walk_time=clampf(p0.distance_to(dest)/2.05,.52,2.1)
	g.cast.stop_at=g.cast.path.get_closest_offset(mark)
	g.cast.lead=g.cast.stop_at
	g.view(mark+Vector3(2.03,1.54,-2.23),mark+Vector3(0,1.05,0),50)
	while clock<walk_time+.49:
		var dt=await next()
		var step=smoothstep(0,walk_time,clock)
		var before=player.position
		var prev=anna.position
		player.position=p0.lerp(dest,step)
		anna.position=a0.lerp(beside,step)
		for body in [player,anna]:
			body.position.y=scene.ground_at(body.position.x,body.position.z)
		g.cast.space_out()
		g.cast.aim(emil,anna.position,dt*1.5)
		g.cast.aim(anna,player.position,dt*1.6)
		var lower=clock>walk_time-.18
		emil.animate(dt,player.position.distance_to(before)/dt,"crouch" if lower else "walk")
		anna.animate(dt,anna.position.distance_to(prev)/dt,"crouch" if lower else "walk")
		g.cut_cam.look_at(mark+Vector3.UP*(1.12-.34*smoothstep(walk_time-.18,walk_time+.47,clock)))
	g.cast.bent=true
	player.facing=emil.rotation.y
	stats.stop_at_tree=true

# Match the wrist to a moving contact point using the two measured arm lengths.
# The hand stays in the original rig. Only local joint rotations are blended.
func turn_link(link,child,point,weight):
	var from=link.global_position.direction_to(child.global_position)
	var toward=link.global_position.direction_to(point)
	turn_joint(link,from,toward,weight)

# Applying global matrices repeatedly can compound the parent scale at the wrist.
# Convert the world rotation to a unit local quaternion without changing bone length.
func turn_joint(link,axis,direction,weight):
	if weight<=0. or axis.length_squared()<.0001 or direction.length_squared()<.0001:return
	var world=link.get_parent_node_3d().global_basis.orthonormalized().get_rotation_quaternion()
	var arc=Quaternion(axis.normalized(),direction.normalized()).normalized()
	var change=Quaternion.IDENTITY.slerp(arc,weight)
	link.quaternion=(world.inverse()*change*world*link.quaternion).normalized()

func touch(point,normal,weight):
	return contact(emil,1,point,normal,weight)

func contact(actor,side,point,normal,weight):
	var arm=actor.upper[side]
	var elbow=actor.lower[side]
	var hand=actor.hands[side]
	var a=arm.global_position
	var length_a=a.distance_to(elbow.global_position)
	var length_b=hand.global_position.distance_to(elbow.global_position)
	var palm=hand.global_basis.y.length()*.107
	var wrist=point-normal*palm
	var forward=a.direction_to(wrist)
	var d=clampf(a.distance_to(wrist),.072,length_a+length_b-.002)
	var along=(length_a*length_a-length_b*length_b+d*d)/(2*d)
	var bend=(Vector3.DOWN+actor.global_basis.x*(.57 if side==1 else -.57)).slide(forward).normalized()
	var mid=a+forward*along+bend*sqrt(maxf(0,length_a*length_a-along*along))
	turn_link(arm,elbow,mid,weight)
	turn_link(elbow,hand,a+forward*d,weight)
	turn_joint(hand,-hand.global_basis.y,normal,weight)
	return (hand.global_position-hand.global_basis.y*.107).distance_to(point)

# Measure the actual leading surface once per gesture, in the prop's frame.
# The fingers are already curved on this hand mesh.
func _first_day_pad(pose:Basis,outward:Vector3)->Vector3:
	var anchor=Contact.anchor(emil,1,"knuckle")
	var hand=emil.hands[1]
	var normal=pose.transposed()*outward
	var low=INF
	for surface in hand.mesh.get_surface_count():
		var points:PackedVector3Array=hand.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		for v in points:
			var depth=normal.dot(v)
			if depth<low:
				low=depth
				anchor=v
	return anchor

# Blend the wrist in world space so the fingertips stay outside the moving
# door throughout the approach, not just at the final contact point.
func _cabin_reach(point:Vector3,pose:Basis,pad:Vector3,weight:float,arc:Vector3):
	var hand=emil.hands[1]
	var offset=pad*hand.global_basis.get_scale().abs()
	var wrist=hand.global_position.lerp(point-pose*offset,weight)+arc*sin(PI*weight)
	var basis=hand.global_basis.orthonormalized().slerp(pose,weight)
	var pole=emil.upper[1].global_position.direction_to(emil.lower[1].global_position)
	pole=pole.lerp(Vector3(.57,-1.,0.),weight)
	return Contact.reach(emil,1,wrist+basis*offset,basis,1.,pad,pole)

func knock(shop):
	var front=g.pts.bread+Vector3(-.18,0,-1.449) if shop else g.pts.cabin_origin+Vector3(.04,.03,.061)
	var tap=front+Vector3(.165,1.398,0)
	var stance=front+Vector3(.015,0,.507)
	var prev=player.position
	var start=anna.position
	var beside=front+Vector3(-.93,0,1.03)
	var approach=clampf(prev.distance_to(stance)*.6,.66,1.44)
	var sounded=false
	var hits=0
	var error=0.
	var hinge=scene.get_node("LoggingShelter")._door_hinge if not shop else null
	var fist=Basis(Vector3.RIGHT,-.34)*Basis(Vector3.FORWARD,Vector3.DOWN,Vector3.LEFT)
	var knuckle=_first_day_pad(fist,Vector3.BACK) if not shop else Vector3.ZERO
	g.view(front+Vector3(1.73,1.63,2.13),front+Vector3(-.19,1.23,.33),45)
	while clock<approach+1.53:
		var dt=await next()
		var t=clock-approach
		var step=smoothstep(0,approach,clock)
		var old=player.position
		var last=anna.position
		player.position=prev.lerp(stance,step)
		anna.position=start.lerp(beside,step)
		g.cast.space_out()
		emil.rotation.y=lerp_angle(emil.rotation.y,0.,clampf(dt*9,0,1))
		g.cast.aim(anna,front,dt)
		emil.animate(dt,old.distance_to(player.position)/dt,("reach" if shop else "idle") if t>-.2 else "walk")
		anna.animate(dt,last.distance_to(anna.position)/dt,"idle")
		if t>-.35:
			var zoom=smoothstep(-.35,.18,t)*(1.-smoothstep(1.07,1.49,t))
			g.cut_cam.position=front+Vector3(1.73,1.63,2.13).lerp(Vector3(1.06,1.52,1.04),zoom)
			g.cut_cam.look_at(front+Vector3(-.19,1.23,.33).lerp(Vector3(.103,1.353,.24),zoom))
		if t>=.17 and not sounded:
			# Panel has three impacts at 0.09, 0.45 and 0.81 seconds.
			g.sky_audio.boost("knock")
			sounded=true
		var pull=1.
		for beat in [.26,.62,.98]:
			var span=t-beat
			pull=minf(pull,smoothstep(.014,.142,absf(span)))
		var weight=smoothstep(-.18,.19,t)*(1-smoothstep(1.12,1.53,t))
		if weight>0.:
			var aim=tap+Vector3(.006,.049,.136)*pull
			var miss=0.
			if shop:
				miss=touch(aim,Vector3(0,.31,-1).normalized(),weight)
			else:
				# Brace front is .061 + .099/2 from the leaf, not the plank face.
				var pad=Vector3(.838,1.421,.1115)+Vector3(.011,.036,.112)*pull
				miss=_cabin_reach(hinge.to_global(pad),hinge.global_basis*fist,knuckle,weight,Vector3(.035,0,.065))
			if hits<3 and t>=.26+.36*hits:
				error=maxf(error,miss)
				hits+=1
	player.place_at(stance,0)
	stats["shutter" if shop else "knock"]=[hits,error]

func latch():
	var house=scene.get_node("LoggingShelter")
	var hinge=house._door_hinge
	var front=g.pts.cabin_origin
	var start=player.position
	var sounded=false
	var worst=0.
	# Palm down on the top face. The curled fingertips pass beyond the far edge.
	var palm=Basis(Vector3.UP,Vector3.BACK,Vector3.RIGHT)
	var wrist=Vector3(1.035,1.122,.254)
	var hand=emil.hands[1]
	var scale3=hand.global_basis.get_scale().abs()
	var pad=Contact.anchor(emil,1,"palm")
	var bottom=INF
	for surface in hand.mesh.get_surface_count():
		var points:PackedVector3Array=hand.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		for v in points:
			var pos=wrist+palm*(v*scale3)
			if pos.x>=1.008 and pos.x<=1.154 and pos.z>=.162 and pos.z<=.214 and pos.y<bottom:
				bottom=pos.y
				pad=v
	var top=wrist+palm*(pad*scale3)
	top.y=1.122
	g.view(front+Vector3(1.34,1.46,1.72),front+Vector3(.316,1.19,.33),39.)
	while clock<1.58:
		var dt=await next()
		var turn=smoothstep(.61,1.48,clock)
		var weight=smoothstep(.025,.385,clock)
		var old=player.position
		player.position=start+Vector3(-.058,0,.245)*turn
		emil.rotation.y=-.29*weight
		emil.animate(dt,old.distance_to(player.position)/dt,"idle")
		emil.head.rotation.x-=.19*weight
		anna.animate(dt,0.,"idle")
		if turn>0 and not sounded:
			g.sfx("creak")
			sounded=true
		house.draw_door(turn)
		var handle=hinge.to_global(Vector3(1.065,1.1,.206))
		# Clear the back of the lever before lowering the curved fingertips.
		var approach=1.-smoothstep(.26,.41,clock)
		var lift=1.-smoothstep(.41,.55,clock)
		var dest=hinge.to_global(top+Vector3(-.018*approach,.084*lift,.054*approach))
		var gap=_cabin_reach(dest,hinge.global_basis*palm,pad,weight,Vector3(.025,.085,.105))
		if weight>.99:worst=maxf(worst,gap)
		g.cut_cam.look_at(handle+Vector3(-.11,.083,0))
	stats.latch=worst
	player.facing=emil.rotation.y

func pantry():
	const Contact=preload("res://continuity/hand_contact.gd")
	var start=player.position
	var a0=anna.position
	var a1=Vector3(.82,0,.45)
	g.cast.orders.clear()
	var offset=Vector3(-.402,-1.289,-.351)
	var stance=scene.grip_position()+offset
	var approach=clampf(start.distance_to(stance)*.78,.86,1.68)
	var opened=false
	var miss=0.
	var margin=10.
	g.view(Vector3(.94,1.63,3.14),Vector3(3.1,1.18,1.22),52)
	while clock<approach+2.68:
		var dt=await next()
		var t=clock-approach
		var step=smoothstep(0,approach,clock)
		var before=player.position
		var last=anna.position
		var pull=smoothstep(.46,2.19,t)
		scene.pull_cupboard(pull)
		var grip=scene.grip_position()
		player.position=start.lerp(grip+offset,step)
		anna.position=a0.lerp(a1,step)
		g.cast.space_out()
		var speed=player.position.distance_to(before)/dt
		emil.rotation.y=lerp_angle(emil.rotation.y,-2.08+.92*smoothstep(2.25,2.68,t),minf(dt*8,1.))
		g.cast.aim(anna,grip,dt)
		emil.animate(dt,speed,"walk" if speed>.12 else "idle")
		anna.animate(dt,last.distance_to(anna.position)/dt,"idle")
		emil.head.rotation.x-=.06*smoothstep(0,.25,t)
		var weight=smoothstep(-.14,.37,t)*(1.-smoothstep(2.21,2.61,t))
		if weight>0:
			# Hook the fingers over the top of the brass pull as the door swings.
			var edge=scene._cupboard.to_global(Vector3(-.119,1.384,-1.266))
			var back=Vector3(-.82,0,-.57).normalized()
			var frame=Basis(Vector3.UP,back,Vector3.UP.cross(back))
			var curl=smoothstep(.15,.44,t)*(1.-smoothstep(2.19,2.42,t))
			emil.set_grip(1,.74*curl)
			var gap=Contact.reach(emil,1,edge,frame,weight,Vector3(-.0502,-.085,0))
			if t>=.38 and t<=2.2:miss=maxf(miss,gap)
		if t>=.46 and not opened:
			opened=true
			g.sfx("creak")
		if t>=-.21:
			# Stay on the free side of the hinges with the latch in frame.
			var cam=Vector3(1.32,1.64,2.61).lerp(Vector3(.32,1.82,3.06),pull)
			g.cut_cam.position=cam
			g.cut_cam.look_at(grip.lerp(Vector3(3.42,1.28,1.32),pull*.35)+Vector3(-.18,-.055,-.12))
			g.cut_cam.fov=39.+10.*pull
		for body in [player,anna]:
			var local=scene._cupboard.to_local(body.position)
			var edge=Vector2(local.x+.03,local.z-clampf(local.z,-1.365,0.)).length()-.055
			margin=minf(margin,edge)
	g.r.flags.pantry_open=true
	scene.holding_cupboard=false
	player.place_at(player.position,-1.16)
	stats.pantry=margin
	stats.grip=miss
	g.look_shot("pantry")

func bell():
	const Contact=preload("res://continuity/hand_contact.gd")
	var center=g.pts.door
	var gate=g.field._gate
	var target=gate._hammer.to_global(Vector3(0,-.101,0))
	var grip=Contact.anchor(anna,1,"grip")
	var wrapped=Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)
	var push=Basis(Vector3.BACK,Vector3.DOWN,Vector3.RIGHT).rotated(Vector3.BACK,-.63).rotated(Vector3.RIGHT,.15)
	var start=anna.position
	var p0=player.position
	var hold=center+Vector3(.69,0,.82)
	var close=center+Vector3(2.02,1.53,1.01)
	g.view(center+Vector3(-2.36,1.78,3.15),center+Vector3(.37,1.16,.64),48)
	var touched=false
	var release=-1.0
	stats.bell_hold=0.
	stats.erase("bell_fallback")
	stats.erase("bell_gap")
	while clock<6.52:
		var dt=await next()
		var stepping=smoothstep(.04,2.23,clock)
		var prev=anna.position
		var lean=smoothstep(3.73,4.31,clock)*(1.-smoothstep(4.86,5.52,clock))
		player.position=p0.lerp(center+Vector3(-.42,0,.68-.16*lean),smoothstep(.04,1.26,clock))
		anna.position=start.lerp(hold,stepping)+Vector3(0,0,1.21*sin(stepping*PI))
		g.cast.space_out()
		var pace=anna.position.distance_to(prev)/dt
		if clock<1.65:g.cast.aim(anna,hold,dt*1.6)
		else:anna.rotation.y=lerp_angle(anna.rotation.y,0,minf(1.,9*dt))
		emil.rotation.y=lerp_angle(emil.rotation.y,0,minf(1.,8*dt))
		anna.animate(dt,pace if clock<2.2 else 0.,"reach" if clock>2.2 else "walk")
		emil.animate(dt,.49 if clock<1.13 else 0.,"idle")
		if clock>1.91:
			if clock<4.16:
				g.cut_cam.position=close.lerp(close+Vector3(-.28,-.14,-.26),smoothstep(1.91,4.16,clock))
				g.cut_cam.look_at(target+Vector3(-.048,.081,.135))
				g.cut_cam.fov=35
			elif clock<4.89:
				g.cut_cam.position=center+Vector3(.42,1.49,1.37)
				g.cut_cam.look_at(center+Vector3(-.275,1.17,.16))
				g.cut_cam.fov=44
			else:
				g.cut_cam.position=center+Vector3(-1.73,1.71,2.84)
				g.cut_cam.look_at(center+Vector3(.22,1.15,.25))
				g.cut_cam.fov=47
		if clock>=2.53:
			var reach=smoothstep(2.53,2.89,clock)*(1.-smoothstep(5.26,5.75,clock))
			anna.set_grip(smoothstep(2.85,3.04,clock)*(1.-smoothstep(4.99,5.26,clock)))
			var error=Contact.reach(anna,1,target,wrapped,reach,grip)
			if not touched and clock>=3.04 and error<.018:
				g.say("안나/종은 엄마가 잡을게. 이제 천천히 밀어.")
				touched=true
				release=clock+1.4
				stats.bell_gap=error
			if touched and not gate.opened:
				stats.bell_hold=clock-(release-1.4)
				if clock+.00001>=release:g.field.open_door("anna")
			elif gate.opened:gate.tick(dt)
			if touched:
				# Push against the plank while still in reach, then let the door swing free.
				var age=clock-release
				var press=smoothstep(-.69,-.16,age)*(1.-smoothstep(.035,.36,age))
				var leaf=gate._leaf
				# Curl the arm in on the way up so fingertips cannot sweep through the plank.
				var point=leaf.to_global(Vector3(.749,1.172,.046+.152*sin(PI*press)))
				var gap=Contact.reach(emil,1,point,leaf.global_basis*push,press,Vector3(-.034,-.061,0))
				if absf(age)<dt*.6:stats.push_gap=gap
	if not gate.opened:
		# If a future rig cannot reach the clapper, let the interaction be retried.
		g.r.step=4
		g.note.reminder("아직 종을 잡지 못했어요. 뒷문을 다시 살펴보세요.",4.8)
		stats.bell_fallback=true
	player.place_at(center+Vector3(-.29,0,1.04),0)
	g.follow_cam()

func home():
	g.ambience.tune("promise",-15)
	var road=player.position.x> -10
	var start=Vector3(0,0,12.27) if road else Vector3(-18,0,12.06)
	var delta=Vector3.BACK if road else Vector3.RIGHT
	var side=Vector3.RIGHT if road else Vector3.FORWARD
	var heading=PI if road else -PI*.5
	var origin=Vector3(1.42,1.45,18.78) if road else Vector3(-11.74,1.52,12.77)
	g.view(origin,start+Vector3.UP,49)
	g.say("에밀/엄마, 빵 냄새가 가방 밖으로 다 나.")
	while clock<4.48:
		var dt=await next()
		var c=start+delta*(clock*1.47)
		player.position=c-side*.42
		anna.position=c+side*.53-delta*.48
		emil.rotation.y=heading
		anna.rotation.y=heading
		emil.animate(dt,1.47,"walk")
		anna.animate(dt,1.47,"walk")
		g.cut_cam.position=origin+delta*clock*.79
		g.cut_cam.look_at(c+Vector3.UP)
		if clock>2.53:g.say("안나/집에 가서 나눠 먹자.")
		if clock>3.74 and g.scene_ui.fade.modulate.a<=.001:
			g.scene_ui.dim(1,.64)
	g.note.words=""
	await g.scene_ui.dim(1,.09)
	var hill=preload("res://valley/forest.gd").new()
	scene.add_child(hill)
	hill.position=Vector3(300,0,0)
	hill.build("trail",1,g.r.flags)
	var house=preload("res://valley/hut.gd").mount(hill,hill.points.cabin_origin)
	var doorstep=hill.to_global(hill.points.cabin_origin)
	var lamp=OmniLight3D.new()
	hill.add_child(lamp)
	lamp.global_position=doorstep+Vector3(.64,1.34,1.04)
	lamp.light_color=Color("ffc484")
	lamp.light_energy=.94
	lamp.omni_range=4.85
	g.sky_audio.change("trail",1,"return")
	g.view(doorstep+Vector3(-3.47,2.01,7.94),doorstep+Vector3(0,1.29,1.25),53)
	clock=0.
	g.scene_ui.dim(0,.58)
	var open=false
	while clock<4.75:
		var dt=await next()
		var back=maxf(.35,5.21-clock*1.33)
		var c=doorstep+Vector3.BACK*back
		player.position=c+Vector3(-.55,0,1.27)
		anna.position=c+Vector3(.19,0,.06)
		for a in [anna,player]:
			var here=hill.to_local(a.position)
			a.position.y=hill.ground_at(here.x,here.z)
		emil.rotation.y=0
		anna.rotation.y=0
		emil.animate(dt,1.33 if back>.38 else 0.,"walk" if back>.38 else "idle")
		anna.animate(dt,1.33 if back>.38 else 0.,"walk" if back>.38 else "reach")
		g.cut_cam.position=doorstep+Vector3(-3.47+clock*.24,2.01-clock*.05,7.94-.42*clock)
		if back<.79 and not open:
			open=true
			g.sfx("creak")
			house.set_door(true)
	stats.home=open
