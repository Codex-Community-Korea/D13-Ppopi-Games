extends "res://valley/forest.gd"

## South side of the logging hut. Both visits use the same seed, slope, trunks and verge.
## z increases downhill. Nav hints always sit on this surface, including between bends.
const LOWER_TREE := 146.0
const UPPER_TREE := 119.0
const REVISIT_START := 163.0
const REVISIT_END := 96.0
const PUMP_Z := 182.0
const ROAD_Z := 209.0
const LEFT := -55
const BACK := -17
const WIDTH := 111
const ROWS := 278
const BENDS := [
	Vector2(8, 0), Vector2(31, -8), Vector2(56, 7), Vector2(74, 10),
	Vector2(99, -5), Vector2(120, 6), Vector2(148, -7), Vector2(175, 0)
]
const BIRCH := Color("c1b698")
const BRONZE := Color("ba6e2d")
const SOIL := Color("88694c")
const SOD := Color("49533c")

var landmarks: Array[Vector3] = []
var dew: Array = []
var _fence_body: StaticBody3D
var _heights := PackedFloat32Array()

func build(_place: String, day: int, flags: Dictionary) -> void:
	_day = day
	_flags = flags
	_rng.seed = 181144
	_body = StaticBody3D.new()
	_body.name = "Woodland"
	add_child(_body)
	_materials_init()
	_grit.seed = 624
	_grit.frequency = .39
	_rise.frequency = .071
	_rise.seed = 1944
	_land()
	_limits()
	_points()
	_copse()
	_traces()
	_landmark(LOWER_TREE, 1, false)
	_landmark(UPPER_TREE, -1, true)
	_pack_firs()
	if day == 2:
		_clearing()
		_hamlet()
		_village()
		_drips()
		var house = preload("res://valley/hut.gd").mount(self, points.cabin_origin)
		house.set_door(false)
	_flush(self)

func center(z: float) -> float:
	for i in range(1, BENDS.size()):
		var a: Vector2 = BENDS[i-1]
		var b: Vector2 = BENDS[i]
		if z <= b.x:
			return lerpf(a.y, b.y, smoothstep(a.x, b.x, z))
	return 0.

func track(z: float, side := 0.) -> Vector3:
	var x := center(z) + side
	return Vector3(x, ground_at(x, z), z)

func heading(z: float, downhill: bool) -> float:
	var forward := track(z + 1.) - track(z - 1.)
	return atan2(-forward.x, -forward.z) if downhill else atan2(forward.x, forward.z)

func _points() -> void:
	yaw = PI
	trail_route.clear()
	for z in range(0, 191, 2):
		trail_route.append(track(z))
	points.cabin_origin = track(0)
	points.spawn = track(3.9)
	points.pump_base = track(PUMP_Z, -1.08)
	points.pump = track(PUMP_Z - .87, -.44)
	points.lookout = track(188.7, 1.62)
	points.lift = track(PUMP_Z - .58, -.70)
	points.threshold = track(.83)
	points.water_turn = points.pump
	points.solo_end = track(REVISIT_END)

func _surface(x: float, z: float, off: float, grit: float, rise: float) -> float:
	# The lane crosses a bench at the spring. Below the rail the slope falls to the road.
	var cut := smoothstep(7., 12., z) * (1. - smoothstep(166., 176., z))
	var hill := 8. + .148 * clampf(174. - z, 0., 164.)
	if z < 11.: hill = 8. + .148 * 164.
	hill = lerpf(hill, 8., smoothstep(169., 175., z))
	var verge := maxf(0., absf(off) - 2.75)
	var bank := (.18 + rise * .38) * verge + grit * .74 + rise * .94
	var floor_y := hill + cut * (bank * smoothstep(.14, 2.2, verge) + .035 * grit)
	# On the exposed bend, the fence looks over a terrace of smoking chimneys.
	var valley := smoothstep(2.51,15.,off)*smoothstep(43.,69.,z)*(1.-smoothstep(119.,152.,z))
	floor_y = lerpf(floor_y,9.14+rise*.47+grit*.19,valley)
	floor_y += smoothstep(6., 15., absf(off)) * (1. - cut) * (rise * 3. + grit * .65)
	floor_y = lerpf(floor_y, 0., smoothstep(191., 204., z))
	if z > 218.: floor_y += smoothstep(225.,251.,z) * (4.2 + rise * 4.1)
	return floor_y

