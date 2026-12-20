extends "res://opening/valley/region.gd"

## All moving parts are children of the current map. No node is added to a character rig.
const ENAMEL := Color("497a77")
const TRIM := Color("b3b9ab")
const COPPER := Color("bb854d")
const SCALE := Color("875636")
const CAST := Color("2e504b")
const HANDLE := Vector3(.612, -.058, 0)
const JET := Vector3(0, .994, -.522)
const LANDING := Vector3(0, .026, -.522)
const GRIP := Vector3(0, .22, 0)
const BAIL := Vector3(0, .286, 0)
const MUG := Vector3(1.406,.821,-1.075)
const POT := Vector3(1.756,.82,-1.135)
const WIRE := Vector3(0,.388,0)
const SPOUT := Vector3(-.269,.227,.063)
const STORED := Vector3(-.885,.012,-2.249)
const EMPTY := Vector3(-1.39,.015,2.836)
const WAIT_OUT := Vector3(-1.762,0,2.66)
const BY_TABLE := Vector3(1.60,0,-2.38)
const WET_LEATHER := """
shader_type spatial;
render_mode depth_draw_never;
uniform float damp;
varying float stain;
void vertex() {
	stain = smoothstep(.069, .144, -VERTEX.z + .012 * sin(VERTEX.x*211.0));
	VERTEX += NORMAL * .00052;
}
void fragment() {
	ALBEDO = vec3(.031,.016,.012);
	ROUGHNESS = .16;
	SPECULAR = .63;
	ALPHA = .78 * stain * damp;
}
"""

var pail: Node3D
var bail: Node3D
var water: Node3D
var lever: Node3D
var drip: Array[Node3D] = []
var spray: Array[Node3D] = []
var flow: Node3D
var wave: Node3D
var kettle: Node3D
var towel: Node3D
var satchel: Node3D
var dusk: Node3D
var sunbeam: OmniLight3D
var spot: Node3D
var wet: ShaderMaterial
var overshoe: MeshInstance3D
var block: StaticBody3D
var base := Vector3.ZERO
var level := 0.

func mount(g) -> void:
	_rng.seed = 1811
	_materials = g.stage._materials
	_body = g.stage._body
	_bucket()
	if g.r.place == "spring":
		base = g.pts.pump_base
		_station()
	else:
		_room(g)
	if g.r.place=="spring" or g.r.step==4:
		# A scene-owned film of water. The actor's mesh, material and rig stay intact.
		overshoe=MeshInstance3D.new()
		overshoe.name="Wet leather"
		overshoe.mesh=g.hero.boot[1].mesh
		overshoe.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wet=ShaderMaterial.new()
		wet.shader=Shader.new()
		wet.shader.code=WET_LEATHER
		overshoe.material_override=wet
		add_child(overshoe)
		boot(g.hero,1. if g.r.step>0 else 0.)
	_flush(self)

func boot(emil, damp: float) -> void:
	if overshoe==null:return
	overshoe.visible=damp>.005
	if overshoe.visible:
		overshoe.global_transform=emil.boot[1].global_transform
		overshoe.layers=emil.boot[1].layers
		wet.set_shader_parameter("damp",damp)

func _piece(id: String, parent: Node3D, pos := V) -> Node3D:
	_end_layer()
	var item: Node3D = _layers[id]
	if parent != self: item.reparent(parent,false)
	item.position = pos
	return item

func _room(g) -> void:
	kettle = g.stage._layers.Kettle
	towel = g.stage._layers.Napkin
	var home: bool = g.r.flags.get("water_home",false)
	if g.r.step in [0,3,5]:g.stage._layers.BreakfastSeat.position.x=.72
	towel.visible=g.r.step!=2 and not g.r.flags.get("towel_packed",false)
	if home:
		park(STORED)
		fill(1.)
	if g.r.step >= 10: return
	if g.r.step in [0,3,5]:
		park(EMPTY,0.)
		kettle.position=POT
		_mug(MUG,Color("9db0a6"))
		for i in 3: drip.append(_drop("Last%d" % i,.012))
	else:
		_start_layer("Sundown")
		for i in 4:
			var top := Vector3(1.19+i*.39,2.21,-3.478)
			var bottom := Vector3(.55+.39*i,.022,1.724)
			_poly(top,top+X*.296,bottom+X*.37,bottom, Color(.97,.58,.23,.055),3)
			_poly(bottom,bottom+X*.37,bottom+Vector3(.43,0,-1.34),bottom+Vector3(.12,0,-1.34),Color(.96,.59,.25,.16),3)
		dusk=_piece("Sundown",self)
		sunbeam=OmniLight3D.new()
		dusk.add_child(sunbeam)
		sunbeam.position=Vector3(1.36,1.93,-2.88)
		sunbeam.light_color=Color("ffb267")
		sunbeam.light_energy=1.55
		sunbeam.omni_range=4.38
		dusk.visible=g.r.step!=2
		if g.r.step != 2:
			satchel=g.hero.make_bag("emil")
			add_child(satchel)
			satchel.position=g.pts.table+Vector3(-.085,.834,-.048)
			satchel.rotation.y=-.32
			_start_layer("Frayed hem")
			_line(Vector3(-.127,.031,.061),Vector3(-.028,.008,.075),.014,Color("271d17"))
			for i in 7:
				var at := Vector3(-.121+.013*i,.029-.0026*i,.074)
				_line(at,at+Vector3(-.003,-.017,.007),.0028,CLOTH)
			_piece("Frayed hem",satchel)
			towel.position=g.pts.table+Vector3(-.48,.831,.289)

