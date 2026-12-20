extends "res://day03/village.gd"

const HINGE = Vector3(7.94,0,-60.65)
const CART = Vector3(11.81,0,-58.52)
var outer
var stop
var shoulders
var leaf
var wood = []
var rack_light:Node3D
var coat
var sock
var opening = 0.0
var evening=false

func build(place:String,day:int,flags:Dictionary) -> void:
	evening=place=="cabin" and flags.get("d3_home",false)
	super.build(place,day,flags)
	match place:
		"market": workshop()
		"cabin": morning()
	_flush(self)

# Clear the inherited sewing supplies from the breakfast and coat area.
func _linen_specs() -> void:
	_contact(Vector3(-3.49,0,1.2),1.76,1.98,.82,true)
	_contact(Vector3(-3.32,0,-2.18),1.64,1.51,.68,true)
	_contact(Vector3(3.34,0,-1.51),1.82,2.2,.94,true)
	_contact(Vector3(3.56,0,2.96),1.32,1.22,.78,true)
	_contact(Vector3(.13,0,3.86),1.33,.93,.39,true)

func morning():
	points.satchel=Vector3(2.33,0,-1.04)
	yaw=-1.24
	var tray=Vector3(-2.37,.063,-2.31)
	_board(tray,Vector3(.77,.1,1.06),TAR)
	for i in [-1,1]:
		_board(tray+X*.37*i+Y*.137,Vector3(.057,.3,1.06),WOOD)
	_solid(tray+Y*.11,Vector3(.79,.31,1.06))
	if evening:
		if _flags.get("extra_wood",false):
			for i in 5:
				var b=tray+Vector3((i%3-1)*.183,.153+.18*floori(i/3.),0)
				_tube(b-Z*.43,b+Z*.42,.101,.097,TAR)
				_tube(b+Z*.42,b+Z*.43,.079,.078,PINE)
		make_coat()
		coat.position=Vector3(-3.163,.936,1.39)
		coat.rotation.y=PI/2
		points.spawn=Vector3(-1.21,0,-.15)
		_box(Vector3(-2.54,.249,1.39),Vector3(.49,.48,.47),WOOD)
		_light(Vector3(-2.83,1.63,1.43),.45,2.7,WARM)
	else:breakfast()
	socks()

func breakfast():
	var t=Vector3(-3.32,.868,1.54)
	_box(t,Vector3(.55,.023,.46),Color("ded6c1"))
	for side in [-1,1]:
		_box(t+X*.197*side+Y*.014,Vector3(.023,.007,.46),BLUE)
	if _flags.get("supper",0)==1:
		_rye(t+Vector3(-.008,.016,.019),-.15)
		_rye(t+Vector3(-.066,.016,-.024),-2.94)
	for i in 27:
		var radius:=_r(.0017,.0061)
		var spot:Vector3=t+Vector3(_r(-.207,.207),.015,_r(-.197,.197))
		_tube(spot,spot+Y*radius,radius*1.62,radius*.86,_tone(OCHRE,_r(.8,1.28)),5)

func _rye(p:Vector3,angle:float) -> void:
	_local(p,angle)
	var crumb:=Color("dcc399")
	var rings:Array[PackedVector3Array]=[]
	var n:=24
	for j in 13:
		var slice:=PackedVector3Array()
		var t:=j/12.0
		var wide:=sqrt(1.0-t*t)
		for i in n:
			var a:=TAU*i/n
			var score:=.812 if (j==4 or j==8) and (i==0 or i<3 or i>20) else 1.0
			var h:=maxf(.0001,.045+.082*cos(a)*wide*score+_r(-.0032,.004))
			var width:=.088*wide*sin(a)*_r(.98,1.026)
			slice.append(Vector3(.139*t+_r(-.0021,.0021),h,width))
		rings.append(slice)
	for j in 12:
		for i in n:
			var k:=(i+1)%n
			var a:=rings[j][i]
			var b:=rings[j][k]
			var c:=rings[j+1][k]
			var d:=rings[j+1][i]
			var crust:=Color("884126").lerp(Color("c28442"),smoothstep(.023,.124,a.y))
			if (j==4 or j==8) and (i<2 or i>20):crust=Color("e3b670")
			_poly(a,b,c,d,_tone(crust,_r(.883,1.119)))
			if j==0:
				var center:=Vector3(-.001,.052,0)
				var f:=a.lerp(center,.092)
				var g:=b.lerp(center,.092)
				_poly(a,f,g,b,Color("994428"))
				_poly(f,center,g,g,_tone(crumb,_r(.94,1.04)))
	for i in 76:
		var t:=_r(.0,TAU)
		var r:=sqrt(_rng.randf())
		var q:=Vector3(-.0037,.054+.048*r*sin(t),.068*r*cos(t))
		var h:=_r(.0007,.0039)
		_poly(q+Y*h,q-Z*h*.76,q-Y*h,q+Z*h*1.47,_tone(crumb,_r(.51,.91)))
	_local()