func _land() -> void:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var indices := PackedInt32Array()
	for j in ROWS:
		var z := float(BACK + j)
		var middle := center(z)
		for i in WIDTH:
			var x := float(LEFT + i)
			var grit := _grit.get_noise_2d(x,z)
			var rise := _rise.get_noise_2d(x,z)
			var off := x - middle
			var h := _surface(x, z, off, grit, rise)
			_heights.append(h)
			v.append(Vector3(x,h,z))
			uv.append(Vector2(x,z)*.31 + Vector2(.239,.303)*h)
			var a := absf(off) + grit*.64 + rise*.33
			var w := 1.64 + .23*cos(z*.39)
			if z > 174. and z < 191.: w += 1.62
			var col := SOIL.lerp(LITTER, smoothstep(.49*w,w+.42,a))
			col = col.lerp(SOD, smoothstep(w-.1,w+1.94,a)*(.81+.26*rise))
			col = col.lerp(SHALE, smoothstep(6.,16.,a)*.46)
			if z > 191.:
				col = SOD.lerp(Color("796f61"), 1.-smoothstep(3.7,5.,absf(z-ROAD_Z)))
			c.append(_tone(col, 1.08 + grit*.21 + rise*.21))
			if i < WIDTH-1 and j < ROWS-1:
				var k := i + j*WIDTH
				indices.append_array(PackedInt32Array([k,k+1,k+WIDTH,k+1,k+WIDTH+1,k+WIDTH]))
	for i in v.size():
		var dx := _heights[maxi(0,i-1)] - _heights[mini(v.size()-1,i+1)]
		var dz := _heights[maxi(0,i-WIDTH)] - _heights[mini(v.size()-1,i+WIDTH)]
		n.append(Vector3(dx,2.,dz).normalized())
	data[Mesh.ARRAY_VERTEX]=v
	data[Mesh.ARRAY_NORMAL]=n
	data[Mesh.ARRAY_TEX_UV]=uv
	data[Mesh.ARRAY_COLOR]=c
	data[Mesh.ARRAY_INDEX]=indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	mesh.surface_set_material(0,_materials[0])
	var ground := MeshInstance3D.new()
	ground.mesh=mesh
	ground.name="South slope"
	add_child(ground)
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	_body.add_child(shape)

# Sample the collision mesh's two actual triangles, including the diagonal.
func ground_at(x: float, z: float) -> float:
	var u := clampf(x - LEFT, 0., WIDTH - 1.001)
	var v := clampf(z - BACK, 0., ROWS - 1.001)
	var i := floori(u) + floori(v)*WIDTH
	u -= floorf(u)
	v -= floorf(v)
	if u+v <= 1.:
		return _heights[i]*(1.-u-v) + _heights[i+1]*u + _heights[i+WIDTH]*v
	return _heights[i+1]*(1.-v) + _heights[i+WIDTH]*(1.-u) + _heights[i+WIDTH+1]*(u+v-1.)

func _limits() -> void:
	# Collision layer 4 stops feet without retracting the camera against an invisible wall.
	var solid := _body
	_fence_body = StaticBody3D.new()
	_fence_body.name = "Bank edges"
	_fence_body.collision_layer = 4
	_fence_body.collision_mask = 0
	add_child(_fence_body)
	_body = _fence_body
	var start := 0 if _day==2 else int(REVISIT_END)-4
	var finish := 192 if _day==2 else int(REVISIT_START)+5
	for side in [-1,1]:
		var last := track(start,5.45*side)
		for z in range(start+2,finish+1,2):
			var width := 4.25 + (1.2 if z<=10 or z>=174 else .21*sin(z*.27))
			var next := track(z, side*width)
			_limit(last,next,2.48)
			last = next
	_limit(track(start,-6.),track(start,6.),2.1)
	_limit(track(finish,-6.),track(finish,6.),2.1)
	_body = solid

