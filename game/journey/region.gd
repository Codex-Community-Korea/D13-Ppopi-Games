extends Node3D
## From the roll book to the railway. Geometry, materials and animation are built locally.
## All interaction points have y = 0. The controller owns actors, prompts and narrative.

var yaw: float = 0.0
var points: Dictionary = {}
var _batches: Dictionary = {}
var _shapes: Dictionary = {}
var _materials: Dictionary = {}
var _daylight: bool = false
var _dynamic: Node3D
var _collision: StaticBody3D
var _rng := RandomNumberGenerator.new()
var _wheel: Node3D
var _marker: Node3D
var _sash: Node3D
var _landscape: Array[Node3D] = []
var _opening: Tween
var _signal_arm: Node3D
var _ice: ShaderMaterial
var _tuning: Tween
var _clearing: Tween
var _viewing := false
var _frequency := false

const CLAY = 0x86715a
const CHARCOAL = 0x292828
const WALNUT = 0x61493a
const WOOD = 0x8b694c
const OLD = 0x817464
const BRASS = 0xb18c52
const TEAL = 0x405758
const LINEN = 0xd9cdb0
const STEEL = 0x464b4b
const COAL = 0x25292c
const GREEN = 0x495744
const OCHRE = 0xca9c56
const PALE = 0xebdbb5
const CARMINE = 0x873f32
const LAMP = 0xffcd85

func build(place: String, _day: int, flags: Dictionary) -> void:
	_rng.seed = 44611
	_daylight = place == "grave" or place == "station"
	_collision = StaticBody3D.new()
	_collision.name = "Boundaries"
	_collision.collision_layer = 1
	add_child(_collision)
	match place:
		"school":
			points = {"spawn":Vector3(0,0,6),"clerk":Vector3(1,0,-1),"ring":Vector3(-8,0,-6),"exit":Vector3(0,0,9)}
			_school(_day==6)
			_school_lived_in()
			_motes(Vector3(-5,2.04,0),Vector3(7,1.64,8),94,false)
		"grave":
			points = {"spawn":Vector3(-2,0,10),"gate":Vector3(0,0,6),"tree":Vector3(-.95,0,3),"grave":Vector3(-.95,0,-8.9),"man":Vector3(2.4,0,2),"truck":Vector3(9,0,8.5)}
			if _day==6:points.grave=preload("res://core/day06.gd").POST
			_graveyard(_day==6)
			_grit(_day==6)
			_motes(Vector3(-2.42,4.73,2.43),Vector3(2.36,1,2.41),26,true)
			if flags.get("marker",false) or flags.get("map",false):
				if _day==6:_marker.visible=true
				else:place_marker()
		"station":
			points = {"spawn":Vector3(0,0,42),"mill":Vector3(0,0,38),"wheel":Vector3(-4,0,32),"pump":Vector3(8,0,6),"platform":Vector3(1,0,-8),"train":Vector3(4,0,-14)}
			_station()
			_station_wear()
			if _day==6:_evening_window()
		"train":
			points = {"spawn":Vector3(0,0,7),"seat":Vector3(-1.5,0,-1),"window":Vector3(-1.6,0,-2.3),"photo":Vector3(1.5,0,-5),"door":Vector3(0,0,-9.8),"woman":Vector3(.6,0,2),"radio":Vector3(1.5,0,-7.37),"frost":Vector3(-1.68,0,4.44)}
			_carriage()
			_radio_and_frost()
			_motes(Vector3(0,1.93,0),Vector3(1.94,1.19,9),56,false)
	_flush()

func _process(delta: float) -> void:
	if _wheel:
		_wheel.rotate_x(delta * .26)
	if _viewing:
		return
	for strip in _landscape:
		strip.position.z += 7.7 * delta
		if strip.position.z >= 48.0:
			strip.position.z -= 96.0

func _part(id: String, where: Vector3) -> Node3D:
	var part := Node3D.new()
	part.name = id
	add_child(part)
	part.position = where
	_dynamic = part
	return part

func _flush() -> void:
	for key in _batches:
		var group: Array = _batches[key]
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_colors = true
		m.mesh = _shape(key.get_slice("/",0))
		m.instance_count = group.size()/2
		for i in range(m.instance_count):
			m.set_instance_transform(i,group[2*i])
			m.set_instance_color(i,group[2*i+1])
		var item := MultiMeshInstance3D.new()
		item.multimesh = m
		var kind: String = key.get_slice("/",1)
		item.material_override = _surface("stone" if kind=="grit" else kind)
		if kind in ["light","shadow","ink","grit"]:
			item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if _dynamic:
			_dynamic.add_child(item)
		else:
			add_child(item)
	_batches.clear()
	_dynamic = null

func _surface(kind: String) -> Material:
	if _materials.has(kind):
		return _materials[kind]
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb=true
	mat.roughness = .88
	if kind == "light" or kind == "ink":
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif kind == "shadow":
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif kind == "steel":
		mat.metallic = .26
		mat.roughness = .52
	if kind == "soil":
		var img := Image.create(256,256,false,Image.FORMAT_RGBA8)
		var noise := FastNoiseLite.new()
		noise.seed = 4103
		noise.frequency = .052
		var flecks := RandomNumberGenerator.new()
		flecks.seed = 501
		for y in 256:
			for x in 256:
				var value := noise.get_noise_2d(x,y)
				var g := clampf(.82+value*.4+flecks.randf_range(-.12,.12),.45,1.0)
				img.set_pixel(x,y,Color(g,g,g*.95))
		img.generate_mipmaps()
		mat.albedo_texture = ImageTexture.create_from_image(img)
		mat.uv1_scale = Vector3(11,11,11)
	if kind in ["wood","wall","cloth","shadow","stone"]:
		var img := Image.create(128,128,false,Image.FORMAT_RGBA8)
		var noise := RandomNumberGenerator.new()
		noise.seed = 1850
		for y in 128:
			var row := noise.randf()
			for x in 128:
				var g := .9 + noise.randf() * .10
				var a := 1.0
				match kind:
					"wood":
						var grain := y*.9 + sin(x*.049 + y*.13)*2.4 + sin(x*.15+y*.14)*.33
						g -= row*.07 + pow(abs(sin(grain)),10.0)*.19
					"cloth":
						g -= .05 * (x%2 + y%2)
					"wall":
						g -= absf(sin(y*.094+x*.032)*sin(x*.21)*.105)
					"shadow":
						var d := Vector2(x-63.5,y-63.5).length()/64.0
						a = .63 * pow(maxf(1.0 - d*d,0.0),2.1)
					"stone":
						g -= absf(cos(.07*y+.18*x+row)*.14)
				img.set_pixel(x,y,Color(g,g,g,a))
		img.generate_mipmaps()
		mat.albedo_texture = ImageTexture.create_from_image(img)
	_materials[kind] = mat
	return mat

func _shape(id: String) -> Mesh:
	if _shapes.has(id):
		return _shapes[id]
	var mesh: Mesh
	match id:
		"boughs":
			mesh = _boughs()
		"box":
			mesh = BoxMesh.new()
		"ball","pebble":
			var ball := SphereMesh.new()
			ball.radius = .5
			ball.height = 1.0
			ball.radial_segments = 10 if id == "ball" else 6
			ball.rings = 5 if id == "ball" else 3
			mesh = ball
		"disk":
			var plane := PlaneMesh.new()
			plane.size = Vector2.ONE
			mesh = plane
		"tire":
			var hoop := TorusMesh.new()
			hoop.inner_radius = .376
			hoop.outer_radius = .5
			hoop.ring_segments = 6
			hoop.rings = 18
			mesh = hoop
		_:
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.0 if id == "tip" else (.31 if id == "taper" else .5)
			cyl.bottom_radius = .5
			cyl.height = 1.0
			cyl.radial_segments = 6 if id in ["tip","taper"] else 12
			cyl.rings = 0
			mesh = cyl
	_shapes[id] = mesh
	return mesh

func _item(kind: String, pos: Vector3, size: Vector3, rgb: int, surf: String, rot := Vector3.ZERO) -> void:
	if kind=="pebble" and surf=="stone" and size.y<.05:
		surf = "grit"
	var key := kind + "/" + surf
	if not _batches.has(key):
		_batches[key] = []
	var b := Basis.from_euler(rot) * Basis.from_scale(size)
	_batches[key].append(Transform3D(b,pos))
	var tint := Color.hex((rgb << 8)+255)
	if _daylight and surf not in ["light","ink","shadow"]:
		tint = tint.darkened(.373)
	_batches[key].append(tint)

func _box(pos: Vector3, size: Vector3, rgb: int, surf := "wood", rot := Vector3.ZERO) -> void:
	_item("box",pos,size,rgb,surf,rot)

func _block(pos: Vector3, size: Vector3, rgb: int, surf := "wood") -> void:
	_box(pos,size,rgb,surf)
	_solid(pos,size)

func _solid(pos: Vector3, size: Vector3) -> void:
	var obstacle := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	obstacle.shape = shape
	_collision.add_child(obstacle)
	obstacle.position = pos

func _rim(x0: float, x1: float, z0: float, z1: float) -> void:
	for x in [x0,x1]:
		_solid(Vector3(x,1.5,(z0+z1)*.5),Vector3(.2,4,z1-z0+.2))
	for z in [z0,z1]:
		_solid(Vector3((x0+x1)*.5,1.5,z),Vector3(x1-x0,4,.2))

func _shadow(pos: Vector3, w: float, d: float) -> void:
	_item("disk",pos + Vector3.UP*.017,Vector3(w,1,d),0x161214,"shadow")

func _stem(a: Vector3, b: Vector3, width: float, rgb: int, kind := "tube", surf := "steel") -> void:
	var axis := b-a
	var r := Quaternion(Vector3.UP,axis.normalized())
	_item(kind,(a+b)*.5,Vector3(width,axis.length(),width),rgb,surf,r.get_euler())

func _rand(min_v: float,max_v: float) -> float:
	return _rng.randf_range(min_v,max_v)

func _tone(rgb: int, low:=.72, high:=1.1) -> int:
	var shade := Color.hex((rgb<<8)+255) * _rand(low,high)
	return (shade.to_rgba32()>>8)&0xffffff

