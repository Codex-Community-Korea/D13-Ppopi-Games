extends Node3D
# Two knocks. The character root stays in the room and never moves the physics body.
const CONTACTS := [0.94, 1.69]
const LENGTH := 7.62
const MARK := Vector3(-0.128,0.003,3.293)
var elapsed := 0.0
var actor
var game
var lens: Camera3D
var footprints: Array[MeshInstance3D]=[]
var bounce: OmniLight3D
var fragments: MultiMesh
var before := {}
var strikes := 0
var active := false
var aim := Vector3.ZERO
var rng := RandomNumberGenerator.new()

func play(g) -> void:
	if active or not is_instance_valid(g.hero) or not is_inside_tree(): return
	game=g
	actor=g.hero
	lens=g.cut_cam
	var muffler=g.stage.get_node_or_null("scarf")
	before={
		"transform":actor.transform, "visible":actor.visible, "pose":actor.previous,
		"mode":g.mode, "view":g.forced_view, "locked":g.player.locked,
		"camera":get_viewport().get_camera_3d(),"lens":lens.transform,
		"fov":lens.fov, "near":lens.near, "sun":g.sun.light_energy,
		"ambient":g.env.ambient_light_color, "energy":g.env.ambient_light_energy
	}
	# The main loop suspends locomotion in its existing counted-action state.
	active=true
	g.mode="counting"
	g.forced_view=true
	g.player.locked=true
	g.sun.light_energy=0.08
	g.env.ambient_light_color=Color("7295b4")
	g.env.ambient_light_energy=0.38
	if muffler:
		# The region hides its day-five layer every frame on day four.
		var wool=muffler.duplicate(0)
		add_child(wool)
		wool.visible=true
	else:
		var wool=actor.make_scarf()
		add_child(wool)
		wool.position=Vector3(2.42,1.832,3.535)
	bounce=OmniLight3D.new()
	add_child(bounce)
	bounce.position=Vector3(0.45,0.57,2.621)
	bounce.omni_range=2.87
	bounce.light_energy=0.419
	bounce.light_color=Color("96c6f1")
	bounce.light_specular=0.21
	var glow=OmniLight3D.new()
	add_child(glow)
	glow.position=Vector3(2.12,1.39,3.071)
	glow.omni_range=1.19
	glow.light_energy=0.274
	glow.light_color=Color("ffd3ad")
	glow.light_specular=0.09
	_shadows()
	actor.visible=true
	actor.global_transform=global_transform*Transform3D(Basis.IDENTITY,MARK)
	actor.animate(0,0,"idle")
	actor.reset_physics_interpolation()
	lens.near=0.025
	lens.make_current()
	rng.seed=441120
	_residue(bool(g.r.flags.get("swept",false)))
	_chips()
	_frame()
	lens.reset_physics_interpolation()
	while active and elapsed<LENGTH:
		await get_tree().process_frame
		if not active or not is_inside_tree(): break
		if not is_instance_valid(actor) or not is_instance_valid(lens): break
		if g.paused: continue
		elapsed=minf(LENGTH,elapsed+minf(get_process_delta_time(),0.16))
		_frame()
	_restore()

func _exit_tree() -> void:
	_restore()

func _restore() -> void:
	if not active:return
	active=false
	
	if is_instance_valid(actor):
		actor.transform=before.transform
		actor.visible=before.visible
		actor.animate(0,0,"crouch" if before.pose=="crouch" else "idle")
		actor.reset_physics_interpolation()
	if is_instance_valid(lens):
		lens.transform=before.lens
		lens.near=before.near
		lens.fov=before.fov
	if is_instance_valid(game):
		if is_instance_valid(game.sun):game.sun.light_energy=before.sun
		game.env.ambient_light_color=before.ambient
		game.env.ambient_light_energy=before.energy
		game.mode=before.mode
		game.forced_view=before.view
		if is_instance_valid(game.player):
			game.player.locked=before.locked
			var camera=before.camera
			if not is_instance_valid(camera): camera=game.player.camera
			if is_instance_valid(camera) and camera.is_inside_tree():camera.make_current()
	hide()

