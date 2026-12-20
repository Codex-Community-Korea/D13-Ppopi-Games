extends "res://opening/valley/region.gd"
## The same frame is used from the trail and in the interior.
## The world anchor for mount is the exterior threshold, at ground level.

const FIR=Color("574536")
const OAK=Color("776043")
const WET=Color("41372e")
const GREY=Color("857966")
const MOSS=Color("545237")
const RUST=Color("724631")
const EDGE=Color("988269")
const NAIL=Color("252824")
const FRAME=Color("523f30")
const DARK=Color("29251f")
const LIME=Color("ac9c7f")
const PATINA=Color("394d4c")
var _indoors:=false
var _door_hinge:Node3D
var _closed:=false
var _ajar:=.034
var _drift:float=0.

static func mount(parent:Node3D,origin:Vector3) -> Node3D:
	var house=load("res://valley/hut.gd").new()
	parent.add_child(house)
	house.name="LoggingShelter"
	house.position=origin+Vector3(0,0,-3.6)
	house.assemble(false)
	return house

func assemble(inside:bool) -> void:
	_indoors=inside
	_rng.seed=1189715
	_body=StaticBody3D.new()
	add_child(_body)
	_materials_init()
	_wall_panel(Vector3(0,0,3.6),0.0,8.8,0,0,1.44,2.32)
	_wall_panel(Vector3(-4.4,0,0),-PI/2,7.2,-1,1.05,1.87,2.34)
	_wall_panel(Vector3(0,0,-3.6),PI,8.8,-2.1,1.19,1.52,2.24)
	_wall_panel(Vector3(4.4,0,0),PI/2,7.2,0,0,0,0)
	_local()
	for x in [-4.34,4.34]:
		for z in [-3.54,3.54]:
			_board(Vector3(x,1.56,z),Vector3(.342,3.12,.336),WET)
			_box(Vector3(x,.18,z),Vector3(.387,.36,.416),Color("45413c"))
		_line(Vector3(x,3.02,-4),Vector3(x,3.02,4.54),.265,FRAME)
		_line(Vector3(x,.21,-3.59),Vector3(x,.21,3.59),.238,WET)
	_gables()
	_slate()
	_flue()
	_split_window(Vector3(-4.4,0,-1),-PI/2,1.87,1.05,2.34,true)
	_split_window(Vector3(2.1,0,-3.6),PI,1.52,1.19,2.24,false)
	_local()
	_entry()
	if not inside:
		_weathering()
		_yard()
	else:
		_backdrop_outside()
	_flush(self)

func _process(dt:float) -> void:
	if _door_hinge:
		_drift+=dt
		var target:=.058 if _indoors else .215
		if _closed:target=_ajar
		_door_hinge.rotation.y=lerpf(_door_hinge.rotation.y,-target,1.-exp(-dt*2.64))
		_door_hinge.rotation.y+=sin(2.18*_drift)*dt*(.011 if _indoors else .042)

func draw_door(amount:float) -> void:
	_ajar=lerpf(.034,.34,amount)
	_door_hinge.rotation.y=-_ajar

func set_door(ajar:bool) -> void:
	_closed=not ajar
	if ajar and _door_hinge:
		_door_hinge.rotation.y=-.63

func _wear(p:Vector3,w:float,c:Color,dir:float=1.0) -> void:
	# Ragged peeling edges on long planks, applied on the side visible in this visit.
	for i in ceili(w*.82):
		var q:=p+Vector3(_r(-w*.41,w*.41),_r(-.06,.078),dir*.055)
		var amount:=minf(w*.067,_r(.063,.31))
		_poly(q-X*amount,q+Y*_r(.003,.018),q+X*amount,q-Y*.006,c)
		if i%3==0:
			_poly(q+Y*.022,q+Y*.026,q+X*amount*.73+Y*.022,q+X*amount*.73+Y*.022,_tone(c,1.26))

func _course(left:float,right:float,y:float,h:float,side:float) -> void:
	var width:=right-left
	if width<.02:return
	var count:=2 if width>4.8 else 1
	var division:=lerpf(left,right,_r(.36,.64))
	for i in count:
		var a:=left if i==0 else division
		var b:=right if i==1 or count==1 else division
		var depth:=_r(-.007,.007)
		var p:=Vector3((a+b)*.5,y,depth)
		var colour:=_tone(FIR,_r(.75,1.29))
		if y<.45:colour=colour.darkened(.26)
		_board(p,Vector3(b-a-.008,h,.106),colour,Vector3(_r(-.005,.005),0,_r(-.001,.001)))
		_wear(p,b-a,colour.darkened(.267),side)
		if b-a>.6:
			for end in [a+.18,b-.18]:
				var nail:=Vector3(end,y-.038,depth+side*.052)
				_tube(nail,nail+Z*side*.014,.017,.013,NAIL,5)
				if not _indoors:
					_poly(nail-X*.006+Z*.003,nail-Y*.066+Z*.003,nail+X*.006+Z*.003,nail+X*.006+Z*.003,RUST)

