extends "res://opening/valley/region.gd"
## The woodcutters have gone downhill. Every surviving fixture has a practical use.
const OLD=Color("887256")
const BARK=Color("57402e")
const SPLIT=Color("b59567")
const OIL=Color("412f24")
const ASHEN=Color("312d29")
const SLATE=Color("3b4142")
const STEEL=Color("737670")
const BRASS=Color("c09557")
const TIN=Color("aab3ad")
const PAINT=Color("36524b")
const RUST=Color("8e4c32")
const KNIT=Color("705141")
const SNOW=Color("cebe9e")
const CANVAS=Color("79705a")
const SHIRT=Color("50606a")
const TARP=Color("81745e")
const PLAID=Color("7c4436")
const PARCHMENT=Color("c8b488")
const INK=Color("3b3228")
const COOL=Color("a8cce7")
const GLOW=Color("ffb768")
const FLARE=Color("ffe7ac")
const FRONT:=Vector3(0,0,3.6)
const REAR:=Vector3(0,0,-3.6)
var shots: Dictionary={}
var _shell
var _cupboard: Node3D
var _curtain_node: Node3D
var _ripples:Array[Node3D]=[]
var _droplets:Array[Node3D]=[]
var _bobbing: Array[Node3D]=[]
var _candle: Node3D
var _started:=false
var _damp:=true

func build(_place:String,day:int,flags:Dictionary) -> void:
	_day=day
	_flags=flags
	_rng.seed=8261107
	_body=StaticBody3D.new()
	_body.name="Furniture"
	add_child(_body)
	_materials_init()
	_materials[4]=_materials[3]
	_point("spawn",0,2.29)
	_point("exit",0,3.32)
	_point("leak",-.82,.07)
	_point("window",-3.91,-1)
	_point("bed",-2.32,-2.81)
	_point("stove",.11,-2.94)
	_point("table",2.03,-1.39)
	_point("pantry",3.89,1.36)
	_point("anna_table",2.29,-2.38)
	_point("anna_pantry",.84,.44)
	_point("anna_bed",-3.19,-1.91)
	_point("anna_window",-3.43,-1.65)
	_point("anna_leak",-1.83,.13)
	_point("emil_table",1.79,-.31)
	_point("hook",-1.85,3.22)
	shots={
		"entry":[Vector3(.16,1.68,3.24),Vector3(-.39,1.01,-1.35),65.0],
		"table":[Vector3(-.16,1.41,-.19),Vector3(2.03,1.11,-1.39),47.0],
		"bread":[Vector3(1.083,1.337,-.856),Vector3(1.897,.934,-1.406),35.0],
		"photo":[Vector3(1.398,1.317,-1.165),Vector3(1.78,.826,-1.32),25.0],
		"leak":[Vector3(.69,1.27,1.19),Vector3(-.84,.27,.06),49.0],
		"bed":[Vector3(-.38,1.71,-.72),Vector3(-2.51,.853,-2.73),45.0],
		"window":[Vector3(-1.33,1.44,.31),Vector3(-4.19,1.55,-.97),51.0],
		"pantry":[Vector3(2.10,1.39,.97),Vector3(3.9,1.33,1.26),63.0],
		"stove":[Vector3(-.92,1.08,-1.18),Vector3(.11,.763,-2.89),46.0]
	}
	_shell=load("res://valley/hut.gd").new()
	add_child(_shell)
	_shell.assemble(true)
	_boards()
	_cots()
	_stove_top()
	_table_top()
	_empty_shelves()
	_hangers()
	_water_ingress()
	_mending()
	_webs()
	_light_under_rafters()
	_flush(self)
	_motes()
	_refresh_layers()
	_started=true

var holding_cupboard:=false

func grip_position() -> Vector3:
	return _cupboard.to_global(Vector3(-.133,1.289,-1.263))

func pull_cupboard(amount:float) -> void:
	holding_cupboard=true
	_cupboard.rotation.y=lerpf(.069,1.76,amount)

func set_door(ajar:bool) -> void:
	if _shell:
		_shell.set_door(ajar)

func _refresh_layers() -> void:
	if _cupboard==null:return
	var cloth:=str(_flags.get("cloth",""))
	var fire:=bool(_flags.get("fire",false))
	var bread:=bool(_flags.get("bread",false))
	var opened:=bool(_flags.get("pantry_open",false))
	_layers.LastCoal.visible=fire
	_layers.ColdAsh.visible=not fire
	_layers.Wool.visible=cloth=="bed"
	_layers.Blackout.visible=cloth=="window"
	_layers.WindowRay.visible=cloth!="window"
	_layers.Parcel.visible=cloth==""
	_layers.Loaf.visible=bread
	if _day==2 and _layers.has("Share"):
		_layers.Share.visible=bread
		_layers.Heel.visible=bread
	_layers.Mending.visible=_day>2 and not bread
	_layers.Family.visible=_day==1 and _flags.get("photo",false)
	_layers.Scarf.visible=not bool(_flags.get("scarf",false))
	_damp=(_day==1 or bread or _flags.get("rain",false))
	if not _started:_cupboard.rotation.y=1.76 if opened else .069

