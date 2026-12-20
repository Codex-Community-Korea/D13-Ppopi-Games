extends "res://valley/region.gd"

# Keep the original crater and all day-five landmarks in world coordinates.
var before_raid=false
var boot_scene=false
var fuel_count=0
var follower
var bakery
# The local origin is the neighbour's courtyard. The bakery looks east across the lane.
const BAKER_DOOR=Vector3(-4.5,0,3.4)
const BAKER_BLUE=Color("2c465c")
const CHALK_D4=Color("d4c5a6")

func _process(dt):
	super._process(dt)
	if follower:follower.approaching(dt)

func _linen_specs():
	for pos in [Vector3(-3.49,0,1.2),Vector3(-3.32,0,-2.18),Vector3(3.34,0,-1.51)]:
		_contact(pos,1.76,1.89,.82,true)

func _wood_tray():
	var tray=Vector3(-2.37,.063,-2.31)
	_board(tray,Vector3(.77,.1,1.06),TAR)
	for i in [-1,1]:_board(tray+X*.37*i+Y*.137,Vector3(.057,.3,1.06),WOOD)
	_solid(tray+Y*.11,Vector3(.79,.31,1.06))
	fuel_count=5 if _flags.get("extra_wood",false) else 0
	for i in fuel_count:
		var a=tray+Vector3((i%3-1)*.183,.153+.18*floori(i/3.),0)
		_tube(a-Z*.43,a+Z*.42,.101,.097,TAR)
		_tube(a+Z*.42,a+Z*.43,.079,.078,PINE)
	if not fuel_count:
		for i in 5:
			var end=tray+Vector3(.11*i-.23,.085,.37)
			_tube(end,end+Vector3(.03*sin(i),.008,-.61),.027,.017,PINE)
	_line(Vector3(-4.2,1.433,-1.66),Vector3(-2.64,1.433,-1.62),.015,TAR)
	for i in 2:
		var toe=Vector3(-2.97-.27*i,1.17,-1.62)
		_board(toe+Y*.13,Vector3(.119,.268,.046),CLOTH)
		_board(toe+Vector3(.061,.026,0),Vector3(.215,.067,.055),CLOTH)
		for h in [.19,.23]:_board(toe+Y*h,Vector3(.124,.021,.05),OLIVE)


func _cabin():
	super._cabin()
	_point("broom",1.1,3.1)
	_point("coat",-3.16,1.39)
	_wood_tray()
	if not _flags.get("blast",false):
		yaw=PI/2
		var matchbox=Vector3(-3.14,.875,.78)
		_board(matchbox,Vector3(.12,.045,.095),OCHRE)
		_board(matchbox+Z*.067,Vector3(.105,.021,.08),CLOTH)
		_line(matchbox+Vector3(.014,.038,.064),matchbox+Vector3(-.034,.038,.086),.009,PINE)
		_light(Vector3(-2.83,1.63,1.43),.45,2.7,Color("ffc986"))
	for z in [.59,1.84]:
		_board(Vector3(-2.48,.415,z),Vector3(.52,.08,.5),PINE)
		_solid(Vector3(-2.48,.21,z),Vector3(.52,.42,.5))
		for x in [-2.68,-2.28]:
			for side in [-.18,.18]:
				_board(Vector3(x,.2,z+side),Vector3(.055,.4,.055),WOOD)
	if _flags.get("blast",false):
		yaw=PI
		_point("spawn",0,1.35)

func _refresh_layers():
	super._refresh_layers()
	if _layers.has("scarf"):
		_layers.scarf.visible=not boot_scene and (_flags.get("d4_hook",false) or _flags.get("blast",false))

