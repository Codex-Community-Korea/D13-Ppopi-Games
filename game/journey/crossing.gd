extends Node3D
## Cutaways use the windows in the active coach. The passengers, UI, music
## and narrative stay on the central controller.
const IRON=0x414d50
const RUST=0x774333
const WOOD=0x664a37
const CLOTH=0x9d8962
const IVORY=0xbfb799
const GILT=0x9f7747
const COAL=0x2e3436
const GREEN=0x425347
var _stage
var _camera:Camera3D
var _last:Camera3D
var _view:Transform3D
var _old_fov:float
var _old_near:float
var _changed:Dictionary={}
var _world:Node3D
var _actors:Array=[]
var _runner
var _platform:=false
var _saved:=false
var _rng:=RandomNumberGenerator.new()
var _edge:ColorRect
var _duration:=9.4
var _river: ShaderMaterial

func play(g,stage,scene:String) -> void:
	_stage=stage
	_platform=scene=="platform"
	_duration=9.2 if _platform else 9.4
	_rng.seed=2411
	_world=Node3D.new()
	add_child(_world)
	_last=get_viewport().get_camera_3d()
	_camera=g.cut_cam
	_view=_camera.global_transform
	_old_fov=_camera.fov
	_old_near=_camera.near
	_saved=true
	_hide(g.hero)
	for person in g.npcs.values():
		_hide(person)
	for strip in _stage._landscape:
		_hide(strip)
	var state:int=_stage._rng.state
	if _platform:
		_halt()
	else:
		_bridge()
	_stage._rng.state=state
	_camera.near=.034
	_camera.make_current()
	var mask:=CanvasLayer.new()
	mask.layer=0
	add_child(mask)
	_edge=ColorRect.new()
	_edge.color=Color(0.027,0.034,0.041)
	_edge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	mask.add_child(_edge)
	_edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var t:=0.0
	while t < _duration and is_instance_valid(_camera):
		var dt:=minf(.12,get_process_delta_time())
		_frame(t,dt)
		await get_tree().process_frame
		t+=dt
	_restore()

func _hide(n) -> void:
	if not is_instance_valid(n):
		return
	_changed[n]=n.visible
	n.visible=false

func _restore() -> void:
	if not _saved:
		return
	_saved=false
	for item in _changed:
		if is_instance_valid(item):
			item.visible=_changed[item]
	if is_instance_valid(_camera) and _camera.is_inside_tree():
		_camera.global_transform=_view
		_camera.fov=_old_fov
		_camera.near=_old_near
	if is_instance_valid(_last) and _last.is_inside_tree():
		_last.make_current()
	visible=false
	if is_instance_valid(_edge):
		_edge.hide()

func _exit_tree() -> void:
	_restore()

func _frame(t:float,dt:float) -> void:
	var window:=smoothstep(.05,1.88,t)*(1.0-smoothstep(_duration-1.19,_duration,t))
	var sway:=.009*sin(10.45*t)+.003*cos(17.18*t)
	_edge.color.a=maxf(1-smoothstep(0,.47,t),smoothstep(_duration-.34,_duration,t))
	if _platform:
		# The station is motionless until the final release of the brakes.
		var distance:=.69*pow(maxf(0,t-6.09),2.0)
		_world.position.z=distance
		_camera.position=Vector3(-1.12-.73*window,1.93+sway*.34,-2.44)
		_camera.fov=54-9*window
		_camera.look_at(Vector3(-5.61,1.16,-2.45+.56*cos(t*.99)))
		_announcer(t,dt)
		_wave(t,dt)
	else:
		_world.position.z=t*3.57
		_camera.position=Vector3(1.02+.862*window,2.054+sway,.461+.022*sin(1.24*t))
		var glance:=1-smoothstep(.86,2.63,t)+smoothstep(6.8,8.41,t)
		_camera.fov=54-17*window
		_camera.look_at(Vector3(8.94,-.09-glance*1.53,.42+.63*sin(.71*t)))
		_river.set_shader_parameter("current",t)
		for i in _actors.size():
			var a=_actors[i]
			var speed:=.866 if i%3!=2 else .92
			a.position.z+=speed*dt
			a.animate(dt,speed,"walk")
			a.torso.rotation.x-=.093
			a.head.rotation.x-=.09
			if i==4:
				a.head.rotation.y+=.55*(smoothstep(3.2,4.25,t)-smoothstep(4.5,5.3,t))

