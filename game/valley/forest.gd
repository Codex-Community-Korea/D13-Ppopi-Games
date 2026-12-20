extends "res://opening/valley/region.gd"

# The road, a broken crossing, then the uphill skid trail. Heights are metres.
var trail_route: Array[Vector3] = [
	Vector3(0,0,24), Vector3(0,0,7), Vector3(5,0,7.8), Vector3(10,.6,9),
	Vector3(17,2,12), Vector3(24,3.2,14), Vector3(30,4.4,12), Vector3(35,5.9,7),
	Vector3(36,7.7,-1), Vector3(33,9,-7), Vector3(26,10.5,-12), Vector3(22,11.6,-18),
	Vector3(23,12.8,-26), Vector3(29,14,-30), Vector3(36,15.4,-32),
	Vector3(42,16,-37), Vector3(42,16,-43.1)
]
const LABELS := ["spawn","bridge","","bend","","","log","","","","tracks","","fence","","cloth","","cabin"]
const STRIDE := 145
const DEPTH := 197
const BASE_X := -14.0
const BASE_Z := -61.0
const MUD := Color("68523e")
const LITTER := Color("543d2c")
const MOSS := Color("424734")
const LICHEN := Color("606048")
const SHALE := Color("4c5050")
const OAK := Color("402f27")
const FIR := Color("20342e")

var _grade := PackedFloat32Array()
var _grit := FastNoiseLite.new()
var _rise := FastNoiseLite.new()
var _forest_mat: StandardMaterial3D
var _boughs : Array[ArrayMesh] = []
var _stands := {}

func approach_only() -> bool:
	return false

func _trail() -> void:
	for i in trail_route.size():
		if LABELS[i] != "":
			points[LABELS[i]]=trail_route[i]
	points.cabin_origin=Vector3(42,16,-44)
	_point("refugee1",-1.6,20)
	_point("refugee2",1.8,17)
	_point("refugee3",-1.4,15)
	_point("refugee4",1.7,10.6)
	_point("refugee5",-1.58,9)
	_point("refugee6",1.89,7.13)
	_point("poster",-2.25,13.1)
	_grit.seed = 501
	_grit.fractal_octaves = 4
	_grit.frequency = .58
	_rise.seed = 44
	_rise.frequency = .091
	_rise.fractal_octaves = 3
	_ground_mesh()
	_edges()
	if approach_only():
		_riverbed()
		_roadblock()
	else:
		_limit(Vector3(11,-.5,4.8),Vector3(11,3,16),2.7)
		for i in 9:
			var base:=Vector3(10-sin(i*.56)*2,0,4+i*1.7)
			_slab(_on(base,-.8),3.1,6.6+sin(i*.91),2.9,.37*i,SHALE)
	_ridgeline()
	_wilds()
	_dressing()
	if not approach_only():
		_skid_trail()
		_yard_and_banks()
	_pack_firs()
	for i in [5,8,11,14]:
		_wind(trail_route[i]+Y*4,Vector3(8,1.4,6),Color("99633b"),28)

# Return signed lateral displacement, grade and segment fraction in a single projection.
func _road_info(x:float,z:float) -> Vector3:
	var best := INF
	var res := V
	for i in trail_route.size()-1:
		var p := trail_route[i]
		var h := trail_route[i+1]-p
		var s := clampf(((x-p.x)*h.x+(z-p.z)*h.z)/(h.x*h.x+h.z*h.z),0,1)
		var dx := x-p.x-s*h.x
		var dz := z-p.z-s*h.z
		var d := dx*dx+dz*dz
		if d >= best: continue
		best = d
		res = Vector3(sqrt(d)*(-1 if h.x*dz < h.z*dx else 1),p.y+s*h.y,i+s)
	if z>23 and absf(x)<8:
		res=Vector3(x,0,0)
	return res

# Shared terrain and collision vertices. Sample the same diagonal as the triangles underfoot.
func ground_at(x:float,z:float) -> float:
	var u:=clampf((x-BASE_X)*2,0,STRIDE-1.001)
	var v:=clampf((z-BASE_Z)*2,0,DEPTH-1.001)
	var i:=floori(u)+floori(v)*STRIDE
	u-=floorf(u)
	v-=floorf(v)
	if u+v<=1:
		return _grade[i]*(1-u-v)+_grade[i+1]*u+_grade[i+STRIDE]*v
	return _grade[i+1]*(1-v)+_grade[i+STRIDE]*(1-u)+_grade[i+STRIDE+1]*(u+v-1)

func _on(p:Vector3,h:float=0) -> Vector3:
	p.y=ground_at(p.x,p.z)+h
	return p

func _floor_y(x:float,z:float,r:Vector3,f:float,g:float) -> float:
	var a:=absf(r.x)
	if x<=6 and z>=4:
		return (f*1.4+g)*smoothstep(5.25,9,absf(x))
	if x<14 and z<5 and z>-10:
		return -6.65
	if x<=13 and z<=-10:
		return maxf(0,absf(x)-4)*(.31+.26*g)+smoothstep(3,7,absf(x))*f*.8
	var h:=r.y
	var d:=maxf(0,a-2.13)
	var rise:=(.48+g*.41)*d
	if r.x<0 and r.z<12.1:
		rise=-.68*d
	h+=(f*.54+g*.68)*smoothstep(1.12,3.82,a)+rise
	if z>-10 and z<5:
		h=lerpf(-6.4,h,smoothstep(13,23,x))
	elif z<=-10 and x<19:
		h=lerpf(maxf(0,x-4)*(.31+.26*g)+f*.8,h,smoothstep(13,19,x))
	if x>5 and x<10 and z>4:
		h*=smoothstep(5,9,x)
	# The final sidehill is levelled for the sawing yard and the hut.
	var pad:=maxf(maxf(absf(x-42.0)-7,absf(z+46.5)-7.5),0)
	var verge:=(pad*.37+f*.43+g*.71)*smoothstep(.0,1.9,pad)
	h=lerpf(h,16+verge,smoothstep(37.1,41.5,-z)*smoothstep(27,35,x))
	return lerpf(16,h,smoothstep(.0,3.0,pad))

