extends Node3D
# Cold ground. All blocking is relative to Anna, never to the approach angle.
# Keep the playable capsule in place while the actors and camera are in the shot.
var game
var emil
var anna
var cam: Camera3D
var shot := -1
var age := 0.0
var clock := 0.0
var saved := {}
var face_marks: Node3D
var tear: MeshInstance3D
var warmed: OmniLight3D
var rim: OmniLight3D
var active := false
var actor_poses := {}
var aim := Vector3.ZERO
var origin := Vector3.ZERO
var cinders: MultiMeshInstance3D
var stains: MeshInstance3D

func begin(g) -> void:
	if active or not is_instance_valid(g) or not g.npcs.has("body"): return
	game=g
	emil=g.hero
	anna=g.npcs.body
	cam=g.cut_cam
	saved={
		"hero":emil.transform,"body":anna.transform,
		"camera":cam.transform,"fov":cam.fov,"near":cam.near,
		"locked":g.player.locked,"visible":emil.visible,"pose":emil.previous
	}
	g.forced_view=true
	g.player.locked=true
	emil.visible=true
	emil.animate(0,0,"idle")
	anna.animate(0,0,"dead")
	for part in [emil.pelvis,emil.torso,emil.head,emil.eyes,anna.torso,anna.head,anna.eyes,anna.upper[0],anna.upper[1]]:
		actor_poses[part]=part.transform
	for i in 2:
		for part in [emil.hip[i],emil.leg[i],emil.boot[i],emil.upper[i],emil.lower[i],emil.hands[i]]:
			actor_poses[part]=part.transform
	global_transform=anna.global_transform*Transform3D(Basis(Vector3.UP,PI*0.5),Vector3(0.46,0,-0.442))
	cam.near=0.021
	cam.make_current()
	cam.reset_physics_interpolation()
	_detail()
	active=true
	set_process(true)
	beat(0)

func beat(index: int) -> void:
	if not active or index==shot: return
	age=0
	shot=clampi(index,0,4)
	if shot==4 and emil._mourning:
		emil.animate(0.,0.,"idle")
	_frame()
	cam.reset_physics_interpolation()

func end_scene() -> void:
	_release()
	queue_free()

func _exit_tree() -> void:
	_release()

func _release() -> void:
	if not active:return
	active=false
	set_process(false)
	if is_instance_valid(face_marks): face_marks.queue_free()
	if is_instance_valid(stains): stains.queue_free()
	for part in actor_poses:
		if is_instance_valid(part): part.transform=actor_poses[part]
	actor_poses.clear()
	if is_instance_valid(emil):
		emil.transform=saved.hero
		emil.visible=saved.visible
		emil.animate(0,0,"crouch" if saved.pose=="crouch" else "idle")
		emil.reset_physics_interpolation()
	if is_instance_valid(anna):
		anna.transform=saved.body
		anna.previous=""
		anna.animate(0,0,"dead")
	if is_instance_valid(game):
		game.forced_view=false
		if is_instance_valid(game.player):
			game.player.locked=saved.locked
			if game.player.camera.is_inside_tree() and is_instance_valid(cam) and cam.current:
				game.player.camera.make_current()
	if is_instance_valid(cam):
		cam.transform=saved.camera
		cam.near=saved.near
		cam.fov=saved.fov