func _wall_panel(at:Vector3,spin:float,w:float,slot:float,bottom:float,width:float,top:float) -> void:
	_local(at,spin)
	var side:float=-1 if _indoors else 1
	for i in 16:
		var h:=3.07/16
		var y:=h*(i+.5)
		var gap:=.029 if i in [2,12] else _r(.001,.009)
		if y>bottom and y<top and width>0:
			_course(-w*.5,slot-width*.5,y,h-gap,side)
			_course(slot+width*.5,w*.5,y,h-gap,side)
		else:
			_course(-w*.5,w*.5,y,h-gap,side)
	for x in [-w*.5+.065,w*.5-.065]:
		_board(Vector3(x,1.53,0),Vector3(.21,3.07,.273),WET)
	for x in [-w*.348,w*.348]:
		if width>0 and absf(x-slot)<width*.5+.11:continue
		_board(Vector3(x,1.53,-.107),Vector3(.173,3.07,.18),FRAME)
		_board(Vector3(x,1.53,.067),Vector3(.121,3.07,.126),_tone(FRAME,_r(.78,1.13)))
		for y in [.46,2.7]:
			_tube(Vector3(x,y,.113),Vector3(x,y,.143),.023,.023,NAIL,6)
	if _indoors:
		_solid(Vector3(0,1.63,.029),Vector3(w,3.34,.218))
	else:
		_solid(Vector3(0,1.45,0),Vector3(w,3.27,.22))
		for i in ceili(w/.56):
			var p:=Vector3(-w*.5+(i+.5)*.56,-.192,.013)
			_box(p,Vector3(.559,.423,.34),_tone(Color("574f42"),_r(.67,1.2)),false,Vector3(0,_r(-.04,.04),_r(-.064,.064)))
	_local()

func _gables() -> void:
	for side in [-1,1]:
		var z:float=3.6*side
		for j in 10:
			var level:=3.112+.187*j
			var half:float=4.4*(4.975-level)/1.931
			_board(Vector3(0,level,z),Vector3(half*2,.182,.112),_tone(FIR,_r(.73,1.07)))
		_board(Vector3(0,3.85,z),Vector3(.182,1.915,.236),FRAME)
		for x in [-3.96,3.96]:
			_line(Vector3(x,3.036,z),Vector3(0,4.819,z),.169,WET)
		_board(Vector3(0,2.982,z),Vector3(9.4,.241,.286),FRAME)
		if side==1:
			# A forked beam, old insect holes and a boarded triangular smoke vent.
			for x in [-1.02,1.02]:
				_line(Vector3(x,3.04,z+.14),Vector3(0,4.041,z+.14),.104,OAK)
			_box(Vector3(0,3.525,z+.146),Vector3(.78,.67,.042),DARK)
			for j in 5:
				_board(Vector3(0,3.28+j*.129,z+.194),Vector3(.82,.085,.084),WET,Vector3(.21,0,.021))
	for j in 6:
		var z:float=-3.72+j*1.51
		_board(Vector3(0,3.077,z),Vector3(8.92,.18,.169),_tone(FIR,_r(.69,1.06)))
		for side in [-1,1]:
			_line(Vector3(4.51*side,2.861,z),Vector3(0,4.863,z),.172,FRAME)
			_line(Vector3(4.28*side,2.21,z),Vector3(3.54*side,3.016,z),.14,WET)
			_line(Vector3(2.5*side,3.1,z),Vector3(1.9*side,3.96,z),.097,WET)
	_board(Vector3(0,4.801,.205),Vector3(.201,.22,8.84),FRAME)

