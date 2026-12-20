extends RefCounted
const Contact=preload("res://continuity/hand_contact.gd")

# Hand positions are solved against one rigid load. The game never parents it to a wrist.
const CART_MARK=Vector3(10.72,0,-58.52)
const SCRAPS=Vector3(11.59,.887,-57.01)
const BAKER_MARK=Vector3(10.99,0,-57.01)
const RETURN_MARK=Vector3(9.32,0,-57.75)
const GIVE_MARK=Vector3(10.36,0,-57.36)
const SHELVES=[Vector3(6.82,.76,-60.09),Vector3(9,.76,-63.01)]
var g
var action=""
var label=""
var contact=0.
var u=0.
var obj
var origin
var worker
var low=false
var taking=false
var turn_from=0.
var turn_to=0.
var gift=false
var offered=false
var face_baker=false
var packed=false
var extra_action=false
var c:
	get:return g.third
var w:
	get:return g.stage
var hero:
	get:return g.hero
var baker:
	get:return g.npcs.baker

func _init(game):
	g=game

func on_cart(i):
	return Vector3(11.32,1.145-.255*i,-58.52)

func held_point(actor):
	return actor.global_position-actor.global_basis.z*.515+Vector3.UP*(.892*actor.actor_scale+.005*sin(actor.clock*3.))

func face(actor,angle):
	actor.rotation.y=angle
	if actor==hero:g.player.facing=angle

func turn(actor,angle):
	turn_from=actor.rotation.y
	turn_to=angle
	worker=actor
	var span=absf(angle_difference(turn_from,angle))
	if span>.04:
		await run("turn",.15+.15*span)
	face(actor,angle)

func run(what,duration):
	action=what
	u=0.
	var t=g.create_tween()
	t.tween_property(self,"u",1.,duration)
	await t.finished
	await g.get_tree().process_frame
	action=""

func crouch(actor,weight,deep):
	if weight<=0.:return
	var h=lerpf(.842,.369 if deep else (.61 if extra_action else .782),weight)
	var back=(.094 if deep else .042)*weight
	if actor==baker:
		actor.torso.rotation.x=-.46*weight
		actor.torso.position.y-=.033*weight
		actor.head.rotation.x=.21*weight
		return
	actor.pelvis.position=Vector3(0,h,back)
	actor.torso.rotation.x=lerpf(-.07,-1.09 if deep else -.624,weight)
	actor.head.rotation.x=(.45 if deep else .24)*weight
	for i in 2:
		var sign_x=2*i-1
		var joint=actor._joint(h-.084,back-.03*sign_x,.39,.37)
		actor.hip[i].rotation=Vector3(joint.x,0,sign_x*(.025+.085*weight))
		actor.leg[i].rotation=Vector3(joint.y,0,0)
		actor.boot[i].rotation=Vector3(-joint.x-joint.y,-sign_x*.063,-actor.hip[i].rotation.z)

func grip(actor,load,weight,width,deep=0.):
	if weight<=0.:return
	var forward=-actor.global_basis.z
	# The thumb faces up around the near rope. Keep the forearm outside the pile.
	var finger=(forward+Vector3.UP*(.62-.41*deep)).normalized()
	var palm=(Vector3.UP-forward*(.62-.41*deep)).normalized()
	for i in 2:
		var side=2*i-1
		var edge=.248 if actor==baker and i==0 else .218
		# Approach the rope from outside before closing the final gap.
		edge+=.137*sin(PI*weight)
		if actor==baker and action=="give":edge+=.135*smoothstep(.57,.83,u)
		var point=load.global_position+actor.global_basis.x*width*side-forward*edge+Vector3.UP*.13
		var x=-palm*side
		var y=-finger
		var basis=Basis(x,y,x.cross(y))
		if actor==baker:
			y=palm*side
			basis=Basis(y.cross(-finger),y,-finger)
		var pole=Vector3.DOWN+actor.global_basis.x*.65*side-forward*.37
		var delta=Contact.reach(actor,i,point,basis,weight,Contact.anchor(actor,i,"grip"),pole)
		if weight>.999:
			contact=maxf(contact,delta)
	actor.head.rotation.x-=.108*weight

func hold(actor,load,width):
	load.position=held_point(actor)
	load.rotation.y=actor.rotation.y
	grip(actor,load,1.,width)

func attach_packs():
	if packed:
		w.wood[3].global_transform=hero.packs.emil.global_transform*Transform3D(Basis.from_scale(Vector3(.89,.72,.73)),Vector3(0,.114,.172))
	if (g.r.flags.extra_wood and not extra_action) or (extra_action and not g.r.flags.extra_wood and action!="load"):
		w.wood[2].global_transform=hero.packs.emil.global_transform*Transform3D(Basis.IDENTITY,Vector3(0,-.106,.189))