func _detail() -> void:
	# Local bounce from the fires and a cool night sky edge, without altering world exposure.
	warmed=OmniLight3D.new()
	add_child(warmed)
	warmed.light_color=Color("ffbc7a")
	warmed.omni_range=2.5
	warmed.light_specular=0.17
	warmed.position=Vector3(-0.91,0.66,-0.9)
	rim=OmniLight3D.new()
	add_child(rim)
	rim.light_color=Color("a6ceef")
	rim.omni_range=2.61
	rim.light_energy=0.22
	rim.position=Vector3(0.97,1.21,0.59)
	face_marks=Node3D.new()
	emil.head.add_child(face_marks)
	var dust=MeshInstance3D.new()
	face_marks.add_child(dust)
	var gouache=preload("carve.gd").new()
	if gouache.begin(dust,"dust/grief"):
		for s in [-1,1]:
			# Char streak, short in profile to keep it on the cheek plane.
			var charcoal = Color("77584d") if s==-1 else Color("947562")
			gouache.lock([Vector3(0.032*s,0.087,-0.088),Vector3(0.043*s,0.091,-0.081),Vector3(0.051*s,0.095,-0.076),Vector3(0.057*s,0.102,-0.068)],0.0021,0.0016,charcoal)
			gouache.lock([Vector3(0.037*s,0.083,-0.084),Vector3(0.047*s,0.088,-0.079),Vector3(0.051*s,0.09,-0.076)],0.0017,0.0015,charcoal)
		gouache.finish()
	tear=MeshInstance3D.new()
	face_marks.add_child(tear)
	var drop=SphereMesh.new()
	drop.radius=0.00165
	drop.height=0.006
	drop.radial_segments=9
	drop.rings=4
	var glint=StandardMaterial3D.new()
	glint.albedo_color=Color("d8e5ed")
	glint.roughness=0.12
	glint.metallic=0.32
	drop.material=glint
	tear.mesh=drop
	tear.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tear.visible=false
	stains=MeshInstance3D.new()
	anna.head.add_child(stains)
	if gouache.begin(stains,"dust/anna"):
		var scorch=Color("824e43")
		gouache.lock([Vector3(0.021,0.145,-0.089),Vector3(0.031,0.148,-0.086),Vector3(0.043,0.152,-0.081),Vector3(0.054,0.157,-0.073)],0.0022,0.0021,scorch)
		gouache.lock([Vector3(0.02,0.089,-0.091),Vector3(0.034,0.083,-0.085),Vector3(0.045,0.079,-0.08)],0.0013,0.0014,scorch)
		for i in 7:
			gouache.oval(Vector3(0.026+0.003*i,0.091+sin(i*5)*0.009,-0.0895+0.00146*i),Vector3.ONE*(0.00096+0.00041*sin(i)),scorch,5,3)
		gouache.finish()
	# Sparse embers and cinders, drifting from the crater behind Emil.
	cinders=MultiMeshInstance3D.new()
	add_child(cinders)
	var ash=MultiMesh.new()
	ash.transform_format=MultiMesh.TRANSFORM_3D
	ash.use_colors=true
	var chip=QuadMesh.new()
	var paint=StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo=true
	paint.vertex_color_is_srgb=true
	paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode=BaseMaterial3D.CULL_DISABLED
	chip.material=paint
	chip.size=Vector2(0.006,0.0023)
	ash.mesh=chip
	ash.instance_count=54
	for i in ash.instance_count:
		ash.set_instance_color(i,Color("fa9042") if i%11==0 else Color("89847a"))
	cinders.multimesh=ash
	cinders.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _dust() -> void:
	for i in cinders.multimesh.instance_count:
		var p=Vector3(fposmod(0.31*clock+i*0.917,4.6)-2.3,1.9-fposmod(0.084*clock+i*0.59,1.97),1.29*sin(i*15.3))
		p+=Vector3(0.16*sin(clock+i),0.12*cos(clock*1.23+i),0.117*sin(clock*1.36+i*0.71))
		var b=Basis(Vector3(0.4,0.9,0.04).normalized(),i*0.7+clock*1.86)
		if p.distance_squared_to(origin)<0.144: b=b.scaled(Vector3.ONE*0.01)
		cinders.multimesh.set_instance_transform(i,Transform3D(b,p))

func _process(dt: float) -> void:
	if not active:return
	if not is_instance_valid(emil) or not is_instance_valid(anna):
		end_scene()
		return
	if game.paused:return
	clock+=dt
	age+=dt
	_frame()

func _ease(a: float,b: float) -> float:
	return smoothstep(a,b,age)

