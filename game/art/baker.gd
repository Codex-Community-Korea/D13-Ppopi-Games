extends Node3D
var upper=[]
var lower=[]
var hands=[]
var legs=[]
var torso
var head
var bread
var parts=[]
var apron
var t=0.0
var kind="baker"
var actor_scale=1.07
var clock:float:
	get:return t
var serving=true
var duck=0.
var reach=0.0
var step=0.0
func setup(_kind="baker"):
	var body=preload("res://art/baker.glb").instantiate()
	add_child(body)
	torso=body.find_child("Chest")
	head=body.find_child("Skull")
	bread=body.find_child("Supper")
	for i in 2:
		upper.append(body.find_child("Upper"+str(i)))
		lower.append(body.find_child("Lower"+str(i)))
		hands.append(body.find_child("Hand"+str(i)))
		legs.append(body.find_child("Leg"+str(i)))
	for n in ["LiveFace","LiveLash","LiveBrow","LiveEyes"]:
		var o=body.find_child(n)
		parts.append(o)
		var m=o.get_active_material(0).duplicate()
		if n=="LiveEyes":
			m.roughness=.28
			m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold=.48
		elif n=="LiveFace":
			m.albedo_color=Color("efcfb9")
			m.roughness=.63
		else:
			m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color=Color("44291c")
			m.cull_mode=BaseMaterial3D.CULL_DISABLED
		o.material_override=m
	var cloth=ShaderMaterial.new()
	cloth.shader=preload("res://art/baker.gdshader")
	apron=cloth.duplicate()
	for o in body.find_children("*","MeshInstance3D"):
		if o.name.get_slice("_",0).get_slice(".",0) in ["Bib","Skirt","Pocket","Sleeve","Roll","Shirt","Cap","Hatband","Band","Collar","Trouser","Strap","Binding"]:
			o.material_override=apron if o.name in ["Skirt","Pocket","Binding","Binding_001"] else cloth
	animate(0,0,"idle")
func animate(delta,speed,pose):
	t+=delta
	step+=delta*minf(speed*4.7,10.)
	reach=move_toward(reach,1. if pose=="reach" else 0.,delta*1.65)
	var w=smoothstep(0.,1.,reach)
	var swing=sin(step)*minf(speed*.21,.39)
	apron.set_shader_parameter("stride",swing)
	var target=1. if pose=="crouch" else 0.
	duck=lerpf(duck,target,1.-exp(-14.*delta) if delta>0 else 1.)
	torso.rotation.x=-1.09*duck
	torso.position.z=.153*duck
	for leg in legs:
		leg.position.y=.89-.165*duck
		leg.position.z=.153*duck
		leg.scale.y=1.-.165*duck
	torso.position.y=.91-.165*duck+.003*sin(2.5*t)+.043*swing*swing
	head.rotation.x=-.052+.27*duck-.126*w+.012*sin(2.5*t)
	head.rotation.y=-.1*w
	for i in 2:
		legs[i].rotation.x=.211*duck+swing*(1 if i else -1)
		upper[i].rotation=Vector3(lerpf(.13-swing,.87,w) if i else .09,0 if i else .02,.13-.17*w if i else -.2)
		lower[i].rotation.x=lerpf(.34, .89,w) if i else (1.52 if serving else .34)
		hands[i].basis=(upper[i].basis*lower[i].basis).inverse()
	hands[1].rotate_object_local(Vector3.RIGHT,-1.10*(1.-smoothstep(0.,.38,w)))
	bread.visible=serving and w>.36
	var amounts={"Concern":.48-.17*w,"Blink":maxf(0,1-abs(fmod(t,4.3)-2.8)*11),"Squint":.49,"Breath":.1+.05*sin(t*3),"Soft":.04+.56*w}
	for o in parts:
		for k in o.get_blend_shape_count():
			o.set_blend_shape_value(k,amounts.get(str(o.mesh.get_blend_shape_name(k)),0.))
