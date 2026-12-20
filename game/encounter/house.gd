extends Node3D
## A small country house. The table and bedroom doorway share the entry sightline.
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const TIMBER := Color("664936")
const PITCH := Color("37291f")
const CHAR := Color("231f1c")
const STONE := Color("796a5b")
const PLASTER := Color("a3947c")
const CLOTH := Color("b8aa89")
const MOSS := Color("444e40")
const AQUA := Color("496461")
const RUST := Color("874634")
const OCHRE := Color("bd8755")
const MILK := Color("d3c4a6")
const IRON := Color("3d3931")
const METAL := Color("9b845c")
const MATTE := 0
const WOOD := 1
const GLOW := 2
const STEEL := 3
const GLASS := 4

var points := {
	"spawn":Vector3(0,0,4.8), "exit":Vector3(0,0,7.30),
	"table":Vector3(-0.72,0,-0.35), "father":Vector3(0.60,0,-2.65),
	"child":Vector3(1.80,0,-4.1), "stove":Vector3(3.85,0,-0.6),
	"photo":Vector3(-2.75,0,-3.28)
}
var yaw: float = 0.0
var _rng := RandomNumberGenerator.new()
var _mesh: Array[SurfaceTool] = []
var _used: Array[bool] = []
var _mats: Array[StandardMaterial3D] = []
var _body := StaticBody3D.new()
var _basis := Transform3D.IDENTITY
var _chair_door := Node3D.new()
var _food := Node3D.new()
var _flames: Array[Node3D] = []
var _hearth: OmniLight3D
var _lantern: OmniLight3D
var _bedlight: OmniLight3D
var _time := 0.0
var _awake := 0.0
var _show := false

func build(_place: String, _day: int, flags: Dictionary) -> void:
	_rng.seed = 1911
	add_child(_body)
	_body.collision_layer = 1
	_body.collision_mask = 0
	_materials()
	_begin()
	_shell()
	_floorboards()
	_window()
	_hearth_brick()
	_table()
	_mementos()
	_timepiece()
	_contact_shadows()
	_cupboard()
	_bedroom()
	_entry()
	_finish(self)
	_bed_door()
	_last_potato()
	_fire()
	if flags.get("house_revealed",false):
		reveal()

func reveal() -> void:
	_show = true

func take_potato() -> void:
	_food.visible = false

func _process(dt: float) -> void:
	if _hearth == null: return
	_time += dt
	if _show:
		_awake = move_toward(_awake,1.0,dt*0.95)
	var amount := smoothstep(0.0,1.0,_awake)
	_chair_door.rotation.y = 0.59 + amount*0.79
	_bedlight.light_energy = (0.30+1.17*amount) * (1.0 + 0.01*sin(_time*18))
	var flicker := sin(_time*5.9)*0.052 + sin(_time*11.0)*0.067 + sin(_time*17.1)*0.035
	_hearth.light_energy = 3.12 + 2.62*flicker
	_lantern.light_energy = 1.22 + flicker*0.35
	for idx in _flames.size():
		var f := _flames[idx]
		var t := fposmod(_time*(.58+.025*idx)+idx*.383,1.0)
		var drift := .345*sin(idx*3.31)+.058*sin(t*9.2+idx*3.72)
		f.position = Vector3(4.047+sin(idx*2.91)*.078,.38+t*.846,-.6+drift)
		f.scale = Vector3.ONE*(1.0-t)*1.24

func _r(lo: float, hi: float) -> float:
	return _rng.randf_range(lo,hi)

func _v(c: Color, a := 0.9, b := 1.07) -> Color:
	var t := _r(a,b)
	return Color(c.r*t,c.g*t,c.b*t)

func _materials() -> void:
	for k in 5:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb=true
		mat.roughness = .96
		if k == WOOD or k == MATTE:
			var noise := FastNoiseLite.new()
			noise.frequency = 0.146 if k == WOOD else 0.205
			noise.fractal_octaves = 4
			var tex := Image.create(128,128,false,Image.FORMAT_L8)
			for y in 128:
				for x in 128:
					var n := noise.get_noise_2d(x,y) if k == MATTE else noise.get_noise_2d(x+.85*sin(.084*y),y*.086)
					var value := clampf(0.913+n*(0.25 if k==MATTE else 0.47)+_r(-.037,.037),.48,1.0)
					tex.set_pixel(x,y,Color(value,value,value))
			tex.generate_mipmaps()
			mat.albedo_texture = ImageTexture.create_from_image(tex)
		elif k == GLOW or k == GLASS:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		elif k == STEEL:
			mat.roughness = 0.55
			mat.metallic = 0.33
		_mats.append(mat)

func _begin() -> void:
	_mesh.clear()
	_used.clear()
	for k in 5:
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		s.set_material(_mats[k])
		_mesh.append(s)
		_used.append(false)

func _finish(parent: Node3D) -> void:
	for k in 5:
		if not _used[k]:
			continue
		var m := MeshInstance3D.new()
		m.mesh = _mesh[k].commit()
		if k == GLOW or k == GLASS:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(m)
	_mesh.clear()
	_used.clear()

func _local(p := Vector3.ZERO, angle := 0.0) -> void:
	_basis = Transform3D(Basis(U,angle),p)

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,tint: Color,k: int) -> void:
	var mat := _mesh[k]
	_used[k] = true
	var normal := _basis.basis*((c-a).cross(b-a)).normalized()
	var u := a.distance_to(d)*2.53
	var v := a.distance_to(b)*1.74
	var pts := [a,b,c,d]
	var uv := [Vector2.ZERO,Vector2(0,v),Vector2(u,v),Vector2(u,0)]
	mat.set_color(tint)
	mat.set_normal(normal)
	for idx in [0,1,2,0,2,3]:
		mat.set_uv(uv[idx])
		mat.add_vertex(_basis*pts[idx])