func _process(dt:float) -> void:
	if not _started:return
	super._process(dt)
	var angle:=1.76 if bool(_flags.get("pantry_open",false)) else .069
	if not holding_cupboard:_cupboard.rotation.y=lerp_angle(_cupboard.rotation.y,angle,1.0-exp(-dt*5.5))
	_curtain_node.rotation.x=sin(_clock*1.21)*.009+sin(_clock*2.6)*.007
	_candle.rotation.z=sin(_clock*5.74)*.094
	_candle.scale.y=.94+.18*sin(11.47*_clock)
	for i in _bobbing.size():
		var f:=_clock*7.0+1.64*i
		_bobbing[i].scale.y=1.0+sin(f*1.39)*.27+.14*sin(f*2.7)
		_bobbing[i].rotation.z=.21*sin(f)
	for i in _droplets.size():
		var period:=.98+i*.39
		var phase:=fposmod(_clock+i*.25,period)
		var fall:=.951 if i!=0 else .904
		_droplets[i].position.y=4.53-4.99*phase*phase
		_droplets[i].visible=phase<fall and _damp
		var r:=clampf((phase-fall)/.245,0,1)
		_ripples[i].visible=r>0 and r<1 and _damp
		_ripples[i].scale=Vector3.ONE*(.1+1.2*r)

func _boards() -> void:
	_solid(Vector3(0,-.11,0),Vector3(8.86,.22,7.33))
	_box(Vector3(0,-.128,0),Vector3(8.91,.139,7.28),Color("231c1a"))
	for i in 35:
		var x:float=-4.4+(i+.5)*8.8/35
		var begin:float=-3.61
		var chunk:=0
		var value:=_tone(Color("725941"),_r(.68,1.09))
		while begin<3.59:
			var end:=minf(_r(1.37,3.27)+begin,3.61)
			if 3.61-end<.44:end=3.61
			var center:=Vector3(x,-.037-_r(.0,.006),(begin+end)*.5)
			var shade:=_tone(value,_r(.8,1.02))
			_board(center,Vector3(.244,.074,end-begin-.009),shade)
			for z in [begin+.087,end-.08]:
				for dir in [-1,1]:
					var nail:=Vector3(x+dir*.067,.0,z)
					_tube(nail-Y*.015,nail+Y*.0015,.0086,.009,IRON,6)
			for j in 7:
				var spot:=Vector3(x+_r(-.093,.093),.0003,_r(begin+.16,end-.14))
				var w:=_r(.002,.006)
				var len:=minf(_r(.063,.334),end-spot.z)
				_poly(spot-X*w,spot+Z*len,spot+X*w,spot-Z*.058,shade.darkened(_r(.36,.62)))
			chunk+=1
			begin=end
	# Tarred, rotting boards, splinters where the roof has opened.
	for p in [points.leak,points.window,points.exit,points.stove]:
		_contact(p,1.55,1.46,.5,true)
	for j in 19:
		var x:=_r(-3.6,3.6)
		_contact(Vector3(x,0,-3.51),1.28,.59,.51,true)
		_contact(Vector3(x,0,3.51),1.21,.58,.53,true)
		_contact(Vector3(-4.29,0,x),.71,1.68,.52,true)
		_contact(Vector3(4.29,0,x),.79,1.66,.58,true)
	for j in 9:
		var p:=Vector3((.09 if j%2 else -.08)-.1*j,.007,3.42-j*.303)
		_disc(p,.067,.101,Color("3f3427"),_r(-.27,.37),8)
		_disc(p+Z*.147,.054,.056,Color("3e3125"),0,7)
	for origin in [Vector3(-3.79,0,-.56),Vector3(-3.39,0,2.77),Vector3(.06,0,3.19),Vector3(3.35,0,2.61),Vector3(-.17,0,-2.45)]:
		for j in 41:
			var q:Vector3=origin+Vector3(_r(-.7,.7),_r(.011,.025),_r(-.731,.51))
			var a:=Basis(Y,_r(0,TAU))
			var len:=_r(.037,.112)
			var c:=_tone(Color("8a5d31"),_r(.57,1.27))
			_poly(q-a.z*.041,q+a.x*len,q+a.z*.031,q-a.x*len,c)
			_poly(q+a.x*len,q+a.z*.021+Y*.024,q-a.x*len,q+a.z*.039,c.darkened(.21))
	for j in 75:
		var p:=Vector3(_r(-4.26,4.26),.017,_r(-3.39,3.39))
		_board(p,Vector3(.012,.008,_r(.037,.19)),_tone(OLD,_r(.77,1.27)),Vector3(.023,_r(0,TAU),0))


func _fabric(x:float,z:float,half_len:float,half_depth:float,pad:float,phase:float) -> Vector3:
	var folds:float=(sin(z*25.43+x*8.01)+sin(z*19.82-x*8.79))*.012
	var seam:=sin(x*74.3+z*3.4)*.004
	var bag:=maxf(.0,1.0-pow(absf(x),6)-pow(absf(z),6))
	var edge:=maxf(absf(x)-.91,0.0)+maxf(absf(z)-.89,0.0)
	return Vector3(x*half_len,.098*bag+folds+seam-pad*edge+.013*sin(x*4.97+phase),z*half_depth)

