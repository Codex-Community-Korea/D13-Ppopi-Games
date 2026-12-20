extends "res://art/actor.gd"
## Military police on the service road. Gear is jointed to the same rig as the
## townspeople. The long gun stays slung throughout the encounter.
const Cone = preload("res://encounter/mist.gd")
var _torch: MeshInstance3D
var _beam: SpotLight3D
var _fog: Cone
var _duty := 0.0
var _seeking := 0.0

var posted := false

func setup(who: String = "soldier") -> void:
	if rig: return
	kind = who
	rig = Node3D.new()
	add_child(rig)
	pelvis = Node3D.new()
	rig.add_child(pelvis)
	torso = piece(pelvis,"Tunic")
	head = piece(torso,"Face",Vector3(0,.55,-.027))
	eyes = piece(head,"Eyes")
	scarf_node = piece(torso,"Muffler")
	strap = piece(torso,"Straps")
	for label in ["Steel","Brow","Lash"]:
		piece(head,label)
	var gun := piece(torso,"Slung",Vector3(0,.268,.254))
	gun.rotation.z = .54
	for i in 2:
		var suffix := str(i)
		hip.append(piece(pelvis,"Leg"+suffix,Vector3(.087*(2*i-1),0,0)))
		leg.append(piece(hip[i],"Shin"+suffix,Vector3(0,-.39,0)))
		boot.append(piece(leg[i],"Boot"+suffix,Vector3(0,-.37,0)))
		upper.append(piece(torso,"Arm"+suffix))
		lower.append(piece(upper[i],"Cuff"+suffix,Vector3(0,-.281,0)))
		hands.append(piece(lower[i],"Glove" if i==0 else "Grip",Vector3(0,-.243,0)))
	_torch = piece(self,"Torch")
	_uniform(preload("res://art/Patrol.glb"))
	animate(0,0,"idle")


	_beam = SpotLight3D.new()
	_torch.add_child(_beam)
	_beam.position.z = -0.124
	_beam.light_color = Color("ffdb9e")
	_beam.spot_range = 11.0
	_beam.spot_angle = 23.0
	_beam.spot_angle_attenuation = 1.39
	_beam.spot_attenuation = 0.76
	_beam.shadow_enabled = true
	_beam.distance_fade_enabled = true
	_beam.distance_fade_shadow = 13.
	_beam.distance_fade_begin = 30.
	_beam.distance_fade_length = 6.
	_beam.shadow_bias = 0.055
	_beam.light_energy = 6.25
	_fog = Cone.new()
	_torch.add_child(_fog)
	_fog.position = _beam.position
	_align()

func post_detail() -> void:
	if posted: return
	posted = true
	_uniform(preload("res://art/Post.glb"))
	_align()

func _uniform(scene: PackedScene) -> void:
	var src := scene.instantiate()
	actor_scale = 1.125 if posted else 1.073
	rig.scale = Vector3.ONE*actor_scale
	_torch.scale = rig.scale
	_torch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 2:
		upper[i].position = Vector3((.194 if posted else .181)*(2*i-1),.466,0)
	for ob in src.get_children():
		var dest := find_child(ob.name,true,false) as MeshInstance3D
		assert(dest != null,str(ob.name))
		dest.mesh = ob.mesh
		for j in dest.mesh.get_surface_count():
			dest.set_surface_override_material(j,null)
			var base := dest.mesh.surface_get_material(j) as StandardMaterial3D
			if ob.name=="Face" or base.resource_name in ["50564a","363e35","596251","686650","50382b","352722"]:
				var surface := ShaderMaterial.new()
				surface.shader=preload("res://art/service.gdshader")
				surface.set_shader_parameter("skin",ob.name=="Face")
				surface.set_shader_parameter("skin_map",base.albedo_texture)
				surface.set_shader_parameter("dye",base.albedo_color)
				surface.set_shader_parameter("veteran",posted)
				surface.set_shader_parameter("leather",base.resource_name in ["50382b","352722"])
				dest.set_surface_override_material(j,surface)
			elif ob.name=="Torch" and base.resource_name=="ffebbe":
				var lens := base.duplicate() as StandardMaterial3D
				lens.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
				dest.set_surface_override_material(j,lens)
		if ob.name in ["Brow","Lash","Eyes"]:
			var m := dest.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			if ob.name != "Eyes": m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			dest.material_override = m
	src.free()

func _align() -> void:
	if not is_inside_tree():
		return
	_torch.position = to_local(hands[1].to_global(Vector3(0,-0.066,0)))
	var dip := -0.184 + 0.025*sin(clock*2.4) + _duty*0.087
	var sweep := 0.035*sin(clock*1.95)
	_torch.rotation = Vector3(dip-_seeking*(0.25+0.09*sin(clock*1.61)),sweep+_seeking*0.18*sin(clock*2.39),0)

func animate(delta: float, speed: float, pose: String) -> void:
	super.animate(delta,speed,pose)
	if eyes: eyes.scale.y = 1.0
	if is_instance_valid(_torch):
		_align()

func light_road(alert: float, looking_down: float = 0.0) -> void:
	_duty = alert
	_seeking = looking_down
	_align()
	_beam.light_energy = 6.25 + alert*2.2
	_fog.clip()