func _box(p: Vector3,s: Vector3,c: Color,k := MATTE,rot := Vector3.ZERO) -> void:
	var a := Basis.from_euler(rot)
	var x := a.x*s.x*.5
	var y := a.y*s.y*.5
	var z := a.z*s.z*.5
	_quad(p-x-y+z,p-x+y+z,p+x+y+z,p+x-y+z,c,k)
	_quad(p+x-y-z,p+x+y-z,p-x+y-z,p-x-y-z,c,k)
	_quad(p+x-y+z,p+x+y+z,p+x+y-z,p+x-y-z,c,k)
	_quad(p-x-y-z,p-x+y-z,p-x+y+z,p-x-y+z,c,k)
	_quad(p-x+y+z,p-x+y-z,p+x+y-z,p+x+y+z,c,k)
	_quad(p-x-y-z,p-x-y+z,p+x-y+z,p+x-y-z,c,k)

func _solid(p: Vector3, s: Vector3, parent: Node3D = _body) -> void:
	var col := CollisionShape3D.new()
	var rect := BoxShape3D.new()
	rect.size = s
	col.shape = rect
	parent.add_child(col)
	col.transform = _basis * Transform3D(Basis.IDENTITY,p)

func _wall(p: Vector3, s: Vector3, c: Color, k := MATTE) -> void:
	_box(p,s,c,k)
	_solid(p,s)

func _rod(a: Vector3,b: Vector3,r1: float,r2: float,c: Color,k := MATTE,steps := 12,cap := true) -> void:
	var dir := (b-a).normalized()
	var v := dir.cross(X if absf(dir.x)<.85 else U).normalized()
	var w := dir.cross(v)
	for i in steps:
		var t := TAU*i/steps
		var q := TAU*(i+1)/steps
		var u0 := cos(t)*v+sin(t)*w
		var u1 := cos(q)*v+sin(q)*w
		_quad(a+u0*r1,b+u0*r2,b+u1*r2,a+u1*r1,c,k)
		if cap:
			_quad(b,b+u1*r2,b+u0*r2,b,c,k)
			_quad(a,a+u0*r1,a+u1*r1,a,c,k)

func _lamp(p: Vector3,color: Color,power: float,radius: float,shadow := false) -> OmniLight3D:
	var light := OmniLight3D.new()
	add_child(light)
	light.position = _basis*p
	light.light_energy = power
	light.light_color = color
	light.omni_range = radius
	light.omni_attenuation = 1.24
	light.shadow_enabled = shadow
	light.shadow_bias = 0.09
	return light

func _shell() -> void:
	_solid(U*(-.1),Vector3(9.8,.2,15.3))
	_box(U*(-.042),Vector3(9.8,.056,15.3),PITCH,WOOD)
	_wall(Vector3(0,3.19,0),Vector3(10,.18,15.5),PITCH,WOOD)
	# Entrance hall, living area, bedroom.
	for l in [
		[Vector3(-4.88,0,-.15),PI/2,7.45],
		[Vector3(4.88,0,-.15),-PI/2,7.45],
		[Vector3(-2.2,0,-3.83),0.0,5.4],
		[Vector3(3.58,0,-3.83),0.0,2.63],
		[Vector3(-3.35,0,3.55),PI,3.14],
		[Vector3(3.35,0,3.55),PI,3.14],
		[Vector3(-1.84,0,5.56),PI/2,4.16],
		[Vector3(1.84,0,5.56),-PI/2,4.16],
		[Vector3(0,0,7.59),PI,3.68],
		[Vector3(-.14,0,-5.5),PI/2,3.49],
		[Vector3(4.88,0,-5.5),-PI/2,3.49],
		[Vector3(2.37,0,-7.16),0.0,5.19],
	]:
		_local(l[0],l[1])
		_panel(l[2])
	_local()
	_wall(Vector3(1.38,2.82,-3.83),Vector3(1.81,.57,.2),PLASTER)
	for x in [.47,2.30]:
		_box(Vector3(x,1.31,-3.79),Vector3(.154,2.62,.29),PITCH,WOOD)
		_box(Vector3(x,1.31,-3.63),Vector3(.19,2.62,.044),TIMBER,WOOD)
	_box(Vector3(1.38,2.596,-3.77),Vector3(2.1,.158,.36),TIMBER,WOOD)
	for side: int in [-1,1]:
		_wall(Vector3(side*1.78,1.54,3.43),Vector3(.23,3.08,.23),TIMBER,WOOD)
	_box(Vector3(0,2.97,3.46),Vector3(4.2,.29,.28),PITCH,WOOD)
	for i in range(-2,3):
		_box(Vector3(i*1.82,2.99,-.14),Vector3(.172,.23,7.27),TIMBER,WOOD)
	for z in [-2.83,.82]:
		_box(Vector3(0,2.80,z),Vector3(9.75,.24,.24),PITCH,WOOD)
		for side: int in [-1,1]:
			_box(Vector3(side*4.33,2.44,z),Vector3(.133,1.18,.17),TIMBER,WOOD,-Z*.84*side)