func _person(kind:String,p:Vector3,yaw:float,size:float):
	var actor=load("res://art/actor.gd").new()
	_world.add_child(actor)
	actor.setup(kind)
	actor.position=p
	actor.rotation.y=yaw
	actor.scale=Vector3.ONE*size
	actor.step=_rng.randf_range(0,TAU)
	var dirt:=MeshInstance3D.new()
	var mark:=PlaneMesh.new()
	mark.size=Vector2(1.28,.87)
	dirt.mesh=mark
	var shade:=StandardMaterial3D.new()
	shade.albedo_texture=_stage._surface("shadow").albedo_texture
	shade.albedo_color=Color(.058,.043,.042,.91)
	shade.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	dirt.material_override=shade
	dirt.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	actor.add_child(dirt)
	dirt.position.y=.023
	_actors.append(actor)
	return actor

func _soft_light(p:Vector3,color:Color,reach:float,brightness:float) -> void:
	var light:=OmniLight3D.new()
	light.light_color=color
	light.omni_range=reach
	light.light_energy=brightness
	light.omni_attenuation=1.1
	add_child(light)
	light.position=p

func _prop(parent:Node3D,where:Vector3,size:Vector3,c:int) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	var m:=BoxMesh.new()
	m.size=size
	n.mesh=m
	var surface := StandardMaterial3D.new()
	surface.albedo_color=Color.hex((c<<8)+255)
	n.material_override=surface
	parent.add_child(n)
	n.position=where
	return n

func _bridge() -> void:
	_stage._dynamic=_world
	_water()
	_stage._box(Vector3(12.4,-1.16,-17),Vector3(9.1,1.29,71),0x7c715a,"soil")
	_stage._box(Vector3(19.9,-1.05,-17),Vector3(10,1.14,71),GREEN,"soil")
	for i in 430:
		var p:=Vector3(_rng.randf_range(2.78,7.83),-1.48,_rng.randf_range(-44,8))
		_stage._box(p,Vector3(.018,.012,_rng.randf_range(.073,1.24)),_stage._tone(0x809a96,.67,1.06),"steel",Vector3(0,_rng.randf_range(-.13,.13),0))
	for i in 79:
		var p:=Vector3(7.845,-1.09,-42+i*.658)
		_stage._item("pebble",p,Vector3(1.54,1.19,1.68),_stage._tone(0x817863),"stone",Vector3(.14,i,.2))
		if i%3==0:
			_stage._scrub(Vector3(8.125,-.51,p.z))
		var far:=Vector3(13.51,-.69,p.z)
		_stage._item("pebble",far,Vector3(3.41,_rng.randf_range(.95,2.6),2.08),_stage._tone(0x716947),"stone",Vector3(.11,i,-.11))
		if i%4==0:
			_stage._pine(Vector3(_rng.randf_range(13.7,18),-.66,p.z),_rng.randf_range(4.8,11.9))
		if i%2:
			_stage._scrub(Vector3(11.24,-.514,p.z))
	# Railway deck girder struts pass the carriage in the near foreground.
	for i in 7:
		var z:=3.65-6.87*i
		_stage._box(Vector3(3.15,1.28,z),Vector3(.16,6.97,.164),IRON,"steel")
		for y in [.512,3.41]:
			_stage._box(Vector3(3.132,y,z),Vector3(.194,.39,.35),IRON,"steel")
			for j in [-1,1]:
				for k in [-1,1]:
					_stage._item("pebble",Vector3(3.025,y+.116*k,z+.114*j),Vector3(.047,.061,.061),0x5b6262,"steel")
		_stage._stem(Vector3(3.17,.32,z-2.22),Vector3(3.17,3.74,z),.083,IRON)
		_stage._stem(Vector3(3.17,.32,z+2.22),Vector3(3.17,3.74,z),.083,IRON)
	_stage._box(Vector3(3.15,.196,-16),Vector3(.31,.33,59),IRON,"steel")
	_stage._box(Vector3(3.15,.38,-16),Vector3(.44,.083,59),0x686c66,"steel")
	for z in [-5.8,-13.1,-24.24,-33.1]:
		_stage._bare_tree(Vector3(11.82,-.52,z),_rng.randf_range(4.54,7.83))
	for i in 24:
		var p:=Vector3(8.2,-.13,-42.0+2.11*i)
		_stage._box(p,Vector3(.103,.76,.102),WOOD)
		_stage._box(p+Vector3(0,.143,1.055),Vector3(.087,.119,2.15),_stage._tone(0x99825f))
	_stage._flush()
	for i in 10:
		var who=["clerk","woman","boy","man","boy","woman","man","baker","woman","clerk"][i]
		var x:float=[8.9,9.73,8.8,9.9,8.93,9.43,8.9,10.05,9.01,10.24][i]
		var z:float=[-3.9,-5.06,-9.84,-11.14,-18.85,-20.47,-27.92,-29.64,-34.08,-35.84][i]
		var actor=_person(who,Vector3(x,-.507,z),PI,.97+_rng.randf_range(-.09,.09))
		actor.gear("emil" if i%3 else "anna",i in [0,5,6])
	_soft_light(Vector3(6.85,2,.2),Color("e2d5bb"),6.1,1.13)


