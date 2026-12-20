extends "res://day01/set.gd"

const IRON = "41454a"
const RAIL = "746957"
const SPEED = 10.4
var engine

func build(_notes):
	rng.seed=4482
	illuminate("79888a","ecd5ad","b5b0a7",.0042,"abbdd3",.48,"ffd49a",.86,V(-16,-138,0),66.)
	atmosphere.fog_light_energy=.65
	horizon("384b64","7a8c9d","eec89a","ffd596",V(-.34,.135,-1),.62)
	_steelwork()
	_range(-145.,31.,20.,"9e9189",.038)
	_range(-106.,19.,13.,"827d82",.055)
	_range(-73.,9.,7.,"566476",.082)
	_range(-49.,1.,5.,"374653",.104)
	for i in 240:
		var x=randf2(-117,114)
		var z=randf2(-66,-35)
		var h=randf2(4,13)
		pine(x,-10.2+sin(x*.144)*3.35,z,h,"283d44")
	for i in 19:
		veil(V(randf2(-50,52),randf2(-4,5),randf2(-48,-22)),Vector2(randf2(28.,55.),randf2(5.,13.)),"ffe7c8",.32,4)
	for side in [-1.,1.]:
		for j in 16:pine(side*randf2(33,51),-14.,randf2(6,16),randf2(8,15),"273739")
	for k in 22:
		var x=randf2(-35,52)
		pine(x,-16.,randf2(14,23),randf2(5,12.4),"243137")
	b(0,-17,0,410,.22,250,"526b72")
	engine = preload("res://day01/locomotive.gd").new()
	add_child(engine)
	engine.build()
	finish()

func _range(z: float, base: float, amp: float, tint: String, frequency: float):
	# Disjoint ridgelines keep parallax readable behind the boiler.
	var start = -210.
	var last := Vector3.ZERO
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var palette = Color(tint)
	for i in 93:
		var x = start + i*4.65
		var y = base+amp*(.58*sin(x*frequency+base)+.34*sin(x*frequency*2.42)+randf2(-.14,.14))
		var top=V(x,y,z+randf2(-4,4))
		if i>0:
			var a=V(last.x,-24,z+16)
			var btm=V(x,-24,z+16)
			for p in [last,top,a,a,top,btm]:
				st.set_color(palette.lerp(Color("f3dbb8"),.09 if p.y>0 else 0.))
				st.set_normal(Vector3.FORWARD)
				st.add_vertex(p)
		last=top
	var mesh := MeshInstance3D.new()
	mesh.mesh=st.commit()
	var stone := StandardMaterial3D.new()
	stone.vertex_color_use_as_albedo=true
	stone.vertex_color_is_srgb=true
	stone.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	stone.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh.material_override=stone
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)

func _steelwork():
	for s in [-1.,1.]:
		b(0,-.101,.83*s,188,.201,.151,RAIL)
		b(0,-.56,1.63*s,188,.47,.33,IRON)
		b(0,-.338,1.63*s,188,.14,.54,RAIL)
		b(0,-4.77,1.63*s,188,.39,.33,IRON)
		b(0,.56,1.91*s,188,.051,.051,IRON)
		b(0,.21,1.91*s,188,.032,.031,IRON)
		for i in range(-22,23):
			var x=i*4.35
			b(x,-2.62,1.63*s,.236,4.47,.25,IRON)
			b(x,.09,1.91*s,.094,1.05,.093,IRON)
			b(x+2.17,.09,1.91*s,.062,1.05,.067,IRON)
			for direction in [-1.,1.]:
				beam(V(x,-2.62+direction*2.,1.63*s),V(x+4.35,-2.62-direction*2.,1.63*s),.194,.17,IRON)
			b(x,-.79,1.71*s,.65,.64,.17,"55514a")
	for i in range(-117,118):b(i*.795,-.28,0,.22,.137,3.54,"423b33")
	for i in range(-4,5):
		var x=i*21.75
		b(x,-5.23,0,3.25,1.,5.18,"696860")
		b(x,-13.01,0,2.72,14.8,4.39,tone("524e46"))
		b(x,-6.35,0,2.98,.32,4.7,"897d6a")

func frame(t,host):
	clouds.set_shader_parameter("sky_clock",t)
	var u = clampf(t/6.6,0.,1.)
	var run = SPEED*t
	engine.position.x=-35.+run
	engine.travel(t,SPEED)
	var x=engine.position.x
	var eye=V(x+24.-14.*u,2.46+3.75*u,24.5+9.5*u)
	var center=V(x+7.73-u*16.5,1.66+1.42*u,0.)
	host.view(position+eye,position+center,28.9+6.*u)