func _panel(width: float) -> void:
	_wall(U*1.56,Vector3(width,3.14,.18),_v(PLASTER,.81,1.06))
	var boards := ceili(width/.216)
	var delta := width/boards
	for i in boards:
		var x := (i+.5)*delta-width*.5
		_box(Vector3(x,.443,.116),Vector3(delta-.004,.886,.048),_v(MOSS,.79,1.18),WOOD)
	_box(Vector3(0,.08,.155),Vector3(width,.15,.078),PITCH,WOOD)
	_box(Vector3(0,.905,.148),Vector3(width,.104,.101),TIMBER,WOOD)
	_box(Vector3(0,2.83,.113),Vector3(width,.146,.075),TIMBER,WOOD)
	# Plaster flakes gather near the joinery.
	for i in int(width*4.0):
		var center := Vector3(_r(-.43,.43)*width,_r(.98,2.54),.092)
		for j in 3:
			var p := center+Vector3(_r(-.10,.10),_r(-.035,.035),j*.001)
			_box(p,Vector3(_r(.03,.18),_r(.012,.085),.002),_v(STONE,1.04,1.28),MATTE,Z*_r(-.16,.16))

func _floorboards() -> void:
	for row in range(68):
		var x := -4.8
		var z := -7.15+row*.218
		while x <4.796:
			var length := minf(4.8-x,_r(1.1,3.8))
			var c := _v(TIMBER,.63,1.08)
			_box(Vector3(x+.5*length,-.049,z),Vector3(length-.003,.098,.215),c,WOOD)
			for i in 2:
				_box(Vector3(x+length*_r(.21,.77),.001,z+_r(-.079,.079)),Vector3(length*_r(.06,.22),.002,.008),_v(c,.61,.9),MATTE)
			x+=length
	_rug(Vector3(-.67,.006,-.21),Vector2(3.91,3.14),RUST)
	_rug(Vector3(0,.006,5.0),Vector2(1.43,3.36),MOSS)

func _rug(p: Vector3, size: Vector2, color: Color) -> void:
	_local(p)
	_box(Vector3.ZERO,Vector3(size.x,.008,size.y),color)
	for side: int in [-1,1]:
		for i in range(int(size.x*13)):
			_box(Vector3(i*.075-size.x*.48,.001,size.y*.5*side),Vector3(.023,.006,_r(.087,.22)),_v(CLOTH),MATTE,U*_r(-.14,.14))
		for i in 3:
			var edge := .078+i*.047
			var c := [CHAR,CLOTH,CHAR][i] as Color
			_box(Vector3(0,.006,(size.y*.5-edge)*side),Vector3(size.x-.08,.004,.020),c)
			_box(Vector3((size.x*.5-edge)*side,.007,0),Vector3(.021,.005,size.y-.091),c)
		for i in range(int(size.x/.24)-2):
			var pt := Vector3(i*.24-.5*size.x+.37,.005,side*(.5*size.y-.29))
			_box(pt,Vector3(.107,.004,.107),_v(CLOTH,.61,.85),MATTE,U*.785)
	for i in 5:
		var r := minf(size.x,size.y)*(.46-.084*i)
		_box(Vector3(0,.006+.001*i,0),Vector3(r,.002,r),_v(CLOTH,.48,.64) if i%2==0 else color,MATTE,U*.785)
	_local()

func _glass_view() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
float hash(vec2 v) {
	return fract(sin(dot(v,vec2(36.68,77.41)))*3983.142);
}
void fragment() {
	vec2 p = vec2(UV.x,1.0-UV.y);
	vec2 warp = floor(p*vec2(32.,36.));
	p.x+=.0018*hash(warp);
	vec3 col = mix(vec3(.345,.433,.541),vec3(.078,.133,.220),p.y);
	float moon = length((p-vec2(.679,.788))*vec2(1.83,1.));
	col += vec3(.38,.38,.32)*(1.-smoothstep(.067,.074,moon));
	col += vec3(.165,.19,.21)*(1.-smoothstep(0.,.294,moon));
	float horizon = .364+.063*sin(p.x*6.07)+.024*sin(p.x*23.);
	col = mix(col,vec3(.157,.233,.316),1.-smoothstep(horizon-.01,horizon+.01,p.y));
	float ridge = .256+.065*sin(p.x*10.08+2.);
	col = mix(col,vec3(.126,.184,.245),1.-smoothstep(ridge-.01,ridge+.01,p.y));
	float q = p.x * 14.;
	float treeh = .21 + .4*hash(vec2(floor(q),.2));
	float spruce = p.y / treeh;
	float edge = (1.-spruce)*.47-.09*fract(spruce*6.);
	if(abs(fract(q)-.5) < edge) col=vec3(.083,.129,.168);
	if (p.y < .164+.022*sin(q)) col=vec3(.083,.126,.154);
	float drop = hash(floor(p * vec2(218.,32.)));
	col += .028*(hash(floor(p*vec2(518.,294.)))-.42);
	col += .069*step(.96,drop) * (1.-smoothstep(.22,.5,abs(fract(p.y*32.)-.5)));
	col *= .74+.26*smoothstep(.007,.133,min(min(p.x,1.-p.x),min(p.y,1.-p.y)));
	ALBEDO = col;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var pane := MeshInstance3D.new()
	var rect := QuadMesh.new()
	rect.size=Vector2(2.75,1.52)
	rect.material=mat
	pane.mesh=rect
	pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)
	pane.transform = _basis*Transform3D(Basis.IDENTITY,Vector3(0,1.86,.106))
	for side: int in [-1,1]:
		_box(Vector3(.698*side,1.834,.122),Vector3(.037,1.518,.038),MOSS,WOOD)