func _halt() -> void:
	_stage._dynamic=_world
	_stage._box(Vector3(-7.664,-.246,-4),Vector3(10.29,.48,46),0x897e6b,"stone")
	for j in 51:
		var z := j*.87-23.0
		_stage._box(Vector3(-2.73,.008,z),Vector3(.431,.071,.844),_stage._tone(IVORY),"stone")
		_stage._box(Vector3(-3.12,.024,z),Vector3(.108,.026,.838),0xcf913f,"cloth")
		if not j%2:
			_stage._box(Vector3(-5.71,-.003,z),Vector3(5.17,.026,.02),0x493e32,"stone")
	# Lime wash, tall windows and cast-iron canopy against the noon light.
	_stage._box(Vector3(-9.86,2.86,-3),Vector3(2.03,6.07,39),0x9a8970,"wall")
	_stage._box(Vector3(-8.81,.45,-3),Vector3(.16,.91,39),0x554a3d,"stone")
	_stage._box(Vector3(-8.74,3.42,-3),Vector3(.26,.143,39),0xb69b6d,"stone")
	for i in 12:
		var z:=5.2-i*2.11
		var p:=Vector3(-8.8,2,z)
		if i in [1,5,8]:
			_stage._box(p+Vector3(.013,-.49,0),Vector3(.26,3,1.76),WOOD)
			for side in [-1,1]:
				_stage._box(p+Vector3(.16,-.59,.38*side),Vector3(.081,2.7,.69),GREEN)
				_stage._box(p+Vector3(.22,-.09,.38*side),Vector3(.058,1.29,.58),0xbe985a,"light")
				_stage._box(p+Vector3(.26,-1,.13*side),Vector3(.041,.24,.057),GILT,"steel")
		else:
			_stage._box(p,Vector3(.24,2.01,1.49),WOOD)
			for side in [-1,1]:
				for n in 3:
					_stage._box(p+Vector3(.13,.614*(n-1),side*.341),Vector3(.056,.534,.58),0x3b4746,"steel")
			_stage._box(p+Vector3(.134,-1,0),Vector3(.33,.12,1.74),IVORY,"wall")
	for z in [6.45,.12,-5.82,-11.69,-17.46]:
		var center:=Vector3(-7.21,0,z)
		_stage._stem(center,center+Vector3.UP*3.82,.178,IRON)
		_stage._stem(center+Vector3.UP*2.55,center+Vector3(0,3.79,1.12),.083,IRON)
		_stage._stem(center+Vector3.UP*2.55,center+Vector3(0,3.79,-1.12),.083,IRON)
		_stage._box(center+Vector3(0,.41,0),Vector3(.29,.82,.29),IRON,"steel")
		_stage._box(center+Vector3(.18,3.76,0),Vector3(4.25,.157,.126),IRON,"steel")
	_stage._box(Vector3(-7.25,3.91,-3.6),Vector3(4.77,.17,38),0x5a665d,"steel")
	for z in [-14.45,-9.23,-3.19,2.2]:
		var p:=Vector3(-6.82,2.97,z)
		_stage._stem(p+Vector3.UP*.21,p+Vector3.UP*.88,.039,COAL)
		_stage._item("taper",p+Vector3.UP*.19,Vector3(.47,.211,.47),GREEN,"steel")
		_stage._item("ball",p,Vector3(.33,.4,.33),0xffcc7e,"light")
	for z in [-15.72,-8.93,-3.95,.93]:
		_stage._box(Vector3(-7.75,.48,z),Vector3(.59,.13,2.7),WOOD)
		for dz in [-1.16,1.16]:
			_stage._box(Vector3(-7.75,.25,z+dz),Vector3(.44,.5,.08),COAL,"steel")
		_stage._box(Vector3(-8,.855,z),Vector3(.09,.74,2.68),WOOD)
	# The clock really does show noon.
	_stage._stem(Vector3(-8.62,2.88,-1.1),Vector3(-8.29,2.88,-1.1),1.12,IRON)
	_stage._stem(Vector3(-8.285,2.88,-1.1),Vector3(-8.245,2.88,-1.1),.98,IVORY,"tube","light")
	for j in 12:
		var a:=PI*j/6
		_stage._box(Vector3(-8.22,2.88+.405*cos(a),-1.1+.405*sin(a)),Vector3(.025,.103,.036),COAL,"steel",Vector3(a,0,0))
	_stage._stem(Vector3(-8.184,2.88,-1.1),Vector3(-8.184,3.27,-1.1),.048,COAL)
	for i in 13:
		var p:=Vector3(_rng.randf_range(-7,-5.84),0,_rng.randf_range(-12.98,.05))
		_stage._suitcase(p,_rng.randf_range(.52,.79))
	_stage._flush()
	# The telegraph slip is tied to the moving hand, not the camera.
	for i in 10:
		var who=["woman","man","boy","baker","woman","boy","man","clerk","woman","baker"][i]
		var z:float=[-.69,-1.78,-2.48,-3.19,-4.62,-5.37,-6.62,-7.93,-10.15,-11.38][i]
		var a=_person(who,Vector3(_rng.randf_range(-5.99,-4.84),.012,z),-PI/2+_rng.randf_range(-.19,.19),_rng.randf_range(.92,1.07))
		a.gear("emil" if i in [1,6] else "none", i in [2,4,7,9])
	_runner=_person("clerk",Vector3(-3.913,.012,4.7),0,1.072)
	_prop(_runner.hands[1],Vector3(.081,-.04,-.125),Vector3(.207,.022,.31),0xede0bb)
	for i in 4:
		_prop(_runner.hands[1],Vector3(.081,-.053,-.202+i*.04),Vector3(.173,.005,.008),0x615646)
	_hat(_runner.head,Vector3(0,.222,0),Vector3(.297,.074,.299),0x424a50)
	_hat(_runner.head,Vector3(0,.188,0),Vector3(.256,.046,.269),0x1c222c)
	_prop(_runner.head,Vector3(0,.163,-.127),Vector3(.18,.022,.111),COAL)
	_prop(_runner.head,Vector3(0,.202,-.144),Vector3(.041,.041,.013),GILT)
	_soft_light(Vector3(-3.31,2.87,-2.44),Color("ffe0a3"),6.1,1.91)
	_soft_light(Vector3(-6.66,2.88,-3.91),Color("ffc475"),5.18,1.4)

