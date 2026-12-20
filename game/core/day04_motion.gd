extends RefCounted
# Position and pose are solved together. Only the day-four director drives this object.
const SEAT=Vector3(-2.49,0,-16.13)
const EMPTY=Vector3(-1.54,0,-16.13)
const SEAT_ANGLE=PI+.22
const TABLE=Vector3(-2.48,0,.59)
const HOOK=Vector3(2.42,1.822,3.535)
const EYE=Vector3(-3.57,1.54,-12.7)
const FOCUS=Vector3(-2.04,.93,-16.04)
var g
var seated=0.
var at_table=false
var glance=0.
var listen=0.
var sock=0.
var foot=0
var distance=0.
var mother_from=Vector3.ZERO
var mother_stride=0.
var last_head={}


func _init(game):
	g=game

func set_facing(angle):
	g.player.facing=angle
	g.hero.rotation.y=angle

func turn(angle):
	var old=g.player.facing
	var diff=angle_difference(old,angle)
	if absf(diff)<.04:return
	await g.fourth.ease_to(.12+absf(diff)*.139,func(k):set_facing(old+diff*k))
	set_facing(angle)

func walk(dest,speed=1.68):
	var start=g.player.position
	var diff=dest-start
	var length=diff.length()
	if length<.045:return
	await turn(atan2(-diff.x,-diff.z))
	g.fourth.walking=true
	# Short acceleration and braking, constant speed between them.
	var duration=length/speed+.13
	var edge=minf(.36,.13/duration)
	var tween=g.stage.create_tween()
	tween.tween_method(func(t):
		var u=t
		if t<edge:u=t*t/(2*edge)
		elif t>1.-edge:u=1.-edge-pow(1.-t,2.)/(2*edge)
		else:u=t-.5*edge
		g.player.position=start.lerp(dest,u/(1.-edge)),0.,1.,duration)
	await tween.finished
	g.player.position=dest
	g.fourth.walking=false

func face(actor,target,dt,weight=1.):
	var local=actor.torso.to_local(target)-actor.head.position
	var yaw=clampf(atan2(-local.x,-local.z),-.89,.89)
	var pitch=clampf(atan2(local.y,maxf(.03,Vector2(local.x,local.z).length())),-.64,.39)
	var goal=Vector2(pitch,yaw)*weight
	var previous=last_head.get(actor,Vector2.ZERO)
	var value=previous.lerp(goal,1.-exp(-dt*6.))
	last_head[actor]=value
	actor.head.rotation.x=value.x+sin(actor.clock*2.3)*.016
	actor.head.rotation.y=value.y+sin(actor.clock*1.42)*.021

func pace(delta):
	if delta>.31:return
	distance+=delta
	if distance>.73:
		distance-=.73
		foot+=1
		g.ambience.fx("step",-20 if g.forced_pose!="run" else -14,.96+.07*(foot%2))

func mother_steps():
	if not is_instance_valid(g.anna):return
	var p=g.anna.position
	var d=mother_from.distance_to(p)
	mother_from=p
	if d>.35:return
	mother_stride+=d
	if mother_stride>.77:
		g.ambience.fx("step",-18,.79)
		mother_stride-=.77

func front(seat,angle):
	return seat+Vector3.FORWARD.rotated(Vector3.UP,angle)*.392

func settle(seat,angle,t):
	seated=t
	g.player.position=front(seat,angle).lerp(seat,t)
	pose()

func pose():
	if seated<=0.:return
	var actor=g.hero
	var t=seated
	var dip=sin(t*PI)
	# No pack under the boy this time. The top of each seat is 0.445 m.
	var h=lerpf(.842,.557,t)-.023*dip
	actor.pelvis.position=Vector3(0,h,0)
	actor.torso.rotation=Vector3(-.07-.14*t-.41*dip-.42*sock+sin(actor.clock*2.1)*.01,.16*glance,.064*sock)
	actor.head.rotation=Vector3(.24*dip-.13*t+.14*listen-.26*sock-.08*float(at_table),.78*glance,.04*listen)
	for i in 2:
		var side=2*i-1
		var stride=.392*t-side*.03
		var angles=actor._joint(h-.084,stride,.39,.37)
		actor.hip[i].rotation=Vector3(angles.x,0,side*.026)
		actor.leg[i].rotation=Vector3(angles.y,0,0)
		actor.boot[i].rotation=Vector3(-angles.x-angles.y,-side*.065,-side*.026)
		actor.upper[i].rotation=Vector3(-.14+.58*t+.33*dip,0,side*.135)
		actor.lower[i].rotation=Vector3(.22+.62*t,0,0)
	if sock>0:
		g.fourth.touch(actor,1,actor.leg[1].to_global(Vector3(.055,-.203,-.042)),Vector3.DOWN,sock)
	if at_table and t>.8:
		for i in 2:
			# One hand settles before the other. Leave room for the cup and
			# keep the fingertips on the 0.8445 m tabletop as he looks aside.
			var side=i*2-1
			var rest=Vector3(-3.024+.025*side,.845,.59-side*.126)
			var fingers=Vector3(-1.,0.,.19*side)
			g.fourth.contact_pose(actor,i,rest,fingers,Vector3.DOWN,Vector3(-.037*side,-.127,-.005),smoothstep(.76+.08*i,.97+.03*i,t))