func _frame() -> void:
	while strikes<CONTACTS.size() and elapsed>=CONTACTS[strikes]:
		game.sfx("step")
		strikes+=1
	_pose()
	_ground()
	_framing()

func _pose() -> void:
	var t=elapsed
	var stare=smoothstep(1.61,2.68,t)
	var glance=smoothstep(4.95,6.1,t)
	var release=smoothstep(5.92,7.37,t)
	var breathe=sin(2.36*t)
	var settle=0.0
	var shift=0.0
	var lifts=[0.0,0.0]
	for i in 2:
		var at_contact=t-CONTACTS[i]
		# A slow lift and a sudden heel-first stamp. The second step is smaller.
		lifts[i]=(smoothstep(-0.55,-0.16,at_contact)-smoothstep(-0.16,0.0,at_contact))*(1.0-i*0.19)
		shift+=(1.0-i*2)*(smoothstep(-0.66,-0.4,at_contact)-smoothstep(-0.12,0.18,at_contact))
		settle+=smoothstep(-0.091,0.03,at_contact)-smoothstep(0.036,0.273,at_contact)
	var center=0.832-0.047*settle-0.01*stare+0.003*breathe
	actor.pelvis.position=Vector3(0.069*shift,center,0)
	actor.torso.rotation=Vector3(-0.094-0.063*settle-0.081*stare+0.043*glance-0.072*release,-0.017-0.198*stare-0.53*glance,-0.07*shift-0.011*stare)
	actor.head.rotation=Vector3(-0.17-0.067*settle-0.46*stare+0.596*glance-0.116*release,-0.042-0.22*stare-0.713*glance,0.072*stare-0.081*glance)
	actor.expression(1.-clampf(absf(t-4.916)*14.2,0.,1.)*clampf(absf(t-6.78)*12.,0.,1.),.7,.05,0.,.18,Vector2(0,-.56))
	for i in 2:
		var s=2*i-1
		var lift=lifts[i]
		var distance_x=s*0.024-0.069*shift
		var height=center-0.084-0.147*lift
		var angles=actor._joint(sqrt(height*height+distance_x*distance_x),0.105*lift-0.023*s,0.39,0.37)
		var lean=atan2(distance_x,height)
		footprints[i].scale=Vector3(1,1,1.77)*(1.0+0.22*lift)
		footprints[i].visible=lift<0.74
		actor.hip[i].basis=Basis(Vector3.BACK,lean)*Basis(Vector3.RIGHT,angles.x)
		actor.leg[i].rotation=Vector3(angles.y,0,0)
		actor.boot[i].basis=Basis(Vector3.RIGHT,-angles.x-angles.y)*Basis(Vector3.BACK,-lean)*Basis(Vector3.UP,-s*0.064)*Basis(Vector3.RIGHT,lift*0.31)
		actor.upper[i].rotation=Vector3(-0.16+0.069*stare+0.041*breathe-0.081*lift,s*0.09,s*(0.154+0.07*lift))
		actor.lower[i].rotation=Vector3(0.21+0.13*settle+0.032*stare,s*0.18,0)
		actor.hands[i].rotation=Vector3(-0.06,s*0.114,0)

func _shadows() -> void:
	var sole=SphereMesh.new()
	sole.radius=0.086
	sole.height=0.002
	sole.radial_segments=14
	sole.rings=3
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(0.052,0.031,0.033,0.63)
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	sole.material=mat
	for s in [-1,1]:
		var spot=MeshInstance3D.new()
		add_child(spot)
		spot.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spot.mesh=sole
		spot.position=MARK+Vector3(0.111*s,0.0006,-0.065+s*0.023)
		footprints.append(spot)