func socks():
	for i in 2:
		_start_layer("Sock"+str(i))
		_box(Y*.13,Vector3(.119,.268,.046),CLOTH)
		_box(Vector3(.061,.026,0),Vector3(.215,.067,.055),CLOTH)
		for h in [.19,.23]:_box(Y*h,Vector3(.124,.021,.05),OLIVE)
		_end_layer()
	_layers.Sock0.position=Vector3(-2.97,1.17,-1.62)
	sock=_layers.Sock1
	sock.position=points.satchel+Vector3(-.09,.034,.08)
	sock.rotation.x=PI/2
	_line(Vector3(-4.2,1.433,-1.66),Vector3(-2.64,1.433,-1.62),.015,TAR)

func workshop():
	points.spawn=points.join
	yaw=-PI/2
	points.wood=Vector3(10.81,0,-58.16)
	points.first=Vector3(6.83,0,-59.92)
	points.second=Vector3(9,0,-62.93)
	points.passage=Vector3(9.17,0,-60.65)
	points.out=Vector3(9,0,-52.65)
	points.baker=Vector3(11.02,0,-56.4)
	outer=preload("res://encounter/threshold.gd").new()
	add_child(outer)
	outer.position=points.door
	outer.build()
	var back_panel=StaticBody3D.new()
	outer._leaf.add_child(back_panel)
	var back_shape=CollisionShape3D.new()
	back_shape.shape=BoxShape3D.new()
	back_shape.shape.size=Vector3(1.92,2.46,.091)
	back_shape.position=Vector3(.96,1.23,0)
	back_panel.add_child(back_shape)
	_wood_cart(CART,PI)
	_box(Vector3(11.65,.82,-57.22),Vector3(.88,.11,1.1),WOOD,true)
	for x in [11.3,11.98]:
		for z in [-57.65,-56.78]:_board(Vector3(x,.41,z),Vector3(.081,.82,.08),TAR)
	_light(Vector3(10.51,2.46,-56.27),.68,4.1,WARM)
	for span in [[4.45,7.94],[10.06,14.45]]:
		var c=Vector3((span[0]+span[1])*.5,1.24,HINGE.z)
		_box(c,Vector3(span[1]-span[0],2.48,.19),ASH,true)
		for i in 10:_board(c+Vector3(0,i*.246-1.11,.107),Vector3(span[1]-span[0],.232,.034),_tone(WOOD,_r(.73,1.05)))
	_board(Vector3(9,2.48,HINGE.z),Vector3(10,.22,.27),TAR)
	_start_layer("StoreLeaf")
	for i in 11:_board(Vector3(.1+i*.19,1.2,0),Vector3(.184,2.4,.08),_tone(OLIVE,_r(.76,1.03)))
	for h in [.26,2.1]:_board(Vector3(1.05,h,.066),Vector3(2.06,.13,.061),WOOD)
	_line(Vector3(.13,.31,.068),Vector3(1.94,2.06,.068),.11,WOOD)
	_box(Vector3(1.74,1.23,.131),Vector3(.24,.051,.105),OCHRE)
	_end_layer()
	leaf=_layers.StoreLeaf
	leaf.position=HINGE
	var panel=StaticBody3D.new()
	leaf.add_child(panel)
	var panel_shape=CollisionShape3D.new()
	panel_shape.shape=BoxShape3D.new()
	panel_shape.shape.size=Vector3(2.08,2.4,.092)
	panel_shape.position=Vector3(1.04,1.2,0)
	panel.add_child(panel_shape)
	stop=StaticBody3D.new()
	add_child(stop)
	stop.position=Vector3(9,1.2,HINGE.z)
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(2.12,2.4,.14)
	stop.add_child(shape)
	# Keep the longer load clear of both jambs, without narrowing the camera sweep.
	shoulders=StaticBody3D.new()
	add_child(shoulders)
	shoulders.collision_mask=0
	for sign_x in [-1,1]:
		var clearance=CollisionShape3D.new()
		clearance.shape=BoxShape3D.new()
		clearance.shape.size=Vector3(.35,1.41,.36)
		clearance.position=Vector3(9+sign_x*.885,.93,HINGE.z)
		shoulders.add_child(clearance)
	for c in [Vector3(6.82,.38,-60.09),Vector3(9,.38,-63.01)]:
		_box(c,Vector3(1.62,.76,.74),WOOD,true)
	_light(Vector3(9.7,2.12,-59.54),1.42,5.6,WARM)
	_light(Vector3(8.21,1.98,-62.29),1.94,5.4,FIRE,true)
	_lamp(Vector3(6.08,1.61,-60.39))
	for i in 4:
		_start_layer("Logs"+str(i))
		var half=[.38,.59,.46,.28][i]
		for j in 5:
			var p=Vector3(0,.064+.112*(j%2),.132*(floori(j/2.)-1)+.066*(j%2))
			_tube(p-X*half,p+X*half,.068,.065,_tone(WOOD,.85+j*.076))
			for k in [-1,1]:_tube(p+X*k*half,p+X*k*(half+.008),.052,.052,PINE)
		for k in [-1,1]:
			var loop=[Vector2(-.139,-.003),Vector2(.139,-.003),Vector2(.203,.052),Vector2(.196,.104),Vector2(.128,.217),Vector2(.073,.245),Vector2(-.073,.245),Vector2(-.128,.217),Vector2(-.196,.104),Vector2(-.203,.052)]
			for j in loop.size():
				var start=loop[j]
				var end=loop[(j+1)%loop.size()]
				var x=k*.64*half
				_tube(Vector3(x,start.y,start.x),Vector3(x,end.y,end.x),.011,.011,Color("d6b481"),6)
			_line(Vector3(k*.64*half-.045,.246,.03),Vector3(k*.64*half+.033,.25,-.029),.019,Color("bc905e"))
		# A taut carrying loop on each long face, reachable from either side.
		for side in [-1,1]:
			var span=half*.78
			var knot=Vector3(span,.135,.218*side)
			var tie=Vector3(half*.64,.106,.188*side)
			var cord=Color("c29865")
			_tube(-X*span+Vector3(0,knot.y,knot.z),knot,.015,.015,cord,8)
			for sign_x in [-1,1]:
				_tube(Vector3(sign_x*knot.x,knot.y,knot.z),Vector3(sign_x*tie.x,tie.y,tie.z),.015,.012,cord,8)
		_end_layer()
		wood.append(_layers["Logs"+str(i)])
	make_coat()

	# One reusable outline on the shelf. Walls and people still occlude it.
	rack_light=Node3D.new()
	add_child(rack_light)
	rack_light.hide()
	var amber:=StandardMaterial3D.new()
	amber.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	amber.albedo_color=Color("ffcf64")
	for k in [-1,1]:
		_lit_edge(amber,Vector3(0,.016,k*.338),Vector3(1.57,.032,.043))
		_lit_edge(amber,Vector3(k*.762,.016,0),Vector3(.043,.032,.69))
		_lit_edge(amber,Vector3(k*.762,-.07,.378),Vector3(.043,.18,.026))
	_lit_edge(amber,Vector3(0,-.008,.378),Vector3(1.57,.04,.026))