func _announcer(t:float,dt:float) -> void:
	var slow:=smoothstep(2.04,2.82,t)-smoothstep(4.32,4.92,t)
	var speed:=3.14*(1-slow)
	_runner.position.z-=speed*dt
	_runner.rotation.y=-PI*.455*slow
	_runner.animate(dt,speed,"run")
	_runner.head.rotation.y-=.13*slow
	_runner.upper[1].rotation.x=1.36+slow*1.12+.113*sin(t*10)
	_runner.lower[1].rotation.x=.76-.34*slow
	_runner.upper[1].rotation.z=.46
	_runner.upper[0].rotation.x=lerpf(_runner.upper[0].rotation.x,1.74,slow)
	_runner.lower[0].rotation.x=lerpf(_runner.lower[0].rotation.x,1.73,slow)
	_runner.upper[0].rotation.z=lerpf(_runner.upper[0].rotation.z,-.59,slow)

func _wave(t:float,dt:float) -> void:
	for i in _actors.size()-1:
		var a = _actors[i]
		var delay:=2.58+.45*(i%4)
		var w:=smoothstep(delay,delay+.72,t)
		a.animate(dt,0,"idle")
		var side:=i%2
		var sign_side:=2*side-1
		var bob:=sin(t*(4.18+.38*(i%5))+float(i))
		var lift:=.42*sin(t*.9+i*.66)
		if i%3==1:
			a.torso.rotation.z+=w*.067*bob
			a.head.rotation.z+=w*.09*cos(t*2.15)
		if i==3 or i==7:
			a.upper[0].rotation.x=.07+w*.76
			a.upper[1].rotation.x=.07+w*.76
			for k in 2:
				a.lower[k].rotation.x=.18+w*1.33
				a.lower[k].rotation.z=(k*2-1)*(-.23-w*(.54-.36*bob))
			continue
		a.upper[side].rotation.x=lerpf(a.upper[side].rotation.x,2.57+bob*.14+lift,w)
		a.upper[side].rotation.z=sign_side*(.15+w*(.41+.34*bob))
		a.lower[side].rotation.x=lerpf(a.lower[side].rotation.x,.75,w)
		a.head.rotation.y-=.33*smoothstep(6.13,8.45,t)
		a.head.rotation.x+=.163*w