func _residue(swept: bool) -> void:
	# The swept path stays clean. Only abrasion in the grain of the boards remains.
	var visible_marks=MeshInstance3D.new()
	add_child(visible_marks)
	visible_marks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var trace=preload("carve.gd").new()
	var key="scuff/bare" if swept else "scuff/mud"
	if not trace.begin(visible_marks,key):return
	var worn=Color("745642") if swept else Color("433023")
	for i in [1,2]:
		var rot=Basis(Vector3.UP,-0.63)
		var y=0.004 if swept else 0.019
		var center=Vector3(0.12+0.27*i+0.11*(i%2),y,3.6-0.42*i)
		# One sole is missing its heel, just as they noticed over breakfast.
		for k in 9:
			var width=0.129*sqrt(maxf(0.0,1.0-pow((k-4.0)/4.7,2)))
			var p=center+rot*Vector3(0,0.0002*k,(k-4.0)*0.024)
			for side in [-1,1]:
				if swept and k in [1,4,6] and side==-1: continue
				var a=p+rot*Vector3(0.008*side,0,0)
				var b=p+rot*Vector3((0.49+rng.randf_range(-0.08,0.08))*width*side,0,-0.012)
				var paint=worn.lightened(rng.randf_range(0,0.043))
				trace.line(a,b,0.002 if swept else 0.0037,paint,0.0018,5)
		if i==2:
			for k in 4:
				var p=center+rot*Vector3(0,0.0002*k,0.14+0.012*k)
				trace.line(p-rot.x*0.043,p+rot.x*0.043,0.003,worn,0.002)
		for j in 32:
			var a=j*TAU/32
			var p=center+rot*Vector3(0.073*cos(a),0,0.111*sin(a))
			p+=Vector3(0.009*sin(17*j),0,0.009*cos(5*j))
			if swept and j%2==1:continue
			trace.line(p,p+Vector3(0,0,-rng.randf_range(0.003,0.014)),0.003,worn,0.001)
	trace.finish()

func _chips() -> void:
	var holder=MultiMeshInstance3D.new()
	add_child(holder)
	holder.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fragments=MultiMesh.new()
	fragments.transform_format=MultiMesh.TRANSFORM_3D
	fragments.use_colors=true
	var lump=SphereMesh.new()
	lump.height=0.013
	lump.radius=0.008
	lump.radial_segments=5
	lump.rings=2
	var clay=StandardMaterial3D.new()
	clay.vertex_color_use_as_albedo=true
	clay.vertex_color_is_srgb=true
	clay.roughness=1.0
	lump.material=clay
	fragments.mesh=lump
	fragments.instance_count=30
	for n in 30:
		fragments.set_instance_color(n,Color("362319").lerp(Color("916039"),0.24+0.26*cos(n*13.6)))
	holder.multimesh=fragments

func _ground() -> void:
	fragments.visible_instance_count=strikes*15
	for i in strikes:
		var s=2*i-1
		var time=elapsed-CONTACTS[i]
		for j in 15:
			var idx=i*15+j
			var life=0.14+0.17*absf(cos(idx*3.49))
			var q=clampf(time/life,0,1)
			var angle=idx*2.376
			var v=Vector3(sin(angle),0,-absf(cos(angle)))
			var p=MARK+Vector3(0.111*s,0.006,-0.026+s*0.023)+v*(0.07+q*(0.051+0.16*absf(sin(5.1*idx))))
			p.y+=4.9*life*life*q*(1-q)
			var spin=Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,q*PI*3)
			fragments.set_instance_transform(idx,Transform3D(spin.scaled(Vector3.ONE*(0.7+0.31*sin(idx*3.24))),p))

func _framing() -> void:
	var t=elapsed
	var eye: Vector3
	if t<2.08:
		var dolly=smoothstep(0.0,2.35,t)
		eye=Vector3(0.603-0.21*dolly,0.236,2.375+0.125*dolly)
		aim=Vector3(-0.121,0.172,3.242)
		lens.fov=32.5
	elif t<4.19:
		# Track the absent heel. Keep the camera on the room side of the door.
		var look=smoothstep(2.04,3.81,t)
		eye=Vector3(0.041+0.283*look,0.893,2.47-0.121*look)
		aim=Vector3(0.32+0.202*look,0.013,3.083-0.026*look)
		lens.fov=35.3
	else:
		# After the cut, hold on his face before making space for the scarf.
		var look=smoothstep(4.95,6.55,t)
		eye=Vector3(0.566+0.363*look,1.34-0.119*look,2.341-1.987*look)
		aim=Vector3(-0.105+1.274*look,1.411-0.24*look,3.275)
		lens.fov=35.5+1.87*look
	lens.global_position=to_global(eye)
	lens.look_at(to_global(aim))
