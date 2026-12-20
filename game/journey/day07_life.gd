extends RefCounted
## Small actions around the ticket booth. The people belong to the station.
const Contact=preload("res://continuity/hand_contact.gd")
var scene
var g
var mother
var child
var porter
var case
var delivered=false
var walking=false
var lowering=0.0
var clock=0.0
var dark=false
var ladle
var washing=false
var preparing=0.0
var calling=false
var writing=0.0

func setup(station):
	scene=station
	g=scene.g
	mother=g.spawn("traveller","woman",Vector3(-5.53,.015,-11.48),PI)
	child=g.spawn("sleepy","boy",Vector3(-4.92,.086,-11.48),PI)
	porter=g.spawn("porter","man",Vector3(-10.72,.022,-12.78),-PI/2)
	case=g.stage.get_node("CarryCase")
	case.show()
	ladle=g.stage.get_node("Soup")
	g.stage.get_node("Broth").reparent(ladle,true)
	for who in [mother,child,porter,g.npcs.driver,g.npcs.seller,g.npcs.cook]:
		var body=AnimatableBody3D.new()
		body.sync_to_physics=false
		var collision=CollisionShape3D.new()
		var capsule=CapsuleShape3D.new()
		capsule.radius=.265 if who.actor_scale<.9 else .32
		capsule.height=1.55*who.actor_scale
		collision.shape=capsule
		collision.position.y=capsule.height*.5
		body.add_child(collision)
		who.add_child(body)

func advance():
	if not walking and not dark and g.player.position.z<6.4:
		walking=true
		_deliver()

func _deliver():
	# Carry the suitcase down the clear strip between the posts and the benches.
	await scene._move(porter,Vector3(1.84,.022,-12.78),1.18)
	await scene.turn(porter,PI)
	await scene._move(porter,Vector3(1.84,.022,-11.08),1.04)
	await scene._wait(.12)
	await scene.create_tween().tween_property(self,"lowering",1.0,.62).finished
	delivered=true
	await scene._wait(.38)
	await scene.create_tween().tween_property(self,"lowering",0.0,.5).finished
	await scene.turn(porter,0)
	await scene._move(porter,Vector3(1.84,.022,-12.01),.92)

func night():
	dark=true
	for id in ["seller","cook","porter"]: g.npcs[id].hide()
	case.position=Vector3(1.41,.022,-10.86)

func pose(id,action):
	if id in ["traveller","sleepy"]: return "sit"
	if id=="porter" and lowering>.35: return "crouch"
	if id=="driver": return scene.job
	return action

