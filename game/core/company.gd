extends RefCounted

var g
var path=Curve3D.new()
var route=0.0
var lead=0.0
var blast_at=-1.0
var tick=0.0
var landing=0.0
var haste=false
var refugee=[]
var last={}
var orders={}
var route_inside=[]
var cabin_pose=""
var signal_time=0.0
var fixed_hero=false
var bent=false
var sight=0.0
var watchful=false
var handout=0.0
var lamp
var left_home=false
var queue_time=0.0
const DISPLACEMENT=[3.56,3.92,3.76,1.63,1.07,.66]
const DELAYS=[.06,.44,.19,.94,.32,.04]
const TRAVEL=[4.4,4.85,4.05,2.25,1.73,1.15]
var stop_at=-1.0
var _trail_offsets: Dictionary = {}

func reset():
	path.clear_points()
	route=0
	lead=0
	blast_at=-1
	tick=0
	landing=0
	refugee.clear()
	queue_time=0.
	last.clear()
	orders.clear()
	route_inside.clear()
	cabin_pose=""
	signal_time=0
	fixed_hero=false
	bent=false
	sight=0
	watchful=false
	handout=0
	lamp=null
	stop_at=-1
	_trail_offsets.clear()
	left_home=false

func person(id,kind,pos,yaw=0):
	var actor
	match kind:
		"baker":actor=preload("res://art/baker.gd").new()
		_ when id in ["refugee1","refugee2","refugee3","refugee4","refugee5","refugee6"]:
			actor=preload("res://art/refugees/refugee.gd").new()
			actor.slot=int(id.right(1))-1
		"anna":actor=load("res://art/anna.gd").new()
		"soldier":actor=load("res://art/sentry.gd").new()
		_:actor=preload("res://art/actor.gd").new()
	g.stage.add_child(actor)
	actor.setup(kind)
	actor.position=pos
	actor.rotation.y=yaw
	g.faces[id]=actor
	last[id]=pos
	return actor

func populate(restore):
	var pts=g.pts
	var s=g.r.step
	var p=g.r.place
	g.anna=person("anna","anna",g.player.position+Vector3(-.92,0,-.32))
	g.anna.gear("none" if p=="cabin" else "anna",true)
	var space=StaticBody3D.new()
	space.collision_layer=4
	space.collision_mask=0
	var shape=CollisionShape3D.new()
	var capsule=CapsuleShape3D.new()
	capsule.height=1.36
	capsule.radius=.36
	shape.shape=capsule
	shape.position.y=.82
	g.anna.add_child(space)
	space.add_child(shape)
	g.player.collision_mask=5
	if p=="trail":
		for at in g.stage.trail_route:path.add_point(at)
		if g.r.day==1:
			# The first day's named stops are fixed for the lifetime of this trail.
			for id in g.stage.LABELS:
				if id!="":_trail_offsets[id]=path.get_closest_offset(pts[id])
		route=path.get_closest_offset(g.player.position)
		lead=minf(route+2.7,path.get_baked_length())
		g.anna.position=trail_point(lead)
		if s==0:
			for i in 6:
				var id="refugee"+str(i+1)
				var a=person(id,["woman","man","boy","clerk","man","woman"][i],pts[id],0.)
				a.step=1.7*i
				a.position.y=g.stage.ground_at(a.position.x,a.position.z)
				last[id]=a.position
				# Reserve physical space in the queue without blocking the camera.
				var space_npc=StaticBody3D.new()
				space_npc.collision_layer=4
				space_npc.collision_mask=0
				var shape_npc=CollisionShape3D.new()
				var capsule_npc=CapsuleShape3D.new()
				capsule_npc.radius=.285
				capsule_npc.height=1.15 if i==2 else 1.49
				shape_npc.shape=capsule_npc
				shape_npc.position.y=capsule_npc.height*.5
				space_npc.add_child(shape_npc)
				a.add_child(space_npc)
				if i in [1,3]:a.gear("emil",false)
				refugee.append(a)
		else:
			blast_at=-5
	elif p=="cabin":
		if s>=10 or (g.r.day==1 and s==3):seat()
		else:
			var id="anna_leak" if g.r.day==1 else "anna_pantry"
			g.anna.position=pts[id]
			g.anna.rotation.y=PI-.4
	elif p=="market":
		g.guard=person("guard","soldier",pts.patrol_a)
		g.field=preload("res://opening/encounter/field.gd").new()
		g.add_child(g.field)
		g.field.setup(2,pts,g.player,g.anna,g.guard)
		g.field.caught.connect(func():g.missed=true)
		g.field.sound.connect(g.sfx)
		if g.field.has_signal("warning"):g.field.warning.connect(warn)
		g.gesture=preload("res://core/struggle.gd").new()
		if restore and s>=5:g.field.restore_door("anna",false)
		if restore and s==6:bring_baker(true)
	last["anna"]=g.anna.position