func _bedding(p:Vector3,w:float,d:float,rug:bool) -> void:
	var count:=24
	var rows:=13
	for i in count:
		var u1:float=float(i)*2/count-1
		var u2:float=float(i+1)*2/count-1
		for j in rows:
			var v1:float=float(j)*2/rows-1
			var v2:float=float(j+1)*2/rows-1
			var color:=Color("7b6c53") if not rug else Color("8e7a5b")
			if rug and i in [2,5,19,21]: color=Color("593e2f")
			if rug and j in [2,5,10,11]: color=color.lerp(Color("8a4338"),.61)
			var a:=_fabric(u1,v1,w,d,.61 if rug else .284,p.x)
			var b:=_fabric(u1,v2,w,d,.61 if rug else .284,p.x)
			var c:=_fabric(u2,v2,w,d,.61 if rug else .284,p.x)
			var e:=_fabric(u2,v1,w,d,.61 if rug else .284,p.x)
			_poly(p+a,p+b,p+c,p+e,_tone(color,_r(.89,1.07)))
	for i in 26:
		var u:float=-.907+i*.0691
		var start:=p+_fabric(u,1,w,d,.61 if rug else .284,p.x)
		_line(start,start+Vector3(.022,-_r(.07,.15),_r(.024,.07)),.01,OLD)

func _cots() -> void:
	var p:Vector3=points.bed
	_contact(p,1.6,.932,.82,true)
	_solid(p+Y*.268,Vector3(2.247,.586,1.057))
	for x in [-1.07,1.07]:
		for z in [-.473,.473]:
			var height:=.91 if x<0 else .557
			_box(p+Vector3(x,height*.5,z),Vector3(.097,height,.097),BARK)
			_box(p+Vector3(x,height,z),Vector3(.112,.048,.121),OLD)
		_box(p+Vector3(x,.308,0),Vector3(.075,.122,1),OIL)
	for z in [-.467,.467]:
		_board(p+Vector3(0,.31,z),Vector3(2.215,.156,.099),_tone(BARK,.84))
	for i in 15:
		_board(p+Vector3(-.97+i*.139,.345,.021),Vector3(.121,.052,1.026),_tone(OLD,_r(.81,1.1)))
	for i in 3:_board(p+Vector3(-1.062,.503+i*.142,0),Vector3(.068,.121,.89),OLD)
	_box(p+Y*.425,Vector3(2,.108,.928),CANVAS)
	for i in 75:
		var a:=p+Vector3(_r(-.96,.95),_r(.396,.46),_r(.452,.47))
		_line(a,a+Vector3(_r(-.126,.11),_r(-.082,.013),_r(.071,.136)),.008,_tone(Color("bda679"),_r(.66,1.03)))
	_bedding(p+Y*.477,1.049,.487,false)
	_bedding(p+Vector3(-.691,.577,-.025),.294,.365,false)
	_start_layer("Wool")
	_bedding(p+Vector3(.254,.591,.047),.872,.601,true)
	_box(p+Vector3(.728,.694,.171),Vector3(.203,.014,.16),PLAID,false,Vector3(0,.255,.06))
	for j in 8:
		var q:=p+Vector3(.661+j*.021,.715,.268-j*.006)
		_box(q,Vector3(.005,.005,.025),CLOTH)
	_end_layer()
	# A second bed is still only a pile of old jute and a roll of empty sacking.
	var pallet:=Vector3(-3.55,.0,1.63)
	_solid(pallet+Y*.097,Vector3(.87,.22,1.97))
	_board(pallet+Y*.046,Vector3(.91,.085,2.02),WET_WOOD)
	for i in 6:
		var q:=pallet+Vector3(.147*i-.38,.14,0)
		_tube(q-Z*.914,q+Z*.91,.124,.109,_tone(CANVAS,_r(.78,.99)),7)
	for j in 3:
		_box(pallet+Vector3(0,.249+j*.076,.68),Vector3(.7,.08,.34),_tone(KNIT,1.0+.081*j),false,Vector3(.017,.077*j,.031))

const WET_WOOD=Color("483728")