func _lit_edge(material:Material,at:Vector3,dimensions:Vector3):
	var edge:=MeshInstance3D.new()
	var block:=BoxMesh.new()
	block.size=dimensions
	edge.mesh=block
	edge.material_override=material
	edge.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	edge.position=at
	rack_light.add_child(edge)

func make_coat():
	_start_layer("BorrowedCoat")
	for i in 4:_box(Y*i*.045,Vector3(.44,.053,.31),_tone(Color("684a3d"),.86+.064*i))
	_board(Vector3(-.09,.179,0),Vector3(.164,.046,.32),Color("85604b"),Y*.26)
	_end_layer()
	coat=_layers.BorrowedCoat

func swing(t):
	opening=t
	leaf.rotation.y=-PI*.5*smoothstep(0.,1.,t)
	stop.collision_layer=0 if t>=1. else 1

func _trail() -> void:
	points={"spawn":Vector3(0,0,12),"rock":Vector3(-2,0,-16),"rise":Vector3(-2.96,0,-18.9)}
	_bounds(-6.6,6.6,-22,15.3)
	_ground(Vector3(0,0,-5),45,58,Color("494339"))
	_path([Z*17,Z*10,Z*2,Vector3(-2,0,-7),Vector3(-1,0,-11),Vector3(-3.34,0,-19),Vector3(-3,0,-25)],3.95,Color("64574a"))
	_backdrop(-Z*4,33.7)
	for k in [-1,1]:
		for i in 21:
			var p=Vector3(k*_r(6.9,9.7),0,14-i*1.9)
			_pine(p,_r(5.,10.))
			_stone(p,_r(.8,2.1),_r(.68,2.4))
			_fringe(p-X*k*1.7,20)
	_fence(Vector3(4,0,6),Vector3(3.5,0,-7))
	_tree(Vector3(-2.74,0,-.76),9)
	var tree=Vector3(-.52,0,-16.66)
	_tree(tree,8.)
	for h in [1.24,1.49]:_tube(tree+Y*h,tree+Y*(h+.103),.29,.285,CHALK)
	_solid(tree+Y,Vector3(.45,2,.45))
	for k in [-1,1]:
		var p=Vector3(-2+k*.482,.22,-16.38)
		_box(p,Vector3(.94,.45,.82),_tone(ROCK,1.13+.12*k),false,Y*k*.065)
		_stone(p-Z*.38,.66,.39,ASH)
	_box(Vector3(-1.217,.48,-16.16),Vector3(.283,.156,.395),_tone(ROCK,1.19),false,Y*.065)
	_solid(Vector3(-2,.22,-16.38),Vector3(1.92,.45,.86))
	_light(Vector3(-1.3,3,-14.3),.83,6,COLD)
	_wind(Vector3(0,4,-11),Vector3(10,1,14),Color("976345"),49)