func jet(strength: float, t: float, kick: float, shoe: Vector3) -> void:
	flow.visible=strength>.02
	var reach := .996-(LANDING.y+water.position.y)
	if flow.visible:flow.scale=Vector3(strength,reach*minf(1.,strength*2.8),strength)
	var from := base + LANDING + Y*water.position.y
	if kick>.01:
		spot.position=Vector3(shoe.x,base.y+.023,shoe.z)
		spot.visible=true
	for i in spray.size():
		var bead := spray[i]
		var phase := fposmod(t*2.38+float(i)*.213,1.)
		bead.visible=flow.visible and phase<strength
		if not bead.visible: continue
		var angle := 2.4*i
		var to := from+Vector3(cos(angle),0,sin(angle))*(.058+.043*(i%3))
		var origin:=from
		if i%3!=0 and kick>0.:
			origin=origin.lerp(base+LANDING+Vector3(.135,.319,-.018),kick)
			to=to.lerp(shoe+Vector3(.083*cos(angle),0,.058*sin(angle)),kick)
		bead.position=origin.lerp(to,phase)+Y*(.49+.17*(i%3))*phase*(1.-phase)

func _bucket() -> void:
	_start_layer("Enamel")
	_tube(V,Y*.324,.124,.165,ENAMEL,24,0,false)
	_tube(V,Y*.018,.126,.128,TRIM,24)
	for spec in [[.016,.129],[.054,.135],[.28,.162],[.316,.171]]:
		_tube(Y*spec[0],Y*(spec[0]+.013),spec[1],spec[1],TRIM,24,0,false)
	for s in [-1,1]:
		var ear: Vector3 = BAIL+Z*.156*s
		_tube(ear,ear+Z*.024*s,.023,.022,IRON,9)
		_tube(ear+Z*.024*s,ear+Z*.028*s,.011,.011,COPPER,9)
	for i in 13:
		var v := Basis(Y,_r(-PI,PI)).x
		var b := v*.163+Y*_r(.26,.316)
		_line(b,b-(Y+v*.12)*_r(.008,.036),.009,SCALE)
	pail = _piece("Enamel",self)
	block=StaticBody3D.new()
	block.name="Resting pail"
	block.collision_layer=0
	block.collision_mask=0
	var shape:=CollisionShape3D.new()
	shape.shape=CylinderShape3D.new()
	shape.shape.radius=.162
	shape.shape.height=.331
	shape.position.y=.169
	add_child(block)
	block.add_child(shape)
	_start_layer("Bail")
	for side in [-1,1]:
		var prev: Vector3 = Z*.172*side
		for i in range(1,10):
			var a := PI*i/18
			var to := Vector3(0,.22*sin(a),side*(.059+.113*cos(a)))
			_tube(prev,to,.0055,.0055,TRIM,6)
			prev=to
	_tube(GRIP-Z*.075,GRIP+Z*.075,.018,.018,WOOD,12)
	bail = _piece("Bail",pail,BAIL)
	_start_layer("Water")
	_tube(-Y*.005,V,.156,.156,Color("5d8182"),24)
	_tube(V,Y*.002,.151,.151,Color(.68,.84,.86,.28),24,3)
	water = _piece("Water",pail)
	_start_layer("Ripple")
	for i in 16:
		var p := Basis(Y,TAU*i/16).x*.121
		var q := Basis(Y,TAU*(i+1)/16).x*.121
		_line(p,q,.004,Color("c4d0c6"))
	wave = _piece("Ripple",water,Y*.004)
	fill(0.)
	pail.visible=false

