extends RefCounted

var cast = -1.0
var push = -1.0
var destination:Vector3
var turn = 0.0
var braced = 0.0

func prepare(g):
	if push>=0 or g.field.grabbed:return
	cast=0
	destination=g.player.aim_point(8)
	turn=g.player.camera.rotation.y+g.player.camera.get_parent().rotation.y

func repel(g):
	push=0
	cast=-1
	var side=g.player.position-g.guard.position
	turn=atan2(side.x,side.z)

func update(g,dt):
	var v=g.hero
	var guard=g.guard
	var on=g.field.grabbed
	if on:cast=-1
	braced=move_toward(braced,1.0 if on else 0.0,dt*8.0)
	if on or braced>.01:
		var away=g.player.position-guard.position
		turn=atan2(away.x,away.z)
		v.rotation.y=lerp_angle(v.rotation.y,turn,braced)
		v.torso.rotation.x+=0.18*braced
		guard.torso.rotation.x-=0.23*braced
		for i in 2:
			guard.upper[i].rotation.x=lerpf(guard.upper[i].rotation.x,1.41,braced)
			guard.lower[i].rotation.x=lerpf(guard.lower[i].rotation.x,.44,braced)
			v.upper[i].rotation.x=lerpf(v.upper[i].rotation.x,.48,braced)
			v.lower[i].rotation.x=lerpf(v.lower[i].rotation.x,1.72,braced)
	if push>=0:
		push+=dt
		var reach=smoothstep(0,.13,push)*(1-smoothstep(.18,.54,push))
		var recoil=smoothstep(.07,.22,push)*(1-smoothstep(.26,1.05,push))
		v.rotation.y=lerp_angle(v.rotation.y,turn,1-smoothstep(.16,.51,push))
		v.torso.rotation.x-=.19*reach
		guard.torso.rotation.x+=.34*recoil
		guard.head.rotation.x+=.17*recoil
		for i in 2:
			v.upper[i].rotation.x=lerpf(v.upper[i].rotation.x,1.52-v.torso.rotation.x,reach)
			v.lower[i].rotation.x=lerpf(v.lower[i].rotation.x,.17,reach)
			guard.upper[i].rotation.z+=(i*2-1)*.47*recoil
		if push>=1.05:push=-1
	if cast<0:return
	var last=cast
	cast+=dt
	var blend=smoothstep(0,.095,cast)*(1-smoothstep(.32,.65,cast))
	var send=smoothstep(.105,.25,cast)
	v.rotation.y=lerp_angle(v.rotation.y,turn,blend)
	v.torso.rotation.y+=lerpf(-.52,.37,send)*blend
	v.torso.rotation.x-=.14*blend*send
	v.upper[0].rotation.x+=.68*blend*(1-send)
	v.upper[1].rotation= v.upper[1].rotation.lerp(Vector3(lerpf(-.95,1.27,send)-v.torso.rotation.x,.04,.36),blend)
	v.lower[1].rotation.x=lerpf(v.lower[1].rotation.x,lerpf(1.47,.21,send),blend)
	if last<.214 and cast>=.214:
		g.field.toss(destination,v.hands[1].global_position)
	if cast>=.65:cast=-1