func _wood_cart(p:Vector3,turn:float) -> void:
	_local(p,turn)
	_contact(V,1.68,1.95)
	_solid(Y*.42,Vector3(1.55,.84,2.22))
	for i in 7:
		_board(Y*.55+X*(i-3)*.19,Vector3(.18,.084,2.15),_tone(PINE,_r(.73,1.0)))
	for s in [-1,1]:
		_board(Vector3(s*.61,.50,.8),Vector3(.1,.12,4.01),WOOD)
		for k in range(3 if s<0 else 0):
			_board(Vector3(s*.68,.72+k*.178,0),Vector3(.072,.153,2.22),_tone(WOOD,_r(.9,1.2)))
			_board(Vector3(s*.69,.84,(k-1)*.94),Vector3(.11,.73,.12),TAR)
		var center:=Vector3(.72*s,.37,0)
		for j in 14:
			var pre:=center+Basis(X,j*TAU/14.0).y*.35
			var nxt:=center+Basis(X,(j+1)*TAU/14.0).y*.35
			_line(center,pre,.035,PINE)
			_line(pre,nxt,.085,TAR)
		_tube(center-X*.16*s,center+X*.14*s,.095,.094,TAR)
	for i in 3:
		_board(Vector3(0,.68+.17*i,-1.05),Vector3(1.33,.16,.066),WOOD)
	_board(Vector3(.43,.606,0),Vector3(.62,.058,1.74),WOOD)
	_local()