func warn():
	if g.mode=="walk":
		g.stop_talk()
		g.hear(["경계병/거기! 누구야?"])
		g.note.reminder("시야에서 벗어나세요.",3.0)

func expression(line):
	var mood="soft"
	if g.r.place=="market" or "!" in line or "다친" in line or g.phase=="rain":mood="worried"
	elif "옆구리" in line or "아냐" in line or "셋이" in line or "이겼" in line or "나무가 참 많네" in line or "발을 좀 빼지" in line:mood="smile"
	if g.anna.has_method("set_mood"):g.anna.set_mood(mood)

func trail_point(d):
	var length=path.get_baked_length()
	d=clampf(d,0,length)
	var pos=path.sample_baked(d)
	var heading=(path.sample_baked(minf(d+.37,length))-path.sample_baked(maxf(d-.35,0))).normalized()
	var off=Vector3(heading.z,0,-heading.x)*(.45+.07*sin(d*.4))
	pos+=off
	pos.y=g.stage.ground_at(pos.x,pos.z)
	return pos

func _trail_goal_offset() -> float:
	if _trail_offsets.has(g.target):return _trail_offsets[g.target]
	return path.get_closest_offset(g.pts[g.target])

func visible_turn():
	var d=_trail_goal_offset()
	return path.sample_baked(move_toward(route,d,6.0))

func remaining_route_metres() -> float:
	if g.r.day!=1 or g.r.place!="trail" or not g.pts.has(g.target) or path.point_count<2:
		return 0.0
	# forest() maintains the player's arc offset, including when walking back.
	# Keep the distance to the actual goal when standing beside the trail or beyond an end.
	return maxf(absf(_trail_goal_offset()-route),g.player.position.distance_to(g.pts[g.target]))

func wave():
	signal_time=1.5
func lead_to(id):
	stop_at=path.get_closest_offset(g.pts[id]) if id in g.pts else -1
func air_raid():
	blast_at=tick
	g.stage.break_bridge()
	g.sfx("blast")
	var jolt=g.create_tween()
	for k in 12:
		var strength=(12-k)/120.0
		jolt.tween_property(g.cut_cam,"v_offset",strength*(-1 if k%2 else 1),.044)
	jolt.tween_property(g.cut_cam,"v_offset",0,.08)
	scene_flash()
	g.lighting("rain")
	g.ambience.tune("")
	wave()

func scene_flash():
	var flash=ColorRect.new()
	g.frame.add_child(flash)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter=Control.MOUSE_FILTER_IGNORE
	flash.color=Color(1,.84,.61,.83)
	var t=g.create_tween()
	t.tween_property(flash,"modulate:a",0,.59)
	t.tween_callback(flash.queue_free)

func aim(n,p,dt):
	var toward=p-n.global_position
	if toward.length_squared()>.0005:
		n.rotation.y=lerp_angle(n.rotation.y,atan2(-toward.x,-toward.z),minf(dt*6.2,1))