func _frame() -> void:
	var t=age
	var breath=sin(clock*2.72)
	var tremor=sin(clock*26.7)*0.38+sin(clock*13.2)*0.62
	var descend=_ease(0.43,1.18) if shot==0 else 1.0
	var start=1.0-_ease(0.0,0.86) if shot==0 else 0.0
	var touch=0.0 if shot==0 else (_ease(0.02,0.58) if shot==1 else 1.0)
	var push=0.0
	if shot==1:
		for moment in [0.74,1.21,1.62]:
			var elapsed=(t-moment)/0.42
			if elapsed>0 and elapsed<1:
				push+=sin(PI*elapsed)*sin(PI*elapsed)
	var cheek=(_ease(0.06,0.97) if shot==2 else (1.0 if shot>=3 else 0.0))
	var withdraw=_ease(0.12,1.54) if shot==3 else (1.0 if shot==4 else 0.0)
	var lose=_ease(0.59,1.73) if shot==3 else (1.0 if shot==4 else 0.0)
	var gasp=(_ease(0.04,0.3)-_ease(0.31,0.64))*0.96 if shot==4 else 0.0
	var notice=_ease(0.12,0.71) if shot==4 else 0.0
	var sob=lose*(0.039*pow(maxf(0,sin(clock*6.7)),3)+0.022*tremor)*(1.0-notice)
	warmed.light_energy=0.168+sin(clock*4.1)*0.018+tremor*0.019
	# Anna only moves in response to the boy's hands. No idle breathing or eye motion.
	anna.torso.rotation=Vector3(0.026-0.054*push,0.096-0.058*push,0.042)
	anna.head.rotation=Vector3(0.173+0.039*push,0.81-0.034*push,-0.052)
	anna.upper[0].rotation.x=-0.109-0.079*push
	anna.expression(1.,0.,0.,0.,0.,Vector2.ZERO)
	# Weight drops onto one knee first. Leg joints plant behind the knees.
	var stride=sin((1.0-start)*TAU*1.02)
	emil.transform=game.player.global_transform.affine_inverse()*global_transform*Transform3D(Basis.IDENTITY,Vector3(-0.24*start,0,0.79*start))
	var crouch=0.394+0.005*breath-0.055*lose-0.02*push+0.06*notice
	emil.pelvis.position=Vector3(-0.008+0.019*breath*descend,lerpf(0.815,crouch,descend)-0.045*stride*stride*start,0.117*descend)
	emil.pelvis.rotation=Vector3.ZERO
	var lean=-0.76-0.096*touch-0.089*cheek-0.106*lose+0.435*notice+0.039*gasp+0.046*push+sob+0.016*breath
	emil.torso.rotation=Vector3(lerpf(-0.29,lean,descend),-0.105+0.067*touch+0.037*push+0.438*notice,0.03*breath+0.031*push+0.022*lose)
	emil.head.rotation=Vector3(-0.174-0.321*descend+0.027*breath+0.071*push+0.257*lose+0.322*notice+gasp*0.04,-0.31+0.093*touch+0.32*lose+0.992*notice+0.016*breath,-0.086-0.063*lose+0.052*notice)
	var blink=clampf(absf(fposmod(clock+1.55,3.89)-0.205)*12,0.04,1.0)
	if shot in [0,4]:emil.expression(1.-blink,.62,.14,0.,.21,Vector2(.24,-.86))
	tear.visible=shot==3 and age>0.25 and age<3.48
	var fall=_ease(0.3,3.48)
	tear.position=Vector3(-0.031+0.008*fall,0.11-fall*0.062,-0.088-0.003*sin(PI*fall)-0.004*fall)
	tear.scale=Vector3.ONE*(1.0-_ease(3,3.49)*0.94)
	for i in 2:
		var side=float(2*i-1)
		var knee=clampf(descend+sin(PI*descend)*0.096*side,0,1)
		var thigh=acos(clampf((crouch-0.077)/0.39,0.0,1.0))+0.021*side
		var stride_pose=emil._joint(emil.pelvis.position.y-0.086,0.265*stride*side,0.39,0.37)
		var upper=lerpf(stride_pose.x,thigh,knee)
		var shin=lerpf(stride_pose.x+stride_pose.y,-1.877,knee)
		emil.hip[i].rotation=Vector3(upper,0,0.174*knee*side)
		emil.leg[i].rotation=Vector3(shin-upper,0,0)
		emil.boot[i].rotation=Vector3(-shin-knee*1.54,-side*0.091,0)
	if shot in [1,2,3]:
		var sample_time:float=minf(age,2.3) if shot==1 else (2.3+minf(age,3.12) if shot==2 else 5.42+minf(age,6.58))
		emil.sample_sob(sample_time)
		tear.visible=false
	# Both hands aim at the actual rig, so the wrists follow the cloth while he shakes it.
	var grip=to_local(anna.torso.to_global(Vector3(-0.115,0.429,-0.11)))
	var chin=to_local(anna.head.to_global(Vector3(-0.057,0.058,-0.060)))
	var right=grip.lerp(chin,cheek)+Vector3(0,0.009*sin(PI*cheek)+0.047*sin(PI*withdraw),0)
	var thumb=(_ease(1.06,1.88)-_ease(1.9,2.83)) if shot==2 else 0.0
	right+=Vector3(0.003*tremor+0.013*thumb,0.001*breath+0.007*thumb,0.003*tremor-0.001*thumb)*cheek
	right=right.lerp(Vector3(0.158,0.367+0.016*breath,-0.268),withdraw)
	# As Emil folds forward, the hand he withdrew comes to rest against
	# the near shoulder. Keep this anchor through the cut to the footfalls.
	var rest_on_coat=(_ease(1.1,2.2) if shot==3 else (1.0 if shot==4 else 0.0))
	right=right.lerp(grip+Vector3(.052,.012,.018),rest_on_coat)
	right=right.lerp(Vector3(0.149,0.403,-0.053),notice)
	right=Vector3(0.172,0.405,-0.18).lerp(right,touch)
	var left=to_local(anna.torso.to_global(Vector3(-0.057,0.189,-0.121)))
	left=left.lerp(Vector3(-0.202,0.188,-0.27),notice)
	_hand(1,right,descend,cheek*(1.0-withdraw),stride)
	_hand(0,left,descend,0.0,-stride)
	_shoot(start,descend,gasp,notice,tremor)
	_dust()