func _timepiece() -> void:
	_local(Vector3(3.499,0,-3.699))
	_box(Vector3(0,1.733,.123),Vector3(.52,1.43,.209),PITCH,WOOD)
	_box(Vector3(0,1.412,.220),Vector3(.388,.593,.055),CHAR,WOOD)
	_box(Vector3(0,2.031,.2),Vector3(.739,.727,.159),TIMBER,WOOD)
	_box(Vector3(0,2.421,.2),Vector3(.833,.077,.246),PITCH,WOOD)
	_rod(Vector3(0,2.021,.285),Vector3(0,2.021,.323),.339,.334,METAL,STEEL,24)
	_rod(Vector3(0,2.021,.327),Vector3(0,2.021,.342),.292,.293,CLOTH,MATTE,24)
	for i in 12:
		var angle := TAU*float(i)/12.0
		var center := Vector3(0,2.021,.349)+Vector3(-sin(angle),cos(angle),0)*.253
		_box(center,Vector3(.021,.047,.009),PITCH,MATTE,Z*angle)
	_rod(Vector3(0,2.021,.357),Vector3(-.16,2.064,.357),.016,.009,CHAR)
	_rod(Vector3(0,2.021,.369),Vector3(.14,2.205,.369),.013,.006,CHAR)
	_rod(Vector3(0,2.021,.372),Vector3(0,2.021,.38),.022,.022,METAL,STEEL)
	_box(Vector3(.041,1.488,.272),Vector3(.015,.359,.027),METAL,STEEL,Z*.212)
	_rod(Vector3(.08,1.292,.27),Vector3(.08,1.292,.308),.089,.087,METAL,STEEL,16)
	_box(Vector3(0,1.048,.13),Vector3(.589,.092,.294),TIMBER,WOOD)
	_local()
	# Pencil marks on the bedroom post stop at the boy's height.
	for i in 7:
		_box(Vector3(2.293,.956+.069*i,-3.604),Vector3(_r(.045,.109),.011,.008),CLOTH,MATTE,Z*_r(-.109,.083))