func _stove_top() -> void:
	var p:Vector3=points.stove
	_contact(p,1.29,1.03,.77,true)
	_solid(p+Y*.541,Vector3(.997,1.112,.931))
	_box(p+Y*.053,Vector3(1.38,.106,1.206),Color("525252"))
	for j in 5:
		for i in 3:
			var q:=p+Vector3(-.557+i*.537+.076*(j%2),.142+j*.245,-.451)
			_box(q,Vector3(.532,.232,.198),_tone(Color("705046"),_r(.59,1.19)))
	for x in [-.36,.36]:
		for z in [-.29,.29]:
			_line(p+Vector3(x,.12,z),p+Vector3(x*.8,.39,z*.82),.081,SLATE)
	_box(p+Y*.688,Vector3(.884,.729,.719),Color("282825"))
	for i in [.331,.473,.981,1.061]:
		_box(p+Y*i,Vector3(.959,.048,.789),SLATE)
	_box(p+Vector3(0,.73,.367),Vector3(.704,.422,.062),Color("493a30"))
	_box(p+Vector3(0,.734,.406),Vector3(.628,.354,.061),Color("201d1a"))
	for x in [-.363,.363]:
		for i in 3:
			var q:=p+Vector3(x,.571+i*.145,.416)
			_tube(q,q+Z*.061,.024,.023,IRON,8)
	for j in 8:
		var q:=p+Vector3(-.278+j*.079,.565,.468)
		_line(q,q+Y*.309,.019,IRON)
		_line(q-Y*.19,q-Y*.12,.033,Color("232321"))
	_line(p+Vector3(.322,.73,.411),p+Vector3(.537,.73,.542),.031,BRASS)
	for j in 97:
		var q:=p+Vector3(_r(-.414,.414),_r(.363,.929),.361)
		_poly(q-X*.027,q+Y*.009,q+X*.027,q-Y*.011,_tone(RUST,_r(.47,.66)))
	# A crooked black stovepipe, patched elbow, and soot up the wall.
	var pipe:=p+Vector3(.192,1.067,-.184)
	_tube(pipe,pipe+Y*1.28,.138,.137,SLATE,12)
	_tube(pipe+Y*1.21,pipe+Vector3(-.033,1.62,.202),.139,.131,ASHEN,12)
	_tube(pipe+Vector3(-.033,1.57,.202),pipe+Vector3(-.018,3.87,.133),.131,.134,ASHEN,12)
	for j in [.11,.81,1.18]:
		_tube(pipe+Y*j,pipe+Y*(j+.037),.159,.159,IRON,13)
	_tube(pipe+Vector3(-.029,1.661,.18),pipe+Vector3(-.029,1.791,.18),.145,.145,RUST,12)
	for j in 41:
		var q:=Vector3(_r(-.23,.59),_r(1.24,3.1),-3.439)
		_poly(q-X*.152,q+Y*.44,q+X*.23,q-Y*.17,Color(.05,.035,.023,.076),4)
	# Kettle with a hand-bent wire bail.
	_start_layer("Kettle")
	var k:=V
	_tube(k,k+Y*.191,.174,.137,IRON,13)
	_tube(k+Y*.192,k+Y*.231,.147,.058,STEEL,13)
	_tube(k+Y*.23,k+Y*.268,.036,.036,ASHEN)
	var lip:=k+Vector3(-.269,.227,.063)
	var axis:=Vector3(-.144,.17,.016).normalized()
	_tube(k+Vector3(-.125,.057,.047),lip,.052,.027,STEEL,12,0,false)
	_tube(lip-axis*.009,lip,.032,.032,IRON,12,0,false)
	_tube(lip-axis*.016,lip-axis*.008,.025,.025,ASHEN,12)
	for i in 11:
		var a:float=i*PI/11
		var b:float=(i+1)*PI/11
		_line(k+Vector3(.141*cos(a),.146+.244*sin(a),0),k+Vector3(.141*cos(b),.146+.244*sin(b),0),.014,ASHEN)
	_end_layer()
	_layers.Kettle.position=p+Vector3(-.186,1.091,.083)
	_start_layer("ColdAsh")
	for i in 8:
		var spot:=p+Vector3(_r(-.274,.271),_r(.57,.606),.447)
		_box(spot,Vector3(.085,.065,.027),_tone(ASH,_r(.31,.7)),false,Vector3(0,0,_r(-.31,.33)))
	_end_layer()
	_start_layer("LastCoal")
	_box(p+Vector3(0,.674,.438),Vector3(.589,.205,.025),Color("8d3014"),false,V,false,1)
	_box(p+Vector3(0,.415,.399),Vector3(.666,.067,.008),Color("ef6222"),false,V,false,1)
	_light(p+Vector3(.04,.736,.744),2.67,4.31,Color("ffa661"),true)
	_end_layer()
	for i in 9:
		var q:=p+Vector3(-.245+.062*i,.603,.456)
		_start_layer("Dancer"+str(i))
		_tube(V,Vector3(_r(-.032,.037),_r(.087,.183),.01),.039,0,Color("fea135"),7,1)
		_tube(Vector3(.0,.002,.021),Vector3(.013,.078,.017),.025,0,FLARE,6,1)
		var tongue:=_current_layer
		_end_layer()
		tongue.position=q
		tongue.reparent(_layers.LastCoal,false)
		_bobbing.append(tongue)
	for i in 8:
		var q:=Vector3(.924+(i%3)*.164,.094+.145*floorf(i/3.0),-3.18)
		_tube(q-Z*.263,q+Z*.28,.082,.087,BARK)
		_tube(q+Z*.277,q+Z*.283,.073,.062,SPLIT)