func _slate() -> void:
	# Damp staggered shingles on the steep pitches; a split sheathing panel over the bucket.
	for side in [-1,1]:
		for j in 20:
			var x:float=(j+.5)*.244*side
			var top:=4.96-absf(x)*.435
			var rain:bool=j==3 and side<0
			var fall:float=-.41*side
			_board(Vector3(x,top,-2),Vector3(.273,.071,4.074),_tone(WET,_r(.71,1.12)),Vector3(0,0,fall))
			_board(Vector3(x,top,2.46 if rain else 2.333),Vector3(.273,.071,4.54 if rain else 4.662),_tone(WET,_r(.7,1.26)),Vector3(0,0,fall))
			if not _indoors:
				for k in 9:
					if rain and k==4:continue
					var z:float=-3.491+k*.962+_r(-.084,.084)
					var p:=Vector3(x,top+.091,z)
					_board(p,Vector3(.275,.082,_r(.961,1.132)),_tone(Color("51463c"),_r(.61,1.05)),Vector3(.024,0,fall))
					if _rng.randf()<.31:
						_board(p+Y*.043,Vector3(.164,.016,_r(.12,.64)),_tone(MOSS,_r(.66,1.02)),Vector3(.026,0,fall))
		for z in [-4.068,4.76]:
			_line(Vector3(.01*side,5.057,z),Vector3(4.92*side,2.931,z),.179,WET)
		_board(Vector3(4.874*side,2.881,.332),Vector3(.14,.22,8.875),FIR)
	if _indoors:
		_solid(Vector3(0,3.48,0),Vector3(8.85,.142,7.2))
	else:
		_box(Vector3(0,5.029,.331),Vector3(.215,.17,8.898),WET)

func _flue() -> void:
	var p:=Vector3(.286,4.932,-2.987)
	_box(p,Vector3(.664,.091,.703),Color("4b4239"))
	_tube(p-Y*.21,p+Y*1.132,.144,.141,Color("2c2e2d"),11)
	for y in [.3,.86,1.06]:
		_tube(p+Y*y,p+Y*(y+.034),.161,.16,IRON,11)
	_tube(p+Y*1.115,p+Y*1.271,.221,.027,IRON,11)


func _split_window(at:Vector3,spin:float,w:float,lo:float,hi:float,broken:bool) -> void:
	_local(at,spin)
	var mid:float=(lo+hi)*.5
	var hh:=hi-lo
	for side in [-1,1]:
		_board(Vector3((w*.5+.026)*side,mid,0),Vector3(.154,hh+.18,.254),FRAME)
		_board(Vector3(0,mid+side*hh*.5,0),Vector3(w+.2,.102,.208),OAK)
		_board(Vector3((w*.5+.026)*side,mid,.13),Vector3(.21,hh+.31,.083),GREY)
		_board(Vector3((w*.5+.026)*side,mid,-.13),Vector3(.144,hh+.3,.086),OAK)
	_board(Vector3(0,lo-.034,-.059),Vector3(w+.45,.094,.42),_tone(OAK,.7))
	_board(Vector3(0,hi+.055,.075),Vector3(w+.45,.109,.32),FIR)
	_board(Vector3(0,mid,0),Vector3(.073,hh,.079),FRAME,Vector3(0,0,.03 if broken else .0))
	_board(Vector3(w*.241,mid,0),Vector3(w*.45,.063,.069),FIR)
	if not broken:
		_board(Vector3(-w*.24,mid,0),Vector3(w*.45,.064,.076),FIR)
	else:
		_line(Vector3(-w*.452,mid+.041,0),Vector3(-w*.321,mid-.072,.017),.069,WET)
		for j in 11:
			var scale:float=.129+(.1 if j==1 or j==6 else 0.0)
			var q:=Vector3(-w*.42+j*w*.077,lo+.05,.004)
			var a:=q+Vector3(_r(-.055,.055),_r(.021,scale),0)
			_poly(q,q+Vector3(.148,0,0),a,a,Color(.69,.78,.83,.24),3)
			_line(q+Vector3(.148,0,0),a,.004,Color("8ca6ae"))
	for i in 2:
		var x:float=.04 if i==0 else -w*.459
		if i==1 and broken:continue
		var base:=Vector3(x,lo+.04,.016)
		var right:=base+X*w*.41
		var up:=Y*(hh-.08)
		var tint:=Color(.49,.63,.69,.14)
		_poly(base,right,right+up,base+up,tint,3)
		var q:=base+up*.77+X*.19
		_line(q,q+up*.22-X*.132,.008,Color("9aa4a4"))
		_line(q,q+X*.17-Y*.13,.006,Color("8e9f9d"))
		_line(q,q+X*.12+Y*.03,.006,Color("8c9794"))
	if not broken:
		_line(Vector3(-w*.54,lo+.145,.17),Vector3(w*.56,lo+.33,.17),.082,FRAME,.185)
	else:
		_line(Vector3(-w*.54,hi-.305,.179),Vector3(.125,hi+.073,.18),.087,FIR,.162)
		_line(Vector3(.96,lo-.036,.174),Vector3(.64,mid-.047,.18),.084,WET,.179)
		if not _indoors:
			for j in 4:
				_board(Vector3(1.186+.146*j,mid-.09,.119),Vector3(.145,hh+.12,.08),_tone(Color("4f5a51"),_r(.66,1.05)),Vector3(0,0,-.096))
			_line(Vector3(1.125,lo+.16,.215),Vector3(1.71,lo+1.01,.215),.082,FIR,.12)
	_local()