func _copse() -> void:
	for i in 6: _boughs.append(_fir_mesh(i>=3))
	for z in range(-15, 204, 3):
		for x in range(-52, 54, 3):
			if _r(0.,1.) > .55: continue
			var p := _on(Vector3(x+_r(-1.,1.),0,z+_r(-1.,1.)))
			var off := p.x-center(p.z)
			if absf(off) < 5.2: continue
			if p.z < 11. and absf(p.x)<9.: continue
			if p.z > 158. and absf(p.x) < 10.+(p.z-158.)*.37: continue
			if off>0. and p.z>45. and p.z<115. and off<38.: continue
			if absf(off)<8. and _r(0.,1.)<.19:
				_tree(p,_r(5.,9.),_r(0.,1.)<.58)
			else:
				_spruce(p, _r(7.4,16.), absf(off)<10.)
	for z in range(7,179,4):
		for side in [-1,1]:
			var p := track(z+_r(-1.8,1.8), side*_r(4.3,6.1))
			if p.x>center(p.z) and z>48 and z<110: continue
			var size := _r(.47,1.35)
			_slab(p,size,size*_r(.64,1.54),size*.86,_r(-.42,.21),SHALE,true)
	_hills()
	for i in range(88):
		var z := _r(67.,118.)
		_spruce(_on(Vector3(_r(41.,54.),0,z)),_r(4.,10.),false)
	for i in range(-44,48,2):
		_spruce(_on(Vector3(i,0,_r(232.,242.))),_r(7.,14.),false)

func _hills() -> void:
	# Overlapping wooded shoulders instead of a flat vertical backdrop at the village.
	for row in 3:
		var last: Array[Vector3]=[]
		var ink: Color=[Color("415651"),Color("485e60"),Color("5c7279")][row]
		for x in range(-137,141,3):
			var rough := _rise.get_noise_2d(x,row*51.)
			var height := 12.+row*5.4+4.03*sin(.061*x+row*2.4)+3.9*rough
			var z := 241.+row*21.+2.76*rough
			var edge: Array[Vector3]=[]
			for step in 5:
				var f:=step*.25
				var p:=Vector3(x,lerpf(-3.,height,f),z+f*15.)
				p.z+=.87*cos(x*.12+step*2.24)
				edge.append(p)
				if last and step>0:
					_poly(last[step-1],edge[step-1],p,last[step],_tone(ink,.79+.21*f+rough*.084))
			if row<2:
				for j in 5:
					var base := edge[-1]+X*(j-2)*.69-Y*.77
					var tip := base+Y*_r(.96,2.69)
					_poly(base-X*.64,base+X*.64,tip,tip,_tone(ink,_r(.76,1.16)))
			last=edge

func _hamlet() -> void:
	for entry in [[24.,90.,5.6],[33.,84.,6.2],[29.,105.,6.7],[19.,100.,5.3],[38.,95.,4.7],[35.,110.,5.25]]:
		var p:=_on(Vector3(entry[0],0.,entry[1]),-.34)
		var spin:=PI+.47
		_house(p,spin,6.9,6.7,entry[2],Color("ad967b"),false)
		var chimney:=p+Basis(Y,spin)*Vector3(1.66,entry[2]+2.94,-1.94)
		_smoke(chimney,.72)
	# A pair of fields between the roofs and the treeline.
	for i in 5:
		var p:=Vector3(25.+i*2.,9.18,72.)
		_box(p,Vector3(1.83,.11,9.),_tone(SOIL,.82+.063*i))

func _smoke(at: Vector3, width: float) -> void:
	var smoke := _puffs(at,Color("c0bcb1"),width,37,7.34)
	smoke.initial_velocity_min=.64
	smoke.initial_velocity_max=1.37
	smoke.gravity=Vector3(.24,.061,-.049)
	smoke.spread=12.
	smoke.color_ramp.set_color(0,Color(1.,1.,1.,.16))
	smoke.scale_amount_min=.49*width
	smoke.scale_amount_max=1.39*width