func _table_top() -> void:
	var p:Vector3=points.table
	_contact(p,1.39,.871,.84,true)
	_solid(p+Y*.407,Vector3(1.73,.812,.935))
	for x in [-.753,.753]:
		for z in [-.346,.346]:
			var leg:=p+Vector3(x,0,z)
			_tube(leg,leg+Y*.699,.043,.063,OIL,7)
			_box(leg+Y*.649,Vector3(.134,.193,.115),BARK)
		_board(p+Vector3(x,.201,0),Vector3(.081,.074,.719),FIR_P)
	_board(p+Y*.227,Vector3(1.55,.058,.07),WET_WOOD)
	for z in [-.346,.346]:
		_board(p+Vector3(0,.696,z),Vector3(1.611,.128,.059),BARK)
	for j in 6:
		var q:=p+Vector3(_r(-.017,.018),.784,-.399+j*.158)
		_board(q,Vector3(1.791,.069,.156),_tone(Color("886341"),_r(.82,1.128)))
		for x in [-.761,.761]:
			_tube(q+Vector3(x,.033,0),q+Vector3(x,.036,0),.014,.012,IRON)
	for i in 78:
		var q:=p+Vector3(_r(-.747,.72),.8196,_r(-.444,.443))
		_poly(q-X*_r(.02,.146),q+Z*.002,q+X*.071,q-Z*.004,_tone(WOOD,_r(.52,1.06)))
	# A single tallow candle over a blackened saucer.
	var wax:=p+Vector3(.518,.822,-.27)
	_tube(wax,wax+Y*.024,.111,.134,IRON,15)
	_tube(wax+Y*.024,wax+Y*.068,.071,.047,BRASS,12)
	_tube(wax+Y*.066,wax+Y*.323,.041,.035,Color("f2d3a1"),11)
	for i in 8:
		var d:=Basis(Y,TAU*i/8).x
		_tube(wax+Y*_r(.133,.244)+d*.039,wax+Y*.29+d*.037,.006,.014,SNOW)
	_line(wax+Y*.321,wax+Y*.36,.004,ASHEN)
	_start_layer("Beeswax")
	_candle=_current_layer
	_tube(V,Y*.039,.005,.024,Color("fb9c35"),10,1)
	_tube(Y*.039,Y*.122,.024,0,FLARE,10,1)
	_end_layer()
	_candle.position=wax+Y*.353
	_light(wax+Vector3(-.078,.43,.06),1.064,3.42,Color("ffb973"),true)
	_mug(p+Vector3(.68,.822,.208),TIN)
	_mug(p+Vector3(-.611,.821,-.279),SLATE)
	_start_layer("Napkin")
	var nap:=V
	_box(nap,Vector3(.366,.008,.239),CLOTH,false,Vector3(0,-.084,0))
	for i in 3:
		_box(nap+Vector3(-.139+i*.013,.006,0),Vector3(.006,.004,.233),RUST,false,Vector3(0,-.084,0))
	_end_layer()
	_layers.Napkin.position=p+Vector3(.384,.822,.142)
	_start_layer("Family")
	# A real silver print resting flat on the wood.
	if _day==1:
		_local(p+Vector3(-.25,.822,.07),-1.183)
		_box(V,Vector3(.299,.006,.199),PARCHMENT)
		_family_print()
		_local()
	_end_layer()
	_start_layer("Loaf")
	_board(p+Vector3(-.205,.84,0),Vector3(.665,.04,.391),_tone(SPLIT,.8),Vector3(0,.081,0))
	_rye(p+Vector3(-.248,.861,-.023),2.993)
	if _day!=2:_rye(p+Vector3(-.141,.861,.057),.405)
	for j in 72:
		var spot:=p+Vector3(_r(-.48,.077),.863,_r(-.184,.179))
		var h:=_r(.0015,.006)
		_tube(spot,spot+Y*h,h*_r(.55,1.45),h*.37,_tone(PARCHMENT,_r(.64,1.23)),4)
	_end_layer()
	if _day==2:
		_start_layer("Share")
		_rye(p+Vector3(-.149,.861,.077),.12,true)
		_end_layer()
		if _flags.has("supper"):arrange_bread(_flags.supper==0,1.)
	# Low stools at the two occupied sides of the table.
	for seat in [points.emil_table,points.anna_table]:
		var place:Vector3=seat
		var movable:bool=_day==2 and place==points.emil_table
		if movable:_start_layer("BreakfastSeat")
		_contact(place,.5,.47,.62,true)
		for x in [-.17,.17]:
			for z in [-.148,.148]:
				_board(place+Vector3(x,.198,z),Vector3(.049,.396,.047),BARK)
			_board(place+Vector3(x,.184,0),Vector3(.04,.038,.342),OLD)
		for j in [-1,1]:
			_board(place+Vector3(j*.123,.405,0),Vector3(.241,.06,.447),OLD)
		if movable:_end_layer()
	# Spare chairs have been pushed away from the two actors.
	for offset in [Vector3(1.51,0,-.98),Vector3(1.62,0,.412)]:
		var q:Vector3=p+offset
		_contact(q,.491,.478,.6,true)
		_solid(q+Y*.323,Vector3(.411,.636,.414))
		for x in [-.192,.192]:
			for z in [-.167,.167]:
				var leg:=q+Vector3(x,.004,z)
				_box(leg+Y*.214,Vector3(.053,.428,.054),BARK)
		_board(q+Y*.434,Vector3(.487,.065,.468),OLD)
		for z in [-.187,.187]:
			_line(q+Vector3(.207,.454,z),q+Vector3(.261,.951,z),.043,BARK)
		_board(q+Vector3(.246,.841,0),Vector3(.067,.132,.51),BARK)

const FIR_P=Color("523d2d")