func _light(p: Vector3, c: int, power: float, reach: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.light_color = Color.hex((c<<8)+255)
	lamp.light_energy = power
	lamp.omni_range = reach
	lamp.omni_attenuation = 1.5
	add_child(lamp)
	lamp.position = p

func _sign(p: Vector3, words: String, size: float, color: int, angle:=0.0) -> void:
	var label := Label3D.new()
	label.text = words
	label.font_size = 40
	label.pixel_size = size/40.0
	label.modulate = Color.hex((color<<8)+255)
	label.outline_size = 0
	label.double_sided = false
	add_child(label)
	label.position = p
	label.rotation.y = angle


func _lantern(p: Vector3, energy: float) -> void:
	for y in [.035,.29]:
		_item("tube",p+Vector3(0,y,0),Vector3(.21,.06,.21),STEEL,"steel")
	_item("taper",p+Vector3(0,.34,0),Vector3(.19,.11,.19),BRASS,"steel")
	_item("ball",p+Vector3(0,.17,0),Vector3(.16,.24,.16),LAMP,"light")
	for x in [-.09,.09]:
		_box(p+Vector3(x,.17,0),Vector3(.015,.24,.022),CHARCOAL,"steel")
	_item("tire",p+Vector3(0,.4,0),Vector3(.1,.1,.1),BRASS,"steel",Vector3(PI/2,0,0))
	_light(p+Vector3(0,.33,.06),0xffbe78,energy,4.7)

func _planks(x:float,z:float,w:float,d:float) -> void:
	_block(Vector3(x,-.11,z),Vector3(w,.2,d),CHARCOAL)
	var n := ceili(w/.22)
	var breadth := w/n
	for i in n:
		var a := -d/2
		var length := _rand(1.8,4.3)
		while a < d/2:
			length = minf(d/2-a,length)
			_box(Vector3(x-w/2+(i+.5)*breadth,-.032,z+a+length*.5),Vector3(length-.005,.064,breadth-.005),_tone(WOOD,.65,.99),"wood",Vector3(0,PI/2,0))
			a += length
			length = 3.4

func _table(p:Vector3) -> void:
	_shadow(p,2.8,1.6)
	_box(p+Vector3(0,.765,0),Vector3(1.4,.07,.74),WOOD)
	_box(p+Vector3(0,.63,0),Vector3(1.28,.22,.64),WALNUT)
	for x in [-.58,.58]:
		for z in [-.26,.26]:
			_box(p+Vector3(x,.36,z),Vector3(.08,.72,.08),WALNUT)
	_solid(p+Vector3(0,.4,0),Vector3(1.36,.8,.72))

func _pinned_notes(p:Vector3) -> void:
	_box(p,Vector3(2.2,1.3,.1),WOOD)
	_box(p+Vector3(0,0,.06),Vector3(2.1,1.2,.04),TEAL,"cloth")
	for i in 19:
		var offset := p+Vector3(_rand(-.86,.86),_rand(-.39,.39),.09+i*.004)
		var color := _tone(LINEN,.69,1.05)
		_box(offset,Vector3(.26,.31,.004),color,"cloth",Vector3(0,0,_rand(-.35,.35)))
		for j in 4:
			_box(offset+Vector3(-.015,.06-j*.037,.0025),Vector3(_rand(.08,.16),.006,.001),WALNUT)
		_item("ball",offset+Vector3(0,.12,.005),Vector3(.022,.022,.022),CARMINE,"steel")

func _school(day_six:bool) -> void:
	_planks(-5,1,15,18)
	_block(Vector3(-5,4,1),Vector3(15,.21,18),0x706a60,"wall")
	for z in [-8,10]:
		_block(Vector3(-5,2,z),Vector3(15,4,.28),0xb9ac93,"wall")
		_box(Vector3(-5,.59,z),Vector3(15,1.18,.37),0x516965,"wall")
		_box(Vector3(-5,1.2,z),Vector3(15,.08,.39),WALNUT)
	for x in [-12.5,2.5]:
		var direction := -signf(x)
		_block(Vector3(x,2,1),Vector3(.24,4,18),0xb9ac93,"wall")
		_box(Vector3(x,.51,1),Vector3(.29,1.02,18),0x516965,"wall")
		_box(Vector3(x,1,1),Vector3(.38,.08,18),WALNUT)
		for z in [-6,-2,2,6]:
			var p := Vector3(x+direction*.16,2.21,z)
			_box(p,Vector3(.1,2.24,2.42),WALNUT)
			for j in 3:
				for k in 3:
					_box(p+Vector3(direction*.057,.705*(j-1),.762*(k-1)),Vector3(.02,.642,.696),_tone(0x6689a0,.71,1.0),"light")
			_box(p+Vector3(direction*.08,-1.11,0),Vector3(.32,.1,2.62),OLD)
			for k in [-1,1]:
				_box(p+Vector3(direction*.09,k*.36,k*.63),Vector3(.05,.13,1.01),OLD,"wood",Vector3(.3,0,0))
			if z != 6 or x>0:
				_light(p+Vector3(direction*.56,0,0),0x9dbfea,1.35,5.5)
	for z in range(-8,11,3):
		_box(Vector3(-5,3.79,z),Vector3(15,.21,.22),WALNUT)
	for span in [Vector2(-8,-5.55),Vector2(-2,10)]:
		var p := Vector3(-2.4,2,span.x+span.y)*Vector3(1,1,.5)
		var length:float = span.y-span.x
		_block(p,Vector3(.22,4,length),0xaca792,"wall")
		_box(p+Vector3(0,-1.42,0),Vector3(.32,1.16,length),0x516965,"wall")
		_box(p+Vector3(0,-.8,0),Vector3(.38,.08,length),WALNUT)
		_box(p+Vector3(0,-1.93,0),Vector3(.39,.14,length),WALNUT)
	_block(Vector3(-2.4,3.5,-3.775),Vector3(.2,1,3.55),0xaca792,"wall")
	for z in [-5.55,-2]:
		_box(Vector3(-2.4,1.5,z),Vector3(.41,3,.16),WALNUT)
	_box(Vector3(-2.4,2.97,-3.775),Vector3(.41,.15,3.7),WALNUT)
	_box(Vector3(-2.23,2.28,-1.63),Vector3(.05,.42,.52),TEAL)
	_sign(Vector3(-2.19,2.28,-1.63),"2B",.22,PALE,PI/2)
	for x in [-.53,.53]:
		_box(Vector3(x,1.39,9.8),Vector3(1.04,2.78,.18),WALNUT)
		_box(Vector3(x,1.95,9.68),Vector3(.85,1.4,.06),0x83a1ab,"light")
		for y in [1.6,2.1]:
			_box(Vector3(x,y,9.63),Vector3(.88,.05,.06),WALNUT)
		_box(Vector3(x*.27,1,9.63),Vector3(.12,.18,.04),BRASS,"steel")
	_light(Vector3(0,2,8.9),0xffd2a2,1.6,5)
	_table(Vector3(1.22,0,.04))
	_table(Vector3(1.22,0,.8))
	_lantern(Vector3(.76,.8,.22),1.95)
	_box(Vector3(1.35,.827,.42),Vector3(.57,.05,.44),CARMINE)
	for side in [-1,1]:
		_box(Vector3(1.35+.131*side,.869,.42),Vector3(.253,.035,.396),LINEN,"cloth")
		for k in 9:
			_box(Vector3(1.35+.131*side,.89,.29+k*.029),Vector3(.19,.001,.003),OLD)
	_stem(Vector3(.7,.82,.78),Vector3(.87,.82,.82),.015,BRASS)
	_pinned_notes(Vector3(.45,1.72,-7.76))
	_light(Vector3(-.4,2.1,-4.52),0xaad0ef,.8,6.0)
	# Empty classroom. Its desks have been stacked against the far wall.
	_block(Vector3(-7.55,2,4.2),Vector3(10,4,.2),0x978c78,"wall")
	for row in [1.65,2.85]:
		for i in 5:
			_table(Vector3(-11.3+i*1.87,0,row))
	_box(Vector3(-7.46,2.04,-7.74),Vector3(6.4,1.86,.13),WALNUT)
	_box(Vector3(-7.46,2.04,-7.66),Vector3(6.24,1.7,.05),0x283f39,"wall")
	_box(Vector3(-7.46,1.1,-7.62),Vector3(6.43,.09,.31),OLD)
	_sign(Vector3(-9.55,2.58,-7.62),"11   /   14",.23,0x8f9b83)
	_sign(Vector3(-7.03,2.05,-7.62),"6 × 8  =  48\n7 × 8  =  56",.22,0xb7b6a0)
	for j in 17:
		_box(Vector3(_rand(-10.4,-4.5),_rand(1.3,2.7),-7.626),Vector3(_rand(.02,.45),.005,.004),0x586158,"wall",Vector3(0,0,_rand(-.15,.15)))
	for x in [-11,-9.5,-8,-6.48,-4.98]:
		if day_six and x==-8:
			_shadow(Vector3(-8,0,-5.98),1.92,3.4)
			_solid(Vector3(-8,0.16,-5.98),Vector3(0.82,0.32,2.12))
			_bier(Vector3(-8,0,-5.98))
		else:_covered(x)
	_lantern(Vector3(-7.31,.015,-5.18),1.6)
	if not day_six:
		_box(Vector3(-7.64,.097,-4.89),Vector3(.24,.02,.16),LINEN,"cloth",Vector3(.1,.15,0))
		_item("tire",Vector3(-7.64,.119,-4.89),Vector3(.046,.046,.046),0xf0bf61,"steel")
	_light(Vector3(-8,2.95,-3.1),0xa5b6cc,1.42,7.3)
	for i in 72:
		var p := Vector3(_rand(-11,-2.6),.014,_rand(-4,3))
		_box(p,Vector3(_rand(.07,.21),.005,_rand(.085,.23)),_tone(LINEN,.48,.83),"cloth",Vector3(0,_rand(-1,1),0))

func _covered(x: float) -> void:
	var p := Vector3(x,0,-5.98)
	var color := _tone(0xbfb7a8,.87,1.02)
	_shadow(p,1.92,3.4)
	_solid(p+Vector3(0,.16,0),Vector3(.82,.32,2.12))
	_box(p+Vector3(0,.067,0),Vector3(.89,.085,2.24),WALNUT)
	_box(p+Vector3(0,.123,0),Vector3(.84,.09,2.14),color,"cloth")
	_shroud(x,_rand(.81,1.04),color,_rand(-4.6,4.6))
	_box(p+Vector3(0,.326,.813),Vector3(.15,.01,.1),_tone(LINEN),"cloth")

# The same covered board is seen at the bedside, on the way out, and by the grave.
func _bier(p:Vector3) -> Node3D:
	_flush()
	var board:=_part("AnnaBier",p)
	_box(Vector3(0,.067,0),Vector3(.89,.085,2.24),WALNUT)
	_box(Vector3(0,.123,0),Vector3(.84,.09,2.14),0xb7ae9e,"cloth")
	_box(Vector3(0,.326,.813),Vector3(.15,.01,.1),LINEN,"cloth")
	for side in [-1,1]:
		for end in [-1,1]:
			var root:=Vector3(side*.31,.067,end*1.01)
			var joint:=Vector3(side*.31,.295,end*1.21)
			_stem(root,joint,.055,WALNUT)
			_stem(joint,Vector3(side*.31,.295,end*1.58),.055,WOOD)
	_flush()
	_shroud(0,0.94,0xb7ae9e,1.2,board)
	return board

func _pine(p:Vector3,h:float) -> void:
	_stem(p,p+Vector3.UP*h*.84,h*.047,WALNUT,"taper","wood")
	var base_color := _tone(0x425448,.68,1.2)
	for j in 4:
		var r := (.46-.065*j)*h
		_item("boughs",p+Vector3(0,h*(.36+j*.16),0),Vector3(r,h*(.4-j*.018),r),_tone(base_color, .82,1.26),"wall",Vector3(0,j+.4,0))

func _bare_tree(p:Vector3,h:float) -> void:
	_shadow(p,h*.87,h*.77)
	var top := p+Vector3(-.053,h*.47,-.065)
	_stem(p,top,h*.106,0x4b4036,"taper","wood")
	for i in 9:
		var a := _rand(0,TAU)
		_stem(p+Vector3(0,.43,0),p+Vector3(cos(a)*1.21,.03,sin(a)*1.21),h*.032,0x484033,"taper","wood")
	for i in 11:
		var origin := p.lerp(top,_rand(.62,1))
		var angle := TAU*i/10.0+.23
		var limb := Vector3(cos(angle),0,sin(angle))
		var joint := origin + limb*h*_rand(.05,.19)+Vector3.UP*h*_rand(.15,.28)
		_stem(origin,joint,h*.037,0x4a3f37,"taper","wood")
		for j in 3:
			var dir := limb.rotated(Vector3.UP,j*.86-.86)
			var tip := joint + dir*h*_rand(.09,.23)+Vector3.UP*h*_rand(.05,.26)
			_stem(joint,tip,h*.019,0x584637,"taper","wood")
			for k in 3:
				var end := tip+Vector3(_rand(-.11,.11),_rand(.04,.15),_rand(-.11,.11))*h
				_stem(tip,end,h*.008,0x493f36,"taper","wood")
				if _rng.randf()<.51:
					for l in 3:
						var leaf := end + Vector3(_rand(-.03,.03),_rand(-.02,.02),_rand(-.03,.03))*h
						_item("pebble",leaf,Vector3(.1,.053,.09)*h,_tone(0xbb8543),"wall",Vector3(0,j,-.24))

func _drift(p:Vector3,amount:int,wide:float) -> void:
	for j in amount:
		var point := p + Vector3(_rand(-wide,wide),_rand(.01,.045),_rand(-wide,wide))
		var sz := _rand(.064,.148)
		_item("pebble",point,Vector3(sz,.013,sz*.67),_tone(0xb18143),"wall",Vector3(0,_rand(-3,3),.09))

func _scrub(p:Vector3) -> void:
	for i in 6:
		var alt := _rand(.09,.35)
		var delta := Vector3(_rand(-.18,.18),alt*.4,_rand(-.18,.18))
		_item("tip",p+delta,Vector3(.064,alt,.046),_tone(0x8c8259),"cloth",Vector3(_rand(-.64,.64),i,_rand(-.5,.5)))

func _horizon(span:float) -> void:
	for i in 24:
		var a := TAU*i/24.0
		var p := Vector3(cos(a)*span*2,-5,sin(a)*span*2)
		var h := _rand(16,39)
		_item("pebble",p,Vector3(32,h,34),_tone(0x647070),"wall",Vector3(.2,a,.09))
	for i in 73:
		var a := TAU*i/73.0
		var p := Vector3(cos(a),0,sin(a))*_rand(span,span+7)
		_pine(p,_rand(4.1,13))

func _road(p:Vector3,width:float,depth:float,rgb:int) -> void:
	_box(p+Vector3(0,-.014,0),Vector3(width,.04,depth),rgb,"stone")
	for i in ceili(width*depth*.85):
		var at := p+Vector3(_rand(-width*.5,width*.5),.01,_rand(-depth*.5,depth*.5))
		_item("pebble",at,Vector3(_rand(.04,.2),.041,_rand(.06,.36)),_tone(rgb,.62,1.34),"stone")
	for side in [-1,1]:
		for i in ceili(depth*3):
			var at := p+Vector3(width*.5*side,.009,_rand(-depth*.5,depth*.5))
			_item("pebble",at,Vector3(_rand(.15,.88),.019,_rand(.3,.84)),_tone(rgb,.8,1),"stone")
			if i%3==0:
				_scrub(at+Vector3(.21*side,0,0))

func _wall(p:Vector3,w:float,rotation:=0.0) -> void:
	var basis_local := Basis(Vector3.UP,rotation)
	var broad := Vector3(w,1.36,.4)
	_box(p+Vector3(0,.68,0),broad,0x817569,"stone",Vector3(0,rotation,0))
	_solid(p+Vector3(0,.8,0),Vector3(.4,1.6,w) if rotation != 0.0 else Vector3(w,1.6,.4))
	var n := ceili(w/.8)
	for i in n:
		var dx := -w/2+(i+.5)*w/n
		_box(p+basis_local*Vector3(dx,1.37,0),Vector3(w/n-.02,.14,.51),_tone(0x877e72),"stone",Vector3(0,rotation,0))
		for row in 5:
			var off := (-.23 if row%2 else 0.0)
			_box(p+basis_local*Vector3(dx+off,.15+row*.26,0),Vector3(w/n-.014,.246,.427),_tone(0x887869,.78,1.17),"stone",Vector3(0,rotation,0))
		if i%6==0:
			_box(p+basis_local*Vector3(dx,.78,0),Vector3(.55,1.56,.59),_tone(OLD),"stone",Vector3(0,rotation,0))
			_box(p+basis_local*Vector3(dx,1.6,0),Vector3(.67,.14,.71),_tone(OLD),"stone",Vector3(0,rotation,0))

func _headstone(p:Vector3,clean:bool) -> void:
	var tint := 0xac865e if clean else _tone(0xae8860)
	_box(p+Vector3(0,.56,0),Vector3(.11,1.26,.09),tint)
	_box(p+Vector3(0,.94,.033),Vector3(.72,.258,.072),tint)
	for side in [-1,1]:
		_item("ball",p+Vector3(side*.301,.95,.074),Vector3(.018,.018,.014),STEEL,"steel")
	if not clean:
		for j in 8:
			_box(p+Vector3(-.2+j*.053,.952,.07),Vector3(.042,_rand(.021,.06),.003),0x4e453b,"steel")

func place_marker() -> void:
	if not _marker:
		return
	_marker.visible = true
	_marker.position.y = .22
	var t := create_tween()
	t.tween_property(_marker,"position:y",0.0,.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func _graveyard(day_six:bool) -> void:
	if day_six:preload("res://core/day06_funeral.gd").ground(self,points.grave)
	else:_block(Vector3(0,-.11,0),Vector3(68,.22,68),0x736d53,"soil")
	_rim(-12.4,12.4,-13.6,13.8)
	_horizon(22)
	_road(Vector3(-.55,0,-2.93),2.59,16.42,0x877360)
	for x in [-12.5,12.5]:
		if day_six and x>0:
			_wall(Vector3(x,0,-2.85),22.3,PI/2)
			_box(Vector3(19.2,-.007,10.75),Vector3(14,.023,4.75),0x867158,"stone")
		else:_wall(Vector3(x,0,0),28,PI/2)
	for z in [-13.7,14.12]:
		_wall(Vector3(0,0,z),25)
	for x in [-7.25,7.25]:
		_wall(Vector3(x,0,6),10.5)
	for x in [-2,2]:
		_block(Vector3(x,1.19,6),Vector3(.6,2.38,.65),0x837764,"stone")
		_box(Vector3(x,2.37,6),Vector3(.79,.21,.8),0xada390,"stone")
		_box(Vector3(x,2.55,6),Vector3(.59,.16,.6),0x928678,"stone")
		for y in [.24,1.78]:
			_box(Vector3(x,y,5),Vector3(.07,.076,1.92),STEEL,"steel")
		for i in 10:
			_box(Vector3(x,1,5.63-i*.17),Vector3(.04,1.82,.04),COAL,"steel")
			_item("tip",Vector3(x,1.97,5.63-i*.17),Vector3(.097,.18,.097),COAL,"steel")
		_solid(Vector3(x,1,4.98),Vector3(.12,2,2))
	for i in 4:
		for j in 11:
			if j==5 and i>(1 if day_six else 0):
				continue
			var hero := (i==1 and j==3) if day_six else (i==0 and j==5)
			var p := Vector3(-.95+(j-5)*2.04,0,-8.9+i*3.71)
			if day_six:
				p.z += 0.49
				if hero:p=points.grave
			if not hero:
				p += Vector3(_rand(-.14,.14),0,_rand(-.17,.17))
			if hero and day_six:
				_flush()
				_part("AnnaEarth",Vector3.ZERO)
			_shadow(p+Vector3(0,0,-.9),2.25,3.5)
			_item("pebble",p+Vector3(0,.03,-.99),Vector3(1.18,.54,2.32),_tone(0x69503d),"stone")
			for l in 12:
				var d := Vector3(_rand(-.41,.41),_rand(.12,.21),_rand(-1.7,-.31))
				_item("pebble",p+d,Vector3(.32,.217,.43),_tone(0x735640),"stone",Vector3(.06,l,-.03))
			_solid(p+Vector3(0,.3,-.97),Vector3(1.04,.63,2.22))
			if hero and day_six:
				_flush()
			if not hero:
				_headstone(p,false)
			if j%2==0:
				_scrub(p+Vector3(.6,0,-1.2))
	var trunk_z := preload("res://core/day06.gd").TREE.z if day_six else 2.95
	_bare_tree(Vector3(-2.53,0,trunk_z),8.9)
	_solid(Vector3(-2.53,1.5,trunk_z),Vector3(.84,3,.84))
	_drift(Vector3(-2.5,0,trunk_z),305,3.3)
	_bare_tree(Vector3(8.5,0,-2.92),5.4)
	_solid(Vector3(8.5,1,-2.92),Vector3(.45,2,.45))
	_drift(Vector3(8,0,-2.92),148,2.7)
	for i in 68:
		var x := _rand(-11.6,11.6)
		_scrub(Vector3(x,0,_rand(-13.1,-11.71)))
		_scrub(Vector3(_rand(11.1,12),0,x))
	for i in 38:
		var pos := Vector3(_rand(-12,12),0,_rand(-7,5))
		_drift(pos,6,.48)
	# Spade, barrow, field tools.
	_barrel(Vector3(-3.27,0,7.84))
	if day_six:
		_flush()
		_solid(Vector3(8.68,1.14,10.75),Vector3(5.78,2.37,2.28))
		_part("SchoolTruck",Vector3(8.68,0,10.75))
		_truck(Vector3.ZERO,true)
		_flush()
	else:
		_sacks(Vector3(5.36,0,8.35))
		_truck(Vector3(8.68,0,10.75))
	_house(Vector3(-8.3,0,11.61),7.3,4.62,6.24,true)
	_solid(Vector3(-8.3,3.1,11.61),Vector3(7.3,6.2,4.62))
	_drift(Vector3(-4.39,0,8.2),123,2.1)
	_flush()
	_marker = _part("AnnasName",points.grave)
	_headstone(Vector3.ZERO,true)
	_marker.visible = false
	var label := Label3D.new()
	label.text = "안나 바우어"
	label.font_size = 40
	label.pixel_size = .00212
	label.visibility_range_end = 3.2
	label.outline_size = 0
	label.modulate = Color.hex(0x36231aff)
	_marker.add_child(label)
	label.position = Vector3(0,.95,.078)
	_flush()


func _barrel(p:Vector3) -> void:
	_shadow(p,1.32,1.35)
	_item("tube",p+Vector3(0,.45,0),Vector3(.64,.9,.64),_tone(WOOD),"wood")
	for y in [.1,.66,.85]:
		_item("tube",p+Vector3(0,y,0),Vector3(.661,.067,.661),STEEL,"steel")
	_solid(p+Vector3(0,.45,0),Vector3(.56,.9,.56))

func _sacks(p:Vector3) -> void:
	_shadow(p,2.75,2)
	for y in 2:
		for i in range(3-y):
			var a := p+Vector3(.57*(i-1)+y*.28,y*.29+.185,0)
			_item("ball",a,Vector3(.72,.42,1.03),_tone(0xcab394),"cloth",Vector3(_rand(-.18,.18),.1*i-.18,.09))
			_item("tip",a+Vector3(0,.01,.53),Vector3(.17,.21,.17),0x9c8965,"cloth",Vector3(-PI/2,0,0))
			_box(a+Vector3(.01,.18,.02),Vector3(.42,.021,.076),CARMINE,"cloth")
	_solid(p+Vector3(0,.31,0),Vector3(1.6,.62,.89))

func _truck(p:Vector3,loading:=false) -> void:
	_shadow(p,8,3.8)
	if not loading:_solid(p+Vector3(0,1.14,0),Vector3(5.78,2.37,2.28))
	_box(p+Vector3(0,.76,0),Vector3(5.55,.32,1.74),0x242928,"steel")
	_box(p+Vector3(0,1.03,0),Vector3(5.8,.32,2.08),0x535944,"steel")
	if not loading:
		_box(p+Vector3(1.21,1.35,0),Vector3(1.67,.85,2.09),GREEN,"steel")
		_box(p+Vector3(1.21,2.09,0),Vector3(1.56,.8,1.97),0x253b3d,"steel")
	_box(p+Vector3(1.21,2.82 if loading else 2.53,0),Vector3(1.76,.147,2.15),0x696849,"steel")
	_box(p+Vector3(2.4,1.29,0),Vector3(1.2,.69,1.6),0x545944,"steel")
	_box(p+Vector3(3,.69,0),Vector3(.17,.16,2.31),STEEL,"steel")
	for z in range(-5,6):
		_box(p+Vector3(3.01,1.27,z*.089),Vector3(.065,.62,.043),0x262924,"steel")
	for side in [-1,1]:
		for x in [.47,1.95]:
			_box(p+Vector3(x,2.14 if loading else 2,side),Vector3(.138,1.28 if loading else 1.,.11),0x58634a,"steel")
		if not loading:
			_box(p+Vector3(.9,1.48,side*1.072),Vector3(.21,.044,.041),CHARCOAL,"steel")
			_box(p+Vector3(1.21,1.82,side*1.24),Vector3(1.42,.093,.38),OLD,"steel",Vector3(0,0,.18))
		for x in [-1.95,2.03]:
			var at := p+Vector3(x,.55,side*1.01)
			_item("tire",at,Vector3(1.16,1.73,1.16),COAL,"steel",Vector3(PI/2,0,0))
			_item("tube",at,Vector3(.86,.37,.86),CHARCOAL,"steel",Vector3(PI/2,0,0))
			_item("tube",at+Vector3(0,0,side*.2),Vector3(.56,.07,.56),GREEN,"steel",Vector3(PI/2,0,0))
			_box(at+Vector3(0,.64,0),Vector3(1.56,.115,.53),0x555948,"steel")
		for i in 5:
			if loading and side == -1:
				_box(p+Vector3(-2.12,1.27+i*.179,-1.037),Vector3(1.51,.16,.09),_tone(0x847049))
			else:
				_box(p+Vector3(-1.26,1.27+i*.179,side*1.037),Vector3(3.23,.16,.09),_tone(0x847049))
		for x in [-2.74,-1.4,.22]:
			_box(p+Vector3(x,1.59,side*1.1),Vector3(.092,1.1,.075),STEEL,"steel")
		_item("tube",p+Vector3(2.99,1.35,.68*side),Vector3(.234,.14,.234),PALE,"light",Vector3(0,0,PI/2))
	for x in [-2.83,.26]:
		for i in 5:
			_box(p+Vector3(x,1.27+i*.179,0),Vector3(.088,.16,2.04),_tone(WOOD))
	for j in 10:
		var depth := _rand(-.42,.42)
		if loading and j%4>=2:depth=.34
		_item("ball",p+Vector3(-2.37+(j%4)*.72,1.38+.21*(j/4),depth),Vector3(.77,.48,1.2),_tone(0xbfa687),"cloth")

func _house(p:Vector3,w:float,d:float,h:float,school:=false) -> void:
	var color := 0xac9b87 if school else 0x9e8a70
	_box(p+Vector3.UP*h/2,Vector3(w,h,d),color,"wall")
	_box(p+Vector3(0,.36,0),Vector3(w+.08,.72,d+.1),0x6e695f,"stone")
	var pitch := .39
	for side in [-1,1]:
		_box(p+Vector3(0,h+d*.103,side*d*.25),Vector3(w+.87,.24,(d*.5+.49)/cos(pitch)),0x5c493c,"wood",Vector3(pitch*side,0,0))
		for i in 5:
			var drop := d*(i+.1)/10
			_box(p+Vector3(0,h+d*.21-drop*.41+.1,side*drop),Vector3(w+.9,.056,.052),0x744f38)
		var n := floori(w/1.64)
		for j in n:
			var x := w*(j+.5)/n - w*.5
			for level in maxi(floori(h/2.75),1):
				var at := p+Vector3(x,1.73+level*2.62,side*(d*.5+.041))
				if j==n/2 and level==0:
					_box(at+Vector3(0,-.53,0),Vector3(1.27,2.4,.136),WALNUT)
					for k in [-1,1]:
						_box(at+Vector3(k*.29,-.5,.073*side),Vector3(.51,2.25,.053),TEAL)
					continue
				_box(at,Vector3(1.15,1.48,.126),WALNUT)
				_box(at+Vector3(0,0,.08*side),Vector3(.97,1.31,.047),0x43565a,"steel")
				_box(at+Vector3(0,0,.11*side),Vector3(.067,1.31,.05),OLD)
				_box(at+Vector3(0,.19,.11*side),Vector3(1.0,.064,.05),OLD)
				_box(at+Vector3(0,-.76,.11*side),Vector3(1.37,.079,.25),0xa4967e)
		for k in [-1,1]:
			_box(p+Vector3(k*(w*.5-.08),h*.5,side*d*.5),Vector3(.21,h,.23),WALNUT)
	_box(p+Vector3(-w*.29,h+d*.21,0),Vector3(.71,2.4,.65),0x775541,"stone")
	_box(p+Vector3(-w*.29,h+d*.21+1.15,0),Vector3(.93,.26,.83),OLD,"stone")
	for i in 5:
		_box(p+Vector3(0,h+d*(.02+i*.04),0),Vector3(w,.28,d*(.9-.2*i)),WALNUT)

func _waterwheel() -> void:
	_flush()
	_wheel = _part("MillWheel",Vector3(-6.45,1.9,32))
	for x in [-.59,.59]:
		_item("tire",Vector3(x,0,0),Vector3(4.67,1.14,4.67),WALNUT,"wood",Vector3(0,0,PI/2))
		for i in 8:
			var a := i*PI/8.0
			_box(Vector3(x,0,0),Vector3(.18,4.29,.14),_tone(WOOD),"wood",Vector3(a,0,0))
		_stem(Vector3(x-.22,0,0),Vector3(x+.22,0,0),.6,STEEL)
	for i in 24:
		var a := i*TAU/24.0
		_box(Vector3(0,2.21*cos(a),2.21*sin(a)),Vector3(1.63,.55,.126),_tone(WOOD),"wood",Vector3(a-.29,0,0))
	_stem(Vector3(-2,0,0),Vector3(1.62,0,0),.29,CHARCOAL)
	_flush()

func _yard_lights():
	_flush()
	for x in [-6.9,-2.5]:
		_light(Vector3(x,2.42,-6.88),0xffdfa9,2.35,6.75)
		get_child(-1).add_to_group("court_lamp_7")

func _rail_platform() -> void:
	for z in [-18.24,-16.7]:
		_box(Vector3(0,-.48,z),Vector3(89,.23,.147),STEEL,"steel")
	_box(Vector3(0,-.4,-14.61),Vector3(37,.84,.4),OLD,"stone")
	for i in range(-14,15):
		_box(Vector3(i,.016,-14.34),Vector3(.93,.023,.16),OCHRE,"wall")
		_box(Vector3(i*1.51,-.55,-17.27),Vector3(.31,.16,2.45),WALNUT)
	_flush()
	_part("EveningTrain",Vector3(-62,0,0)).hide()
	for x in [-23,-7,9,25]:
		var center := Vector3(x,0,-17.46)
		_box(center+Vector3(0,.97,0),Vector3(15.64,2.52,3.31),0x42574f,"steel")
		_box(center+Vector3(0,2.1,0),Vector3(15.66,1.17,3.33),0xb19f81,"steel")
		_box(center+Vector3(0,2.88,0),Vector3(15.89,.41,3.51),0x353836,"steel")
		for j in 13:
			var q := center+Vector3(-7.1+j*1.176,1.93,1.69)
			if j==2 or j==11:
				_box(q+Vector3(0,-.67,0),Vector3(1.12,2.54,.066),0x242727,"steel")
				for y in [.093,.292,.507]:
					_box(q+Vector3(0,y-1.93,.48-y*.56),Vector3(1,.19,.38),STEEL,"steel")
				for side in [-1,1]:
					_stem(q+Vector3(.53*side,-1.56,.08),q+Vector3(.53*side,.21,.08),.042,BRASS)
			else:
				_box(q,Vector3(1.02,.99,.061),WALNUT)
				_box(q+Vector3(0,0,.034),Vector3(.91,.89,.035),_tone(0xceaa77,.5,.93),"light")
				_box(q+Vector3(0,.17,.055),Vector3(.91,.05,.03),WALNUT)
		_box(center+Vector3(0,1.3,1.681),Vector3(15.6,.078,.041),BRASS)
	_flush()
	# Cast-iron roof and luggage counters.
	for x in [-12.63,-3,5,12]:
		for z in [-13.58,-6.34]:
			if x==-3 and z> -7: continue
			_stem(Vector3(x,0,z),Vector3(x,4.34,z),.19,TEAL)
			_item("tube",Vector3(x,.27,z),Vector3(.34,.54,.34),STEEL,"steel")
			for side in [-1,1]:
				_stem(Vector3(x,3.06,z),Vector3(x+1.22*side,4.33,z),.104,TEAL)
			_solid(Vector3(x,2,z),Vector3(.23,4,.23))
			_shadow(Vector3(x,0,z),1.5,1.5)
	for z in [-13.58,-6.34]:
		_box(Vector3(-.1,4.34,z),Vector3(26,.26,.24),TEAL,"steel")
	_box(Vector3(-.1,4.64,-9.93),Vector3(27,.32,9.1),0x535451,"steel")
	for j in 19:
		_box(Vector3(-13+j*1.39,4.39,-9.93),Vector3(.12,.24,9.1),STEEL,"steel")
	for x in [-8,.9,8.7]:
		_box(Vector3(x,3.66,-6.33),Vector3(1.29,.84,.1),TEAL,"steel")
		_sign(Vector3(x,3.66,-6.26),"I",.66,PALE)
		_stem(Vector3(x,3.98,-6.33),Vector3(x,4.51,-6.33),.06,STEEL)
	for x in [-8,2,9]:
		_light(Vector3(x,3.26,-10),0xffdbb3,1.21,6)
		_item("taper",Vector3(x,4.12,-10),Vector3(.64,.42,.64),STEEL,"steel")
		_item("ball",Vector3(x,3.92,-10),Vector3(.36,.21,.36),LAMP,"light")
	# Booth faces the open platform with a noticeboard, paper slip and clock.
	_block(Vector3(1,1.28,-9.54),Vector3(3.31,2.56,1.4),0x5b6351)
	for dir in [-1,1]:
		_box(Vector3(1,1.66,-9.54+dir*.718),Vector3(2.84,1,.065),0x333a34)
		for i in 10:
			_box(Vector3(-.22+i*.27,1.66,-9.54+dir*.76),Vector3(.02,.98,.03),BRASS,"steel")
		_box(Vector3(1,1.12,-9.54+dir*.83),Vector3(3.29,.107,.39),WOOD)
		_box(Vector3(1.08,1.199,-9.54+dir*.9),Vector3(.48,.035,.31),LINEN,"cloth")
		_box(Vector3(.52,1.17,-9.54+dir*.87),Vector3(.26,.017,.06),PALE,"cloth")
	_box(Vector3(1,2.61,-9.54),Vector3(3.72,.19,1.92),WALNUT)
	_item("tube",Vector3(1,3.34,-8.84),Vector3(1.21,.28,1.21),BRASS,"steel",Vector3(PI/2,0,0))
	_item("tube",Vector3(1,3.34,-8.687),Vector3(1.09,.03,1.09),0xe6d7b7,"light",Vector3(PI/2,0,0))
	for j in 12:
		var a := PI*j/6.0
		_box(Vector3(1+sin(a)*.459,3.34+cos(a)*.459,-8.659),Vector3(.035,.09,.03),COAL,"steel",Vector3(0,0,-a))
	_flush()
	_part("Hour",Vector3(1,3.34,-8.622))
	_stem(Vector3.ZERO,Vector3(0,.27,0),.05,COAL)
	_flush()
	_part("Minute",Vector3(1,3.34,-8.621))
	_stem(Vector3.ZERO,Vector3(0,.405,0),.036,COAL)
	_flush()
	_barrel(Vector3(8.72,0,-12.55))
	_sacks(Vector3(10.23,0,-12.32))
	_block(Vector3(8.9,1.11,-6.8),Vector3(2.68,2.22,.16),WALNUT)
	_pinned_notes(Vector3(8.9,1.45,-6.62))


func _evening_window() -> void:
	var sill:=Vector3(-7.43,1.93,38.92)
	_box(sill,Vector3(.17,1.67,1.46),WALNUT)
	_box(sill+Vector3(.11,0,0),Vector3(.08,1.48,1.27),0xffc47b,"light")
	_box(sill+Vector3(.16,0,0),Vector3(.07,1.5,.065),WOOD)
	_box(sill+Vector3(.16,.16,0),Vector3(.07,.075,1.3),WOOD)
	_box(sill+Vector3(.11,-.82,0),Vector3(.41,.09,1.64),OLD)
	_light(sill+Vector3(.53,0,0),0xffb563,2.1,3.6)

func _station() -> void:
	_block(Vector3(0,-.17,16),Vector3(72,.34,61.5),0x736a52,"soil")
	_box(Vector3(0,-1.24,12),Vector3(86,.7,82),0x54554e,"stone")
	_rim(-14.4,14.4,-14.67,46.1)
	_horizon(49)
	_day07_tracks()
	_road(Vector3(0,0,36),3.6,8,0x837460)
	_road(Vector3(2,0,33),10,2.6,0x837460)
	_road(Vector3(6,0,15.5),4.2,36,0x857561)
	_road(Vector3(-2.35,0,15.5),3.1,36,0x7f705f)
	_road(Vector3(2,0,-2.51),11.4,3,0x857561)
	_box(Vector3(0,-.122,-9.36),Vector3(31,.28,10.81),0x756c5e,"stone")
	for j in 16:
		_box(Vector3(-15+2*j,.021,-4.01),Vector3(1.95,.042,.41),_tone(0x8e8777),"stone")
	_house(Vector3(-10.85,0,35.22),6.74,9.8,6.3)
	_solid(Vector3(-10.85,3.1,35.22),Vector3(6.8,6.2,9.8))
	_box(Vector3(-7.44,3.1,35.1),Vector3(.17,.19,9.81),WALNUT)
	for j in 6:
		_box(Vector3(-7.41,3.1,30.64+1.84*j),Vector3(.15,6.2,.17),WALNUT)
	_box(Vector3(-5.89,.018,31.57),Vector3(2.94,.05,6.58),0x455c61,"steel")
	_solid(Vector3(-5.9,.95,31.57),Vector3(2.83,1.94,6.58))
	for i in 48:
		_box(Vector3(_rand(-7.01,-4.6),.05,_rand(28.37,34.61)),Vector3(.026,.007,_rand(.05,.42)),_tone(0x9eb8b2),"wall")
	for j in 7:
		_box(Vector3(-4.51,.14,28.6+j),Vector3(.33,.28,.98),_tone(0x7e7769),"stone")
	_barrel(Vector3(-5.42,0,36.1))
	_barrel(Vector3(-6.09,0,35.78))
	_sacks(Vector3(-5.41,0,37.34))
	_truck(Vector3(4.1,0,39.89))
	_sacks(Vector3(-2.24,0,40.29))
	# A gap between hedgerows splits the yard into river and high roads.
	for i in 24:
		var p := Vector3(1.45+.42*sin(i*.67),0,1.72+i*1.18)
		_item("pebble",p,Vector3(3.3,1.76,1.86),_tone(0x696558),"stone")
		_solid(p+Vector3(0,.4,0),Vector3(2.56,.94,1.36))
		_scrub(p+Vector3(1.67,0,0))
		_scrub(p+Vector3(-1.58,0,0))
	_pine(Vector3(1.45,0,2.4),6.61)
	_pine(Vector3(1.65,0,4.34),4.66)
	_bare_tree(Vector3(9.77,0,32.15),6.35)
	_solid(Vector3(9.77,1.49,32.15),Vector3(.66,3,.68))
	_drift(Vector3(9.77,0,32.15),155,2.44)
	# Manual water pump.
	_item("tube",Vector3(8,.08,6),Vector3(1.13,.16,1.13),OLD,"stone")
	_stem(Vector3(8,0,6),Vector3(8,1.44,6),.21,TEAL)
	_stem(Vector3(8,1.04,6),Vector3(7.58,1.04,6),.109,STEEL)
	_stem(Vector3(7.58,1.04,6),Vector3(7.58,.929,6),.109,STEEL)
	_flush()
	_part("PumpHandle",Vector3(8.2,1.36,6))
	_stem(Vector3.ZERO,Vector3(.55,-.6,0),.065,STEEL)
	_flush()
	_part("WaterStream",Vector3(7.58,.93,6)).scale.y=.001
	_stem(Vector3.ZERO,Vector3(0,-.15,0),.034,0x9cccd9,"tube","light")
	_flush()
	_stem(Vector3(8,1.36,6),Vector3(8.24,1.36,6),.081,STEEL)
	_solid(Vector3(8,.68,6),Vector3(.46,1.36,.49))
	_item("tube",Vector3(7.58,.376,6),Vector3(.36,.46,.36),OLD,"stone")
	_flush()
	_day07_cup("PumpCup",Vector3(7.58,.696,6))
	_shadow(Vector3(8,0,6),2.66,2.31)
	_box(Vector3(1.58,1.16,29.98),Vector3(.13,2.31,.148),WALNUT)
	for j in 2:
		var y := 2.06-j*.53
		_box(Vector3(1.58,y,30.06),Vector3(2.96,.48,.08),TEAL)
		_sign(Vector3(1.58,y,30.115),["←  둑길  ·  역","큰길  ·  펌프  →"][j],.265,PALE)
	_box(Vector3(-5.8,2.67,35.66),Vector3(2.8,.54,.13),WALNUT)
	_sign(Vector3(-5.8,2.67,35.75),"제 분 소",.314,LINEN)
	_stem(Vector3(-7.46,2.7,35.66),Vector3(-4.4,2.7,35.66),.09,WALNUT)
	for side in [-1,1]:
		_wall(Vector3(14.44*side,0,15.57),60.59,PI/2)
		for z in [-7,4,14,24,34,44]:
			_house(Vector3(19.3*side,.01,z),6.8,8.4,_rand(4.66,7.64))
		for j in 16:
			_scrub(Vector3(_rand(11.1,14)*side,0,_rand(-3,23)))
	_wall(Vector3(0,0,46.16),29)
	_house(Vector3(-5.6,.05,51.24),14,7.55,7.1)
	_day07_bank()
	_rail_platform()
	_waterwheel()
	_yard_lights()
	_day07_shelter()

func _day07_cup(id:String,pos:Vector3) -> void:
	_part(id,pos)
	_item("tube",Vector3.ZERO,Vector3(.133,.18,.133),STEEL,"steel")
	_item("tube",Vector3.UP*.09,Vector3(.109,.005,.109),0x89a39c,"steel")
	_flush()

func _day07_tracks() -> void:
	# The platform drops to track level. Keep the far bank under the skyline.
	_box(Vector3(0,-.98,-29),Vector3(124,.61,30),0x433e3a,"soil")
	for x in [-31,-21,-11,-1,9,19,29]:
		_house(Vector3(x,-.68,_rand(-35,-30)),9.76,8.6,_rand(4.9,9.9))
	for x in [-22,-11,0,11,22]:
		_stem(Vector3(x,-.68,-22),Vector3(x,5.4,-22),.21,WALNUT)
		_box(Vector3(x,5,-22),Vector3(.13,.12,2.18),WALNUT)
		for z in [-22.8,-21.2]:
			for i in 8:
				var a := i/8.0
				var b := (i+1)/8.0
				_stem(Vector3(x+11*a,5.1-.48*sin(a*PI),z),Vector3(x+11*b,5.1-.48*sin(b*PI),z),.025,COAL)
	for i in 17:
		var at := Vector3(-28+i*3.55,-.71,_rand(-26,-23))
		if i%3==0: _bare_tree(at,_rand(4.3,8.2))
		else: _pine(at,_rand(3.6,7.1))
	# A windbreak and a slatted bench for the family facing the forecourt.
	_block(Vector3(-5.3,.222,-11.56),Vector3(2.8,.444,.6),WOOD)
	for j in 4:
		_box(Vector3(-5.3,.526+j*.13,-11.84),Vector3(2.8,.113,.08),WALNUT)
	for side in [-1,1]:
		_box(Vector3(-5.3+1.24*side,.56,-11.85),Vector3(.076,1.12,.09),OLD)
	_suitcase(Vector3(-6.95,.026,-11.53),.44)
	_solid(Vector3(-6.95,.2,-11.53),Vector3(.6,.4,.45))
	_box(Vector3(-4.92,.043,-11.17),Vector3(.55,.086,.39),WALNUT)
	# A low window wall keeps the stove out of the draught.
	for x in [9.85,11.6,13.35]:
		_block(Vector3(x,.67,-8.38),Vector3(1.72,1.34,.14),0x544c3f)
		_box(Vector3(x,3.64,-8.38),Vector3(1.73,1.4,.14),0x544c3f)
		for dx in [-.82,0,.82]:
			_box(Vector3(x+dx,2.08,-8.38),Vector3(.09,2.0,.14),WALNUT)
		_box(Vector3(x,2.54,-8.38),Vector3(1.75,.067,.14),WALNUT)
		_box(Vector3(x,1.33,-8.38),Vector3(1.77,.15,.26),WOOD)
	_block(Vector3(13.57,1.7,-10.86),Vector3(.16,3.4,4.9),0x5b5546)
	_lantern(Vector3(11.76,1.41,-8.51),.52)
	_box(Vector3(7.23,3.18,-6.3),Vector3(2.39,.46,.1),TEAL)
	_sign(Vector3(7.23,3.18,-6.23),"대 합 실",.276,PALE)

func _day07_bank() -> void:
	# The mill race continues downhill along the shorter footpath.
	_box(Vector3(-5.89,.018,13.6),Vector3(2.94,.05,29.0),0x455c61,"steel")
	_solid(Vector3(-5.9,.95,13.6),Vector3(2.84,1.94,29.0))
	for i in 29:
		_box(Vector3(-4.51,.14,-.4+i),Vector3(.33,.28,.98),_tone(OLD),"stone")
		for j in 4:
			_box(Vector3(_rand(-7.19,-4.65),.05,_rand(-.9,28)),Vector3(.025,.009,_rand(.12,.59)),_tone(0x9eb8b2),"wall")
	for z in [2,10,18,26]:
		_bare_tree(Vector3(-8.7,0,z),5.5)
		_solid(Vector3(-8.7,1,z),Vector3(.55,2,.55))
		_pine(Vector3(1.6,0,z+1),_rand(4.4,7.3))
	for z in [13,22]:
		_house(Vector3(12.2,0,z),5.1,7.4,5.45)
		_solid(Vector3(12.2,2.7,z),Vector3(5.1,5.4,7.4))
		_sacks(Vector3(9.24,0,z+2))
	_box(Vector3(1.38,1.4,1.7),Vector3(.108,2.8,.11),WALNUT)
	_box(Vector3(1.38,1.6,1.7),Vector3(1.88,.48,.12),TEAL)
	_sign(Vector3(1.38,1.6,1.78),"역   ↑",.27,PALE)

func _day07_shelter() -> void:
	_sign(Vector3(8.9,2.47,-6.58),"가족을 찾습니다",.23,PALE)
	_box(Vector3(3.78,1.63,-8.98),Vector3(1.82,2.52,.16),TEAL)
	_solid(Vector3(3.78,1.3,-8.98),Vector3(1.82,2.6,.16))
	_sign(Vector3(3.78,2.44,-8.88),"11.23   종착역행",.19,PALE)
	for j in 2:
		var y := 2.08-j*.33
		_sign(Vector3(3.78,y,-8.88),["15:30","18:00"][j],.22,PALE)
		_box(Vector3(3.78,y,-8.86),Vector3(.94,.029,.02),CARMINE)
	_sign(Vector3(3.78,1.41,-8.88),"20:10   도착",.19,PALE)
	_sign(Vector3(3.78,.88,-8.88),"개찰   20:20\n출발   20:30",.19,LAMP)
	_box(Vector3(2.06,1.185,-8.64),Vector3(.3,.023,.22),LINEN,"cloth")
	for j in 4:
		_box(Vector3(2.06,1.2,-8.7+.036*j),Vector3(.2,.004,.008),WALNUT)
	_box(Vector3(2.37,1.19,-8.584),Vector3(.168,.022,.079),LINEN,"cloth")
	# Stove, flue, bench and wash basin under the platform canopy.
	_solid(Vector3(10.6,.23,-9.52),Vector3(2.14,.46,.59))
	for i in 5:
		_box(Vector3(10.6,.421,-9.78+.129*i),Vector3(2.19,.058,.12),_tone(WOOD))
		if i<4: _box(Vector3(10.6,.62+.124*i,-9.15),Vector3(2.19,.104,.078),_tone(WOOD))
	for x in [9.67,11.53]:
		_box(Vector3(x,.55,-9.17),Vector3(.083,1.1,.083),TEAL)
		_box(Vector3(x,.22,-9.74),Vector3(.083,.44,.083),TEAL)
		_box(Vector3(x,.355,-9.49),Vector3(.091,.089,.71),TEAL)
	_item("tube",Vector3(9.1,.57,-10.86),Vector3(.77,1.14,.77),COAL,"steel")
	_solid(Vector3(9.1,.57,-10.86),Vector3(.78,1.14,.78))
	_stem(Vector3(9.1,1,-10.86),Vector3(9.1,5.5,-10.86),.18,STEEL)
	_box(Vector3(9.1,.49,-10.49),Vector3(.39,.32,.05),0xff8a36,"light")
	for i in 4:
		_box(Vector3(8.95+.1*i,.49,-10.45),Vector3(.03,.37,.036),STEEL)
	_light(Vector3(9.27,.74,-10.12),0xff9138,2.1,3.8)
	_block(Vector3(6.61,.41,-11.84),Vector3(1.66,.82,.74),WOOD)
	_item("tube",Vector3(6.29,.94,-11.84),Vector3(.79,.24,.59),STEEL,"steel")
	_item("tube",Vector3(6.29,1.061,-11.84),Vector3(.72,.012,.52),0x72888b,"steel")
	for i in 5:
		_item("tube",Vector3(7,.86+i*.055,-11.84),Vector3(.37,.049,.37),LINEN,"cloth")
	_flush()
	_part("CarryCase",Vector3.ZERO).hide()
	_suitcase(Vector3.ZERO,.33)
	for dx in [-.079,.079]: _box(Vector3(dx,.352,0),Vector3(.022,.083,.022),WALNUT)
	_box(Vector3(0,.388,0),Vector3(.18,.023,.03),WALNUT)
	_flush()
	_day07_cup("TinCup",Vector3(7.24,.91,-11.57))
	_part("Soup",Vector3(6.98,1.15,-11.84))
	_item("tube",Vector3.ZERO,Vector3(.29,.09,.29),LINEN,"cloth")
	_flush()
	_part("Broth",Vector3(6.98,1.15,-11.84))
	_item("tube",Vector3.UP*.046,Vector3(.268,.005,.268),0xb07135,"cloth")

	_flush()
	_part("Slip",Vector3.ZERO).hide()
	_box(Vector3.ZERO,Vector3(.168,.008,.079),LINEN,"cloth")
	_box(Vector3(.039,.005,0),Vector3(.004,.002,.074),CARMINE)
	_flush()
	_part("Bowl",Vector3(6.29,1.1,-11.78))
	_item("tube",Vector3.ZERO,Vector3(.3,.079,.3),LINEN,"cloth")
	_item("tube",Vector3(0,.04,0),Vector3(.27,.006,.27),0x72888b,"steel")
	_flush()
	_item("tube",Vector3(9.11,1.25,-10.67),Vector3(.26,.22,.26),STEEL,"steel")
	_item("tire",Vector3(9.11,1.36,-10.67),Vector3(.23,.19,.23),BRASS,"steel",Vector3(PI/2,0,0))
	_stem(Vector3(9.21,1.23,-10.67),Vector3(9.34,1.37,-10.67),.056,BRASS)

func _suitcase(p:Vector3,width:float) -> void:
	var color: int = [0x735342,0x61483b,0x665644,0x6d4932,0x353e3c][int(_rng.randi()%5)]
	_box(p+Vector3(0,.16,0),Vector3(.5,.32,width),color,"cloth")
	for side in [-1,1]:
		_box(p+Vector3(0,.16,side*width*.32),Vector3(.514,.334,.05),CHARCOAL,"steel")
		_box(p+Vector3(0,.22,side*width*.32),Vector3(.524,.058,.06),BRASS,"steel")
	_box(p+Vector3(0,.15,0),Vector3(.548,.05,.19),CHARCOAL,"steel")

func _bench(side:int,z:float) -> void:
	var x := side*1.459
	_shadow(Vector3(x,0,z),2.1,1.86)
	_box(Vector3(x,.43,z),Vector3(1.26,.16,.63),0x72553f)
	for i in 8:
		var p := Vector3(x,.598+.086*i,z+.28+i*.009)
		_box(p,Vector3(1.26,.078,.1),_tone(0x775541),"wood",Vector3(.087,0,0))
	for i in 6:
		_box(Vector3(x,.534,z-.27+.1*i),Vector3(1.26,.03,.087),_tone(0xa27950))
	for end in [-1,1]:
		_box(Vector3(x+end*.55,.23,z),Vector3(.1,.46,.37),STEEL,"steel")
		_stem(Vector3(x+end*.55,.21,z+.34),Vector3(x+end*.55,1.31,z+.39),.081,CHARCOAL)
		_stem(Vector3(x+end*.55,.72,z-.2),Vector3(x+end*.55,.72,z+.31),.064,BRASS)
		_stem(Vector3(x+end*.55,.41,z-.2),Vector3(x+end*.55,.73,z-.2),.064,BRASS)
	_box(Vector3(x,1.28,z+.36),Vector3(1.32,.1,.14),WALNUT)
	_solid(Vector3(x,.63,z+.05),Vector3(1.28,1.29,.72))

func _sliding_frame(side:int,z:float) -> void:
	var x := side*1.978
	_box(Vector3(x,1.66,z),Vector3(.064,1.35,.064),WOOD)
	for y in [1.068,1.68,2.29]:
		_box(Vector3(x,y,z),Vector3(.096,.072,1.76),WOOD)
	_box(Vector3(x-side*.049,1.27,z-.59),Vector3(.081,.31,.064),BRASS,"steel")
	_box(Vector3(x-side*.089,1.27,z-.59),Vector3(.049,.43,.042),0x624332)
	_box(Vector3(x-side*.099,1.42,z-.59),Vector3(.044,.039,.066),BRASS,"steel")

func set_window(open:bool) -> void:
	if not _sash:
		return
	if _opening and _opening.is_valid():
		_opening.kill()
	_opening = create_tween()
	_opening.tween_property(_sash,"position:y",-.62 if open else 0.0,.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _coach_wall(side:int) -> void:
	var x := side*2.12
	_solid(Vector3(x,1.66,0),Vector3(.18,3.7,20.3))
	_box(Vector3(x,.48,0),Vector3(.19,.97,20.37),0x76553b)
	_box(Vector3(x,2.66,0),Vector3(.19,.82,20.37),0x775d45)
	for y in [.11,.76,.99,2.29,2.78]:
		_box(Vector3(x-side*.109,y,0),Vector3(20.37,.078,.072),WALNUT,"wood",Vector3(0,PI/2,0))
	_box(Vector3(x-side*.17,1,0),Vector3(20.37,.061,.202),OLD,"wood",Vector3(0,PI/2,0))
	for j in range(-5,5):
		var z := j*2.0
		var p := Vector3(x,1.63,z-1.0)
		if j>=-4:
			_box(p,Vector3(.243,1.32,.235),WALNUT)
			_box(p-Vector3(side*.112,0,0),Vector3(.046,1.31,.083),BRASS,"steel")
			if not (side==-1 and j==-1):
				_sliding_frame(side,z)
		# Rail and brackets
		_box(Vector3(side*1.76,2.26,z-1),Vector3(.68,.044,.08),BRASS,"steel")
		_stem(Vector3(side*2.05,2.68,z-1),Vector3(side*1.45,2.26,z-1),.04,BRASS)
		if j in [-3,-1,1,3]:
			_suitcase(Vector3(side*1.732,2.29,z+.19),_rand(.74,1.14))
	for z in [-9.49,9.49]:
		_box(Vector3(x,1.61,z),Vector3(.26,1.38,1.21),0x674d38)
	_sliding_frame(side,9.0)
	for j in 7:
		_stem(Vector3(side*(1.421+j*.1),2.25,-9.72),Vector3(side*(1.421+j*.1),2.25,9.71),.021,BRASS)
	for z in [-8.4,-6.4,-4.4,-.4,1.6,3.6,5.6,7.6]:
		if side>0 and (z==-4.4 or z==1.6):
			continue
		_bench(side,z)

func _view_segment(z:float,index:int) -> void:
	var strip := _part("FromTheTrain%d"%index,Vector3(0,0,z))
	_landscape.append(strip)
	for side in [-1,1]:
		_box(Vector3(12*side,-1.76,0),Vector3(26,.65,32),_tone(0x827c5c),"stone")
		_box(Vector3(18*side,-1.415,0),Vector3(9.83,.066,32),0x526673,"steel")
		for j in 11:
			var dx: float = _rand(7.1,12.6)*side
			_pine(Vector3(dx,-1.52,_rand(-15.91,15.91)),_rand(3,6.86))
		if index % 2 == 0:
			_house(Vector3(27*side,-1.53,6),6,4.85,5.9)
		for j in 2:
			var p := Vector3(5.4*side,-1.5,j*16-9)
			_box(p+Vector3(0,3.25,0),Vector3(.17,6.5,.17),WOOD)
			for y in [4.94,5.93]:
				_box(p+Vector3(0,y,0),Vector3(2.11,.09,.15),WALNUT)
				for x in [-.85,.85]:
					_item("tube",p+Vector3(x,y+.15,0),Vector3(.13,.23,.13),OLD,"steel")
	_flush()

func _carriage() -> void:
	_planks(0,0,4.28,20.4)
	# Outer roof, high panel, brass ribs.
	_solid(Vector3(0,3.36,0),Vector3(4.3,.11,20.4))
	_box(Vector3(0,3.39,0),Vector3(2.6,.12,20.4),0x968473,"wall")
	for side in [-1,1]:
		_box(Vector3(side*1.59,3.08,0),Vector3(1.3,.12,20.4),0x948271,"wall",Vector3(0,0,-.443*side))
		for z in range(-9,11,2):
			_box(Vector3(side*1.59,3.02,z),Vector3(1.3,.09,.104),OLD,"wood",Vector3(0,0,-.443*side))
			_box(Vector3(0,3.28,z),Vector3(2.2,.1,.104),OLD,"wood")
		if side==1 and has_method("vestibule08"):
			call("vestibule08")
			_coach_wall(side)
			continue
		_block(Vector3(0,1.68,side*10.13),Vector3(4.25,3.4,.17),WALNUT)
		_box(Vector3(0,1.27,side*10),Vector3(1.42,2.54,.13),TEAL)
		for k in [-1,1]:
			_box(Vector3(k*.76,1.28,side*9.96),Vector3(.11,2.56,.17),BRASS,"steel")
			_box(Vector3(k*.307,1.81,side*9.92),Vector3(.55,1.01,.08),0xafb9a6,"light")
		_box(Vector3(.51,.94,side*9.88),Vector3(.21,.06,.082),BRASS,"steel")
		_box(Vector3(0,2.56,side*9.95),Vector3(1.63,.104,.21),BRASS,"steel")
		_coach_wall(side)
	for z in range(-8,9,4):
		_item("tube",Vector3(0,3.16,z),Vector3(.54,.23,.54),BRASS,"steel")
		_item("ball",Vector3(0,3.03,z),Vector3(.42,.26,.42),LAMP,"light")
		_light(Vector3(0,2.69,z),0xffd2a1,1.42,4.74)
	for z in [-5.0,2.0,7.1]:
		_light(Vector3(1.95,1.93,z),0x9dc8e6,.83,4.22)
	_light(Vector3(-1.5,1.93,-2.13),0xffe9c0,2,5.1)
	# A photograph on the lacquered shelf opposite the window.
	_block(Vector3(1.58,.842,-5.14),Vector3(1.06,.102,.84),WOOD)
	_box(Vector3(1.57,.43,-5.14),Vector3(.18,.86,.18),STEEL,"steel")
	_box(Vector3(1.43,.91,-5.12),Vector3(.32,.023,.249),PALE,"cloth",Vector3(0,.27,0))
	_box(Vector3(1.43,.921,-5.12),Vector3(.29,.018,.216),0x9f896f,"wall",Vector3(0,.27,0))
	for j in 3:
		_item("pebble",Vector3(1.358+.074*j,.933,-5.15-j*.015),Vector3(.049,.008,.05),0x564737,"cloth")
		_box(Vector3(1.38+.073*j,.932,-5.088-j*.015),Vector3(.063,.006,.079),0x6e5c4d,"cloth",Vector3(0,.27,0))
	_suitcase(Vector3(-1.57,.555,5.6),.65)
	_suitcase(Vector3(1.55,.558,-6.43),.51)
	for s in [-1,1]:
		_box(Vector3(s*23,-1.94,0),Vector3(46,.5,132),0x777758,"wall")
		for i in 13:
			_item("pebble",Vector3(s*_rand(32,43),-3.22,i*9-55),Vector3(26,_rand(18,32),22),_tone(0x788285),"wall")
	_flush()
	_sash = _part("PullHandle",Vector3.ZERO)
	_sliding_frame(-1,-2)
	_flush()
	for j in 3:
		_view_segment((j-1)*32,j)


# One continuous sheet draped over a curved profile. The uneven hanging
# edges carry the folds down to the stretcher instead of intersecting it.
func _shroud(x:float,height:float,color:int,shift:float,board:Node3D=null) -> void:
	var profile := [0.0,.035,.159,.234,.21,.23,.258,.248,.234,.198,.167,.15,.132,.121,.112,.097,.102,.098,.124,.114,.036,.0]
	var panel := SurfaceTool.new()
	panel.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tex := Color.hex((color << 8) + 255)
	for i in 22:
		var z := i*.101-1.07
		for j in 17:
			var u := (j-8)*.125
			var d := absf(u)
			var waviness := sin(j*2.7+i*.68+shift)*.006 + cos(i*.72-shift)*.009
			var fall := (.17+.022*sin(i*.53+shift))*pow(d,4.0)
			var crown:float = .2+profile[i]*height*pow(1.0-pow(d,1.66),1.6)
			var y := maxf(.028,crown-fall+waviness)
			var b := .975-.15*d*d+.028*cos(j*1.75+i*.41)
			var w := .446+.019*sin(i*2.57+shift)
			panel.set_color(tex*b)
			panel.set_uv(Vector2(j*.2,i*.2))
			panel.add_vertex(Vector3(u*w,y,z))
			if i>0 and j>0:
				var k:=i*17+j
				for idx in [k-18,k-17,k,k-18,k,k-1]:
					panel.add_index(idx)
	panel.generate_normals()
	var drape := MeshInstance3D.new()
	drape.mesh = panel.commit()
	drape.material_override = _surface("cloth")
	if board:
		drape.name="AnnaSheet"
		board.add_child(drape)
	else:
		add_child(drape)
		drape.position=Vector3(x,0,-5.98)

func _coat_hook(z:float,len_coats:int) -> void:
	var anchor := Vector3(-2.185,1.64,z)
	_box(anchor,Vector3(.11,.14,2.39),WALNUT)
	for j in 6:
		var p := anchor + Vector3(.09,0,-.98+j*.391)
		_stem(p+Vector3(-.08,0,0),p+Vector3(.05,.06,0),.033,BRASS)
		_item("ball",p+Vector3(.05,.06,0),Vector3(.05,.063,.05),BRASS,"steel")
		if j<len_coats:
			var color := 0x3b4e51 if j%2==0 else 0x775343
			var r := _rand(.85,1.1)
			_item("taper",p+Vector3(.036,-.44*r,0),Vector3(.21,.93*r,.33),color,"cloth")
			for side in [-1,1]:
				_stem(p+Vector3(.036,-.053,.087*side),p+Vector3(.11,-.69*r,.18*side),.113,color,"taper","cloth")
			_box(p+Vector3(.15,-.26,.035),Vector3(.02,.57,.096),_tone(0xa39172),"cloth",Vector3(.17,0,0))

func _school_lived_in() -> void:
	_coat_hook(3.86,2)
	_coat_hook(7.04,0)
	for z in [1.56,2.97,5.69]:
		var offset:=Vector3(-2.19,2.38,z)
		_box(offset,Vector3(.02,.7,.474),0xb4a881,"cloth",Vector3(.056,0,0))
		_box(offset+Vector3(.013,.211,0),Vector3(.012,.089,.36),CARMINE)
		for i in 7:
			_box(offset+Vector3(.017,.086-i*.052,0),Vector3(.012,.011,_rand(.24,.35)),_tone(WALNUT))
	# Small footprints and dragged stretchers.
	for i in 25:
		var p := Vector3(-.28+cos(i*.32)*.16+(.23 if i%2 else 0.0),.004,9.45-i*.52)
		if i>22:
			p.x -= (i-22)*.49
		var angle := .19 if i%2 else -.133
		_item("pebble",p,Vector3(.105,.009,.17),_tone(0x4c3727),"wall",Vector3(0,angle,0))
		_box(p+Vector3(0,0,.137),Vector3(.085,.006,.067),_tone(0x4a392a),"wood",Vector3(0,angle,0))
	for i in 85:
		var p := Vector3(_rand(-2.1,2.15),.007,_rand(-7.23,9.74))
		_box(p,Vector3(_rand(.004,.013),.002,_rand(.03,.63)),_tone(WOOD),"wood",Vector3(0,_rand(-.23,.22),0))
	for i in 3:
		var z := -5+i*5.4
		_stem(Vector3(0,3.94,z),Vector3(0,3.11,z),.023,STEEL)
		_item("taper",Vector3(0,3.03,z),Vector3(.52,.22,.52),TEAL,"steel")
		_item("ball",Vector3(0,2.94,z),Vector3(.23,.18,.23),0x8b8d80,"cloth")
	for corner in [Vector3(-2.155,0,-5.61),Vector3(-2.155,0,-1.76),Vector3(-2.155,0,8.88)]:
		for j in 21:
			var p:Vector3=corner+Vector3(0,_rand(.28,3.12),_rand(-.17,.12))
			_box(p,Vector3(.004,_rand(.004,.042),_rand(.029,.14)),_tone(0x7e7160),"wall",Vector3(_rand(-.51,.51),0,0))
	# A lesson abandoned mid-sentence.
	var chalk := 0x959983
	var board := Vector3(-5.98,1.72,-7.61)
	for j in 3:
		var a := Vector3(.36*j,.34 if j==1 else 0.0,0)
		var b := Vector3(.36*(j+1),.34 if j==0 else 0.0,0)
		if j<2:
			_stem(board+a,board+b,.014,0xb9bfac,"tube","wall")
	for x in [.094,.616]:
		_stem(board+Vector3(x,0,0),board+Vector3(x,-.28,0),.012,0xb9bfac,"tube","wall")
	_stem(board+Vector3(.088,-.28,0),board+Vector3(.623,-.28,0),.012,0xb9bfac,"tube","wall")
	for i in 10:
		_stem(board+Vector3(-.12+.094*i,-.28,0),board+Vector3(-.09+.094*i,-.24,0),.009,chalk,"tube","wall")

func _grit(open_grave:=false) -> void:
	for i in 97:
		_scrub(Vector3(_rand(-11.1,11.1),0,_rand(-12.86,-11.37)))
	for i in 24:
		var center := Vector3(_rand(-11,11),.009,_rand(-12.74,12.2))
		for j in 20:
			var p := center+Vector3(_rand(-.87,.87),0,_rand(-.8,.8))
			var d := _rand(.014,.097)
			var tint:=_tone(0x87735a,.59,1.25)
			if open_grave and absf(p.x-points.grave.x)<.68 and absf(p.z-points.grave.z+1.1)<1.31:continue
			_item("pebble",p,Vector3(.8*d,d*.55,d),tint,"wall")
	# The fence casts a dense hedge layer against the thin timber silhouettes.
	for i in 53:
		var a := TAU*i/53
		var p := Vector3(maxf(14.1,absf(16*cos(a)))*signf(cos(a)),0,18*sin(a))
		if open_grave and p.x>11 and p.z>6.3 and p.z<15.1:continue
		_item("pebble",p,Vector3(_rand(1.1,4),_rand(1.8,5.7),_rand(1.8,4)),_tone(0x4a5742),"wall")

func _station_wear() -> void:
	# Keep the second handwritten notice next to the ticket clerk as well.
	for i in 3:
		var f := Vector3(2.44,.58+.53*i,-8.79)
		var shift := Vector3(_rand(-.095,.077),_rand(-.06,.06),.01*i)
		_box(f+shift,Vector3(.25,.34,.016),_tone(LINEN),"cloth",Vector3(0,0,_rand(-.38,.38)))
		for j in 4:
			_box(f+shift+Vector3(0,.049-j*.036,.012),Vector3(.18,.01,.003),WALNUT)
	_lantern(Vector3(1.67,1.18,-8.65),.47)
	for j in 11:
		var p := Vector3(-13.32+2.54*j,.026,-14.21)
		_box(p+Vector3(0,0,5),Vector3(.027,.004,9.94),OLD,"stone")
	for j in 5:
		var p := Vector3(0,.027,-4.31-2.06*j)
		_box(p,Vector3(27,.009,.024),OLD,"stone")
	for i in 111:
		var p := Vector3(_rand(-12.66,12.68),.027,_rand(-13.78,-4.66))
		_item("pebble",p,Vector3(_rand(.05,.38),.009,_rand(.03,.12)),_tone(0x756d5f),"wall",Vector3(0,_rand(-.46,.53),0))
	for i in 8:
		var p := Vector3(_rand(-13,12),.034,_rand(-13,-5))
		_box(p,Vector3(.134,.008,.16),_tone(LINEN),"cloth",Vector3(0,i,0))
	for i in 17:
		var p := Vector3(-13.45,.42,-12.77+i*.31)
		_box(p,Vector3(.71,.08,.28),_tone(WOOD))
	for i in 3:
		_box(Vector3(-13.66,.228,-12.4+i*2.2),Vector3(.15,.46,.16),STEEL,"steel")
	_box(Vector3(-13.75,.71,-10.33),Vector3(.08,.48,5.26),WALNUT)
	_solid(Vector3(-13.5,.38,-10.33),Vector3(.713,.76,5.26))
	_shadow(Vector3(-13.44,0,-10.3),1.55,6.67)


# Jagged boughs with a drooping hem. Reuse the same six rings of needles
# at different sizes and orientations to keep the skyline inexpensive.
func _boughs() -> ArrayMesh:
	var tri := SurfaceTool.new()
	tri.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := [Vector2(.125,-.33),Vector2(.41,-.49),Vector2(.455,-.42),Vector2(.31,-.23),Vector2(.19,.023),Vector2(.012,.5)]
	for j in 6:
		for i in 19:
			var rng_angle := i%18
			var a := TAU*i/18
			var ridge := .09*sin(rng_angle*2.13+j*.21) + .07*cos(rng_angle*4.13)
			var width:float = rings[j].x * (1.0+ridge)
			var y:float = rings[j].y - ridge*(.54 if j<4 else .2)
			var color := Color.WHITE.darkened(clampf(.26-j*.04+ridge,.0,.38))
			tri.set_uv(Vector2(float(i)/18,j*.2))
			tri.set_color(color)
			tri.add_vertex(Vector3(width*sin(a),y,width*cos(a)))
			if j>0 and i>0:
				var k:=j*19+i
				for idx in [k-20,k,k-19,k-20,k-1,k]:
					tri.add_index(idx)
	tri.generate_normals()
	return tri.commit()

func _motes(p:Vector3, extent:Vector3, count:int, autumn:bool) -> void:
	var motes := CPUParticles3D.new()
	motes.amount = count
	motes.lifetime = 6.0
	motes.preprocess = 3.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = extent
	motes.direction = Vector3(.88,-.24,.16) if autumn else Vector3(.26,-.64,.34)
	motes.gravity = Vector3(.036,-.23,-.12) if autumn else Vector3(.007,-.009,.002)
	motes.spread = 29.0
	motes.initial_velocity_min = .27 if autumn else .039
	motes.initial_velocity_max = .77 if autumn else .085
	motes.angular_velocity_min = -145
	motes.angular_velocity_max = 125
	motes.scale_amount_min = .55
	motes.scale_amount_max = 1.18
	var m := BoxMesh.new()
	m.size = Vector3(.089,.016,.054) if autumn else Vector3(.009,.009,.009)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("ba7841") if autumn else Color("cbb897")
	if not autumn:
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	motes.mesh = m
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(motes)
	motes.position = p

func _steam(p:Vector3) -> void:
	var steam := CPUParticles3D.new()
	steam.amount = 19
	steam.lifetime = 3.54
	steam.preprocess = 2.0
	steam.direction = Vector3(.21,.92,.2)
	steam.gravity = Vector3(.26,.075,0)
	steam.initial_velocity_min = .47
	steam.initial_velocity_max = 1.18
	steam.spread = 26
	steam.angular_velocity_min = -28
	steam.angular_velocity_max = 32
	steam.scale_amount_min = 1.88
	steam.scale_amount_max = 2.68
	var alpha := Gradient.new()
	alpha.colors = PackedColorArray([Color(1,1,1,.11),Color(1,1,1,.046),Color(1,1,1,0.0)])
	alpha.offsets = PackedFloat32Array([0,.43,1])
	steam.color_ramp = alpha
	var m := QuadMesh.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("bed0d6")
	mat.albedo_texture = _surface("shadow").albedo_texture
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb=true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	steam.mesh = m
	steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(steam)
	steam.position = p


# Two optional interactions in the passenger car. A warm tuning scale and a
# wiped circle on the pane are visible even while the text overlay is closed.
func _radio_and_frost() -> void:
	var p:Vector3 = points.radio
	_block(p+Vector3(.11,.87,0),Vector3(.94,.094,1.1),WALNUT)
	_box(p+Vector3(.09,.46,0),Vector3(.17,.86,.18),STEEL,"steel")
	_box(p+Vector3(0,1.194,0),Vector3(.49,.524,.852),WALNUT)
	_box(p+Vector3(-.238,1.193,0),Vector3(.035,.474,.794),0x38291e)
	for y in [1.019,1.436]:
		_box(p+Vector3(-.258,y,0),Vector3(.016,.026,.791),BRASS,"steel")
	for k in 7:
		_box(p+Vector3(-.266,1.335,k*.101-.303),Vector3(.02,.154,.052),0x27231e,"cloth")
		_box(p+Vector3(-.282,1.333,k*.101-.28),Vector3(.01,.145,.014),WOOD)
	for k in [-1,1]:
		_stem(p+Vector3(-.263,1.102,.293*k),p+Vector3(-.313,1.102,.293*k),.101,BRASS)
		_stem(p+Vector3(-.319,1.102,.293*k),p+Vector3(-.346,1.102,.293*k),.087,CHARCOAL)
	_box(p+Vector3(-.267,1.133,0),Vector3(.028,.098,.394),0xf5b051,"light")
	for n in 16:
		_box(p+Vector3(-.286,1.155,n*.023-.172),Vector3(.012,.018+.014*(n%2),.004),0x442d1d)
	_stem(p+Vector3(.18,1.4,-.34),p+Vector3(.113,1.944,-.47),.016,BRASS)
	_light(p+Vector3(-.437,1.21,0),0xffac57,.71,1.81)
	_flush()
	_signal_arm = _part("TuningNeedle",p+Vector3(-.299,1.133,-.127))
	_box(Vector3.ZERO,Vector3(.012,.091,.01),CARMINE)
	_flush()
	var glass := MeshInstance3D.new()
	var pane := QuadMesh.new()
	pane.size = Vector2(1.746,1.187)
	glass.mesh = pane
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass)
	glass.position = Vector3(-1.938,1.669,4.0)
	glass.rotation.y = PI/2
	_ice = ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float wipe = 0.0;
float grain(vec2 p) {
	return fract(sin(dot(p,vec2(47.32,115.19))) * 9278.71);
}
void fragment() {
	vec2 uv = UV;
	vec2 local = (uv-vec2(.54,.48))*vec2(1.42,1.0);
	float n = grain(floor(uv*730.0))*.15 + grain(floor(uv*205.0))*.21;
	float r = length(local)+.018*sin(uv.y*40.)+.063*n;
	float rim = .18+.55*smoothstep(.05,.8,r);
	float sheet = rim+n+.046*sin(150.0*uv.y+8.0*sin(uv.x*9.0));
	float swipe = sin(uv.y*12.0)*.06+uv.x;
	float cleared = (1.0-smoothstep(.247,.323,r)) * (1.0-smoothstep(-.02,.07,swipe-wipe));
	ALBEDO = vec3(.62,.73,.79)+n*.42;
	ALPHA = clamp(sheet*(1.0-.94*cleared),.011,.91);
}
"""
	_ice.shader = shader
	glass.material_override = _ice

func tune_radio() -> void:
	if not is_instance_valid(_signal_arm):
		return
	if _tuning and _tuning.is_valid():
		_tuning.kill()
	_frequency=not _frequency
	_tuning=create_tween()
	var target:=.119 if _frequency else -.124
	_tuning.tween_property(_signal_arm,"position:z",points.radio.z+target*1.24,.62).set_trans(Tween.TRANS_SINE)
	_tuning.tween_property(_signal_arm,"position:z",points.radio.z+target,.22)

func wipe_frost() -> void:
	if _ice==null:
		return
	if _clearing and _clearing.is_valid():
		_clearing.kill()
	_ice.set_shader_parameter("wipe",0.0)
	_clearing=create_tween()
	_clearing.tween_method(func(t): _ice.set_shader_parameter("wipe",t),0.,1.,.81)
	_clearing.tween_interval(14.0)
	_clearing.tween_method(func(t): _ice.set_shader_parameter("wipe",t),1.,0.,6.0)

func train_view(g,scene:String) -> void:
	if _viewing or _landscape.is_empty() or scene not in ["bridge","platform"]:
		return
	_viewing=true
	var clip=load("res://journey/crossing.gd").new()
	add_child(clip)
	await clip.play(g,self,scene)
	clip.queue_free()
	_viewing=false