func file_forward(dt):
	if g.mode!="walk" or refugee.is_empty():return
	queue_time+=dt
	for i in refugee.size():
		var n=refugee[i]
		var base=g.pts["refugee"+str(i+1)]
		var t=clampf((queue_time-DELAYS[i])/TRAVEL[i],0.,1.)
		# Ease in and brake for the people ahead. Never retrace a step.
		var distance=DISPLACEMENT[i]*t*t*(3.-2.*t)
		var next_z=maxf(n.position.z-1.22*dt,base.z-distance)
		var step_to=Vector3(base.x,0,next_z)
		var blocked=false
		for other in [g.player,g.anna]:
			var delta=other.position-step_to
			if delta.z<0 and delta.length_squared()<.75*.75:blocked=true
		if i<4 and refugee[i+2].position.z>next_z-1.18:blocked=true
		if not blocked and next_z<n.position.z:
			step_to.y=g.stage.ground_at(step_to.x,next_z)
			n.position=step_to
		var wait=smoothstep(.89,1,t)
		var glance=[-.29,.15,-.39,.24,-.21,.38][i]
		n.rotation.y=lerp_angle(n.rotation.y,glance*wait,minf(1,dt*1.6))

func forest(dt):
	var p=g.player.position
	var a=g.anna
	route=path.get_closest_offset(p)
	if bent:
		aim(a,p,dt)
		return
	if g.r.step==6 and g.mode in ["wait","line"]:
		aim(a,g.pts.cabin_origin,dt)
		return
	var to=route+3.26 if g.r.step<3 else route-1.48
	if stop_at>=0:to=minf(stop_at,to)
	if route>lead+3 and stop_at<route:to=route-.9
	if g.r.step==2 and stop_at>=0:to=minf(to,stop_at)
	var rush=blast_at>=0 and tick-blast_at<5.4
	if rush:to=clampf(maxf(lead,route+4.6),15.6,27.6)
	to=clampf(to,0,path.get_baked_length())
	if g.mode in ["walk","line"] or rush:
		lead=move_toward(lead,to,dt*(4.48 if rush else clampf(1.75+absf(to-lead)*.89,1.62,4.9)))
	var dest=trail_point(lead)
	if dest.distance_to(a.position)>.004:
		aim(a,dest,dt)
		a.position=dest
	elif g.r.step!=0 or lead>stop_at-.15:aim(a,p,dt*.74)
	file_forward(dt)
	if rush:
		for i in refugee.size():
			var actor=refugee[i]
			if tick-blast_at<.13*i:continue
			var m=actor.position
			var side=-1 if i%2==0 else 1
			var turn=Vector3(side*1.19,0,m.z+4)
			aim(actor,turn,dt)
			actor.position=m.move_toward(turn,dt*(3.9-i*.18))
			if actor.position.z>28:actor.visible=false

func settle(id):
	route_inside.clear()
	if id=="table":
		if g.anna.position.x<-.82:route_inside.append(Vector3(-.88,0,-1.34))
		route_inside.append(Vector3(.78,0,-1.34))
		route_inside.append(Vector3(.83,0,-2.26))
	route_inside.append(g.pts["anna_"+id])
	orders.anna=route_inside.pop_front()
func seat():
	var pts=g.pts
	orders.clear()
	g.anna.position=pts.anna_table
	g.anna.rotation.y=PI
	last["anna"]=g.anna.position
	g.player.place_at(pts.emil_table,0)
	g.hero.rotation.y=0
	cabin_pose="sit"
	fixed_hero=true

func rise():
	cabin_pose=""
	fixed_hero=false

func bring_baker(waiting=false):
	g.r.flags.baker_out=true
	var baker=person("baker","baker",g.pts.baker if waiting else g.pts.baker_start,PI)
	orders.baker=g.pts.baker
	lamp=Node3D.new()
	baker.hands[0].add_child(lamp)
	var metal=StandardMaterial3D.new()
	metal.albedo_color=Color("51321c")
	var glass=StandardMaterial3D.new()
	glass.albedo_color=Color("ef9d58")
	glass.emission_enabled=true
	glass.emission=Color("ffb245")
	glass.emission_energy_multiplier=2.7
	for part in [[.027,.061,-.06],[.072,.022,-.113],[.052,.14,-.19],[.075,.024,-.275]]:
		var obj=MeshInstance3D.new()
		var geo=CylinderMesh.new()
		geo.top_radius=part[0]
		geo.bottom_radius=part[0]
		geo.height=part[1]
		geo.radial_segments=8
		geo.material=glass if part[1]==.14 else metal
		obj.mesh=geo
		obj.position.y=part[2]
		lamp.add_child(obj)
	var oil=OmniLight3D.new()
	oil.position.y=-.17
	oil.light_color=Color("ff9944")
	oil.light_energy=1.46
	oil.omni_range=3.8
	lamp.add_child(oil)
	handout=0