func _contact_shadows() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
void fragment() {
	float d=length(UV-vec2(.5));
	ALBEDO=vec3(.013,.009,.01);
	ALPHA=.55*(1.-smoothstep(.082,.5,d));
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var quad := QuadMesh.new()
	quad.material = mat
	quad.size = Vector2(1.0,1.0)
	for item: Vector4 in [Vector4(-.72,-.35,3.28,2.26),Vector4(-2.21,-.21,.89,.793),Vector4(-1,-1.39,.906,.837),Vector4(.24,.75,.84,.85),Vector4(-2.71,-3.475,2.94,1.438),Vector4(3.14,1.114,.93,.92),Vector4(-3.26,3.041,2.59,1.52),Vector4(3.514,2.89,2.81,1.61)]:
		var floor_shade := MeshInstance3D.new()
		floor_shade.mesh = quad
		floor_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(floor_shade)
		floor_shade.position = Vector3(item.x,.023,item.y)
		floor_shade.rotation.x = -PI*.5
		floor_shade.scale = Vector3(item.z,item.w,1)

func _window() -> void:
	_local(Vector3(-4.79,0,-.65),PI*.5)
	_box(Vector3(0,1.867,.028),Vector3(2.93,1.689,.106),PITCH,WOOD)
	_glass_view()
	for i in 3:
		_box(Vector3((i-1)*1.403,1.84,.137),Vector3(.114,1.702,.13),MOSS,WOOD)
	_box(Vector3(0,1.87,.131),Vector3(2.90,.087,.126),TIMBER,WOOD)
	_box(Vector3(0,1.02,.175),Vector3(3.19,.144,.37),TIMBER,WOOD)
	_box(Vector3(-.8,1.81,.224),Vector3(1.61,.173,.079),TIMBER,WOOD,Z*.534)
	_box(Vector3(-.8,1.45,.226),Vector3(1.59,.217,.077),PITCH,WOOD,Z*.161)
	_rod(Vector3(-1.9,2.76,.36),Vector3(1.9,2.76,.36),.026,.026,IRON)
	for side: int in [-1,1]:
		for i in 7:
			var x := side*(1.09+.092*i)
			var ht := 1.85+_r(-.05,.05)
			var z := .37+.039*(i%2)
			_box(Vector3(x,2.74-ht*.5,z),Vector3(.107,ht,.037),_v(CLOTH,.67,.93),MATTE,U*(.49 if i%2 else -.49))
			_box(Vector3(x,2.82-ht,z+.027),Vector3(.094,.021,.012),RUST)
	_lamp(Vector3(0,1.9,.51),Color("99c4ff"),2.53,5.25)
	_local()
	var cold := SpotLight3D.new()
	add_child(cold)
	cold.position = Vector3(-4.23,2.32,-.64)
	cold.look_at(Vector3(-1,.04,.51))
	cold.light_color=Color("9ebeff")
	cold.light_energy=3.52
	cold.spot_angle=28
	cold.spot_range=6.3
	cold.shadow_enabled=true

func _hearth_brick() -> void:
	_local(Vector3(4.77,0,-.60),-PI*.5)
	_solid(Vector3(0,.92,.413),Vector3(2.28,1.875,.92))
	_box(Vector3(0,.71,.142),Vector3(2.15,1.41,.284),CHAR)
	_box(Vector3(0,.077,.592),Vector3(2.39,.154,1.312),STONE)
	_box(Vector3(0,2.175,.242),Vector3(1.87,1.76,.514),STONE)
	_box(Vector3(0,1.485,.458),Vector3(2.124,.44,.717),CHAR)
	for side: int in [-1,1]:
		_box(Vector3(.872*side,.727,.413),Vector3(.405,1.201,.746),CHAR)
	for row in 14:
		for side: int in [-1,1]:
			for i in 2 if row%2 else 1:
				var w := .217 if row%2 else .433
				var x := (.66+(i+.5)*w)*side
				_box(Vector3(x,.12+row*.117,.393),Vector3(w-.007,.107,.863+_r(-.04,.047)),_v(RUST,.52,.95))
	for row in 3:
		for i in 4:
			_box(Vector3(-.49+i*.327,1.36+.119*row,.43),Vector3(.313,.106,.809),_v(RUST,.52,.95))
	_box(Vector3(0,1.257,.47),Vector3(1.44,.127,.82),IRON,STEEL)
	_box(Vector3(0,1.806,.531),Vector3(2.39,.162,1.06),PITCH,WOOD)
	for x in [-.48,.45]:
		_box(Vector3(x,.25,.58),Vector3(.041,.24,.77),IRON,STEEL)
	for i in 9:
		_box(Vector3(-.55+.14*i,.292,.95),Vector3(.027,.295,.044),CHAR,STEEL)
	_box(Vector3(0,.353,.95),Vector3(1.20,.056,.063),CHAR,STEEL)
	for i in 45:
		var p := Vector3(_r(-.58,.58),.189,_r(.34,.93))
		_box(p,Vector3(.113,.074,.06),_v(Color("f55a17"),.59,1),GLOW,U*_r(-1,1))
	for i in 4:
		_rod(Vector3(-.56,.26+i*.061,.33+i*.103),Vector3(.51,.28+i*.034,.55+i*.01),.093,.075,_v(CHAR),WOOD,7)
	for i in 6:
		_rod(Vector3(-.64+i*.035,1.90,.621),Vector3(-.64+i*.035,1.97,.621),.043,.026,IRON)
	_box(Vector3(.523,1.933,.556),Vector3(.374,.104,.215),RUST,WOOD)
	_box(Vector3(.29,1.932,.822),Vector3(.27,.071,.157),TIMBER,WOOD)
	for side: int in [-1,1]:
		_rod(Vector3(1.47*side,.02,.82),Vector3(1.12*side,1.2,.42),.023,.019,IRON,STEEL)
	for i in 14:
		var q := Vector3(1.32+.184*(i%5),.10+.176*floorf(i/5.0),.175)
		var end := q+Z*_r(.52,.68)
		_rod(q,end,.093,.08,_v(TIMBER),WOOD,8)
		_rod(end,end+Z*.007,.069,.07,_v(OCHRE,.58,.85),MATTE,8)
	_solid(Vector3(1.74,.27,.49),Vector3(1,.54,.65))
	_hearth = _lamp(Vector3(0,.54,1.04),Color("ff9949"),3.12,4.9,true)
	_local()

func _fire() -> void:
	# A rising field breaks into tongues behind the grate. Two angled layers
	# preserve depth when the player walks across the front of the hearth.
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, fog_disabled;
uniform float phase;
float rand2(vec2 lattice) {
	vec3 q=fract(lattice.xyx*0.1031);
	q+=dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}
float band(vec2 p) {
	vec2 base=floor(p);
	vec2 k=smoothstep(vec2(0.),vec2(1.),fract(p));
	float a=mix(rand2(base),rand2(base+vec2(1.,0.)),k.x);
	float b=mix(rand2(base+vec2(0.,1.)),rand2(base+vec2(1.)),k.x);
	return mix(a,b,k.y);
}
void fragment() {
	float t=TIME*1.47+phase;
	float h=1.-UV.y;
	float x=UV.x+sin(h*11.-t*4.+UV.x*4.)*h*0.059;
	vec2 q=vec2(x*8.0,h*2.2-t*1.37);
	float curl=band(q)*.61+band(q*vec2(2.47,2.09)-vec2(0.,t*.36))*.27+band(q*4.6)*.12;
	float rim=abs(UV.x-.5)*2.;
	float heat=1.37-h*1.47-rim*rim*.54+curl*1.26-.87;
	heat*=smoothstep(.0,.061,h)*(1.-smoothstep(.85,1.,rim));
	heat*=1.-smoothstep(.81,1.,h);
	vec3 c=mix(vec3(.58,.094,.012),vec3(1.,.414,.048),smoothstep(.25,.53,heat));
	c=mix(c,vec3(1.,.825,.25),smoothstep(.48,.88,heat));
	c=mix(c,vec3(1.,.966,.762),smoothstep(.94,1.32,heat));
	ALBEDO=c;
	ALPHA=smoothstep(.10,.28,heat);
}
"""
	for idx in 2:
		var mat := ShaderMaterial.new()
		mat.shader=shader
		mat.set_shader_parameter("phase",float(idx)*3.21)
		var mesh := QuadMesh.new()
		mesh.size=Vector2(1.34,.98) if idx==0 else Vector2(.91,.70)
		mesh.material=mat
		var fire := MeshInstance3D.new()
		fire.mesh=mesh
		fire.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fire)
		fire.rotation.y=-PI*.5+(.185 if idx else -.141)
		fire.position=Vector3(4.174,.704,-.60) if idx==0 else Vector3(3.99,.558,-.575)
	for i in 13:
		var spark := Node3D.new()
		add_child(spark)
		_flames.append(spark)
		_begin()
		_box(Vector3.ZERO,Vector3(.009,.018,.01),Color("ffbf56"),GLOW)
		_finish(spark)

func _stool(p: Vector3, angle: float, backrest: bool) -> void:
	_local(p,angle)
	for x in [-1,1]:
		for z in [-1,1]:
			_box(Vector3(.178*x,.214,.178*z),Vector3(.056,.423,.056),TIMBER,WOOD)
		if backrest:
			_box(Vector3(x*.178,.69,.174),Vector3(.063,.579,.066),TIMBER,WOOD)
		_box(Vector3(x*.178,.151,0),Vector3(.039,.041,.36),PITCH,WOOD)
	_box(Vector3(0,.435,0),Vector3(.489,.068,.443),TIMBER,WOOD)
	if backrest:
		_box(Vector3(0,.867,.184),Vector3(.458,.148,.055),PITCH,WOOD)
	_solid(Vector3(0,.238,0),Vector3(.491,.475,.44))
	_local()

func _bowl(p: Vector3,c: Color) -> void:
	_rod(p,p+U*.078,.078,.161,c,MATTE,16,false)
	_rod(p+U*.078,p+U*.09,.163,.159,MILK,MATTE,16,false)
	_rod(p+U*.089,p+U*.014,.15,.080,STONE,MATTE,16,false)
	_rod(p+U*.014,p+U*.017,.082,.083,CLOTH,MATTE,16)
	_rod(p+U*.094,p+U*.09,.159,.149,c,MATTE,16,false)

func _tin(p: Vector3,c: Color) -> void:
	_rod(p,p+.144*U,.069,.074,c)
	_rod(p+.141*U,p+.15*U,.078,.076,IRON)
	_rod(p+.151*U,p+.154*U,.063,.064,CHAR)
	_box(p+Vector3(.096,.117,0),Vector3(.066,.014,.025),IRON)
	_box(p+Vector3(.116,.073,0),Vector3(.017,.109,.026),IRON)
	_box(p+Vector3(.095,.029,0),Vector3(.051,.014,.021),IRON)

func _oil(p: Vector3) -> void:
	_rod(p,p+U*.04,.119,.118,IRON,STEEL)
	_rod(p+U*.04,p+U*.116,.113,.051,METAL,STEEL)
	_rod(p+U*.116,p+U*.245,.063,.083,Color("ffbb59"),GLOW)
	_rod(p+U*.245,p+U*.326,.081,.055,Color("ffde91"),GLOW)
	_rod(p+U*.326,p+U*.38,.091,.032,IRON,STEEL)
	for side: int in [-1,1]:
		var q := p+X*side*.084
		_rod(q+U*.07,q+U*.32,.011,.011,IRON)
		_rod(q+U*.32,p+U*.36,.011,.011,IRON)

func _table() -> void:
	var p: Vector3 = points.table
	_local(p)
	for x in [-1,1]:
		for z in [-1,1]:
			_box(Vector3(x*.921,.395,.501*z),Vector3(.097,.79,.097),TIMBER,WOOD)
		_box(Vector3(0,.713,x*.497),Vector3(2.03,.11,.049),PITCH,WOOD)
	for i in 6:
		_box(Vector3(0,.797,-.535+i*.214),Vector3(2.242,.068,.209),_v(TIMBER,1.0,1.23),WOOD)
	_solid(U*.42,Vector3(2.242,.84,1.29))
	_box(Vector3(.096,.843,0),Vector3(.708,.019,1.307),CLOTH)
	_box(Vector3(.096,.733,.652),Vector3(.708,.227,.017),CLOTH)
	for side: int in [-1,1]:
		for i in 2:
			_box(Vector3(.096+(.321-i*.041)*side,.855,0),Vector3(.015,.005,1.293),RUST)
			_box(Vector3(.096+(.321-i*.041)*side,.731,.662),Vector3(.015,.224,.004),RUST)
	_bowl(Vector3(.11,.86,.22),AQUA)
	_bowl(Vector3(.69,.836,-.23),RUST)
	_tin(Vector3(.785,.836,.305),CLOTH)
	_tin(Vector3(-.65,.837,-.226),MOSS)
	for i in 14:
		var q := Vector3(_r(.48,.87),.842,_r(-.06,.24))
		_box(q,Vector3(.016,.012,.013),_v(OCHRE))
	_rod(Vector3(-.763,.851,.203),Vector3(-.423,.85,.243),.018,.013,METAL,STEEL,7)
	_rod(Vector3(-.779,.85,.201),Vector3(-.779,.857,.201),.046,.051,METAL,STEEL,10)
	_box(Vector3(-.476,.853,.403),Vector3(.263,.039,.161),RUST,WOOD,U*.227)
	for i in 4:
		_box(Vector3(-.48,.875,.377+.018*i),Vector3(.128,.002,.006),CLOTH,MATTE,U*.227)
	_oil(Vector3(-.839,.839,-.143))
	_lantern = _lamp(Vector3(-.727,1.20,-.046), Color("ffcb7e"),1.22,3.77)
	_local()
	_stool(p+Vector3(-1.47,0,.14),-1.37,true)
	_stool(p+Vector3(-.28,0,-1.04),3.29,true)
	_stool(p+Vector3(.96,0,1.10),0.26,false)

func _last_potato() -> void:
	add_child(_food)
	_food.position = points.table+Vector3(.111,.88,.22)
	_begin()
	_rod(-X*.095+U*.071,-X*.04+U*.07,.035,.084,OCHRE,MATTE,9)
	_rod(-X*.04+U*.07,X*.073+U*.08,.084,.068,_v(OCHRE),MATTE,9)
	_rod(X*.073+U*.08,X*.119+U*.081,.068,.022,OCHRE,MATTE,9)
	for i in 9:
		var q := Vector3(_r(-.048,.063),.148,_r(-.028,.031))
		_box(q,Vector3(.009,.004,.009),TIMBER)
	_finish(_food)

func _mementos() -> void:
	_local(Vector3(-2.71,0,-3.69))
	_wall(Vector3(0,.439,.267),Vector3(2.02,.879,.586),PITCH,WOOD)
	_box(Vector3(0,.914,.283),Vector3(2.12,.071,.632),TIMBER,WOOD)
	for i in 3:
		for x in [-1,1]:
			var q := Vector3(.479*x,.228+i*.251,.57)
			_box(q,Vector3(.914,.223,.066),_v(TIMBER),WOOD)
			_rod(q+Z*.039,q+Z*.114,.025,.039,METAL,STEEL)
	# Faded portrait in a chipped frame, two silhouettes of unequal height.
	_box(Vector3(0,1.326,.43),Vector3(.612,.735,.077),PITCH,WOOD)
	_box(Vector3(0,1.326,.478),Vector3(.539,.671,.027),OCHRE,STEEL)
	_box(Vector3(0,1.326,.496),Vector3(.515,.637,.017),MILK)
	_box(Vector3(0,1.326,.511),Vector3(.447,.546,.017),STONE)
	# A faded studio portrait, two figures whose coat lapels overlap.
	_box(Vector3(0,1.194,.525),Vector3(.438,.267,.001),_v(STONE,.71,.83))
	for i in 2:
		var child := i == 1
		var q := Vector3(-.082 if not child else .085,1.441 if not child else 1.323,.532+.024*i)
		var w := .068 if not child else .05
		var coat := PITCH if not child else MOSS
		var base := Vector3(q.x,1.069,q.z)
		var left := q-X*w*1.31-U*w*1.00
		var right := q+X*w*1.31-U*w*1.00
		_quad(base-X*w*1.73,left,right,base+X*w*1.73,coat,MATTE)
		_quad(left,q-.45*w*X-.5*w*U,q+.45*w*X-.5*w*U,right,coat,MATTE)
		_quad(q-X*w*.64-.90*w*U+Z*.002,q+X*w*.64-.90*w*U+Z*.002,q-U*w*1.84+Z*.002,q-U*w*1.84+Z*.002,PLASTER,MATTE)
		_rod(q,q+.004*Z,w,w,PITCH,MATTE,12)
		_rod(q+Z*.004-U*.008,q+Z*.008-U*.012,w*.86,w*.79,CLOTH,MATTE,11)
		for side: int in [-1,1]:
			var eye:=q+Z*.009+X*side*w*.333
			_box(eye-U*.008,Vector3(w*.211,w*.13,.003),CHAR)
			_box(eye+U*.006,Vector3(w*.378,w*.063,.003),PITCH)
			var lapel := q+X*w*.715*side-U*w*1.53+Z*.005
			_box(lapel,Vector3(w*.352,w*1.29,.003),STONE,MATTE,-Z*.524*side)
		_box(q-U*w*.614+Z*.011,Vector3(w*.45,.006,.002),RUST)
		if not child:
			_box(q+U*w*.47+Z*.012,Vector3(w*2.09,.014,.003),PITCH,MATTE,Z*.028)
			_box(q+U*w*.85+Z*.010,Vector3(w*1.82,.053,.003),MOSS,MATTE,Z*.077)
			_box(q-U*w*.503+Z*.012,Vector3(w*.756,.012,.003),PITCH)
		else:
			_box(q+U*w*.599+Z*.009,Vector3(w*1.625,.029,.003),PITCH,MATTE,Z*.11)
		for button in 3:
			_box(q-U*w*(2.14+button*.69)+Z*.004,Vector3(.011,.011,.004),OCHRE)
	for i in 3:
		_box(Vector3(-.54,1.003+i*.058,.32),Vector3(.331,.057,.235),MOSS if i%2 else RUST,WOOD,U*_r(-.14,.14))
	for i in 3:
		var h := [.151,.124,.212][i] as float
		var q := Vector3(.48+i*.132,.96,.331+_r(-.051,.051))
		_rod(q,q+U*h,.036,.031,CLOTH)
		_rod(q+U*h,q+U*(h+.044),.008,.006,CHAR)
	_lamp(Vector3(-.011,1.642,.93),Color("ffc984"),.58,1.83)
	_local()

func _cupboard() -> void:
	_local(Vector3(-3.34,0,3.392),PI)
	_solid(Vector3(0,1,.283),Vector3(1.82,2.053,.59))
	_box(Vector3(0,1.04,.074),Vector3(1.831,2.04,.09),PITCH,WOOD)
	for side: int in [-1,1]:
		_box(Vector3(.856*side,1.02,.277),Vector3(.102,2.03,.547),TIMBER,WOOD)
	for j in 4:
		_box(Vector3(0,.297+j*.53,.322),Vector3(1.832,.064,.56),TIMBER,WOOD)
	for i in 5:
		_bowl(Vector3(-.521,.874+i*.058,.321),AQUA)
		_bowl(Vector3(.3,1.403+i*.045,.346),RUST)
	for i in 3:
		_tin(Vector3(-.65+i*.264,1.412,.399),CLOTH)
		_tin(Vector3(.142+i*.235,.87,.319),RUST)
	_box(Vector3(0,.48,.353),Vector3(1.32,.26,.46),MOSS,WOOD)
	_local()
	# A chair was moved from the table to the hearth.
	_stool(Vector3(3.14,0,1.114),-.7,true)
	_local(Vector3(3.47,0,3.38),PI)
	_wall(Vector3(0,.43,.409),Vector3(2.19,.864,.822),TIMBER,WOOD)
	for i in 4:
		_box(Vector3(-.86+i*.562,.421,.847),Vector3(.51,.78,.054),_v(MOSS),WOOD)
		_box(Vector3(-.86+i*.562,.681,.892),Vector3(.14,.026,.041),METAL,STEEL)
	_rod(Vector3(-.405,.881,.36),Vector3(-.405,1.128,.36),.201,.289,IRON,STEEL)
	_rod(Vector3(-.405,1.13,.36),Vector3(-.405,1.156,.36),.252,.249,CHAR)
	for i in 4:
		_rod(Vector3(.175+i*.142,.875,.244),Vector3(.175+i*.142,1.22,.244),.063,.058,AQUA)
		_rod(Vector3(.175+i*.142,1.22,.244),Vector3(.175+i*.142,1.33,.244),.031,.027,TIMBER)
	_local()

func _bedroom() -> void:
	_local(Vector3(1.51,0,-6.29))
	_solid(Vector3.ZERO+U*.284,Vector3(2.47,.568,1.286))
	_box(U*.213,Vector3(2.47,.381,1.23),PITCH,WOOD)
	_box(U*.478,Vector3(2.393,.158,1.197),CLOTH)
	_box(Vector3(.979,.599,0),Vector3(.351,.144,.826),MILK,MATTE,U*.087)
	for i in 8:
		_box(Vector3(-1.08+i*.215,.557,.051),Vector3(.237,.064,.988),_v(RUST))
		_box(Vector3(-1.08+i*.215,.421,.621),Vector3(.225,.337+.07*(i%2),.067),_v(RUST))
	for side: int in [-1,1]:
		_box(Vector3(side*1.20,.388,0),Vector3(.142,.763,1.272),TIMBER,WOOD)
	_local()
	_local(Vector3(3.48,0,-6.28))
	_wall(U*.384,Vector3(.837,.76,.87),TIMBER,WOOD)
	_oil(Vector3(.17,.768,.22))
	_bedlight = _lamp(Vector3(.174,1.177,.362),Color("ffbc64"),.29,4.1,true)
	_local()
	# A makeshift toy train left halfway out from under the blanket.
	for i in 3:
		_local(Vector3(2.15+i*.28,0,-5.31+i*.086),-.33)
		_box(U*.143,Vector3(.251,.122,.179),[OCHRE,RUST,MOSS][i],WOOD)
		for x in [-1,1]:
			for side: int in [-1,1]:
				var p:=Vector3(x*.075,.057,.073*side)
				_rod(p,p+Z*.042*side,.056,.055,PITCH,WOOD,9)
	_local()

func _bed_door() -> void:
	add_child(_chair_door)
	_chair_door.position=Vector3(.51,0,-3.839)
	_chair_door.rotation.y=.59
	_begin()
	for i in 8:
		_box(Vector3(.102+i*.208,1.264,0),Vector3(.206,2.456,.081),_v(AQUA,.65,.88),WOOD)
	for side: int in [-1,1]:
		for y in [.263,1.233,2.217]:
			_box(Vector3(.816,y,.045*side),Vector3(1.638,.13,.036),MOSS,WOOD)
		_rod(Vector3(1.493,1.209,0),Vector3(1.493,1.209,.145*side),.024,.045,METAL,STEEL)
	_finish(_chair_door)
	var slab := AnimatableBody3D.new()
	_chair_door.add_child(slab)
	slab.sync_to_physics = false
	_solid(Vector3(.838,1.23,0),Vector3(1.66,2.46,.099),slab)

func _entry() -> void:
	_local(Vector3(0,0,7.49), PI)
	for i in 7:
		_box(Vector3((i-3)*.21,1.196,.056),Vector3(.201,2.392,.082),_v(PITCH),WOOD)
	for side: int in [-1,1]:
		_box(Vector3(.783*side,1.26,.115),Vector3(.114,2.51,.179),TIMBER,WOOD)
	for y in [.233,2.201]:
		_box(Vector3(0,y,.109),Vector3(1.46,.131,.047),TIMBER,WOOD)
	_box(Vector3(0,2.478,.14),Vector3(1.698,.141,.173),TIMBER,WOOD)
	_box(Vector3(0,2.665,.016),Vector3(1.35,.176,.07),Color("667c99"),GLASS)
	_rod(Vector3(.582,1.09,.104),Vector3(.582,1.09,.205),.042,.069,METAL,STEEL)
	_lamp(Vector3(-.058,2.53,.396),Color("91b8ee"),1.86,4.532)
	_local(Vector3(1.75,0,5.272),-PI*.5)
	_wall(Vector3(0,.22,.282),Vector3(2.04,.433,.574),PITCH,WOOD)
	_box(Vector3(0,1.851,.124),Vector3(2.21,.115,.121),TIMBER,WOOD)
	for i in 5:
		var p := Vector3(-.811+i*.401,1.86,.175)
		_rod(p,p+Vector3(0,.042,.116),.019,.021,METAL)
		if i in [1,3]:
			for j in 6:
				_box(p+Vector3((j-2.5)*.049,-.52,.06+.023*(j%2)),Vector3(.062,1.072+_r(-.042,.042),.047),_v(MOSS if i==1 else RUST),MATTE)
	for i in 2:
		var p := Vector3(-.756+i*.233,.47,.241)
		_box(p,Vector3(.169,.12,.341),TIMBER,WOOD)
		_box(p+Vector3(0,.12,-.071),Vector3(.162,.174,.147),TIMBER)
	_local()