func _ground_mesh() -> void:
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	var pos:=PackedVector3Array()
	var norms:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var shades:=PackedColorArray()
	var faces:=PackedInt32Array()
	for j in DEPTH:
		var z:=BASE_Z+j*.5
		for i in STRIDE:
			var x:=BASE_X+i*.5
			var r:=_road_info(x,z)
			var f:=_grit.get_noise_2d(x,z)
			var g:=_rise.get_noise_2d(x,z)
			var y:=_floor_y(x,z,r,f,g)
			_grade.append(y)
			pos.append(Vector3(x,y,z))
			uv.append(Vector2(x,z)*.31+Vector2(.239,.303)*y)
			var width:=2.23 if r.z<=1.5 else 1.31+.24*cos(r.z*3.81)
			if x<14 and z<=-10: r.x=x*.61
			var a:=absf(r.x)+f*.56+g*.24
			var col:=MUD.lerp(LITTER,smoothstep(.65*width,width+.13,a))
			col=col.lerp(MOSS,smoothstep(width+.05,width+1.7,a)*(.67+.46*g))
			col=col.lerp(SHALE,smoothstep(3.9,8,a))
			var woodlot:=smoothstep(35,41,-z)*smoothstep(26,34,x)
			col=col.lerp(LITTER.lerp(MOSS,.48+f*.32),woodlot*smoothstep(1.2,3.5,a))
			if absf(x)<16 and z<5 and z>-12:
				col=col.lerp(Color("363d3b"),smoothstep(3.8,7,absf(x)))
			var streak:=absf(a-width*.51)
			var shade:=1.13+f*.28+g*.12-.18*smoothstep(.21,.0,streak)
			shades.append(_tone(col,shade))
			if i==STRIDE-1 or j==DEPTH-1: continue
			var k:=i+j*STRIDE
			faces.append_array(PackedInt32Array([k,k+1,k+STRIDE,k+1,k+STRIDE+1,k+STRIDE]))
	for i in pos.size():
		var dx:=_grade[maxi(0,i-1)]-_grade[mini(pos.size()-1,i+1)]
		var dz:=_grade[maxi(0,i-STRIDE)]-_grade[mini(pos.size()-1,i+STRIDE)]
		norms.append(Vector3(dx,1,dz).normalized())
	data[Mesh.ARRAY_VERTEX]=pos
	data[Mesh.ARRAY_NORMAL]=norms
	data[Mesh.ARRAY_TEX_UV]=uv
	data[Mesh.ARRAY_COLOR]=shades
	data[Mesh.ARRAY_INDEX]=faces
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	_forest_mat=_materials[0].duplicate()
	_forest_mat.roughness=.73
	mesh.surface_set_material(0,_forest_mat)
	var land:=MeshInstance3D.new()
	land.mesh=mesh
	land.name="Scree and clay"
	add_child(land)
	var floor_shape:=CollisionShape3D.new()
	floor_shape.shape=mesh.create_trimesh_shape()
	_body.add_child(floor_shape)

func _limit(a:Vector3,b:Vector3,h:float=.92) -> void:
	var dir:=b-a
	var right:=dir.cross(Y).normalized()
	var frame:=Basis(right,right.cross(dir.normalized()),-dir.normalized())
	_solid((a+b)*.5-Y*.35,Vector3(.23,1.4+2*h,dir.length()+.25),frame)

var _detour: CollisionShape3D

func clear_detour():
	if is_instance_valid(_detour):_detour.set_deferred("disabled",true)

func _edges() -> void:
	_limit(Vector3(5.5,0,4.95),Vector3(5.5,0,12.88),1.05)
	_detour=_body.get_child(-1)
	_limit(Vector3(-6,0,29),Vector3(6,0,29))
	_limit(Vector3(-6,0,4.97),Vector3(-6,0,29))
	_limit(Vector3(-6,0,4.94),Vector3(13,0,4.94),1.7)
	_limit(Vector3(6,0,29),Vector3(6,0,12))
	for side in [-1,1]:
		var last:=Vector3(13,0,4.94) if side<0 else Vector3(6,0,12)
		for j in range(4 if side<0 else 3,16):
			var q:=trail_route[j]
			var d:=(trail_route[j+1]-trail_route[j-1]).cross(Y).normalized()
			var r:=3.8
			if j in [7,8,9] and side<0:r=4.3
			if j>=14:r=4.6
			var next:Vector3=q+d*r*side
			_limit(last,next)
			last=next
		var back:=Vector3(42+6.25*side,16,-39.5)
		_limit(last,back)
		_limit(back,back-Z*13.5)
	_limit(Vector3(35,16,-53),Vector3(49,16,-53))


# Build a tilted, fractured mass from unequal rings. Each ledge has a dark seam,
# a slightly receding face, moss on the exposed upper surface and a buried base.
func _slab(p:Vector3,w:float,h:float,b:float,spin:float,c:Color=SHALE,solid:bool=false) -> void:
	var n:=_rng.randi_range(6,9)
	var lean:=Basis(Y,spin).x*_r(-.29,.36)*w
	var ring:=PackedVector3Array()
	var slope:=PackedFloat32Array()
	for i in n:
		var t:=TAU*(i+_r(-.19,.19))/n
		var off:=Vector3(w*cos(t),0,b*sin(t))*_r(.82,1.11)
		ring.append(Basis(Y,spin)*off)
		slope.append(_r(-.12,.05)-.12*cos(t))
	var last:=PackedVector3Array()
	var crop:=_r(.47,.81)
	var moss:=c.lerp(LICHEN,_r(.12,.92))
	for j in 5:
		var pct:float=[-.33,.39,.428,.81,1.0][j]
		var radius:float=[1.07,.95,.86,.8,crop][j]
		var center:=p+lean*pct+Y*h*pct
		var edge:=PackedVector3Array()
		for i in n:
			var tip:=center+ring[i]*(radius+_r(-.051,.05))
			tip.y+=slope[i]*h*(.55 if j<3 else 1.0)
			edge.append(tip)
		if j>0:
			for i in n:
				var ink:=_tone(moss if j==4 else c,_r(.85,1.12)*(.65 if j==2 else 1.0))
				_poly(last[i],last[i-1],edge[i-1],edge[i],ink)
				if j==4:_poly(edge[i],edge[i-1],center,center,_tone(moss,_r(.9,1.13)))
		last=edge
	if solid:
		_solid(p+lean*.42+Y*h*.31,Vector3(w*1.3,h*1.11,b*1.3),Basis(Y,spin))