func _hat(parent:Node3D,center:Vector3,size:Vector3,color:int) -> void:
	var n:=MeshInstance3D.new()
	var hat:=CylinderMesh.new()
	hat.radial_segments=15
	hat.height=1
	hat.rings=0
	hat.top_radius=.5
	hat.bottom_radius=.424
	n.mesh=hat
	n.scale=size
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color.hex((color<<8)+255)
	n.material_override=mat
	parent.add_child(n)
	n.position=center
	n.rotation.x=-.072

func _water() -> void:
	var riverbed:=MeshInstance3D.new()
	var sheet:=PlaneMesh.new()
	sheet.size=Vector2(8.9,71)
	riverbed.mesh=sheet
	_world.add_child(riverbed)
	riverbed.position=Vector3(6.03,-1.507,-17)
	_river=ShaderMaterial.new()
	var wave:=Shader.new()
	wave.code="""
shader_type spatial;
render_mode unshaded;
uniform float current=0.0;
void fragment(){
	vec2 p=UV*vec2(8.9,71.0);
	float a=sin(p.y*1.81+current*.86)+.54*cos(p.y*3.04+current*1.46);
	float b=sin(p.x*6.9+a*1.4+current)+.44*cos(p.x*32.0-a*3.8);
	float glint=max(sin(38.0*p.x+b*2.1+.88*a+current*1.44),0.0);
	ALBEDO=mix(vec3(.16,.26,.31),vec3(.35,.45,.48),b*.28+.38)+vec3(.27,.25,.21)*pow(glint,6.0);
}
"""
	_river.shader=wave
	riverbed.material_override=_river

