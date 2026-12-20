extends "res://art/actor.gd"
static var parts={}
static var wool:ShaderMaterial
var slot=0

func attach(parent:Node3D,label:String,pos:=Vector3.ZERO)->MeshInstance3D:
	var item=piece(parent,label,pos)
	item.mesh=parts["R"+str(slot)+label]
	if label not in ["Face","Eyes","Brow","Lash"]:
		item.material_override=wool
	else:
		var m=item.mesh.surface_get_material(0).duplicate()
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		if label=="Face":
			m.albedo_color=Color(["d1c4bd","d6b8a7","e2d7cf","d5c7bc","c8b1a0","e3cbc4"][slot])
		else:
			m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold=.23
			if label!="Eyes":
				m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
				m.albedo_color=Color(.32,.22,.18,.72 if label=="Brow" else .43)
		item.material_override=m
	return item

func setup(who:String)->void:
	if rig:return
	if parts.is_empty():
		var source=preload("crossing.glb").instantiate()
		for part in source.find_children("*","MeshInstance3D"):
			parts[part.name]=part.mesh
		source.free()
		wool=ShaderMaterial.new()
		wool.shader=preload("wool.gdshader")
	kind=who
	feminine=who=="woman"
	child=who=="boy"
	actor_scale=[.954,1.096,.795,1.053,1.014,1.022][slot]
	blink_offset=slot*1.73
	rig=Node3D.new()
	add_child(rig)
	rig.scale=Vector3.ONE*actor_scale
	pelvis=Node3D.new()
	rig.add_child(pelvis)
	torso=attach(pelvis,"Body")
	torso.material_override=wool.duplicate()
	head=attach(torso,"Face",Vector3(0,.55,-.027))
	if child:head.scale=Vector3.ONE*1.12
	for label in ["Hat","Brow","Lash"]:attach(head,label)
	eyes=attach(head,"Eyes")
	scarf_node=piece(torso,"Collar")
	for j in 2:
		var s=j*2-1
		var side=["L","R"][j]
		hip.append(attach(pelvis,side+"Hip",Vector3(.087*s,0,0)))
		leg.append(attach(hip[j],side+"Leg",Vector3(0,-.39,0)))
		boot.append(attach(leg[j],side+"Boot",Vector3(0,-.37,0)))
		upper.append(attach(torso,side+"Arm",Vector3(s*[.183,.215,.156,.166,.199,.157][slot],.466-[.043,.016,.034,.024,.053,.032][slot],0)))
		lower.append(attach(upper[j],side+"Sleeve",Vector3(0,-.281,0)))
		hands.append(attach(lower[j],side+"Hand",Vector3(0,-.243,0)))
	animate(0,0,"idle")

func gear(_pack:String,_scarf:bool,_repaired:bool=false)->void:
	pass

func animate(delta:float,speed:float,pose:String)->void:
	super.animate(delta,speed,pose)
	eyes.scale.y=1
	torso.rotation.x-=[.084,.055,.012,.023,.14,.018][slot]*(1.-blend)
	torso.rotation.z+=[.036,-.024,.012,.01,-.03,-.046][slot]*(1.-blend)
	if slot in [1,3]:
		# Keep the strap pose through the camera cut. Ease it out as they run.
		var hold=1.-.75*smoothstep(.03,.85,fast)
		upper[0].rotation.x=lerpf(upper[0].rotation.x,-.24,.79*hold)
		lower[0].rotation.x=lerpf(lower[0].rotation.x,2.38,.89*hold)
	if slot==2:
		lower[1].rotation.x+=.59*(1.-blend)
		upper[0].rotation.z-=.08
	if slot==4:
		lower[1].rotation.x+=1.65*(1.-blend)
		upper[1].rotation.x+=.28*(1.-blend)
	# Soften peak swing on the lifted side only. Preserve the planted foot.
	for j in 2:
		var lift=maxf(0.,-sin(step+PI*j))*fast
		var excess=maxf(0.,hip[j].rotation.x-.48)
		var easing=excess*lift*.45
		hip[j].rotation.x-=easing
		leg[j].rotation.x+=easing
	torso.material_override.set_shader_parameter("stride",Vector2(clampf(hip[0].rotation.x-torso.rotation.x,-1.2,1.55),clampf(hip[1].rotation.x-torso.rotation.x,-1.2,1.55)))
	if slot in [0,5]:
		# Lift the loaded forearm before the hips drop. The wrist keeps the bag upright.
		var fold=smoothstep(.16,.93,duck)
		upper[1].rotation=Vector3((.18 if slot==0 else -.06)+.13*blend*cos(step),0,(.34 if slot==0 else .26)+.16*fold)
		lower[1].rotation=Vector3(lerpf(.27 if slot==0 else .12,1.62 if slot==0 else 1.96,fold),0,-.14)
		hands[1].rotation=Vector3(-torso.rotation.x-upper[1].rotation.x-lower[1].rotation.x,0,.14-upper[1].rotation.z)