func pose():
	contact=0.
	# The baker animation writes only elbow pitch. Clear residual IK yaw and roll.
	if face_baker:
		for arm in baker.lower:arm.rotation=Vector3(arm.rotation.x,0,0)
	label=""
	if extra_action and g.r.flags.extra_wood and action=="stow":
		hold(hero,w.wood[2],.207)
		return
	if action=="turn":
		face(worker,lerp_angle(turn_from,turn_to,smoothstep(0.,1.,u)))
	if action=="load":
		var t=u if taking else 1.-u
		var reach=smoothstep(.04,.37,t)
		var raise=smoothstep(.38,.87,t)
		var squat=smoothstep(.0,.32,t)*(1.-smoothstep(.42,.92,t))
		var who="baker" if worker==baker else ("ground" if low else ("cart" if taking else "shelf"))
		if extra_action:who="extra_in" if taking else "extra_out"
		label=who+("_reach" if t<.37 else "_grip" if t<.47 else "_move" if t<.80 else "_up")
		crouch(worker,squat*(.46 if origin.y>1.1 else 1.),low)
		# Lift clear of the bed before drawing the wood toward the coat.
		var dest=held_point(worker)
		if worker==hero and (taking or extra_action) and not low:
			var step=smoothstep(.39,.71,t)
			g.player.position=CART_MARK-Vector3.RIGHT*.33*step
			for i in 2:
				var stride=smoothstep(.37+.18*i,.57+.18*i,t)
				var lift=.082*sin(PI*stride)
				var joint=hero._joint(hero.pelvis.position.y-.084-lift,hero.pelvis.position.z+.33*(step-stride),.39,.37)
				hero.hip[i].rotation.x=joint.x
				hero.leg[i].rotation.x=joint.y
				hero.boot[i].rotation.x=-joint.x-joint.y
			dest=held_point(worker)
		var inward=smoothstep(.04,.77,raise) if not low else raise
		obj.position=origin.lerp(dest,inward)
		obj.position.y=lerpf(origin.y,dest.y,smoothstep(.49,.99,raise) if (taking or extra_action) and not low else raise)+sin(PI*raise)*(.032 if low else (.153 if extra_action else .09))
		obj.rotation.y=worker.rotation.y
		grip(worker,obj,reach,.182 if worker==baker else .212,squat if low else (.28*squat if extra_action else 0.))
		return
	if action=="give":
		var offer=smoothstep(0.,.35,u)
		var accept=smoothstep(.26,.49,u)
		var release=smoothstep(.58,.88,u)
		var pull=smoothstep(.58,.97,u)
		var shared=(hero.global_position+baker.global_position)*.5+Vector3.UP*.946
		obj.position=held_point(baker).lerp(shared,offer).lerp(held_point(hero),pull)
		obj.rotation.y=hero.rotation.y
		label="offer" if u<.29 else ("both" if u>.5 and u<.58 else ("taken" if u>.89 else "exchange"))
		grip(baker,obj,1.-release,.182+.018*offer)
		grip(hero,obj,accept,.116+.05*pull)
		return
	if gift:
		label="reward"
		hold(hero,w.wood[3],.166)
	elif offered and not packed:
		label="baker_turn"
		hold(baker,w.wood[3],.182)
	elif c.carrying():
		label="walking"
		hold(hero,w.wood[0 if g.r.step==2 else 1],.207)

func shift(actor,load,point,lifting,on_ground=false):
	worker=actor
	obj=load
	origin=point
	taking=lifting
	low=on_ground
	var duration=1.58 if low else 1.33
	var sound=g.create_tween()
	sound.tween_interval(duration*(.38 if lifting else .62))
	sound.tween_callback(func():g.ambience.fx("knock",-13 if lifting else -9,.69))
	await run("load",duration)

func arrange():
	w.wood[3].visible=not packed or g.r.step==5
	if not packed:
		w.wood[3].position=SCRAPS
		w.wood[3].rotation.y=-PI/2

func face_each_other():
	g.player.facing=-PI/2
	hero.rotation.y=g.player.facing
	baker.rotation.y=PI/2
	c.view(Vector3(10.45,1.64,-59.36),Vector3(10.05,1.03,-56.53),43)

func approach(mark,speed):
	var diff=mark-g.player.position
	if diff.length()<.04:return
	await turn(hero,atan2(-diff.x,-diff.z))
	await c.walk_to(g.player,mark,speed)

func cart_shot():
	g.ui.toast("")
	if extra_action:
		c.view(Vector3(10.64,1.79,-60.33),Vector3(10.95,.97,-58.52),56)
		return
	c.view(Vector3(9.81,1.86,-56.15),Vector3(10.91,1.07,-58.5),44)

