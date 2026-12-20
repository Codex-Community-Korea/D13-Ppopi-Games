extends Node3D
## A sprung back door. Local +Z is the street. All timing comes from Field.tick.
const ANGLE := 1.519
var opened := false
var mode := ""
var elapsed := 0.0
var admitting := false
var shut := true
var _since := 0.0
var _start_angle := 0.0
var _first_close := true
var _slam := false
var _leaf := Node3D.new()
var _bell := Node3D.new()
var _hammer := Node3D.new()
var _stop := StaticBody3D.new()
var _materials := {}
var _wood: ImageTexture

func build() -> void:
	name = "MarketThreshold"
	_make_wood()
	add_child(_leaf)
	_leaf.position = Vector3(-0.961, 0.0, 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1117
	# Split boards, small enough gaps to see the pale light in the yard.
	var paint := ["405457", "334448", "435554", "525b58", "3d4e50"]
	for i in range(10):
		var x := (i + 0.5) * 0.192
		var color: String = paint[rng.randi_range(0, paint.size()-1)]
		_block(_leaf, Vector3(x,1.267,0), Vector3(0.188,2.43 + rng.randf_range(-0.025,0.02),0.091), color, true)
		for j in range(2):
			var y := rng.randf_range(0.2,2.35)
			_block(_leaf, Vector3(x+rng.randf_range(-0.074,0.074), y,0.046), Vector3(rng.randf_range(0.003,0.014),rng.randf_range(0.04,0.34),0.002), "896e51" if j == 0 else "252527")
	# Battens on the yard side and old iron hinge straps on the street.
	for y in [0.29,2.18]:
		_block(_leaf,Vector3(0.958,y,-0.079),Vector3(1.87,0.141,0.071),"4b4138",true)
		_block(_leaf,Vector3(0.435,y,0.066),Vector3(0.91,0.083,0.031),"392e29")
		var head := _block(_leaf,Vector3(0.891,y,0.066),Vector3(0.091,0.091,0.029),"473932")
		head.rotation.z = PI/4
		_round(_leaf,Vector3(0.021,y,0.071),0.031,0.031,0.207,"78644e")
		for x in [0.14,0.46,0.78]:
			_round(_leaf,Vector3(x,y,0.083),0.018,0.023,0.018,"937253").rotation.x = PI/2
	_block(_leaf,Vector3(0.96,1.25,-0.076),Vector3(0.126,2.34,0.067),"564636",true).rotation.z = -0.69
	for x in [-1.014,1.014]:
		_block(self,Vector3(x,1.3,0),Vector3(0.102,2.6,0.31),"51402f",true)
		_block(self,Vector3(x,0.15,0),Vector3(0.129,0.29,0.33),"363430")
	_block(self,Vector3(0,2.545,0),Vector3(2.15,0.118,0.33),"51402f",true)
	# The worn latch and the brass at hand height read against the cold timber.
	for side in [-1.0,1.0]:
		_block(_leaf, Vector3(1.596,1.005,side*0.06), Vector3(0.10,0.33,0.033), "2b2423")
		_round(_leaf, Vector3(1.60,1.05,side*0.101),0.035,0.037,0.11,"8c6a3e").rotation.x = PI/2
		_round(_leaf, Vector3(1.67,1.05,side*0.153),0.026,0.019,0.23,"c3965b").rotation.z = PI/2
		_round(_leaf, Vector3(1.60,.925,side*0.08),0.013,0.011,0.022,"130f0e").rotation.x = PI/2
	# A spring tongue on the latch side flicks the brass when the leaf moves.
	_block(_leaf,Vector3(1.831,1.401,.082),Vector3(.028,.165,.086),"68492e")
	_block(_leaf,Vector3(1.831,1.45,.156),Vector3(.037,.022,.083),"987447")
	# A bracket stands the bell clear of the frame.
	_block(self, Vector3(1.009,1.541,0.199),Vector3(0.07,0.23,0.08),"382c22")
	_block(self, Vector3(0.971,1.607,0.239),Vector3(0.21,0.037,0.087),"74573b")
	add_child(_bell)
	_bell.position = Vector3(0.898,1.591,0.248)
	_round(_bell,Vector3(0,-0.037,0),0.012,0.009,0.088,"d3a453")
	_round(_bell,Vector3(0,-0.091,0),0.033,0.072,0.043,"c99743")
	_round(_bell,Vector3(0,-0.161,0),0.071,0.085,0.101,"bd883c")
	_round(_bell,Vector3(0,-0.223,0),0.085,0.113,0.035,"d6a451")
	_round(_bell,Vector3(0,-0.244,0),0.116,0.115,0.016,"f5c579")
	_round(_bell,Vector3(0,-0.254,0),0.103,0.103,0.008,"443121")
	_bell.add_child(_hammer)
	_hammer.position.y = -0.19
	_round(_hammer,Vector3(0,-0.075,0),0.009,0.011,0.115,"836539")
	_round(_hammer,Vector3(0,-0.133,0),0.032,0.023,0.045,"c59251")
	var glint := OmniLight3D.new()
	glint.position = Vector3(0.56,1.75,0.73)
	glint.light_color = Color("ffd89e")
	glint.light_energy = 0.64
	glint.omni_range = 2.32
	add_child(glint)
	add_child(_stop)
	_stop.collision_layer = 1
	_stop.collision_mask = 0
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.99,2.54,0.16)
	collision.shape = box
	_stop.add_child(collision)
	collision.position.y = 1.27