func _riverbed() -> void:
	_bridge()
	# Electric-blue flecks in wet slate, drawn well below the approach.
	_box(Vector3(-21,-4.86,-2.63),Vector3(76,.12,15),Color("344f55"))
	for i in 160:
		var p:=Vector3(_r(-34,14),-4.792,_r(-9.4,3.8))
		var a:=p+X*_r(.15,1.8)
		_poly(p,a-Z*.021,a+Y*.005+Z*.017,p+Z*.11,_tone(GLASS,_r(.9,1.58)))
	for i in 25:
		var p:=Vector3(_r(-32,14),-4.81,_r(-9,3.2))
		_slab(p,_r(.3,1.48),_r(.16,1.13),_r(.3,.95),_r(-.79,.79))
		for j in 3:
			var a:=p+Z*_r(-.55,.55)+Y*.023
			_poly(a-X*_r(.52,1.27),a+Z*.055,a+X*.13,a+X*.13,Color("7a8b8b"))
	for i in 25:
		for s in [-1,1]:
			var p:=Vector3(14.1-1.92*i,-5.04,4.95 if s>0 else -10.78)
			if absf(p.x)<3.3:continue
			_slab(p,_r(1.29,2.31),_r(4.3,5.15),_r(.9,1.6),_r(-.52,.52))
	# The main road continues towards the school district on the opposite bank.
	for z in range(-16,-60,-11):
		_pole(Vector3(3.2,0,z),Vector3(3.2,0,z-11))
	_house(Vector3(-7.65,.24,-18.83),-.16,8.5,7,4.57,ASH,true)
	_house(Vector3(-7.42,.12,-33.26),-.23,7.66,7.43,5.77,ROCK,false)
	_house(Vector3(7.16,.15,-39.12),-.35,8.4,8.0,5.38,ASH,false)
	_truck(Vector3(1.07,0,-17.43))
	_puffs(Vector3(-5.82,3.43,-31.1),Color("484644"),1.33,15,8.1)

func _truck(p:Vector3) -> void:
	_local(p,.17)
	var field:=Color("474a38")
	_box(Y*.83,Vector3(2.04,.49,5.31),IRON)
	_box(Vector3(0,1.29,1.98),Vector3(1.65,.73,1.54),field)
	_box(Vector3(0,1.36,.61),Vector3(2.08,.84,1.38),field)
	_box(Vector3(0,2.13,.61),Vector3(1.93,.73,1.18),Color("20292b"))
	_board(Vector3(0,2.49,.61),Vector3(2.11,.1,1.4),field)
	_box(Vector3(0,1.3,2.76),Vector3(1.22,.69,.061),IRON)
	for k in range(-5,6):
		_line(Vector3(k*.09,1.01,2.8),Vector3(k*.09,1.51,2.8),.04,ROCK)
	for k in [-1,1]:
		for i in [1.65,-1.61]:
			var c:=Vector3(k*.84,.55,i)
			_tube(c,c+X*k*.36,.544,.544,Color("252525"),12)
			_tube(c+X*k*.36,c+X*k*.43,.29,.29,field)
		var light:=Vector3(.79*k,1.37,2.63)
		_tube(light,light+Z*.19,.16,.161,IRON)
		_tube(light+Z*.19,light+Z*.22,.124,.128,CLOTH)
		for i in [-1,1]:
			_board(Vector3(.977*k,2.11,.61+i*.61),Vector3(.08,.83,.089),field)
	_board(Vector3(0,2.1,1.208),Vector3(.049,.71,.056),field)
	_box(Vector3(0,.779,2.77),Vector3(2.31,.2,.16),IRON)
	_box(Vector3(0,1.65,-1.59),Vector3(2.19,1.29,2.86),field)
	_tube(Vector3(0,2.13,-3.055),Vector3(0,2.13,-.18),1.03,1.05,_tone(OLIVE,.79),12)
	_local()

func _ridgeline() -> void:
	# Two overlapping curtains of ridge crests with a lower western valley.
	for j in 2:
		var last:=V
		var first:=V
		var center:=Vector3(14,0,-6)
		for i in 101:
			var t:=TAU*i/100
			var axis:=Basis(Y,t).x
			var high:=.48+axis.x*.19+.18*sin(4*t)+.11*cos(11*t)
			var r:=float(76+53*j)+_r(-6,8)
			var p:=center+axis*r+Y*(6+j*17+high*42+_r(-3.11,4.89))
			if i==0:first=p
			elif i==100:p=first
			if i>0:
				var m:=(p+last)*.5
				var toe:=m*.64+center*.36
				toe.y=-10
				var col:=_tone(Color("39464a") if j==0 else Color("515f68"),_r(.9,1.06))
				_poly(last,p,toe,toe,col)
				_poly(last,toe,last*.62+center*.38-Y*(last.y*.62+10),last*.62+center*.38-Y*(last.y*.62+10),_tone(col,.89))
				_poly(p,p*.62+center*.38-Y*(p.y*.62+10),toe,toe,_tone(col,.83))
				if p.y>46:
					_poly(p,p.lerp(toe,.19)+Y*.08,p.lerp(last,.67)+Y*.09,p.lerp(last,.67)+Y*.09,Color("8f9494"))
			last=p
	# Far ground behind the switchback, the river and the treeline.
	for i in 39:
		var t:=TAU*i/39
		var p:=Vector3(13,-7,-8)+Basis(Y,t).x*73
		var height:=_r(9,22)+10*smoothstep(-20,40,p.x)
		_slab(p,_r(6,11),height,10,t,SHALE)
	# Rock wall around the final hairpin. Deliberately blocks the hut even at the uphill camera height.
	for i in 9:
		var p:=Vector3(29.6+i*2.94,8.4,-21.8+_r(-.91,.89))
		_slab(p,4.53,_r(16.0,19.8),4.34,_r(-.61,.41),SHALE,true)
	for i in 4:
		var p:=Vector3(26+i*2.6,11.35,-37.7+_r(-.48,.34))
		_slab(p,3.45,_r(10.52,14.14),3.15,_r(-.43,.44),SHALE,true)