func ground_shot():
	var start=g.player.position
	var target=start-hero.global_basis.z*.32+Vector3.UP*.65
	var space=g.get_world_3d().direct_space_state
	var best=0.
	var eye=start+Vector3.UP*1.8
	for side in [-1,1]:
		var to=target+hero.global_basis.x*side*1.94+hero.global_basis.z*.53+Vector3.UP*.75
		var ray=PhysicsRayQueryParameters3D.create(target,to,1)
		var hit=space.intersect_ray(ray)
		var distance=target.distance_to(hit.position if not hit.is_empty() else to)
		if distance>best:
			best=distance
			eye=target+target.direction_to(to)*(distance-.15)
	c.view(eye,target,54 if best>1.6 else 71)

func carry(key):
	var r=g.r
	var f=r.flags
	var lifting=key=="lift"
	var stacking=key=="stack"
	var index=0 if r.step<=2 else 1
	var load=w.wood[index]
	if stacking:
		var shelf=SHELVES[index]
		var mark=Vector3(shelf.x,0,shelf.z+.685)
		await approach(mark,1.3)
		await turn(hero,0.)
		if index==0:c.view(Vector3(8.92,1.77,-57.68),Vector3(6.86,1.01,-59.61),45)
		else:c.view(Vector3(10.57,1.84,-60.97),Vector3(9.,1.,-62.66),53)
		await shift(hero,load,shelf,false)
		r.step+=1
		c.held=false
		c.gate_cam=false
	elif lifting and not f.has("d3_drop"):
		await approach(CART_MARK,1.68)
		await turn(hero,-PI/2)
		if r.step==3:
			c.view(Vector3(9.17,2.26,-55.81),Vector3(9.59,1.16,-59.16),60)
			if not await c.open_store():
				g.player.camera.make_current()
				return
		cart_shot()
		await shift(hero,load,on_cart(index),true)
		r.step+=1
	elif lifting:
		var at=load.position
		var yaw=load.rotation.y
		var dir=Vector3.BACK.rotated(Vector3.UP,yaw)
		if (g.player.position-at).dot(dir)<0.:
			dir=-dir
			yaw+=PI
		await approach(Vector3(at.x,0,at.z)+dir*.472,1.18)
		await turn(hero,yaw)
		ground_shot()
		await shift(hero,load,at,true,true)
		f.erase("d3_drop")
	else:
		face(hero,g.player.facing)
		var at=g.player.position-hero.global_basis.z*.472
		var ray=PhysicsRayQueryParameters3D.create(g.player.position+Vector3.UP*.24,at+Vector3.UP*.24,1)
		if not g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			await turn(hero,hero.rotation.y+PI)
			at=g.player.position-hero.global_basis.z*.472
		at.y=.02
		ground_shot()
		await shift(hero,load,at,false,true)
		f.d3_drop=[at.x,at.z,hero.rotation.y]
	c.sync()
	if r.step!=5:
		if not c.gate_cam:g.player.camera.make_current()
		c.save(stacking)

func handoff():
	c.view(Vector3(9.13,2.05,-55.47),Vector3(9.36,1.18,-58.63),64)
	await approach(RETURN_MARK,2.01)
	g.player._yaw=PI
	var angle=atan2(RETURN_MARK.x-GIVE_MARK.x,RETURN_MARK.z-GIVE_MARK.z)
	await turn(hero,angle)
	face_baker=true
	c.view(Vector3(9.13,1.85,-55.48),Vector3(10.56,1.15,-57.14),50)
	await c.walk_to(baker,BAKER_MARK,1.32)
	await turn(baker,-PI/2)
	await shift(baker,w.wood[3],SCRAPS,true)
	offered=true
	await turn(baker,angle+PI)
	await c.walk_to(baker,GIVE_MARK,1.14)
	face(baker,angle+PI)
	c.view(Vector3(9.42,1.94,-55.46),Vector3(9.84,1.08,-57.55),46)
	await c.pause(.23)
	g.ambience.fx("paper",-13,.83)
	await run("give",2.08)
	gift=true
	g.r.flags.helped=true
	g.r.flags.gotwood=true
	await c.pause(.27)

func store_gift():
	gift=false
	face_baker=false
	packed=true
	offered=false

func extra():
	var take=g.r.flags.extra_wood
	var mark=CART_MARK if take else CART_MARK-Vector3.RIGHT*.33
	await approach(mark,1.39)
	await turn(hero,-PI/2)
	if not take:
		await g.scene_ui.dim(1.,.18)
		g.ambience.fx("paper",-14,.8)
		g.scene_ui.dim(0.,.22)
	cart_shot()
	var load=w.wood[2]
	load.visible=true
	await shift(hero,load,on_cart(2),take)
	g.ambience.fx("paper",-14,.74)
	if take:
		action="stow"
		await g.scene_ui.dim(1.,.21)
		action=""
		g.scene_ui.dim(0.,.24)
	c.view(Vector3(8.39,1.77,-57.59),Vector3(10.51,1.18,-58.5),46)
	extra_action=false
	c.sync()
	c.save()
	await c.pause(.38)
	g.player.camera.make_current()