func _entry() -> void:
	_local(Vector3(0,0,3.6))
	for x in [-.767,.767]:
		_board(Vector3(x,1.157,0),Vector3(.188,2.34,.319),FRAME)
		_board(Vector3(x,1.133,.184),Vector3(.18,2.356,.07),OAK)
		_board(Vector3(x,1.133,-.172),Vector3(.194,2.356,.056),_tone(FIR,.75))
		_box(Vector3(x,.171,0),Vector3(.242,.34,.344),WET)
	_board(Vector3(0,2.32,0),Vector3(1.93,.174,.4),FRAME)
	_board(Vector3(0,.012,0),Vector3(1.688,.04,.438),WET)
	_local()
	_start_layer("LoosePlankDoor")
	for i in 7:
		var q:=Vector3(.092+i*.186,1.142+_r(-.013,.013),0)
		_board(q,Vector3(.181,2.189,.064),_tone(Color("665238"),_r(.69,1.08)),Vector3(0,0,_r(-.002,.002)))
		for j in 4:
			var p:=q+Vector3(_r(-.062,.062),_r(-.8,.8),.0325)
			_poly(p+Y*.18,p-X*.006,p-Y*.09,p+X*.0045,DARK)
	for dir in [-1,1]:
		var z:float=dir*.066
		for h in [.355,1.919]:
			_board(Vector3(.645,h,z),Vector3(1.24,.145,.067),WET)
			_box(Vector3(.18,h,z*1.53),Vector3(.48,.069,.022),IRON)
			for i in 4:
				var q:=Vector3(.068+i*.098,h,z*1.58)
				_tube(q,q+Z*.022*dir,.016,.015,NAIL)
		_box(Vector3(1.159,1.122,z),Vector3(.127,.196,.025),RUST)
		_line(Vector3(1.15,1.1,z),Vector3(1.15,1.1,z+dir*.126),.039,NAIL)
		_line(Vector3(1.15,1.1,z+dir*.122),Vector3(1.012,1.1,z+dir*.122),.042,IRON)
	_line(Vector3(.11,.43,.061),Vector3(1.15,1.845,.061),.099,FIR,.129)
	_end_layer()
	_door_hinge=_layers.LoosePlankDoor
	_door_hinge.position=Vector3(-.649,.0,3.6)
	_door_hinge.rotation.y=-.528 if _indoors else -.215
	if not _indoors:
		# A low landing leaves a level approach for the character controller.
		for j in 6:
			_board(Vector3(.009,.001,3.773+.164*j),Vector3(2.13,.031,.161),_tone(FIR,_r(.65,1.07)))
		for x in [-1.248,1.248]:
			_board(Vector3(x,1.445,4.35),Vector3(.161,2.887,.181),WET,Vector3(0,0,x*.024))
			_line(Vector3(x,2.19,4.361),Vector3(x+signf(x)*.73,2.969,4.36),.102,FIR)
			_box(Vector3(x,.094,4.34),Vector3(.292,.214,.321),ROCK)
			_solid(Vector3(x,1.445,4.35),Vector3(.178,2.9,.187))
		_board(Vector3(0,2.925,4.366),Vector3(5.31,.19,.188),WET)

func _weathering() -> void:
	# Coarse moss lines, old wood scars and split shingles on the two approach faces.
	for item in [[Vector3(0,0,3.6),0.0,8.8],[Vector3(-4.4,0,0),-PI/2,7.2]]:
		_local(item[0],item[1])
		for i in 53:
			var x:=_r(-item[2]*.48,item[2]*.48)
			if item[1]==0 and absf(x)<1:continue
			var q:=Vector3(x,_r(.056,.51),.073)
			_poly(q+X*.088,q+Y*_r(.06,.255),q-X*_r(.07,.24),q-Y*.167,_tone(MOSS,_r(.54,.86)))
		for i in 5:
			var x:=_r(1.19,3.19)*(1 if i<3 else -1)
			var from:=Vector3(x,2.811,.161)
			for j in 8:
				var q:=from+Vector3(_r(-.08,.08),-_r(.038,.112),.01)
				_line(from,q,.009,_tone(MOSS,.67))
				_poly(q,q+X*.095-Y*.05,q+X*.032-Y*.09,q-X*.017-Y*.051,_tone(MOSS,_r(.58,1.07)))
				from=q
	_local()
	for i in 9:
		var p:=Vector3(-4.68,2.51+i*.041,-3.1+.167*i)
		_line(p,p+Vector3(.19,.343,.164),.068,WET)
	_line(Vector3(-4.629,.147,-2.983),Vector3(-4.645,2.62,-3.17),.101,WET)
	_line(Vector3(-4.641,1.941,-3.091),Vector3(-4.604,2.177,.151),.079,WET)

