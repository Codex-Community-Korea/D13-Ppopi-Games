extends "res://day01/set.gd"

const PRINT = preload("res://day01/print.gd")
const PAPER = preload("res://day01/paper.gdshader")
const BRASS = "b48b47"
const ENAMEL = "252828"
var order: ShaderMaterial
var warm
var window_light
var dust := []

func build(notes):
	rng.seed=1747
	illuminate("536171","eed191","bba686",0.,"a1bec9",.26,"ffdda8",.41,V(-33,-55,0),2.6)
	light.shadow_bias = .075
	light.shadow_normal_bias = 1.2
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	warm = light_at(V(-.32,.33,.08),"ffc275",.07,.78)
	light_at(V(.28,.4,-.33),"cde9fb",.033,.8)
	for k in range(-7,8):
		b(0,-.024,k*.075,1.91,.048,.0746,tone("67402c",.18))
		for i in 55:
			b(randf2(-.46,.46),.00006,k*.075+randf2(-.036,.036),randf2(.02,.26),.00005,randf2(.00025,.0014),tone("63402b",.27),randf2(-.009,.009))
	var ink=V(-.159,.004,.042)
	for i in 5:
		b(ink.x+i*.00054,.00042+i*.00058,ink.z,.336,.00054,.43,tone("ae9b7c"),-.075+i*.005)
	_sheet(notes,ink,.336,.43,-.056,false)
	order = _sheet(notes,V(.142,.009,.031),.248,.317,.144,true)
	_window()
	_key()
	place_at(.334,0,.08,-.19)
	for k in 4:
		b(k*.002,.009+k*.016,0,.11,.015,.254,tone("38515a"),-.02*k)
	for k in 20:
		b(-.031,.066,-.118+.012*k,.0018,.0007,.007,"b78d5a")
	end()
	for i in 8:
		var x = .22+.077*cos(i*1.41)
		var z = .207+.024*sin(i*2.9)
		cyl(x,.0026,z,.015,.004,.015,tone("9b764a",.25))
		for s in [-1,1]:cyl(x+s*.0027,.0047,z,.002,.0005,.002,"422618")
	for i in 49:
		var p = V(randf2(-.39,.36),randf2(.027,.32),randf2(-.3,.08))
		var radius=randf2(.0004,.0017)
		dust.append([veil(p,Vector2.ONE*radius,"ffe5ba",.65,0),p])
	finish()

func _sheet(notes,at,w,d,yaw,is_order):
	var leaf = MeshInstance3D.new()
	var mesh = PlaneMesh.new()
	mesh.size = Vector2(w,d)
	mesh.subdivide_width = 50
	mesh.subdivide_depth = 46
	var material = ShaderMaterial.new()
	material.shader = PAPER
	material.set_shader_parameter("press",PRINT.make_texture(self,notes,is_order))
	material.set_shader_parameter("offset",1.8 if is_order else 3.)
	material.set_shader_parameter("curl",.74 if is_order else .35)
	mesh.material = material
	leaf.mesh = mesh
	leaf.position = at
	leaf.rotation.y = yaw
	add_child(leaf)
	return material

func _ring(x,y,z,rx,rz,thickness,col):
	var prev := Vector3(x+rx,y,z)
	for i in range(1,29):
		var a = TAU*i/28.
		var p = V(x+rx*cos(a),y,z+rz*sin(a))
		span(prev-.09*(p-prev),p+.09*(p-prev),thickness,col)
		prev=p

func _key():
	place_at(.139,.016,.135,.4)
	_ring(-.042,0,0,.014,.011,.0046,BRASS)
	span(V(-.031,0,0),V(.046,0,0),.006,BRASS)
	for x in [-.022,-.018,.023,.03,.036]:
		span(V(x-.0014,0,0),V(x+.0014,0,0),.009,"967039")
	for x in [.025,.035,.041]:
		b(x,0,.005,.0045,.005,.009 if x>.03 else .013,BRASS)
	end()

func _window():
	# Moving light through the old sash draws a line across the needle.
	b(0,.021,-.523,2.1,.084,.132,"493226")
	b(0,-.22,-.576,2.5,.57,.11,"62514b")
	for i in range(-4,5):
		b(i*.36,.43,-.56,.029,.87,.054,"3c2e28")
		b(i*.36+.014,.43,-.542,.009,.87,.031,"70503a")
	for y in [.034,.406,.776]:b(0,y,-.551,2.8,.038,.063,"443429")
	for i in range(-4,5):
		var h=.24+.082*sin(float(i)*4.9)
		b(i*.37,h*.5-.055,-1.24,.364,h,.29,"60535b")
		b(i*.37,h-.063,-1.24,.38,.12,.39,"493642",0,.37)
		for j in 4:
			if (i*3+j)%4!=2:lit(i*.37+j*.071-.104,h-.174,-1.091,.043,.065,.012,"e5ac73")
	for i in [-1.,0.,1.]:
		cyl(.27+.23*i,.174,-1.79,.065,.74+.22*i,.065,"724536")
	veil(V(-.106,.29,-.615),Vector2(.68,.68),"ffbd73",.54,0)
	window_light=light_at(V(-.052,.328,-.423),"ffb27d",.026,.63)
	horizon("22344a","524560","de9262","feae65",V(-.43,.12,-1),.41)

func frame(t,host):
	var pan = smoothstep(2.7,5.46,t)
	var drift = t/9.86
	var look = V(-.161+.299*pan, .011, -.074+.062*drift+.016*pan)
	var eye = look+V(.055-.18*drift,.37+.143*drift,.21+.07*drift)
	var reveal=smoothstep(5.96,10.55,t)
	var shift=t/9.86
	eye=eye.lerp(V(.261-.094*shift,.365-.086*shift,.426-.098*shift),reveal)
	look=look.lerp(V(.121+.019*shift,.014,.081+.037*shift),reveal)
	host.view(position+eye,position+look,37.4+3.6*drift-8.*reveal)
	host.cut_cam.rotate_object_local(Vector3.BACK,lerpf(-.07,-.012,pan))
	warm.light_energy=.045+.004*sin(7.*t)+.018*exp(-pow((t-6.7)*8.,2))-.039*reveal
	window_light.light_energy=.006+.036*reveal
	light.light_energy=.41-.26*reveal
	clouds.set_shader_parameter("sky_clock",t)
	order.set_shader_parameter("gust",.16+.39*(.5+.5*sin(5.*t))+.56*smoothstep(6.5,7.,t))
	for i in dust.size():
		dust[i][0].position = dust[i][1]+V(.025*sin(t*.7+i),.015*cos(t*.8-i*.25),0)