# Keep the right hand planted for the first beat of the stand. Drive knees
# from hip height so the automatic crouch release cannot pop him upright.
func brace(wake):
	var actor=g.hero
	var rise=smoothstep(.09,1.,wake)
	var low=1.-rise
	var height=.842-.407*low
	var depth=.147*low
	actor.pelvis.position=Vector3(0,height,depth)
	actor.torso.rotation.x=-.07-1.19*low+.008*sin(actor.clock*2.)
	actor.head.rotation.x=.24*low-.055+.13*sin(PI*wake)
	for i in 2:
		var side=i*2-1
		var angles=actor._joint(height-.084,depth-side*.03,.39,.37)
		actor.hip[i].rotation=Vector3(angles.x,0,side*(.025+.065*low))
		actor.leg[i].rotation=Vector3(angles.y,0,0)
		actor.boot[i].rotation=Vector3(-angles.x-angles.y,-side*.063,-actor.hip[i].rotation.z)
	var contact=g.player.position+Vector3(.235,.031,-.449)
	var press=1.-smoothstep(.12,.53,wake)
	return g.fourth.touch(actor,1,contact,Vector3.DOWN,press)

func sit_at_table():
	at_table=true
	g.fourth.camera(Vector3(-.59,1.57,3.21),Vector3(-2.54,.98,1.16),49)
	await walk(Vector3(-1.64,0,1.31),1.21)
	# Stop on the aisle side. Step between the stools, then turn to sit.
	await walk(Vector3(-2.45,0,1.24),1.07)
	await turn(PI/2)
	var entry=g.player.position
	var seat=TABLE
	g.forced_pose="sit"
	await g.fourth.ease_to(.97,func(k):
		seated=k
		g.player.position=entry.lerp(seat,k)+Vector3(-.31*sin(PI*k),0,0)
		pose())
	glance=0.
	g.fourth.camera(Vector3(-2.91,1.43,2.98),Vector3(-2.54,1.03,.58),45)
	await g.fourth.wait(.55)
	await g.fourth.ease_to(.85,func(k):glance=k)
	await g.fourth.wait(1.65)

func alone():
	var p=g.player.position
	if p.z< -15.64:
		var x=-3.56 if p.x< -2. else -.71
		await walk(Vector3(x,0,p.z))
		await walk(Vector3(x,0,-15.08))
	g.fourth.camera(EYE,FOCUS,43)
	await walk(front(SEAT,SEAT_ANGLE),1.36)
	await turn(SEAT_ANGLE)
	g.forced_pose="sit"
	await g.fourth.ease_to(1.05,func(k):settle(SEAT,SEAT_ANGLE,k))
	g.ambience.fx("paper",-18,.77)
	await g.fourth.ease_to(1.58,func(k):
		sock=sin(PI*k)
		g.fourth.camera(EYE.lerp(Vector3(-2.63,1.36,-13.51),k),Vector3(-2.02,.93+.05*k,-16.05),43))
	g.ambience.fx("chime",-9,.8)
	await g.fourth.wait(.28)
	await g.fourth.ease_to(.86,func(k):listen=k)
	await g.fourth.wait(.96)
	await g.fourth.ease_to(.66,func(k):
		glance=k
		listen=1.-k)
	await g.fourth.wait(2.65)
	await g.fourth.ease_to(.63,func(k):glance=1.-k)
	g.fourth.camera(Vector3(-3.94,1.64,-12.66),Vector3(-2.08,.92,-16.),47)
	await g.fourth.ease_to(1.01,func(k):settle(SEAT,SEAT_ANGLE,1.-k))
	g.forced_pose=""
	await walk(Vector3(-3.56,0,-15.27),1.4)
	await turn(0.)
	g.player._yaw=0.
	g.player._orbit()
	g.fourth.camera(Vector3(-3.22,1.51,-14.32),Vector3(-2.94,1.09,-19.51),43)
	await walk(Vector3(-3.62,0,-17.94),1.37)
	await g.fourth.wait(.39)
	g.fourth.release_view()