func _yard() -> void:
	# Splitting block with an old iron wedge and a stack of rain-darkened wood.
	var block:=Vector3(-3.32,0,4.23)
	_solid(block+Y*.245,Vector3(.623,.5,.559))
	_tube(block-Y*.1,block+Y*.49,.39,.315,Color("453423"),11)
	_tube(block+Y*.49,block+Y*.497,.29,.29,Color("988166"),11)
	_line(block+Vector3(-.08,.5,-.086),block+Vector3(.022,.652,-.073),.093,IRON,.042)
	for j in 19:
		var offset:=Vector3(_r(-.591,.59),.021,_r(-.53,.47))
		_board(block+offset,Vector3(_r(.062,.218),.018,.056),EDGE,Vector3(.08,_r(-.74,.58),.12))
	for j in 4:
		for i in range(9-j):
			var q:=Vector3(1.716+j*.102+i*.244,.14+.217*j,4.085+_r(-.057,.16))
			_tube(q-Z*.369,q+Z*.45,.128,.116,_tone(FIR,_r(.63,.88)),8)
			_tube(q+Z*.448,q+Z*.456,.106,.106,_tone(GREY,_r(.65,1.16)),8)
			_tube(q+Z*.456,q+Z*.46,.042,.041,_tone(OAK,.89),7)
	_solid(Vector3(2.71,.42,4.058),Vector3(2.19,.86,.826))
	_contact(Vector3(2.77,0,4.26),1.59,.813)
	for i in 46:
		var p:=Vector3(_r(-4.66,4.62),0,_r(3.62,4.51))
		if absf(p.x)>1.26:_fringe(p,6,.68)
	for i in 42:
		_fringe(Vector3(_r(-4.77,-4.47),0,_r(-3.67,3.57)),7,.72)

func _backdrop_outside() -> void:
	_box(Vector3(0,-.47,0),Vector3(72,.58,72),Color("453f32"))
	# Cold ridges beyond a clearing, then the sawn trunks nearest the glass.
	for j in 2:
		var h:=3.4 if j==0 else 1.8
		var col:=Color("718394") if j==0 else Color("526372")
		for i in 38:
			var a:=TAU*i/38
			var b:=TAU*(i+1)/38
			var left:=Vector3(cos(a),0,sin(a))*(33-j*8)
			var right:=Vector3(cos(b),0,sin(b))*(33-j*8)
			var ha:=h+sin(a*6.+j)*.73+sin(a*11.-j)*.32
			var hb:=h+sin(b*6.+j)*.73+sin(b*11.-j)*.32
			_poly(left-Y,left+Y*ha,right+Y*hb,right-Y,col)
	for i in 28:
		var theta:=TAU*i/28
		var p:=Vector3(cos(theta),0,sin(theta))*_r(14.9,23.3)
		_pine(p,_r(6,14),true)
	for i in 18:
		var theta:=TAU*i/18
		var p:=Vector3(cos(theta),0,sin(theta))*_r(9.4,12.9)
		_tree(p,_r(5.5,11),true)
	for i in 7:
		var p:=Vector3(_r(-9.12,-6.68),-.16,_r(-6.63,4.37))
		var q:=Vector3(_r(-3.9,7.36),-.16,_r(-9.8,-6.85))
		_tree(p,_r(2.45,6.2),i%3!=1)
		_tree(q,_r(2.82,7.16),i%3!=0)
	for i in 17:
		var p:=Vector3(_r(-9.4,-5.27),-.2,_r(-4.1,5.4))
		var cut:=p+Y*_r(.53,.97)+X*_r(-.14,.17)
		_tube(p,cut,.173,.156,WET,6)
		_tube(cut,cut+Y*.017,.139,.136,OAK,6)
		_fringe(p+Z*.22,11,_r(.45,.93))