func _empty_shelves() -> void:
	var p:Vector3=points.pantry
	_contact(p,.716,1.039,.78,true)
	_solid(p+Y*1.07,Vector3(.724,2.14,1.48))
	for z in [-.691,.691]:
		_board(p+Vector3(.039,1.087,z),Vector3(.672,2.114,.086),OIL)
	for i in 9:
		_board(p+Vector3(.324,1.083,-.62+i*.155),Vector3(.056,1.979,.151),_tone(BARK,_r(.49,.739)))
	for h in [.14,.717,1.12,1.582,2.082]:
		_board(p+Y*h,Vector3(.721,.075,1.45),_tone(OLD,.698))
		_board(p+Vector3(-.343,h,0),Vector3(.051,.096,1.396),_tone(OIL,1.08))
	_board(p+Y*2.162,Vector3(.821,.111,1.62),FIR_P)
	for i in 3:
		_board(p+Vector3(-.388,.46,-.47+i*.465),Vector3(.069,.552,.452),_tone(PAINT,_r(.74,1.08)))
		_box(p+Vector3(-.451,.559,-.47+i*.465),Vector3(.078,.05,.148),IRON)
	# A few scattered crumbs and the ring from the last empty jar.
	for i in 21:
		var r:=p+Vector3(_r(-.327,.117),1.171,_r(-.596,.591))
		_box(r,Vector3(.017,.013,.019),_tone(SPLIT,_r(.46,.96)),false,Vector3(0,i,.029))
	var q:=p+Vector3(-.097,1.621,.333)
	for i in 14:
		var a:float=TAU*i/14
		var b:float=TAU*(i+1)/14
		_line(q+Vector3(.088*sin(a),0,.088*cos(a)),q+Vector3(.088*sin(b),0,.088*cos(b)),.009,OIL)
	_start_layer("CupboardDoor")
	_origin=Transform3D(Basis.from_scale(Vector3(1,1,-1)),V)
	_cupboard=_current_layer
	for j in 8:
		var q2:=Vector3(.001,1.407,.08+j*.171)
		_board(q2,Vector3(.061,1.236,.169),_tone(PAINT,_r(.77,1.18)))
		for k in 7:
			var corner:=q2+Vector3(-.032,_r(-.539,.549),_r(-.061,.061))
			_poly(corner+Y*.085,corner+Z*.016,corner-Y*.036,corner-Z*.008,_tone(BARK,_r(.55,1.07)))
	for y in [.873,1.937]:
		_board(Vector3(-.042,y,.68),Vector3(.077,.102,1.368),FIR_P)
		_box(Vector3(-.091,y,.117),Vector3(.028,.074,.29),IRON)
	for z in [.057,1.32]:
		_board(Vector3(-.04,1.406,z),Vector3(.066,1.215,.076),FIR_P)
	_box(Vector3(-.111,1.289,1.263),Vector3(.081,.19,.065),BRASS)
	_end_layer()
	_local()
	_cupboard.position=p+Vector3(-.37,.0,.686)
	var door_body=AnimatableBody3D.new()
	door_body.sync_to_physics=false
	door_body.collision_layer=1
	door_body.collision_mask=0
	var door_collision=CollisionShape3D.new()
	var leaf=BoxShape3D.new()
	leaf.size=Vector3(.11,1.25,1.365)
	door_collision.shape=leaf
	door_collision.position=Vector3(-.03,1.406,-.683)
	_cupboard.add_child(door_body)
	door_body.add_child(door_collision)
	_light(p+Vector3(-1.364,1.69,.209),.92,2.76,Color("a9bfcd"))


func _hangers() -> void:
	# One clean scarf is conspicuous beside the retired lumberman's implements.
	_local(Vector3(-2.21,0,3.292),PI)
	_board(Vector3(0,1.853,0),Vector3(2.61,.178,.096),BARK)
	for i in 6:
		var p:=Vector3(-1.085+i*.416,1.86,.041)
		_line(p,p+Vector3(0,.025,.147),.034,IRON)
		_line(p+Vector3(0,.025,.147),p+Vector3(0,.095,.153),.037,IRON)
	_start_layer("Scarf")
	_hook_scarf(Vector3(-.263,1.89,.162))
	_end_layer()
	# A two-man crosscut saw on rusted hangers and an old marking axe.
	for x in [.231,1.184]:
		_line(Vector3(x,1.923,.162),Vector3(x,1.027,.168),.029,IRON)
	for x in [-.263,1.816]:
		_tube(Vector3(x,.61,.176),Vector3(x,1.254,.176),.048,.041,OLD)
		_tube(Vector3(x,.976,.16),Vector3(x,1.093,.16),.059,.052,IRON)
	_box(Vector3(.773,.977,.153),Vector3(2.106,.138,.024),STEEL)
	for j in 39:
		var p:=Vector3(-.238+.052*j,.912,.146)
		_poly(p-X*.026,p+X*.026,p-Y*.049,p-Y*.049,_tone(IRON,_r(.96,1.52)))
		var scar:=p+Vector3(-.023,.076,.02)
		_poly(scar,scar+X*.031,scar+Y*_r(.017,.067),scar,_tone(RUST,_r(.56,1.17)))
	_line(Vector3(.33,.043,.26),Vector3(.99,1.279,.222),.074,SPLIT)
	_box(Vector3(.979,1.203,.216),Vector3(.284,.147,.087),ASHEN,false,Vector3(0,0,-.27))
	_box(Vector3(1.124,1.167,.221),Vector3(.13,.196,.044),STEEL,false,Vector3(0,0,-.27))
	_local()
	# Coiled hemp rope and a splitting axe stored out of the way.
	var nail:=Vector3(4.041,2.21,-1.29)
	_line(nail,nail+X*.32,.043,BARK)
	for j in 8:
		var center:=nail+Vector3(j*.015,-.43,0)
		for i in 17:
			var a:=Vector3(0,.43*cos(i*TAU/17),(.21+j*.009)*sin(i*TAU/17))
			var b:=Vector3(0,.43*cos((i+1)*TAU/17),(.21+j*.009)*sin((i+1)*TAU/17))
			_line(a+center,b+center,.029,_tone(Color("ad8f61"),_r(.73,1.08)))
	for j in 6:
		_line(nail+Vector3(-.036,.04-j*.032,-.118),nail+Vector3(-.047,.04-j*.032,.114),.024,BARK)