func _roadblock() -> void:
	# The paper read by the refugees is nailed to a post on the approach.
	_board(Vector3(1.12,.81,5.87),Vector3(.11,1.62,.12),TAR)
	_board(Vector3(1.12,1.29,5.94),Vector3(.98,.71,.066),WOOD)
	_board(Vector3(1.12,1.30,5.983),Vector3(.81,.546,.009),Color("d5c8a9"))
	for i in 6:
		_box(Vector3(1.12,1.467-.067*i,5.991),Vector3([.57,.31,.62,.56,.38,.49][i],.026 if i==0 else .011,.004),Color("673c2d") if i==1 else TAR)
	for k in [-1,1]:
		_box(Vector3(1.12+.361*k,1.54,5.996),Vector3(.028,.028,.018),IRON)
	_cart(Vector3(3.52,0,17.61),-.085)
	_cart(Vector3(-3.52,0,7.23),.19)
	_crate(Vector3(-3.45,0,22.55))
	_sack(Vector3(-3.67,.822,22.71))
	_barrel(Vector3(-2.65,0,23.67))
	_sack(Vector3(-3.95,0,23.62))
	_fence(Vector3(-5.52,0,4.9),Vector3(-2.5,0,4.9))
	_fence(Vector3(2.62,0,4.9),Vector3(12.52,0,4.9))
	_fence(Vector3(-3.71,0,22.3),Vector3(-3.61,0,32.9))
	_fence(Vector3(3.54,0,23.6),Vector3(3.81,0,31))
	_pole(Vector3(-4.14,0,28.41),Vector3(-4.42,0,14.08))
	_pole(Vector3(-4.42,0,14.08),Vector3(-4.5,0,5.8))
	_pole(Vector3(-4.5,0,5.8),Vector3(3.2,0,-16))
	# Temporary wayfinding boards and a chalk arrow point to the crossing.
	_local(points.poster)
	for k in [-1,1]:
		_board(Vector3(.478*k,1.1,-.14),Vector3(.132,2.2,.151),TAR)
	_board(Vector3(0,1.415,-.069),Vector3(1.08,1.564,.088),WOOD)
	_board(Vector3(0,2.25,.016),Vector3(1.319,.118,.50),TAR,.118*X)
	for i in 4:
		_board(Vector3(0,1.118+.238*i,.014),Vector3(.947,.225,.049),_tone(TAR,.91+.14*i))
	_box(Vector3(0,1.51,.046),Vector3(.072,.646,.019),DUST)
	for k in [-1,1]:
		_box(Vector3(.117*k,1.696,.046),Vector3(.073,.369,.018),DUST,false,Z*(.733*k))
		_box(Vector3(.401*k,1.84,.05),Vector3(.031,.031,.025),IRON)
	_solid(Vector3(0,1.11,-.074),Vector3(1.12,2.21,.16))
	_box(Vector3(.04,.761,-.004),Vector3(.87,.257,.018),CLOTH,false,Z*.046)
	for i in 4:
		_board(Vector3(.00,.815-.046*i,.01),Vector3(_r(.535,.691),.018,.014),TAR,Z*.046)
	_local()
	# Family cases tied with two canvas straps, a forgotten blanket beside the cart.
	for i in 5:
		var p:Vector3=[Vector3(-2.39,.13,9.4),Vector3(2.84,.13,12.62),Vector3(2.75,.369,12.63),Vector3(-2.49,.13,19.01),Vector3(2.28,.13,19.35)][i]
		_local(p,_r(-1.15,1.27))
		_box(V,Vector3(.71,.242,.49),[OAK,WOOD,OLIVE,TAR,OLIVE][i],true)
		for k in [-1,1]:
			_box(X*k*.225,Vector3(.045,.25,.496),DUST)
			_box(Vector3(.225*k,.02,.255),Vector3(.06,.044,.018),IRON)
		_box(Z*.268,Vector3(.165,.03,.072),TAR)
		_local()
	# Retreating refugees have left two parallel wheel ruts on the road.
	for side in [-1,1]:
		for i in 47:
			var p:=Vector3(.823*side+sin(i*.181)*.17+sin(i*.728)*.022,.009,4.77+i*.5)
			_poly(p-X*.065,p+Z*.504-X*.065,p+Z*.504+X*.065,p+X*.06,_tone(MUD,_r(.67,.97)))
	for i in 9:
		var p:=Vector3(3.73+sin(i*2.71)*.4,0,24.3+i*.85)
		_slab(p,1.4,_r(.5,1.5),1.09,.45,OAK)


