extends RefCounted
# Absolute time in seconds from kneeling at Anna's side. No root motion.
const DURATION=12.0

static func peak(t:float,c:float,w:float)->float:
	return exp(-pow((t-c)/w,2.))

static func reset(a):
	for k in ["SobJaw","SobNose","SobChin"]:a._shape(a.head,k,0.)
	a.head.material_override.set_shader_parameter("grief",Vector3.ZERO)
	a.head.get_node("MouthInterior").position=Vector3(0,.051,-.077)
	for i in 2:
		a.upper[i].position.z=0.
		a.upper[i].position.x=(2*i-1)*.15
	if a.head.has_node("Enamel"):a.head.get_node("Enamel").visible=false
	a.previous=""

# Two-segment arm solution in actor space. Pole keeps elbows outside the coat.
static func reach(a,i,wrist:Vector3,pole:Vector3,fingers:Vector3):
	var u=a.upper[i]
	var b=a.lower[i]
	var base:Basis=a.rig.global_transform.basis.orthonormalized()
	var shoulder:Vector3=a.rig.to_local(u.global_position)
	var line=wrist-shoulder
	var axis=line.normalized()
	var d=clampf(line.length(),.064,.523)
	var proj=(.281*.281-.243*.243+d*d)/(2.*d)
	var side=pole.slide(axis).normalized()
	var elbow=axis*proj+side*sqrt(maxf(0.,.281*.281-proj*proj))
	var cross=axis.cross(side).normalized()
	if cross.x<0.:cross=-cross
	for pair in [[u,elbow],[b,axis*d-elbow]]:
		var y=-pair[1].normalized()
		pair[0].global_basis=base*Basis(cross,y,cross.cross(y))*a.actor_scale
	var down=fingers.normalized()
	var palm=Vector3.UP.slide(down).normalized()*(1 if i else -1)
	a.hands[i].global_basis=base*Basis(palm,-down,palm.cross(-down))*a.actor_scale

static func sample(a,t:float):
	var wipe=smoothstep(2.3,3.75,t)-smoothstep(4.45,5.42,t)
	var draw=smoothstep(3.68,4.54,t)
	var grief=smoothstep(.65,6.28,t)
	var burst=smoothstep(5.42,6.42,t)
	var inhale=peak(t,5.51,.24)+.73*peak(t,5.92,.14)+.83*peak(t,7.53,.17)+.59*peak(t,7.89,.13)+.96*peak(t,9.62,.26)+.5*peak(t,10.08,.13)
	var cry=.81*peak(t,6.55,.64)+.75*peak(t,8.49,.61)+.53*peak(t,10.65,.56)
	var fold=smoothstep(6.38,7.37,t)*.74+.26*smoothstep(8.6,9.36,t)-.42*peak(t,8.02,.43)-.24*peak(t,10.1,.56)
	var tremor=(sin(31.*t)+.43*sin(43.*t))*grief
	var breath=.025*sin(t*3.)+.088*inhale-.047*cry+.011*tremor*burst
	var thigh=.48+.14*fold-.06*inhale-.12*wipe
	a.pelvis.position=Vector3(.022*sin(1.38*t),.069+.39*cos(thigh),.39*sin(thigh))
	a.pelvis.rotation=Vector3.ZERO
	for i in 2:
		var s=2*i-1
		a.hip[i].rotation=Vector3(thigh,0,s*.097)
		a.leg[i].rotation=Vector3(-thigh-1.64,0,0)
		a.boot[i].rotation=Vector3(-.32,-s*.14,0)
		a.torso.set_blend_shape_value(i,.53)
		a.upper[i].position=Vector3(.15*s,.45+.019*inhale+.005*tremor*burst,-.029*grief)
	a.torso.set_blend_shape_value(2,.83)
	var lean=.81+.22*wipe+.41*fold-.064*peak(t,6.18,.51)-breath
	a.torso.rotation=Vector3(-lean,.105*wipe-.056*sin(t*1.4),-.063*grief+.048*sin(1.54*t))
	a.head.rotation=Vector3(-.16+.47*cry+.21*inhale-.11*fold+.018*tremor,.19-.14*wipe+.078*sin(2.3*t)+.03*tremor,.05+.086*sin(t*1.76))
	a.head.position.z=-.027
	reach(a,0,Vector3(-.196+.05*wipe,.24+.006*wipe-.029*draw,-.417-.049*wipe+.025*draw),Vector3(-1,-.2,.48),Vector3(.76,-.29,-.43))
	reach(a,1,Vector3(.266,.222,-.36),Vector3(.83,0,.54),Vector3(.3,-.45,-.85))
	var shut=maxf(peak(t,1.8,.09),peak(t,4.86,.14))
	shut=maxf(shut,burst*(1.-.73*peak(t,7.61,.24)-.56*peak(t,9.8,.34)-.35*smoothstep(11.,12.,t)))
	var talk=.24*peak(t,1.06,.17)+.31*peak(t,2.06,.19)+.22*peak(t,4.94,.18)+.27*peak(t,5.27,.12)
	var jaw=clampf(.075+talk+.11*inhale+cry+.115*burst+.045*tremor-.113*peak(t,4.4,.37),0.,1.)
	a.expression(shut,.21+.64*grief,0.,0.,.21*grief,Vector2(.24,-1.42))
	for ob in [a.head,a.brows]:
		a._shape(ob,"BrowLift",.24+.69*grief)
		a._shape(ob,"BrowKnit",.28+.46*grief)
	for ob in [a.head,a.lashes]:
		a._shape(ob,"LidTension",.33*grief*(1.-shut))
		a._shape(ob,"CheekRaise",.23*grief+.24*cry)
	a._shape(a.head,"Frown",.17+.55*grief)
	a._shape(a.head,"SobJaw",jaw)
	a._shape(a.head,"SobChin",clampf((.6+.19*tremor)*grief*(1.-jaw),0.,1.))
	a._shape(a.head,"SobNose",.32*grief+.55*cry)
	a.head.get_node("MouthInterior").position=Vector3(0,.051-.009*jaw,-.077)
	var teeth=a.head.get_node_or_null("Enamel")
	if not teeth:
		teeth=Node3D.new()
		teeth.name="Enamel"
		a.head.add_child(teeth)
		var enamel=StandardMaterial3D.new()
		enamel.albedo_color=Color("aa8d78")
		enamel.roughness=.7
		for i in 6:
			var tooth=MeshInstance3D.new()
			teeth.add_child(tooth)
			tooth.mesh=SphereMesh.new()
			tooth.material_override=enamel
			var x=(i-2.5)*.006
			tooth.position=Vector3(x,.049+abs(x)*.076,-.094+x*x*19.)
			tooth.scale=Vector3(.007,.004,.004)
	teeth.visible=jaw>.19
	a.head.material_override.set_shader_parameter("grief",Vector3(grief,smoothstep(4.5,8.6,t),smoothstep(6.,10.7,t)))