func animate(dt):
	tick+=dt
	var v=g.player.velocity.slide(Vector3.UP).length() if g.mode=="walk" else 0.0
	if g.r.day==2 and g.r.place=="market" and handout>0 and g.mode=="wait":
		v=approach_bread(dt)
	if not fixed_hero:g.hero.rotation.y=g.player.facing
	var posture="idle"
	if g.player.crouched or bent:posture="crouch"
	elif v>.12:posture="run" if g.player.running else "walk"
	if cabin_pose!="":posture=cabin_pose
	g.hero.animate(dt,v,posture)
	if g.r.place=="trail":forest(dt)
	if g.r.place=="spring":g.water.escort(dt)
	for id in g.faces:
		var a=g.faces[id]
		if id in orders:
			var to=orders[id]
			var old=a.position
			a.position=old.move_toward(to,dt*(1.57 if id=="baker" else 1.02))
			if a.position.distance_to(to)<.03:
				if id=="anna" and route_inside:orders.anna=route_inside.pop_front()
				else:aim(a,g.player.position,dt)
			else:aim(a,to,dt)
		elif g.r.place=="cabin" and cabin_pose=="":aim(a,g.player.position,dt)
		if id=="anna" and not fixed_hero:space_out()
		var pace=a.position.distance_to(last[id])/maxf(.001,dt)
		last[id]=a.position
		var pose="idle" if pace<.13 else ("run" if pace>3.14 else "walk")
		if id=="anna":
			if cabin_pose!="":pose=cabin_pose
			elif g.field!=null and g.field.holding_door:pose="reach"
			elif (g.player.crouched and g.r.place=="market") or bent:pose="crouch"
		if id=="baker" and handout>0:pose="reach"
		a.animate(dt,minf(pace,5),pose)
		if id.begins_with("refugee"):
			var idx=refugee.find(a)
			var delay=fposmod(queue_time+idx*1.49,10.8)
			var check_back=smoothstep(.4,1.7,delay)*(1.-smoothstep(2.4,3.9,delay))
			a.head.rotation.y+=(.38 if idx%2 else -.38)*check_back
		if id=="baker":
			a.upper[0].rotation=Vector3(.09,.02,-.2)
			a.lower[0].rotation=Vector3(1.52,0,0)
			lamp.global_basis=Basis(Vector3.RIGHT,sin(tick*4)*.072)
			if g.r.day==2 and g.r.place=="market" and handout>0:receive_bread(a)
	if g.r.day==2 and g.r.place=="cabin" and g.r.step==11 and g.stage.has_meta("sharing") and g.mode=="wait":
		share_bread(2.48-g.timer)
	if signal_time>0:
		var k=smoothstep(0,.32,signal_time)*smoothstep(0,.28,1.5-signal_time)
		g.anna.upper[1].rotation.x=lerpf(g.anna.upper[1].rotation.x,1.34+.21*sin(9*tick),k)
		g.anna.lower[1].rotation.x=lerpf(g.anna.lower[1].rotation.x,.83+.5*sin(11*tick),k)
		signal_time-=dt
	if g.guard!=null and g.mode=="walk":g.gesture.update(g,dt)

# November 18. Keep the moving props in the current scene so a reload cancels the gestures.
func offer_bread():
	var baker=g.faces.baker
	handout=1.
	baker.set_meta("from",g.player.position)
	baker.set_meta("loaf",baker.bread.transform)
	g.view(g.pts.baker+Vector3(-1.70,1.51,.94),g.pts.baker+Vector3(-.16,1.26,.64),43.)