# Six shared fir crowns. The near trees have drooping, split branchlets instead of
# radial cones. Different crown heights leave irregular windows through the stand.
func _fir_mesh(near:bool) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(_materials[0])
	var col:=_tone(FIR,_r(.82,1.09))
	var lean:=Vector3(_r(-.53,.35),11.2,_r(-.38,.31))
	var start_h:=_r(.225,.412)
	var rings:=14 if near else 8
	for i in 8:
		var a:=Basis(Y,i*TAU/8).x
		var b:=Basis(Y,(i+1)*TAU/8).x
		_face(st,a*.26-Y*.65,b*.26-Y*.65,lean+b*.031,lean+a*.031,_tone(OAK,_r(.72,1.03)),true)
	for i in rings:
		var t:=float(i)/rings
		var h:=lerpf(start_h,.97,t)
		var w:=(1-t*.82)*_r(1.49,2.12)
		var base:=lean*h
		var branches:=_rng.randi_range(7,11)
		for j in branches:
			var k:=Basis(Y,j*TAU/branches+i*2.43+_r(-.08,.08))
			var tip:=base+k.x*_r(.73,1.08)*w-Y*w*_r(.18,.48)
			var core:=base+Y*w*.39
			var blade:=_tone(col,_r(.86,1.28))
			var l:=base.lerp(tip,.76)-k.z*w*.21-Y*.12*w
			var r:=base.lerp(tip,.76)+k.z*w*.21-Y*.12*w
			_face(st,core,r,tip,tip,blade)
			_face(st,core,tip,l,l,_tone(blade,.87))
			_face(st,base,l,r,r,_tone(blade,.59))
			if near:
				for s in [-1,1]:
					for n in 3:
						var joint:=core.lerp(tip,.36+n*.182)
						var outer:Vector3=joint+(k.x*.128+k.z*s*(.29-.036*n)-Y*_r(.35,.51))*w
						var rib:=joint.lerp(tip,.46)
						_face(st,joint,rib,outer,outer,_tone(blade,_r(.73,1.12)))
						_face(st,rib,outer,outer-k.z*.16*w*s,outer-k.z*.16*w*s,_tone(blade,.81))
	return st.commit()

func _spruce(p:Vector3,h:float,near:bool) -> void:
	var variant:=_rng.randi_range(0,2)+(3 if near else 0)
	var scale_factor:=h/11.2
	var xform:=Transform3D(Basis(Y,_r(-PI,PI)).scaled(Vector3.ONE*scale_factor),p)
	var cell:=Vector3i(floori(p.x/26),floori(p.z/26),variant)
	if not _stands.has(cell):_stands[cell]=[]
	_stands[cell].append(xform)
	if near:
		_solid(p+Y*2,Vector3(.39,4.7,.39)*scale_factor)
		for j in 5:
			var d:=Basis(Y,j*2.51).z
			var end:=_on(p+d*_r(.52,1.26),-.07)
			_tube(p+Y*.34,end,.17,.029,TAR,5)
		for j in 9:
			var d:=Basis(Y,j*2.51).x
			var q:=p+Y*_r(.54,4.47)
			_tube(q,q+d*_r(.28,.69)-Y*_r(-.12,.22),.053,.014,TAR,5)

func _wilds() -> void:
	for i in 6:
		_boughs.append(_fir_mesh(i>=3))
	for z in range(-60,36,3):
		for x in range(-13,58,3):
			if _r(0,1)>.62:continue
			var p:=_on(Vector3(x+_r(-1.17,1.17),0,z+_r(-1.17,1.17)))
			if p.x<15 and p.z>=-10 and p.z<5:continue
			if absf(p.x)<5.7 or (p.z<-10 and p.x<3 and p.x>-11):continue
			if p.x>34 and p.x<50 and p.z<-36 and p.z>-55:continue
			var r:=_road_info(p.x,p.z)
			if absf(r.x)<4.43:continue
			if r.x<0 and r.z>4.21 and r.z<10.15 and absf(r.x)<12:continue
			if r.z<2 and p.x>4.0 and p.z<13.4:continue
			if _r(0,1)<.22 and absf(r.x)<8.5:
				_tree(p,_r(7.8,13.14),true)
			else:
				_spruce(p,_r(9.4,19.14),absf(r.x)<7)
	# Dense woods framing the road and a sparse ledge at the escarpment.
	for i in 7:
		for side in [-1,1]:
			var base:=_on(Vector3(side*_r(4.83,6.54),0,12.8+i*2.75))
			_slab(base,_r(.82,1.5),_r(.82,2.13),1.36,.15,SHALE,true)
			if i%2==0:_spruce(base+Y*.2,_r(11.32,16.71),true)
			else:_tree(base,_r(7.8,11.7),i!=3)
	for i in range(3,16):
		var p:=trail_route[i]
		var d:=(trail_route[i+1]-trail_route[i-1]).cross(Y).normalized()
		for s in [-1,1]:
			if s==-1 and i in [5,6,7,8,9]:continue
			var q:=_on(p+d*s*_r(3.23,3.94))
			if i==15 and s==-1:continue
			if (i+s)%4==0:_tree(q,_r(7.3,11.9),true)
			else:_spruce(q,_r(10.2,14.7),true)
			for j in 3:
				var b:=_on(q+d.cross(Y)*_r(-2.77,2.4),-.1)
				_slab(b,_r(.85,1.61),_r(.61,2.04),_r(.8,1.56),_r(0,PI),SHALE,true)
	# High sweep of ferns and splintered stone on the outer face, clear on the valley side.
	for i in range(3,11):
		var q:=trail_route[i]
		var d:=(trail_route[i+1]-trail_route[i-1]).cross(Y).normalized()
		for j in 3:
			var b:=_on(q+d*_r(5.32,7.3)+d.cross(Y)*_r(-3.0,3.0),-1.1)
			_slab(b,_r(1.38,2.47),_r(3.38,6.7),_r(1.41,2.46),_r(.12,2.1),_tone(SHALE,_r(.78,1.18)),true)
	for i in 6:
		_spruce(_on(Vector3(30.5+i*3.59,0,-55)),_r(11.76,18.6),false)
		_spruce(_on(Vector3(53,0,-38-i*2.68)),_r(11.76,16.6),false)