func _bakehouse():
	# Same closed back door, bell, wheat sign, brick patches and barrel as the two nights.
	bakery=preload("res://encounter/threshold.gd").new()
	add_child(bakery)
	bakery.position=BAKER_DOOR
	bakery.rotation.y=PI/2
	bakery.build()
	_local(BAKER_DOOR,PI/2)
	for side in [-1,1]:
		var p=Vector3(side*3.04,1.39,-.149)
		_box(p,Vector3(4.05,2.8,.32),Color("776e61"),true)
		_board(Vector3(side*1.16,1.32,.098),Vector3(.16,2.65,.156),WOOD)
		for row in 5:
			for i in 7:
				if row>0 and _r(0,1)>.84-.08*row:continue
				var brick=Vector3(side*(1.41+.488*i+.12*(row%2)),.113+.213*row,.032)
				_board(brick,Vector3(.475,.197,.093),_tone(Color("714236"),_r(.67,1.12)))
	_solid(Vector3(0,1.23,-.06),Vector3(2.06,2.56,.15))
	_board(Vector3(0,2.77,0),Vector3(10.3,.21,.45),Color("4d4b4a"))
	_board(Vector3(0,2.91,.15),Vector3(3.1,.153,1.04),TAR,X*.14)
	var sign_pos=Vector3(1.82,1.74,.145)
	_board(sign_pos,Vector3(.83,.747,.097),BAKER_BLUE)
	var stalk=sign_pos+Z*.059
	_line(stalk-Y*.28,stalk+Y*.27,.027,CHALK_D4)
	for side in [-1,1]:
		for i in 4:
			var a=stalk+Y*(-.15+.094*i)
			_line(a,a+Vector3(.128*side,.095,0),.046,CHALK_D4)
		_line(stalk-Y*.21,stalk+X*side*.25-Y*.03,.035,CHALK_D4)
		_line(stalk+X*side*.25-Y*.03,stalk+X*side*.21+Y*.23,.03,CHALK_D4)
	_local()
	_house(BAKER_DOOR-X*.42,PI/2,10,6,5.9,Color("71675d"),false,false)
	_barrel(BAKER_DOOR+Vector3(.69,0,3.38),1.16)
	_crate(BAKER_DOOR+Vector3(.78,0,2.33),1.04)
	_barrel(BAKER_DOOR+Vector3(.67,0,-3.39),.92)
	_light(BAKER_DOOR+Vector3(1.5,2.02,1.16),1.3,5.2,Color("9bb4cf"))
	# Keep the missing fence section on the player's sightline as they enter.
	_fence(Vector3(2.92,0,10.8),Vector3(2.92,0,7.26),1.35,true)
	if not _flags.get("extra_wood",false):
		_fence(Vector3(2.92,0,7.26),Vector3(2.92,0,4.67),1.35,true)
	else:
		_board(Vector3(2.92,.67,4.67),Vector3(.15,1.34,.14),TAR)
		for h in [.49,1.13]:
			_board(Vector3(2.92,h,4.84),Vector3(.083,.096,.38),PINE,X*.16)
		_fringe(Vector3(2.85,0,4.59),14)