func _water_ingress() -> void:
	var p:Vector3=points.leak
	_disc(p+Y*.005,.687,.468,Color("312a23"),.22,15)
	for j in 11:
		var spot:=p+Vector3(_r(-.73,.72),_r(.006,.009),_r(-.421,.45))
		_disc(spot,_r(.12,.24),_r(.059,.186),Color("342f28"),_r(0,PI),12)
	# A dented bucket that still holds water. The handle has dropped to one side.
	_solid(p+Y*.227,Vector3(.456,.447,.436))
	_tube(p,p+Y*.493,.178,.229,Color("616963"),17,0,false)
	for h in [.038,.12,.368,.454,.485]:
		_tube(p+Y*h,p+Y*(h+.019),.183+.106*h,.186+.103*h,STEEL,17,0,false)
	_tube(p+Y*.448,p+Y*.45,.221,.222,Color("47565a"),17)
	for j in 19:
		var a:=TAU*j/19
		var point:=p+Vector3(sin(a)*.225,.414,cos(a)*.225)
		if j%3==0:_line(point,point-Y*_r(.009,.117),.013,RUST)
		if j<13:
			var angle:=PI*j/13
			var b:=p+Y*.436+Vector3(.231*cos(angle),-.156*sin(angle),.249*sin(angle))
			angle+=PI/13
			var c:=p+Y*.436+Vector3(.231*cos(angle),-.156*sin(angle),.249*sin(angle))
			_line(b,c,.016,IRON)
	for j in 7:
		var m:=p+Vector3(_r(-.45,.8),.011,_r(-.33,.39))
		_poly(m+X*.107,m+Z*.039,m-X*.104,m-Z*.026,Color(.45,.68,.83,.18),4)
	for i in 3:
		var q:Vector3=p+[Vector3(.028,.454,.051),Vector3(.485,.012,-.154),Vector3(-.477,.014,.223)][i]
		_start_layer("Rain"+str(i))
		_droplets.append(_current_layer)
		_tube(V,Y*.077,.012,.001,Color("9ec2c7"),6,1)
		_end_layer()
		_droplets[i].position=q
		_start_layer("Ripple"+str(i))
		_ripples.append(_current_layer)
		for j in 17:
			var a:=TAU*j/17
			var b:=TAU*(j+1)/17
			var r:=Vector3(cos(a),0,sin(a))
			var s:=Vector3(cos(b),0,sin(b))
			_poly(r*.106,s*.106,s*.118,r*.118,Color(.72,.89,.97,.31),4)
		_end_layer()
		_ripples[i].position=q

func _mending() -> void:
	var p:Vector3=points.table
	_start_layer("Mending")
	var patch:=p+Vector3(-.174,.835,.048)
	for i in 13:
		var a:=i*.043
		_box(patch+Vector3(-.263+a,.004*sin(a*49),.01*sin(a*11)),Vector3(.046,.01,.413),_tone(SHIRT,_r(.87,1.09)))
	_box(patch+Vector3(.058,.018,.03),Vector3(.188,.011,.167),PLAID,false,Vector3(0,.12,.0))
	for i in 7:
		var q:=patch+Vector3(-.008+i*.02,.031,.118-i*.003)
		_box(q,Vector3(.006,.005,.021),CLOTH)
	for i in 2:
		var reel:=p+Vector3(-.23+i*.136,.823,-.323)
		_tube(reel,reel+Y*.16,.029,.027,OLD)
		_tube(reel+Y*.023,reel+Y*.134,.049,.048,PLAID if i==0 else SNOW,12)
		for y in [.017,.135]:
			_tube(reel+Y*y,reel+Y*(y+.013),.054,.054,BARK)
	_line(patch+Vector3(.016,.043,.115),patch+Vector3(.08,.078,.068),.005,TIN)
	_end_layer()
	_start_layer("Parcel")
	for i in 4:
		_box(Vector3(-3.211,.705+.073*i,-2.51),Vector3(.604,.073,.381),_tone(PLAID,.77+.091*i),false,Vector3(0,.17,.014))
	_end_layer()
	_start_layer("Blackout")
	_curtain_node=_current_layer
	# Heavy wool draped from the upper window nails; a darned patch is visible from the room.
	for i in 37:
		var z:float=-1.03+i*.056
		var y:float=-1.42+.024*sin(7*z)+.104*z
		var u:=Vector3(.084*sin(22*z),0,z)
		var v:=Vector3(.084*sin(22*(z+.057)),0,z+.057)
		var c:=Color("4f4035")
		if i in [3,6,26,28]:c=Color("775246")
		_poly(u,v,v+Vector3(.036,y,.0),u+Vector3(.042,y-.01,0),_tone(c,_r(.72,1.13)))
		var hem:=Vector3(.058,y-.068,0)
		_poly(u+hem,v+hem,v+hem-Y*.041,u+hem-Y*.047,_tone(KNIT,.85))
		_line(u+hem,u+hem-Y*_r(.061,.146),.007,CANVAS)
	_box(Vector3(.146,-.829,.505),Vector3(.029,.239,.323),Color("84634f"),false,Vector3(.141,.16,.044))
	for i in 9:
		_box(Vector3(.185,-.923-i*.006,.384+i*.031),Vector3(.008,.026,.008),CLOTH)
	_end_layer()
	_curtain_node.position=Vector3(-4.097,2.397,-1.01)

func _webs() -> void:
	for root in [Vector3(-4.16,2.798,-3.22),Vector3(4.183,2.826,3.24),Vector3(4.13,2.83,-3.23),Vector3(-4.194,2.695,3.346),Vector3(-4.209,2.344,-1.864)]:
		var p:Vector3=root
		var rays:Array[Vector3]=[]
		for i in 9:
			var a:=PI*.5*i/8
			var r:=Vector3(.52*cos(a)*-signf(p.x),-.72*sin(a),.49*sin(PI*i/8)*-signf(p.z))
			rays.append(r)
			_thread(p,p+r)
		for i in 8:
			for j in 6:
				var t:float=.12+.139*j
				var a:=p+rays[i]*t
				var b:=p+rays[i+1]*t
				var middle:Vector3=a.lerp(b,.5)-Y*.021*t
				_thread(a,middle)
				_thread(middle,b)