func _litter(p:Vector3,drift:float) -> void:
	var rnd:=_r(-PI,PI)
	var d:=Basis(Y,rnd).x*_r(.046,.124)
	var leaf_color:=_tone([OCHRE,MUD,Color("a47a37"),OLIVE,Color("762f1b")][_rng.randi_range(0,4)],_r(.61,1.09))
	var hinge:=_on(p,.016+drift)
	var side:=d.cross(Y)*.62
	_poly(_on(p-d,.012+drift),_on(p+side,.024+drift),_on(p+d,.019+drift),_on(p-side,.011+drift),leaf_color,2)
	if _r(0,1)>.83:
		_poly(hinge-d*.89,hinge+side*.13+Y*.019,hinge+d*.84,hinge+d*.84,_tone(leaf_color,1.3),2)

func _bracken(p:Vector3,size:float) -> void:
	var col:=_tone([OLIVE,OCHRE,DUST,Color("885129")][_rng.randi_range(0,3)],_r(.59,.97))
	for j in 6:
		var d:=Basis(Y,j*2.38).x*size
		var tip:=p+d*_r(.41,.75)+Y*_r(.18,.68)*size
		var side:=d.cross(Y)
		var joint:=p.lerp(tip,.58)+Y*.13*size
		_poly(p-side*.018,p+side*.018,joint+side*.009,joint-side*.009,col,2)
		_poly(joint-side*.012,joint+side*.012,tip,tip,col,2)
		for i in 7:
			var t:=i/7.0
			var v:=joint.lerp(tip,t)
			var end:=v+d*.082+side*(1-t)*.18*(1 if i%2==0 else -1)+Y*.033*size
			_poly(v,v+d*.057,end,end,_tone(col,1.05+t*.19),2)

func _dressing() -> void:
	for i in trail_route.size()-1:
		var a:=trail_route[i]
		var b:=trail_route[i+1]
		var cross_axis:=(b-a).cross(Y).normalized()
		var n:=ceili(a.distance_to(b)*5)
		for j in n:
			var q:=a.lerp(b,_r(.0,1.0))
			var s:float=1.0 if j%2==0 else -1.0
			var width:=_r(2.1,4.64) if i<2 else _r(1.28,3.52)
			var p:=_on(q+cross_axis*width*s)
			if p.y<q.y-1.63 or (p.x<13 and p.z<5.29):continue
			_fringe(p-Y*.042,12,_r(.55,1.27))
			if j%3==0:_bracken(p-Y*.065,_r(.49,1.1))
			for k in 7:
				var fringe:=p+X*_r(-.71,.71)+Z*_r(-.62,.62)
				_litter(fringe,_r(0,.014))
			for k in 3:
				var radius:=_r(.022,.095)
				var stone:=_on(q+cross_axis*_r(-2.42,2.42),-.008)
				var d:=Basis(Y,_r(0,PI)).x*radius
				_poly(stone-d,stone+Y*radius*.61,stone+d,stone+d.cross(Y)*.61,_tone([SHALE,DUST,OAK][k],_r(.61,1.08)),2)
			if j%2==0:
				_litter(q+cross_axis*_r(-1.26,1.26),0)
			if j%5==0 and width>1.71:
				var r:=_r(.094,.37)
				_slab(p-Y*.046,r,_r(.11,.28),r*.72,_r(-PI,PI),_tone(SHALE,_r(.81,1.17)))
			if j%4==0:
				var d:=Basis(Y,_r(-PI,PI)).x*_r(.22,.56)
				var root:=_on(p-d,.014)
				var tip:=_on(p+d,.027)
				_tube(root,tip,.021,.008,TAR,4)
				_tube(root.lerp(tip,.58),_on(p+d.cross(Y)*.81,.018),.016,.004,WOOD,4)
	# Light catches the slick parts of runs through the mud.
	var puddle:StandardMaterial3D=_materials[2].duplicate()
	puddle.roughness=.21
	puddle.metallic_specular=.56
	_materials[4]=puddle
	for pos in [Vector3(-.83,0,21.22),Vector3(1.15,0,15.4),Vector3(-.56,0,9.47),Vector3(3.37,0,7.82),Vector3(41.37,16,-39.41)]:
		for j in 4:
			var p:Vector3=pos+Vector3(_r(-.3,.3),.013+j*.001,_r(-.76,.5))
			var c:=_tone(Color("425153"),_r(.69,.87))
			for k in 8:
				var a:=TAU*k/8
				var b:=TAU*(k+1)/8
				var u:=p+Vector3(.32*cos(a),0,.51*sin(a))
				var v:=p+Vector3(.32*cos(b),0,.51*sin(b))
				_poly(p,v,u,u,c,4)
	_shelter_tree()
	# Valley-side rail in broken sections. Open space between the uprights looks straight down to the river.
	for i in range(5,10):
		var a:=trail_route[i]
		var b:=trail_route[i+1]
		var out:=(b-a).cross(Y).normalized()
		var q:=_on(a-out*2.54)
		var r:=_on(a.lerp(b,.77)-out*2.63)
		_rails(q,r,.71,i==7)
		for j in 3:
			var t:=_on(q.lerp(r,_r(.0,1.0))-out*.48,-.3)
			_slab(t,_r(.57,1.2),_r(.49,1.22),_r(.48,1.17),.45,ROCK)

func _rails(a:Vector3,b:Vector3,h:float,split:bool=false) -> void:
	var n:=ceili(a.distance_to(b)/2.15)
	var last:=V
	for i in n+1:
		var q:=_on(a.lerp(b,float(i)/n),-.09)
		_board(q+Y*h*.57,Vector3(.147,h+.41,.14),TAR,X*_r(-.09,.14)+Z*_r(-.05,.16))
		_solid(q+Y*h*.49,Vector3(.156,h+.32,.162))
		if i>0:
			for k in 2:
				var p1:=last+Y*h*(.51+.49*k)
				var p2:=q+Y*h*(.51+.49*k)
				if split and i==1:
					p2=p1.lerp(p2,.61)
					p2.y=q.y+.13
				_line(p1,p2,.086,WOOD,.115)
				_line(p1+Y*.059,p2+Y*.059,.026,_tone(PINE,.73))
			_limit(last,q,h-.52)
		last=q