func _market():
	_ground(V,38,52,Color("54493c"))
	_bounds(-5,5,-6,12)
	_path([Z*14,Z*6,Z*2,-Z*6],3.1,Color("72604c"))
	_point("spawn",-.23,8.25)
	_point("gate",0,-5)
	_point("sack",0,3.86)
	_point("mountain",0,10.8)
	_house(Vector3(0,0,-7),0,10,6,4,Color("957458"),true)
	_bakehouse()
	_house(Vector3(5.6,0,1),-PI/2,9,5,3.7,Color("827467"),true)
	for side in [-1,1]:
		_fence(Vector3(side*.72,0,-5),Vector3(side*5,0,-5),1.84,true)
		_board(Vector3(side*.75,1.06,-5),Vector3(.16,2.12,.2),TAR)
		_board(Vector3(side*2.85,1.24,2.8),Vector3(.13,2.48,.14),WOOD)
		for i in 6:_pine(Vector3(side*(3+i*.7),0,12+i*.8),7+i*.7,true)
	_board(Vector3(0,2.18,-5),Vector3(1.95,.16,.52),TAR)
	_solid(Vector3(0,1,-5.06),Vector3(1.6,2,.2))
	_start_layer("gate")
	for i in 10:_board(Vector3(.07+i*.14,.95,0),Vector3(.136,1.89,.094),_tone(Color("28543b"),.84+.025*i))
	for y in [.27,1.55]:_board(Vector3(.7,y,.06),Vector3(1.4,.09,.045),Color("275440"))
	_board(Vector3(1.18,1.12,.09),Vector3(.09,.21,.08),IRON)
	_board(Vector3(1.18,1.12,-.075),Vector3(.103,.13,.061),IRON)
	_end_layer()
	_layers.gate.position=Vector3(-.7,0,-5)
	_crate(Vector3(1.45,0,-4.46))
	_lamp(Vector3(1.45,.856,-4.39),.54)
	_light(Vector3(-.32,2,-3.56),.73,4.8,Color("f2c18d"))
	_light(Vector3(-1,2.4,4),.49,5)
	_board(Vector3(-2.57,2.98,3.92),Vector3(3.86,.117,2.8),TAR,Vector3(-.12,0,0))
	for i in 7:
		_pine(Vector3(-5+i*1.4,0,16+i%2),7+i%3,true)
		_stone(Vector3(-6+i*1.7,0,15+i%2),1.42,1.32)
	for i in 14:
		_disc(Vector3(_r(-2.3,2.3),.023,_r(-3,10)),_r(.18,.47),_r(.044,.22),Color("42434a"),_r(-.5,.5))
	_backdrop(V,26)

func _crater():
	if before_raid:
		_point("spawn",0,12)
		_ground(Vector3(0,0,-5),45,58,Color("494339"))
		_path([Z*17,Z*10,Z*2,Vector3(-2,0,-7),Vector3(-1,0,-11),Vector3(-3.34,0,-19),Vector3(-3,0,-25)],3.95,Color("64574a"))
		_backdrop(-Z*4,33.7)
		_tree(Vector3(-2.74,0,-.76),9)
		_fence(Vector3(4,0,6),Vector3(3.5,0,-7))
		_path([Vector3(6,0,-14),Vector3(6.1,0,0),Vector3(6,0,14)],2.53,Color("554d45"))
		for side in [-1,1]:
			for i in 21:
				var p=Vector3(side*_r(6.9,9.7),0,14-i*1.9)
				_pine(p,_r(5.,10.))
				_stone(p,_r(.8,2.1),_r(.68,2.4))
				_fringe(p-X*side*1.7,20)
		_wind(Vector3(0,4,-11),Vector3(10,1,14),Color("976345"),49)
	else:
		super._crater()
		_tube(points.bag+Vector3(.32,0,-.27),points.bag+Vector3(.08,.37,-.04),.026,.014,TAR,5)
		_tree(Vector3(-2.8,0,-6.3),7,true)
		_solid(Vector3(-2.8,1,-6.3),Vector3(.4,2,.4))
		# The return cut crosses the ridge before the cabin comes into view.
		_tree(Vector3(-5.1,0,-21.1),7.4)
		_tree(Vector3(-1.5,0,-23.3),7.1)
	var tree=Vector3(-.52,0,-16.66)
	_tree(tree,8.)
	_solid(tree+Y,Vector3(.42,2,.42))
	for h in [1.24,1.49]:_tube(tree+Y*h,tree+Y*(h+.103),.29,.285,Color("ded2b7"))
	for side in [-1,1]:
		var seat=Vector3(-2+side*.482,.22,-16.38)
		_box(seat,Vector3(.94,.45,.82),_tone(ROCK,1.13+.12*side),false,Y*side*.065)
		_stone(seat-Z*.38,.66,.39,ASH)
	_solid(Vector3(-2,.22,-16.38),Vector3(1.92,.45,.86))
	_light(Vector3(-1.3,3,-14.3),.83,6,Color("91abcd"))

func _stone(p:Vector3,w:float,h:float,c:Color=ROCK,block:bool=false) -> void:
	# The two seat blocks above replace the old rounded seat.
	if p in [Vector3(-1.8,0,-16.03),Vector3(-.65,0,-16.88)]:return
	super._stone(p,w,h,c,block)