func _orient(y: Vector3, x_hint: Vector3) -> Basis:
	var z=x_hint.cross(y).normalized()
	if z.length_squared()<0.9: z=Vector3.RIGHT.cross(y).normalized()
	return Basis(y.cross(z).normalized(),y,z)

# Analytical two-bone arms with elbow poles outside the torso. The wrist is offset
# from the specified palm contact so the fingertips can wrap over a shoulder.
func _hand(i: int,target: Vector3,weight: float,caress: float,stride: float) -> void:
	var side=float(2*i-1)
	var arm=emil.upper[i]
	var elbow=emil.lower[i]
	var hand=emil.hands[i]
	var shoulder=to_local(arm.global_position)
	var towards=Vector3(-0.2*side,-0.18,-1).lerp(Vector3(0.88,-0.39,-0.26),caress).normalized()
	var outward=Vector3(0,0.955,0.303).lerp(Vector3(0.08,0.96,0.29),caress)
	var wrist=target-towards*0.084+outward*0.021
	var rest=shoulder+Vector3(0.083*side,-0.441,0.173*stride-0.12)
	wrist=rest.lerp(wrist,weight)
	var vec=wrist-shoulder
	var span=clampf(vec.length(),0.052,0.5238)
	var axis=vec.normalized()
	var base=shoulder+axis*span
	var line=(0.281*0.281-0.243*0.243+span*span)/(2*span)
	var pole=Vector3(0.74*side,-0.196,0.85)
	var bend=(pole-axis*pole.dot(axis)).normalized()
	var hinge=shoulder+axis*line+bend*sqrt(maxf(0.0,0.281*0.281-line*line))
	var hint=Vector3.RIGHT
	arm.global_basis=global_basis*_orient((shoulder-hinge).normalized(),hint)
	elbow.global_basis=global_basis*_orient((hinge-base).normalized(),hint)
	var direction=(base-hinge).normalized().lerp(towards,weight).normalized()
	var palm=hint.lerp(outward*side,weight)
	hand.global_basis=global_basis*_orient(-direction,palm)

func _shoot(start: float,down: float,jolt: float,notice: float,noise: float) -> void:
	var head=to_local(emil.head.to_global(Vector3(0,0.119,-0.08)))
	var mother=to_local(anna.head.to_global(Vector3(0,0.113,-0.076)))
	var drift=1.0-exp(-age*0.58)
	match shot:
		0:
			origin=Vector3(-1.63,1.203,-0.935)+Vector3(-0.38,0.388,0.073)*start
			aim=Vector3(0,0.551,-0.26)+Vector3(0,0.291,0.39)*start
			cam.fov=lerpf(51,40,down)
		1:
			origin=Vector3(1.298,0.658,-0.932)+Vector3(-0.173,0.084,0.127)*drift
			aim=Vector3(0.041,0.458,-0.36)
			cam.fov=44
		2:
			origin=Vector3(0.751,0.505,0.087)+Vector3(-0.134,-0.083,-0.087)*drift
			aim=mother+Vector3(-0.01,-0.04,0.037)
			cam.fov=36
		3:
			# A low three-quarter view from beside Anna. Head pitch affects the
			# eyeline, never the lens position or the distance above the ground.
			var focus=to_local(emil.head.to_global(Vector3(0,.094,-.038)))
			var widen=smoothstep(2.35,6.4,age)
			origin=Vector3(-.337,.304,-1.024)+Vector3(-.147,.062,-.125)*widen
			aim=focus.lerp(Vector3(0,.563,-.42),.16)
			aim.y-=.035*widen
			cam.fov=25.6+15.*widen
		4:
			origin=Vector3(1.54,0.721,0.74)+Vector3(0.581,0.135,-0.19)*drift
			aim=Vector3(-0.19,0.478+0.068*notice,-0.235)
			cam.fov=42
	var shake=0.00145+0.008*jolt
	origin+=Vector3(noise,sin(clock*5.2),cos(clock*6.4))*shake
	aim+=Vector3(sin(clock*1.56),sin(clock*2.06),cos(clock*1.88))*0.003
	cam.global_position=to_global(origin)
	cam.look_at(to_global(aim))