func push(how: String) -> void:
	if opened:
		return
	mode = how
	opened = true
	swing(true)

func swing(passable: bool) -> void:
	if passable == admitting:
		return
	admitting = passable
	_since = 0.0
	_start_angle = _leaf.rotation.y
	_slam = false
	if admitting:
		_stop.collision_layer = 0
		shut = false
	else:
		_slam = mode == "loud" and _first_close
		_first_close = false

func tick(dt: float) -> void:
	if not opened:
		return
	elapsed += dt
	_since += dt
	if admitting:
		var t := minf(_since / (0.66 if _first_close else 0.41),1.0)
		var spring := maxf(0,_since-0.66)
		var recoil := sin(spring * 7.5) * exp(-spring * 3.8)
		_leaf.rotation.y = lerpf(_start_angle,ANGLE,1.0 - pow(1.0-t,2.0)) - recoil * (0.37 if mode == "loud" else 0.11)
	else:
		var t := minf(_since/(0.46 if _slam else 1.33),1.0)
		_leaf.rotation.y = lerpf(_start_angle,0.0,t*t if _slam else smoothstep(0.0,1.0,t))
		if not shut and t >= 1.0:
			shut = true
			_stop.collision_layer = 1
	var strength := 0.91 if mode == "loud" else 0.0
	var beat := elapsed
	if _slam and _since > 0.46:
		beat = _since-0.46
		strength = 0.32
	_bell.rotation.z = -strength * exp(-beat*1.68) * sin(beat*14.0)
	_hammer.rotation.z = strength * exp(-beat*1.3) * sin(beat*21.2)

func _make_wood() -> void:
	var image := Image.create(64,128,false,Image.FORMAT_L8)
	var weave := FastNoiseLite.new()
	weave.seed = 1743
	weave.frequency = 0.26
	for y in range(128):
		for x in range(64):
			var v := weave.get_noise_2d(x + sin(y*0.081),y*0.104)
			var val := clampf(0.865+0.38*v,0.42,1.0)
			image.set_pixel(x,y,Color(val,val,val))
	image.generate_mipmaps()
	_wood = ImageTexture.create_from_image(image)

func _part(parent: Node3D, pos: Vector3, mesh: PrimitiveMesh, color: String, wood: bool) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	var key := color + ("wood" if wood else "")
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(color)
		if wood:
			mat.albedo_texture = _wood
			mat.roughness = 0.95
		elif mesh is CylinderMesh:
			mat.metallic = 0.38
			mat.roughness = 0.45
			mat.emission_enabled = true
			mat.emission = Color(color)
			mat.emission_energy_multiplier = 0.125
		_materials[key] = mat
	mesh.material = _materials[key]
	obj.mesh = mesh
	obj.position = pos
	parent.add_child(obj)
	return obj

func _block(parent: Node3D, pos: Vector3, size: Vector3, color: String, wood := false) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	return _part(parent, pos, box, color, wood)

func _round(parent: Node3D, pos: Vector3, top: float, base: float, height: float, color: String) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.radial_segments = 12
	shape.rings = 1
	shape.top_radius = top
	shape.bottom_radius = base
	shape.height = height
	return _part(parent,pos,shape,color,false)