func _shelter_tree() -> void:
	# A snapped fir is caught high on the bank. A person can go underneath.
	var root:Vector3=points.log+Vector3(2.91,4.73,3.27)
	var heel:Vector3=points.log+Vector3(-2.45,1.88,-2.93)
	var d:=(heel-root).normalized()
	_slab(_on(heel,-.3),1.19,2.97,.97,.61,SHALE,true)
	_slab(_on(root,-.63),1.73,4.57,1.45,.03,SHALE,true)
	_tube(root,heel,.41,.33,OAK,13)
	_tube(heel,heel+d*.022,.285,.284,PINE,11)
	_tube(heel+d*.023,heel+d*.026,.131,.126,WOOD,11)
	var frame:=Basis.looking_at(d,Y)
	_solid((heel+root)*.5,Vector3(.71,.71,heel.distance_to(root)),frame)
	for j in 16:
		var axis:=d.rotated(Y,1.57)
		var rib:=axis.rotated(d,TAU*j/16)
		var stem:=heel.lerp(root,_r(.04,.23))+rib*.328
		var end:=heel.lerp(root,_r(.66,.96))+rib*.408
		_line(stem,end,_r(.026,.062),_tone(TAR,_r(.72,1.32)))
		var break_end:=heel+rib*.18
		_tube(break_end,break_end+d*_r(.12,.52),.07,.0,DUST,4)
	for i in 24:
		var p:=heel.lerp(root,_r(.06,.96))
		var axis:=Basis(Y,_r(-PI,PI))
		var branch:=p+axis.x*_r(.61,1.5)+Y*_r(-.21,1.12)
		_tube(p,branch,_r(.051,.114),.017,TAR,6)
		_tube(branch,branch+axis.z*.45+Y*.27,.028,.0,WOOD,5)
		if i%4==0 and branch.y>points.log.y+3:
			for j in 6:
				_poly(p.lerp(branch,.4),branch,branch+axis.z*_r(-.71,.71)-Y*_r(.32,.88),branch+axis.z*.16-Y*.38,FIR)
	# Freshly exposed orange fibres at shoulder height mark the near side.
	var stump:=_on(heel+X*.39)
	_tube(stump-Y*.34,stump+Y*1.04,.412,.344,TAR,9)
	_tube(stump+Y*1.04,stump+Y*1.06,.331,.316,PINE,9)
	_solid(stump+Y*.48,Vector3(.61,1.13,.61))
	for i in 14:
		var p:=stump+Y*1.03+Basis(Y,i*2.5).x*.28
		_tube(p,p+Y*_r(.05,.42)+X*_r(-.03,.13),.061,0,_tone(PINE,_r(.77,1.08)),4)


func _skid_trail() -> void:
	# A pair of cart grooves precede the wider trough cut by timber dragged downhill.
	for i in range(6,15):
		var a:=trail_route[i-1]
		var b:=trail_route[i]
		var c:=trail_route[i+1]
		var d:=trail_route[i+2]
		var n:=ceili(b.distance_to(c)/.173)
		for j in n:
			var t:=float(j)/n
			var u:=float(j+1)/n
			var p:=b.cubic_interpolate(c,a,d,t)
			var q:=b.cubic_interpolate(c,a,d,u)
			var axis:=(q-p).cross(Y).normalized()
			var cm:=MUD.lerp(TAR,_r(.18,.52))
			for s in [-1,1]:
				var r:Vector3=p+axis*.562*s
				var v:Vector3=q+axis*.562*s
				if _r(0,1)>.09:_scar(r,v,.067,cm)
			if i>=9:
				var width:=.187+.042*sin(3.1*t)+_r(-.04,.032)
				_scar(p,q,width,_tone(TAR,_r(.85,1.26)))
				_scar(p-axis*width,q-axis*width,.018,_tone(PINE,_r(.52,.89)),.027)
				_scar(p+axis*width,q+axis*width,.031,_tone(MUD,_r(.98,1.28)),.028)
				if j%3==0:
					for k in 3:
						_chip(p+axis*_r(-.54,.61))
				if j%11==0:
					var w:=axis*_r(-.14,.15)
					_scar(p+w,q+w,.014,_tone(PINE,.7),.027)
	# Two abandoned felling sites. No tools have been left behind.
	for pair in [[Vector3(27.28,0,-13.36),.46],[Vector3(24.21,0,-17.4),.31],[Vector3(25.71,0,-24.18),.42],[Vector3(34.45,0,-29.39),.44],[Vector3(39.43,0,-39.7),.37]]:
		var p:=_on(pair[0])
		var r:float=pair[1]
		var h:=_r(.41,.74)
		_tube(p-Y*.31,p+Y*h,r*1.1,r,OAK,13)
		for j in 6:
			var tip:=p+Y*(h+j*.0014+.003)
			var wid:=r*(.92-.135*j)
			_tube(tip,tip+Y*.0011,wid,wid,_tone(PINE,1.15-.066*j),12)
		_solid(p+Y*h*.42,Vector3(r*1.47,h*1.19,r*1.46))
		for j in 12:
			var axis:=Basis(Y,TAU*j/12).x
			_tube(p+Y*h*.84+axis*r*.7,_on(p+axis*r*_r(1.12,2.23),-.03),r*.25,.021,TAR,5)
		for j in 97:
			var axis:=Basis(Y,_r(-PI,PI)).x
			_chip(p+axis*_r(r*.98,1.16))
	for i in 98:
		_chip(points.tracks+Vector3(_r(-.39,.82),0,_r(-.79,.41)))
	var fence:=[Vector3(20.44,0,-20.25),Vector3(20.67,0,-24.55),Vector3(21.95,0,-27.85),Vector3(25.16,0,-30.07),Vector3(29.11,0,-32.21),Vector3(34.72,0,-33.04)]
	for i in fence.size()-1:
		_rails(fence[i],fence[i+1],1.09,i==2 or i==4)
	# A rain-darkened square of linen, caught on a bent nail.
	var post:=_on(fence[-1])
	_board(post+Y*.65,Vector3(.16,1.58,.16),WOOD,Z*.03)
	var loop:=post+Y*1.34+Z*.055
	_line(loop-X*.29,loop+X*.42,.069,WOOD)
	for i in 11:
		var a:=loop+X*(i*.058-.28)
		var b:=a+X*.058
		var shift:=Vector3(.09,-.22,.16+sin(i*1.71)*.018)
		var next_shift:=Vector3(.09,-.22,.16+sin((i+1)*1.71)*.018)
		var bottom:=Vector3(.27,-.79+sin(i*2.2)*.024,.23+sin(i*1.71)*.045)
		var next_bottom:=Vector3(.27,-.79+sin((i+1)*2.2)*.024,.23+sin((i+1)*1.71)*.045)
		var col:=_tone(CLOTH,_r(.68,.98))
		_poly(a,b,b+next_shift,a+shift,col)
		_poly(a+shift,b+next_shift,b+next_bottom,a+bottom,col)
		_poly(a+bottom,b+next_bottom,b+next_bottom-Y*.037,a+bottom-Y*.037,OCHRE)