func _thread(a:Vector3,b:Vector3) -> void:
	var width:Vector3=(Y+X)*.0029
	_poly(a,b,b+width,a+width,Color(.711,.766,.775,.278),4)

func _light_under_rafters() -> void:
	# Light leaks onto the boards at the door and catches the falling water.
	_light(Vector3(.54,1.13,2.92),.934,3.21,COOL)
	_light(Vector3(2.04,1.954,-2.883),1.197,4.042,Color("a0bfd6"))
	_light(Vector3(-1.91,1.628,-2.19),.73,2.95,Color("a29783"))
	_start_layer("WindowRay")
	_light(Vector3(-3.561,1.702,-.996),1.827,4.09,COOL)
	_light(Vector3(-.752,.815,.016),.614,2.81,Color("7f9bb2"))
	for i in 4:
		var a:=Vector3(-4.212,2.019,-1.836+i*.415)
		_poly(a,a+Z*.348,Vector3(-.403,.034,.36+i*.415),Vector3(-.469,.034,.051+i*.415),Color(.68,.809,.92,.026),4)
		var b:=Vector3(-3.082,.011,-1.379+.457*i)
		_poly(b,b+Z*.368,b+Vector3(2.424,0,1.588),b+Vector3(2.44,0,1.214),Color(.56,.747,.839,.069),4)
	_end_layer()
	for j in 6:
		var a:=Vector3(-.654+j*.229,.021,3.51)
		_poly(a,a+X*.051,a+Vector3(.806,.0,-2.327),a+Vector3(.784,.0,-2.321),Color(.754,.794,.746,.142),4)

func _motes() -> void:
	var cloud:=CPUParticles3D.new()
	cloud.amount=136
	cloud.lifetime=6.19
	cloud.preprocess=2.37
	cloud.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	cloud.emission_box_extents=Vector3(3.6,1.469,2.78)
	cloud.direction=Vector3(.5,-.69,.061)
	cloud.gravity=Vector3(.018,-.017,.0)
	cloud.spread=77
	cloud.initial_velocity_min=.013
	cloud.initial_velocity_max=.142
	cloud.scale_amount_min=.48
	cloud.scale_amount_max=1.2
	var bit:=SphereMesh.new()
	bit.radial_segments=5
	bit.rings=2
	bit.radius=.006
	bit.height=.012
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(.756,.69,.514)
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	bit.material=mat
	cloud.mesh=bit
	cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cloud)
	cloud.position=Vector3(-.312,1.383,0)


# Use the same freshly drawn print Emil holds up during the dialogue.
class SilverPrint extends "res://opening/story/remembrance.gd":
	func _draw() -> void:
		random.seed=130014
		base=Transform2D(.049,Vector2(315,212))
		_photo()

func _family_print() -> void:
	var film:=SubViewport.new()
	film.size=Vector2i(630,418)
	film.disable_3d=true
	film.render_target_update_mode=SubViewport.UPDATE_ONCE
	_current_layer.add_child(film)
	film.add_child(SilverPrint.new())
	var paper:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(.298,.198)
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=film.get_texture()
	mat.albedo_color=Color(.92,.921,.95)
	mat.metallic_specular=.08
	mat.roughness=.88
	plane.material=mat
	paper.mesh=plane
	paper.transform=_origin*Transform3D(Basis.IDENTITY,Y*.0039)
	_current_layer.add_child(paper)

# An irregular cross-section with a flattened underside and a split crust.
func arrange_bread(give:bool,amount:float) -> Vector3:
	var offset:=Vector3(.024,0,-.153)*amount if give else Vector3(-.036,0,.006)*amount
	_layers.Share.position=offset
	_layers.Heel.position=offset if give else Vector3(.035,0,-.095)*amount
	return offset

func _rye(p:Vector3,angle:float,divide:bool=false) -> void:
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
			var width:=.107*wide*sin(a)*_r(.98,1.026)
			slice.append(Vector3(.223*t+_r(-.0021,.0021),h,width))
		rings.append(slice)
	for j in 12:
		if divide and j==6:
			# Both pieces use the same cut ring so the seam closes exactly.
			var middle=Vector3(.1115,.05,0)
			for side in 2:
				if side==1:
					_rye_crumbs(crumb)
					_end_layer()
					_start_layer("Heel")
				for i in n:
					var a:=rings[j][i]
					var b:=rings[j][(i+1)%n]
					if side==0:_poly(a,b,middle,middle,crumb)
					else:_poly(b,a,middle,middle,crumb)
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
	if not divide:_rye_crumbs(crumb)
	_local()

func _rye_crumbs(crumb:Color) -> void:
	for i in 76:
		var t:=_r(.0,TAU)
		var r:=sqrt(_rng.randf())
		var q:=Vector3(-.0037,.054+.048*r*sin(t),.087*r*cos(t))
		var h:=_r(.0007,.0039)
		_poly(q+Y*h,q-Z*h*.76,q-Y*h,q+Z*h*1.47,_tone(crumb,_r(.51,.91)))