func _traces() -> void:
	for i in 1050:
		var z := _r(4.,189.)
		var p := track(z,(-1. if i%2==0 else 1.)*_r(1.72,4.74))
		if z>173. and absf(p.x)<3.35: continue
		_fringe(p,6,_r(.52,1.24))
		if i%5==0: _bracken(p,_r(.27,.74))
	for i in 2350:
		var z := _r(2.,189.)
		var edge := _r(.32,3.8) if i%7 else _r(-.12,1.2)
		var p := track(z,edge*(-1 if i%2==0 else 1))
		_litter(p,0.)
		if i%9==0:
			_stone(p,_r(.027,.166),_r(.021,.087),_tone(SHALE,_r(.78,1.44)))
	for z in range(6,171):
		for side in [-1,1]:
			var offset: float = side*(.67+.082*sin(z*.32))
			var a := track(z,offset)
			var b := track(z+_r(.58,1.),offset)
			var width := _r(.038,.16)
			_poly(_on(a-X*width,.015),_on(a+X*width,.015),_on(b+X*width*.58,.015),_on(b-X*width*.58,.015),_tone(MUD,_r(.91,1.26)))
	# Split rails, sawn timber, a stacked dry-stone wall and a small runnel at the bend.
	for z in [49,53,57,61,65,69,73,77,81,85,89,93]:
		_rails(track(z,3.37),track(z+4,3.37),.84)
	for z in [15,37,84,133,157]:
		var side := 1 if z==15 or z==157 else -1
		var at := track(z,side*3.48)
		var axis := (track(z+1)-track(z-1)).normalized()
		for j in 3:
			for k in 4-j:
				var end := at+X*side*(k*.25+j*.125)+Y*(.14+j*.22)
				_tube(end-axis*1.55,end+axis*1.55,.126,.122,TAR,9)
				for signum in [-1,1]:
					var tip: Vector3 = end+axis*1.56*signum
					_tube(tip,tip+axis*signum*.006,.098,.114,PINE,9)
		_solid(at+Y*.39+X*.36*side,Vector3(1.,.78,3.24),Basis(Y,atan2(axis.x,axis.z)))
	for z in range(95,109):
		for j in range(3):
			var at := track(z+j*.22,-3.38)
			_slab(at+Y*(j*.21),.39,.28,.62,-.28,_tone(SHALE,_r(.83,1.28)))
	for z in range(95,109,2):
		var dir := track(z+2.)-track(z)
		_solid(track(z+1.,-3.48), Vector3(.62,1.58,dir.length()), Basis(Y, atan2(dir.x,dir.z)))
	for z in [11.,29.,59.,76.,99.,123.,150.,164.,178.]:
		_puddle(track(z, _r(-1.,1.)),_r(.31,.66))

func _puddle(at: Vector3, size: float) -> void:
	# Contact shadows on the ground use a vertex-only surface. Keep water's UVs separate.
	_start_layer("Still water %d" % _layers.size())
	var water := Color(.46,.62,.66,.37)
	for i in 19:
		var a := TAU*i/19.
		var b := TAU*(i+1)/19.
		var p := _on(at+Vector3(cos(a)*size,0,sin(a)*size*.79),.024)
		var q := _on(at+Vector3(cos(b)*size,0,sin(b)*size*.79),.024)
		_poly(at+Y*.024,q,p,p,water,3)
		if i%4==0: _line(p,p.lerp(q,.79),.008,Color("a9b6b0"))
	_end_layer()

func _landmark(z: float, side: int, high: bool) -> void:
	# A forked silver birch, then a wind-bent rowan. No painted waypoint or inscription.
	var root := track(z,side*2.16)
	landmarks.append(root)
	var bark := Color("625144") if high else BIRCH
	var elbow := root + Vector3(-side*.18,1.47,.01)
	var fork := root + Vector3(side*.14,2.31,.22)
	_tube(root-Y*.17,elbow,.304,.21,bark,12)
	_tube(elbow,fork,.21,.185,bark,11)
	_solid(root+Y*1.41,Vector3(.54,3.1,.53))
	for j in 11:
		var v := Basis(Y,j*2.4).x
		_tube(root+Y*.36,_on(root+v*_r(.55,1.04),-.03),.12,.027,_tone(bark,.79),6)
	if not high:
		for j in 27:
			var f := _r(.12,.97)
			var at := root.lerp(elbow,f)
			if j%3==0: at = elbow.lerp(fork,f)
			var axis := Basis(Y,j*2.4)
			var front := at+axis.x*(.303-.091*f)
			_line(front-axis.z*.062,front+axis.z*.063+Y*.012,_r(.014,.037),TAR)
	for k in 2:
		var top := fork+Vector3((-1.42 if k==0 else 1.17)*side,4.98-k*.83,.33-k*.56)
		_tube(fork,top,.158-k*.032,.032,bark,9)
		for j in 11:
			var a := fork.lerp(top,.12+j*.076)
			var axis := Basis(Y,2.39*j+1.27*k)
			var b := a+axis.x*_r(.62,1.67)+Y*_r(.27,.83)
			var tip := b+axis.x*.84+axis.z*.15+Y*_r(.54,1.05)
			_tube(a,b,.068,.029,_tone(bark,.79),6)
			_tube(b,tip,.033,.007,TAR,5)
			_tube(b,tip+axis.z*.62-Y*.42,.02,0.,TAR,5)
			for i in (31 if high else 18):
				var leaf := tip+Vector3(_r(-.84,.84),_r(-.65,.65),_r(-.69,.69))
				var hue := Color("a34824") if high else Color("c39845")
				_poly(leaf,leaf+Y*.128-X*.106,leaf+Z*.14+X*.18,leaf+Z*.14+X*.18,_tone(hue,_r(.68,1.38)),2)
	for j in 79:
		_litter(root+Vector3(_r(-1.3,1.3),0,_r(-1.8,1.8)),.007)
	if _day==2: _wind(fork+Y*1.67,Vector3(2.6,.39,1.9),BRONZE,12)