func _scar(p:Vector3,q:Vector3,w:float,c:Color,lift:float=.017) -> void:
	var side:=(q-p).cross(Y).normalized()*w
	var d:=(q-p).normalized()*.008
	_poly(_on(p-d-side,lift),_on(q+d-side,lift),_on(q+d+side,lift),_on(p-d+side,lift),c)

func _chip(p:Vector3) -> void:
	var c:=_tone(PINE,_r(.84,1.48))
	var d:=Basis(Y,_r(-PI,PI)).x*_r(.021,.076)
	var a:=_on(p,.031)
	_poly(_on(a-d,.033),a+d.cross(Y)*.37+Y*.014,_on(a+d,.033),a-d.cross(Y)*.33,c,2)


func _pack_firs() -> void:
	# Reuse the six meshes in small spatial cells for frustum culling.
	for key in _stands:
		var multi:=MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=_boughs[key.z]
		var trees:Array=_stands[key]
		multi.instance_count=trees.size()
		for i in trees.size():
			multi.set_instance_transform(i,trees[i])
		var stand:=MultiMeshInstance3D.new()
		stand.multimesh=multi
		if key.z<3:
			stand.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(stand)
	_stands.clear()

func _yard_and_banks() -> void:
	# Patches of overburden and split stone cover the two cut banks of the river.
	for k in range(8):
		for side in [-1,1]:
			var x:float=side*(5.23+k*1.94)
			var toe:=Vector3(x,-3.42,-10.28)
			var h:=ground_at(x,-11.8)-toe.y
			_slab(toe,1.66,h+_r(-.17,.82),1.84,.61,SHALE)
			var v:=Vector3(x,0,-11.76)
			_slab(_on(v,-.58),1.61,_r(1.26,2.49),1.25,.33,_tone(SHALE,.71))
			if k%2==1:
				_spruce(_on(v),_r(8.33,11.4),false)
			for j in 6:
				_fringe(_on(v+X*_r(-1,1)+Z*_r(-.26,1.03)),8,1.2)
	# Broken sawhorse and a partly stripped log in the clearing.
	var a:=Vector3(46.13,16,-41.64)
	var b:=Vector3(47.43,16,-39.71)
	for q in [a,b]:
		for j in [-1,1]:
			var l:Vector3=q+X*j*.42-Y*.09
			var r:Vector3=q-X*j*.31+Y*.882
			_line(l,r,.091,WOOD)
		_solid(q+Y*.33,Vector3(.57,.67,.2))
	_line(a+Y*.41,b+Y*.41,.103,TAR)
	var log_a:=a+Y*.651-Z*.54-X*.4
	var log_b:=b+Y*.595+Z*.57+X*.36
	_tube(log_a,log_b,.176,.162,TAR,10)
	var dir:=(log_b-log_a).normalized()
	_tube(log_b,log_b+dir*.014,.144,.137,PINE,10)
	_line(log_a+Y*.163,log_a.lerp(log_b,.84)+Y*.16,.054,PINE)
	_solid((log_a+log_b)*.5,Vector3(.46,.94,2.97),Basis.looking_at(dir,Y))
	for j in 88:
		_chip(a.lerp(b,_r(.0,1.0))+X*_r(-1.04,.84)+Z*_r(-.66,.57))
	for side in [-1,1]:
		for i in 8:
			var spot:=_on(Vector3(42+side*_r(7.48,9.73),0,-38.6-i*2.31))
			_slab(spot-Y*.49,_r(.84,1.74),_r(1.39,3.61),_r(1.08,1.71),.48,SHALE,true)
			if i%2==0:_spruce(spot,_r(10.21,15.11),true)
			else:_tree(spot,_r(8.24,13.98),true)
			for j in 11:
				var p:=_on(spot-X*side*_r(.91,2.65)+Z*_r(-1.35,1.11))
				_fringe(p,11,_r(.7,1.44))
				if j%2==0:_bracken(p-Y*.06,_r(.53,.95))
				for k in 5:
					_litter(p+Z*_r(-.4,.37)+X*_r(-.48,.51),.016)
		var left:=_on(Vector3(42+side*6.66,0,-41))
		var right:=_on(Vector3(42+side*6.66,0,-51))
		_rails(left,right,.97,true)


	# Upper ridge, seen between trees from the skid trail below.
	_slab(Vector3(28.45,11.1,-23.92),3.28,11.42,3.35,.13,SHALE,true)
	_slab(Vector3(34.15,11.54,-35.62),2.82,11.02,2.12,-.15,SHALE,true)
	_slab(Vector3(35.17,12.27,-35.92),1.76,10.56,2.55,.04,SHALE,true)