func approach_bread(dt):
	var age=2.56-g.timer
	var baker=g.faces.baker
	var dest=g.pts.baker+Vector3(-.409,0,1.09)
	var before=g.player.position
	g.player.position=baker.get_meta("from").lerp(dest,smoothstep(.01,1.45,age))
	g.player.facing=lerp_angle(g.player.facing,0.,minf(1.,dt*8.))
	if age>.96 and baker.position.distance_to(g.pts.baker)<.045:
		orders.erase("baker")
		baker.rotation.y=lerp_angle(baker.rotation.y,PI,minf(1.,dt*9.))
	return before.distance_to(g.player.position)/maxf(dt,.001)

func receive_bread(baker):
	const Contact=preload("res://continuity/hand_contact.gd")
	var age=2.56-g.timer
	var reach=smoothstep(.93,1.55,age)
	var take=smoothstep(1.69,2.45,age)
	var loaf=baker.bread
	loaf.transform=baker.get_meta("loaf")
	loaf.global_position+=Vector3(-.069,-.051,.177)*take+Vector3.UP*.052*sin(PI*take)
	var point=loaf.global_position+Vector3(-.067,-.003,.043)
	var palm=Basis(Vector3.DOWN,Vector3.BACK,Vector3.LEFT)
	g.hero.head.rotation.x-=.15*reach
	g.hero.set_grip(1,.29*take)
	var miss=Contact.reach(g.hero,1,point,palm,reach,Contact.anchor(g.hero,1,"palm"))
	if reach>.999:g.director.stats.bread_gap=maxf(g.director.stats.get("bread_gap",0.),miss)

func accept_bread():
	var baker=g.faces.baker
	handout=0.
	baker.serving=false
	baker.bread.visible=false
	baker.bread.transform=baker.get_meta("loaf")
	g.player.place_at(g.player.position,0.)
	g.view(g.pts.baker+Vector3(-1.38,1.57,1.59),g.pts.baker+Vector3(0,1.36,.24),45)

func begin_supper():
	g.stage.set_meta("sharing",true)
	g.view(Vector3(.60,1.49,-.61),Vector3(1.89,1.007,-1.23),39.)
	g.sfx("bread")

func share_bread(age):
	const Contact=preload("res://continuity/hand_contact.gd")
	var push=smoothstep(.88,1.66,age)
	var lean=smoothstep(.02,.8,age)*(1.-smoothstep(1.77,2.46,age))
	var give=g.r.flags.supper==0
	var offset=g.stage.arrange_bread(give,push)
	g.player.position=g.pts.emil_table+Vector3(0,0,-.23*lean)
	g.hero.torso.rotation.x-=.456*lean
	g.hero.head.rotation.x+=.30*lean
	g.anna.head.rotation.x-=.13*push
	var aim=g.pts.table+Vector3(-.094,.92,.167)+offset
	aim.y+=.096*sin(PI*lean)
	var frame=Basis(Vector3.UP,Vector3.BACK,Vector3.RIGHT)
	var miss=Contact.reach(g.hero,1,aim,frame,lean,Contact.anchor(g.hero,1,"tip"),Vector3(.9,.35,0))
	if lean>.999:g.director.stats.supper_gap=maxf(g.director.stats.get("supper_gap",0.),miss)

func finish_supper():
	share_bread(2.48)
	g.stage.remove_meta("sharing")
	g.look_shot("table")

# Keep a shoulder-width gap when Anna catches up, including at a switchback.
func space_out():
	var delta=g.anna.position-g.player.position
	delta.y=0
	if delta.length()>=.81:return
	var dir=delta.normalized() if delta.length()>.03 else Vector3.LEFT
	var dst=g.player.position+dir*.81
	if g.r.place in ["trail","spring"]:
		dst.y=g.stage.ground_at(dst.x,dst.z)
	elif g.r.place=="market" and g.field.holding_door:return
	else:dst.y=0
	g.anna.position=dst