func _clearing() -> void:
	for i in range(-4,5):
		for j in range(-4,5):
			var p: Vector3 = points.pump_base+Vector3(.38*i,.005,j*.32)
			_box(p, Vector3(.362,.029,.309),_tone(Color("666964"),_r(.72,1.26)))
	_solid(points.pump_base+Y*.66,Vector3(.32,1.39,.37))
	_rails(track(191.,-5.4),track(191.,5.4),.79)
	_rails(track(176.,-4.),track(186.,-4.),.87)
	for side in [-1,1]:
		for i in range(6):
			var at := track(187.+_r(-2.1,3.8),side*_r(3.66,5.32))
			_slab(at,_r(.45,.89),_r(.36,1.13),_r(.37,.85),.26,SHALE,true)
	for z in [176,181,185]:
		_bracken(track(z,3.45),.83)

func _village() -> void:
	_box(Vector3(0,.012,ROAD_Z),Vector3(111,.028,7.4),Color("786456"))
	for dz in [-1.66,-.21,1.39]:
		_box(Vector3(0,.031,ROAD_Z+dz),Vector3(111,.012,.162),Color("504436"))
	for i in range(-5,6):
		var x := 9.3*i+_r(-.64,.64)
		var front := Vector3(x,-.05,219.+_r(-1.6,2.8))
		var colors := [Color("b69c77"),Color("9b8268"),Color("a9a593"),Color("827163")]
		_house(front, PI+_r(-.12,.12),_r(6.2,8.6),7.8,_r(3.47,5.7),colors[(i+5)%4],i%3==0)
		if i%2==0:
			_smoke(front+Vector3(-1.7,7.04,2.14),.69)
	for i in range(-4,5):
		var p := Vector3(i*12,0.,213.75)
		_pole(p,p+X*12)
		if absi(i)>1:_fence(p+X*.53,p+X*10.7,.88)
	for i in 152:
		var p := Vector3(_r(-44.,44.),0.,_r(194.,203.))
		_fringe(_on(p),7,.78)

func _drips() -> void:
	# Individual residual drops from the canopy, never a second rain shower.
	for z in [16.,34.,47.,87.,105.,119.,146.,158.]:
		var root := track(z,1.84 if int(z)%2==0 else -1.96)
		for i in 4:
			var source := root + Vector3(_r(-.58,.58),0.,_r(-1.,1.))
			_start_layer("Dew%d" % dew.size())
			_tube(V,Y*.059,.011,.001,Color("c6d6d3"),5,1)
			_end_layer()
			var bead: Node3D = _layers["Dew%d" % dew.size()]
			dew.append([bead,_on(source,.019),_r(.0,2.78),_r(2.9,5.3)])
			bead.visible=false

func _process(dt: float) -> void:
	_clock += dt
	for drop in dew:
		var t := fposmod(_clock+drop[2],drop[3])
		drop[0].visible = t < .8
		if t < .8: drop[0].position=drop[1]+Y*(3.14-4.9*t*t)