func fill(value: float, ripple := 0.) -> void:
	level=clampf(value,0.,1.)
	water.visible=level>.002
	water.position.y=.021+level*.247
	var scale_xz := .791+.202*level
	water.scale=Vector3(scale_xz,1,scale_xz)
	wave.visible=ripple>0. and ripple<1.
	wave.scale=Vector3.ONE*(.16+.86*ripple)

func grip() -> Vector3:
	return bail.to_global(GRIP)

func hold_at(at: Vector3, yaw_angle: float, sway: float) -> void:
	if block.collision_layer!=0:block.collision_layer=0
	pail.visible=true
	pail.rotation=Vector3(sway,yaw_angle,0)
	bail.rotation.z=0.
	pail.global_position=at-pail.global_basis*(BAIL+GRIP)
	water.rotation.x=-sway

func park(at: Vector3, angle := .84) -> void:
	block.global_position=at
	block.collision_layer=4
	pail.visible=true
	pail.global_position=at
	pail.rotation=V
	water.rotation=V
	bail.rotation.z=angle

func _station() -> void:
	_local(base)
	_tube(V,Y*.073,.255,.234,Color("59594f"),14)
	_tube(Y*.073,Y*.162,.194,.134,IRON,14)
	_tube(Y*.141,Y*1.392,.113,.089,CAST,16)
	for spec in [[.13,.143],[.22,.126],[.94,.123],[1.14,.134],[1.32,.12],[1.39,.134]]:
		_tube(Y*spec[0],Y*(spec[0]+.032),spec[1],spec[1],IRON,14)
	_tube(Y*1.421,Y*1.465,.121,.052,CAST,14)
	_tube(Y*1.465,Y*1.507,.031,.021,COPPER,10)
	for k in 6:
		var at := Basis(Y,TAU*k/6).x*.158
		_tube(at+Y*.079,at+Y*.101,.018,.018,TRIM,6)
	for i in 32:
		var dir := Basis(Y,_r(0.,TAU)).x
		var spot_h := _r(.26,1.37)
		var q := dir*(.115-(spot_h-.141)*.019)+Y*spot_h
		_line(q,q-(Y-dir*.021)*_r(.013,.055),_r(.004,.012),_tone(SCALE,_r(.68,1.1)))
	var pipe := Vector3(0,1.067,-.424)
	_tube(Y*1.06,pipe,.083,.067,CAST,13)
	_tube(pipe+Z*.026,pipe-Z*.103,.068,.064,CAST,12)
	_tube(pipe-Z*.097+Y*.046,JET,.063,.047,CAST,12)
	_tube(JET,JET+Y*.028,.052,.053,COPPER,12,0,false)
	_tube(JET+Y*.003,JET+Y*.004,.041,.04,TAR,12)
	var fulcrum := Vector3(.047,1.278,0)
	for s in [-1,1]:
		_tube(fulcrum,fulcrum+Z*.112*s,.047,.048,IRON,9)
		_tube(fulcrum+Z*.108*s,fulcrum+Z*.118*s,.024,.022,COPPER,7)
	_local()
	_start_layer("PumpArm")
	_tube(V,X*.322,.029,.021,IRON,9)
	_tube(X*.31,HANDLE,.022,.018,IRON,9)
	_tube(HANDLE-Z*.108,HANDLE+Z*.108,.022,.023,WOOD,10)
	for side in [-1,1]:
		var end: Vector3 = HANDLE+Z*.102*side
		_tube(end,end+Z*.012*side,.024,.025,COPPER,10)
	lever = _piece("PumpArm",self,base+fulcrum)
	lever.rotation.z=.18
	_start_layer("Stream")
	_tube(V,-Y,.026,.016,Color(.52,.78,.84,.74),10,3)
	_tube(-X*.012,-Y-X*.006,.007,.004,Color("c3d5d0"),6,1)
	flow = _piece("Stream",self,base+JET)
	flow.visible=false
	for i in 38: spray.append(_drop("Splash%d" % i,.0035+.0025*(i%3)))
	_start_layer("DampToe")
	_disc(V,.093,.113,Color("334341"),.13,12)
	spot = _piece("DampToe",self)
	spot.visible=false

func _drop(id: String, r: float) -> Node3D:
	_start_layer(id)
	_tube(-Y*r,Y*r*.23,r*.12,r*.84,Color(.46,.72,.83,.77),7,3)
	_tube(Y*r*.23,Y*r*1.48,r*.84,.0,Color(.69,.84,.9,.66),7,3)
	_tube(-Y*r*.11,Y*r*.39,r*.53,r*.39,Color("a5c3ce"),6,1)
	var item := _piece(id,self)
	item.visible=false
	return item