func animate(dt):
	if g.paused: return
	clock+=dt
	# A child has fallen asleep on the woman's arm. Her hand follows his shoulder.
	child.torso.rotation.z=-.35-.012*sin(clock*2.4)
	child.head.rotation.z=-.36
	child.head.rotation.x=-.14
	child.eyes.scale.y=.045
	mother.head.rotation.y=-.4+.16*sin(clock*.57)
	mother.head.rotation.x=-.19-.12*sin(clock*.7)
	scene._reach(mother,0,child.torso.to_global(Vector3(.13,.43,.065)),.93)
	if dark: return
	if not delivered:
		porter.upper[1].rotation.x=.02
		porter.upper[1].rotation.z=.38
		porter.lower[1].rotation.x=.095
		porter.hands[1].rotation.x=0
		var hand=porter.hands[1].to_global(Vector3.DOWN*.1)
		case.position=hand-Vector3(0,.388,0)
		case.rotation.y=porter.rotation.y+PI/2
		if lowering>0:
			case.position=case.position.lerp(Vector3(1.41,.022,-10.86),lowering)
			scene._reach(porter,1,case.position+Vector3.UP*.388,lowering)
	elif lowering>0:
		scene._reach(porter,1,case.position+Vector3.UP*.388,lowering)
	else:
		# Watch for a train along the tracks, rubbing the hand that held the case.
		porter.head.rotation.y+=.63*sin(clock*.44)
		var palm=porter.to_global(Vector3(-.03,1.09+.035*sin(clock*3),-.38))
		scene._reach(porter,0,palm,.92)
		scene._reach(porter,1,palm+Vector3(.064,-.024,.012),.94)
	if scene.job=="crouch":
		var mechanic=g.npcs.driver
		mechanic.torso.rotation.x-=.12
		mechanic.head.rotation.x-=.18
		var target=Vector3(2.24,.47+.048*sin(clock*4.7),38.57)
		scene._reach(mechanic,0,target,.95)
		mechanic.upper[1].rotation.x+=.3
	writing=move_toward(writing,1.0 if not calling and scene.active!="issue" else 0.0,dt*2.7)
	if scene.pickup==0 and scene.ticket_weight==0 and not scene.passing:
		var seller=g.npcs.seller
		if calling:
			if scene.r.step==0 and scene.active=="clock":
				seller.upper[1].rotation.x=.56
				seller.lower[1].rotation.x=1.17
			elif g.player.position.z>scene.Booth.FRONT:
				watch_point(seller,g.hero.head.global_position,.85,.34)
		if writing>0:
			var mark=scene.Booth.LEDGER+Vector3.RIGHT*.055*sin(clock*2.4)
			watch_point(seller,mark,writing*.86,.45)
			Contact.aim(seller,0,mark,mark-seller.upper[0].global_position,writing,"grip")
	var cook=g.npcs.cook
	cook.head.rotation.x-=.23
	# The baker normally drives only the elbow's pitch. Rebuild the rest of
	# the resting orientation before blending a station hand pose over it.
	for i in 2:
		cook.lower[i].rotation=Vector3(.34,0,0)
		cook.hands[i].basis=(cook.upper[i].basis*cook.lower[i].basis).inverse()
	cook.hands[1].rotate_object_local(Vector3.RIGHT,-1.1)
	preparing=move_toward(preparing,0.0 if washing else 1.0,dt*2.6)
	if preparing>0:
		hold_dish(preparing)
		var basin=Vector3(6.29+.065*sin(clock*2),1.072,-12.05)
		Contact.aim(cook,1,basin,Vector3(0,-.27,1),preparing,"tip")
	else:
		cook.head.rotation.y+=.19

func hold_dish(weight:float):
	var cook=g.npcs.cook
	# The Grip mesh extends toward local -Z. Rest the fingertips at the
	# outer wall rather than burying the grip center inside the bowl.
	# Slide the elbow with the bowl. Keep the palm normal to the rear
	# wall so that the thumb doesn't sweep inside it over the stack.
	var wrist=Basis.looking_at(Vector3(0,-.10,.59),Vector3.UP)
	var near_rim=ladle.global_position+Vector3(0,0,-.181)
	Contact.reach(cook,0,near_rim,wrist,weight,Contact.anchor(cook,0,"grip"))

# Parent animation refreshes the neck and eye shader on each frame. Do not
# change the actor's stored look or facial mood for a station-only glance.
func watch_point(actor,world_point:Vector3,weight:float,max_drop:float):
	if weight<=0: return
	var local=actor.torso.global_basis.inverse()*(world_point-actor.head.global_position)
	var pitch=atan2(local.y,Vector2(local.x,local.z).length())
	var yaw=atan2(-local.x,-local.z)
	var neck=actor.head.rotation
	neck.x=lerpf(neck.x,clampf(pitch,-max_drop,.2),weight)
	neck.y=lerpf(neck.y,clampf(yaw,-.63,.63),weight)
	actor.head.rotation=neck
	if actor!=g.hero: return
	var eyes=actor.eyes.material_override
	var natural:Vector2=eyes.get_shader_parameter("gaze")
	var eye_target=Vector2(-yaw,pitch)*2.1
	eyes.set_shader_parameter("gaze",natural.lerp(eye_target.limit_length(1.67),weight))

