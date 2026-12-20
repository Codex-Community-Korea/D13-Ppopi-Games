extends RefCounted

const PARK:=Vector3(8.68,0,10.75)
const FLOOR:=Vector3(1.00,1.13,-.455)
const EYE:=Vector3(1.04,2.19,.465)
const HUB:=Vector3(1.475,1.91,-.455)
const HANDLE:=Vector3(-1.10,.04,.076)
const ROAD_BASE:=Vector3(95,0,80)
const PAINT:=0x4d5a48
const TRIM:=0x343835
const LEATHER:=0x614638
const SLOTS:=[Vector3(7.65,1.365,9.94),Vector3(8.36,1.365,9.94),Vector3(8.0,1.681,9.94)]
const STOCK:=[Vector3(5.75,.864,8.27),Vector3(5.02,.864,8.27),Vector3(5.39,1.165,8.27)]
var truck:Node3D
var door:Node3D
var flap:Node3D
var wheel:Node3D
var scenery:Node3D
var bags:Array[Node3D]=[]
var driver_yaw:=0.
var seated:=false
var loading:=false
var main_hand:=-1
var assist_hand:=-1
var driver_weight:=0.
var emil_weight:=0.
var opening:=0.
var rolling:=0.
var driver_walk:=false
var loaded:=0

func _parent(stage,piece:Node3D):
	stage._flush()
	piece.reparent(truck,false)

func prepare(s):
	var stage=s.g.stage
	truck=stage.get_node("SchoolTruck")
	stage._flush()
	# All three marked sacks are movable. The wooden bench remains empty.
	stage._shadow(Vector3(5.39,0,8.27),2.41,1.21)
	stage._box(Vector3(5.39,.636,8.27),Vector3(1.64,.102,.81),0x88613d)
	for x in [4.72,6.06]:
		for z in [8.02,8.52]:stage._box(Vector3(x,.31,z),Vector3(.08,.62,.08),0x725237)
	stage._solid(Vector3(5.39,.33,8.27),Vector3(1.59,.67,.76))
	stage._flush()
	for i in 3:
		var part=stage._part("MillFlour"+str(i),STOCK[i])
		stage._item("ball",Vector3.ZERO,Vector3(.59,.359,.48),0xd5bd93,"cloth")
		stage._item("tip",Vector3(.294,.015,0),Vector3(.123,.119,.12),0x998465,"cloth",Vector3(0,0,-PI/2))
		for line in [-1,1]:
			stage._box(Vector3(.048*line,.17,0),Vector3(.042,.014,.146),0x943e32,"cloth")
		stage._flush()
		bags.append(part)
		if s.r.step==5:part.position=SLOTS[[1,2,0][i]]
	loaded=3 if s.r.step==5 else 0
	_cabin(stage)
	if s.r.step==7:
		_hold(s.g.hero,2)
		main_hand=2
		emil_weight=1.

func _cabin(st):
	flap=st._part("SideBoard",Vector3(-.59,1.21,-1.05))
	for i in 5:
		st._box(Vector3(0,-.09-i*.179,0),Vector3(1.51,.16,.09),st._tone(0x847049))
	_parent(st,flap)
	var cab=st._part("CabTrim",Vector3.ZERO)
	st._box(Vector3(.45,1.957,0),Vector3(.10,1.58,2.02),PAINT,"steel")
	st._box(Vector3(1.932,1.45,0),Vector3(.12,.53,2.03),PAINT,"steel")
	st._box(Vector3(1.76,1.66,0),Vector3(.29,.32,1.93),TRIM,"steel")
	st._box(Vector3(1.77,1.834,0),Vector3(.29,.044,1.94),0x765b44)
	st._box(Vector3(1.948,2.284,0),Vector3(.049,1.07,.042),PAINT,"steel")
	st._box(Vector3(1.92,2.71,0),Vector3(.13,.08,2.04),TRIM,"steel")
	st._box(Vector3(1.827,2.33,.03),Vector3(.038,.117,.33),0x393632,"steel")
	st._box(Vector3(1.802,2.33,.03),Vector3(.012,.09,.30),0x8b9290,"steel")
	st._box(Vector3(1.854,2.54,.03),Vector3(.04,.38,.03),TRIM,"steel")
	for z in [-.53,.53]:
		st._stem(Vector3(1.927,1.823,z-.22),Vector3(1.927,1.968,z+.15),.014,TRIM)
		st._box(Vector3(1.919,1.954,z+.07),Vector3(.019,.023,.53),0x252723,"steel",Vector3(.17,0,0))
	for j in [-1,1]:
		st._box(Vector3(.91,1.34,j*.46),Vector3(.62,.32,.78),0x3b3931,"steel")
		st._box(Vector3(.96,1.539,j*.46),Vector3(.57,.135,.79),LEATHER,"cloth")
		st._box(Vector3(.683,1.805,j*.46),Vector3(.114,.58,.794),LEATHER,"cloth",Vector3(0,0,.095))
		st._box(Vector3(1.25,2.698,j*.994),Vector3(1.46,.083,.083),PAINT,"steel")
		st._box(Vector3(.94,.692,j*1.14),Vector3(.75,.083,.41),TRIM,"steel")
		st._box(Vector3(1.02,1.067,j*1.084),Vector3(.80,.078,.22),0x696359,"steel")
	# A period dial and push buttons sit between the passenger and the wheel.
	st._box(Vector3(1.582,1.669,.045),Vector3(.101,.244,.53),0x684933)
	st._box(Vector3(1.523,1.704,.045),Vector3(.016,.078,.32),0xd3994e,"light")
	for i in 11:
		st._box(Vector3(1.51,1.708,-.09+.027*i),Vector3(.012,.037 if i%2==0 else .016,.005),TRIM,"steel")
	for z in [-.157,.247]:
		st._item("tube",Vector3(1.494,1.648,z),Vector3(.07,.065,.07),0x28261e,"steel",Vector3(0,0,PI/2))
	for i in 5:st._box(Vector3(1.495,1.61,-.068+i*.056),Vector3(.056,.038,.04),0xcab48c)
	st._stem(HUB,Vector3(1.78,1.474,-.455),.063,TRIM)
	_parent(st,cab)
	for j in [-1,1]:
		var leaf=st._part("PassengerDoor" if j==1 else "DriverDoor",Vector3(1.86,1.50,1.022*j))
		st._box(Vector3(-.671,-.061,0),Vector3(1.34,.572,.079),PAINT,"steel")
		st._box(Vector3(-.671,.222,0),Vector3(1.343,.052,.119),TRIM,"steel")
		st._box(Vector3(-.671,1.145,0),Vector3(1.343,.064,.072),PAINT,"steel")
		for x in [-1.301,-.04]:st._box(Vector3(x,.69,0),Vector3(.064,.98,.078),PAINT,"steel")
		for face in [-1,1]:
			st._box(Vector3(HANDLE.x,HANDLE.y,HANDLE.z*face),Vector3(.181,.035,.048),0x877562,"steel")
		_parent(st,leaf)
		if j==1:door=leaf
	wheel=st._part("Steering",HUB)
	for i in 32:
		var a:=TAU*i/32.
		var b:=TAU*(i+1)/32.
		st._stem(Vector3(0,sin(a),cos(a))*.228,Vector3(0,sin(b),cos(b))*.228,.031,0x241e19)
		if i in [1,15,24]:st._stem(Vector3.ZERO,Vector3(0,sin(a),cos(a))*.214,.024,0x5a5448)
	st._item("tube",Vector3.ZERO,Vector3(.111,.081,.111),0x6d6049,"steel",Vector3(0,0,PI/2))
	wheel.rotation.z=.41
	_parent(st,wheel)

func _road(st):
	scenery=st._part("MillRoad",ROAD_BASE)
	st._box(Vector3(60,-.12,0),Vector3(202,.21,94),0x696849,"soil")
	st._box(Vector3(62,-.025,0),Vector3(180,.052,5.87),0x937b5e,"stone")
	for side in [-1,1]:
		st._box(Vector3(59,.009,side*.98),Vector3(159,.013,.47),0x7b634d,"stone")
		for i in 39:
			var x:=i*3.6-8
			st._pine(Vector3(x,0,side*st._rand(9,16)),st._rand(5.,11.))
			if i%4==1:st._bare_tree(Vector3(x,0,side*st._rand(4.6,6.4)),st._rand(5.,8.))
			if i%8==3:st._house(Vector3(x,0,side*8.48),6.5,5.,3.38)
			for j in 3:
				var at:=Vector3(x+j,0,side*st._rand(2.99,4.18))
				st._scrub(at)
				st._item("pebble",at+Vector3(0,.01,-side*.35),Vector3(.59,.109,.71),st._tone(0x877459),"stone")
			var pole:=Vector3(x,0,side*3.69)
			st._box(pole+Vector3.UP*.47,Vector3(.093,.94,.09),0x614631)
			for h in [.33,.76]:st._box(pole+Vector3(1.8,h,0),Vector3(3.61,.074,.067),0x755737)
		for i in 9:
			st._item("pebble",Vector3(i*18.,-4,side*31),Vector3(44,st._rand(15,34),29),0x647061,"wall")
	for i in 19:st._pine(Vector3(131+sin(i)*5.,0,i*2.3-21),st._rand(8.,14.))
	st._flush()

func _hold(actor,id:int):
	var bag:=bags[id]
	bag.reparent(actor,false)
	bag.position=Vector3(0,.965,-.355)
	bag.rotation=Vector3.ZERO

func _grip(s,actor,id:int,weight:float):
	if id<0 or weight<=0:return
	var item:=bags[id]
	for hand in 2:
		var side:=float(hand*2-1)
		var to:Vector3=item.global_position+actor.global_basis*Vector3(side*.201,-.091,.079)
		s._touch(actor,hand,to,weight)

func pose(s):
	var driver=s.g.npcs.driver
	if seated:
		driver.rotation.y=-PI/2
		driver.head.rotation.y+=.095*sin(rolling*.76)
		wheel.rotation.x=.085*sin(rolling*1.23)
		for hand in 2:
			var at:=wheel.to_global(Vector3(0,.095,(2*hand-1)*.207))
			s._touch(driver,hand,at,1.)
	elif loading:
		driver.rotation.y=driver_yaw
		_grip(s,driver,assist_hand,driver_weight)
	if opening>0:
		s._touch(s.g.hero,1,door.to_global(HANDLE),opening)
	_grip(s,s.g.hero,main_hand,emil_weight)

func _cut(s,eye:Vector3,to:Vector3,fov:float):
	s._camera(eye,to,fov)
	s.g.cut_cam.reset_physics_interpolation()

func _place(s,at:Vector3,yaw:float):
	s.g.player.place_at(at,yaw)
	s.g.hero.rotation.y=yaw
	s.g.hero.reset_physics_interpolation()

func _take(s):
	var g=s.g
	s.action="pickup"
	main_hand=2
	_place(s,Vector3(5.39,0,7.76),PI)
	_cut(s,Vector3(3.13,1.69,6.73),Vector3(5.85,1.07,8.19),48)
	driver_yaw=PI*.5
	var move=g.create_tween()
	move.tween_property(g.npcs.driver,"position",Vector3(6.59,0,8.68),2.06)
	move.tween_property(self,"driver_yaw",1.19,.32)
	await g.scene_ui.dim(0,.31)
	var take=g.create_tween().set_trans(Tween.TRANS_SINE)
	take.tween_property(self,"emil_weight",1.,.42)
	take.tween_property(bags[2],"position",Vector3(5.39,1.24,8.15),.24)
	take.tween_property(bags[2],"position",g.hero.to_global(Vector3(0,.965,-.355)),.35)
	await take.finished
	_hold(g.hero,2)
	g.ambience.fx("paper",-19,.68)

func _put(s,id:int,slot:int,hero:bool):
	var g=s.g
	var item:=bags[id]
	item.reparent(g.stage,true)
	var to:Vector3=SLOTS[slot]
	var slide=g.create_tween().set_trans(Tween.TRANS_SINE)
	var carrier=g.player if hero else g.npcs.driver
	# Lift clear of the side board before stepping in. Advancing earlier
	# leaves too little space between the shoulder and the bag for the elbow.
	slide.tween_property(item,"position",Vector3(to.x,to.y+.083,9.524),.51)
	slide.tween_property(item,"position",to,.39)
	slide.parallel().tween_property(carrier,"position:z",9.31,.39)
	await slide.finished
	g.ambience.fx("knock",-19,.72)
	loaded+=1
	var release=g.create_tween()
	release.tween_property(self,"emil_weight" if hero else "driver_weight",0.,.21)
	await release.finished
	if hero:main_hand=-1
	else:assist_hand=-1

func _load(s):
	var g=s.g
	var driver=g.npcs.driver
	loading=true
	driver_yaw=PI/2
	g.ui.clear_panel()
	await g.scene_ui.dim(1,.32)
	if s.r.step==7:
		_place(s,Vector3(5.39,0,7.76),PI)
		_cut(s,Vector3(3.09,1.49,6.31),Vector3(5.94,1.03,8.19),48)
		driver.position=Vector3(6.6,0,8.68)
		await g.scene_ui.dim(0,.29)
	else:await _take(s)
	s.action="carry"
	await s._approach(Vector3(7.65,0,7.67))
	_cut(s,Vector3(9.27,1.82,6.61),Vector3(7.34,1.08,9.09),52)
	await s._approach(Vector3(7.65,0,9.02))
	await s.face(PI)
	s.action="stow"
	await _put(s,2,0,true)
	# Match cut to the next bag. Both men are in transit, the first sack stays put.
	await g.scene_ui.dim(1,.26)
	driver.position=Vector3(8.36,0,8.39)
	driver_yaw=PI
	_hold(driver,0)
	driver_weight=1.
	assist_hand=0
	_place(s,Vector3(5.02,0,7.76),PI)
	_hold(g.hero,1)
	main_hand=1
	emil_weight=1.
	s.action="together"
	_cut(s,Vector3(6.03,2.47,5.20),Vector3(6.99,.89,8.85),57)
	var last=g.create_tween()
	last.tween_property(driver,"position",Vector3(8.36,0,9.02),.89)
	await g.scene_ui.dim(0,.27)
	_driver_load(s)
	await s._approach(Vector3(8,0,7.61))
	await s._approach(Vector3(8,0,9.02))
	await s.face(PI)
	_cut(s,Vector3(6.54,1.83,7.67),Vector3(8.08,1.31,9.63),50)
	s.action="last_bag"
	await _put(s,1,2,true)
	while driver_walk:await g.get_tree().process_frame
	loading=false
	s.f.d6_driver=true
	s.f.route=true
	if not s.f.has("prep"):s.f.prep=[]
	s.save(5)

func _driver_load(s):
	driver_walk=true
	var driver=s.g.npcs.driver
	await s._pause(.65)
	await _put(s,0,1,false)
	var walk=s.g.create_tween()
	walk.tween_property(self,"driver_yaw",PI*1.5,.32)
	walk.tween_property(driver,"position",Vector3(9.66,0,9.22),.99)
	walk.tween_property(self,"driver_yaw",PI,.35)
	await walk.finished
	driver_walk=false

func _board(s):
	var g=s.g
	s.action="board"
	if not s.f.get("d6_bye",false):
		await s._line("에밀","엄마, 다녀올게.",1.86)
	await s._line("운전사","고맙다. 옆에 타렴.",1.87)
	await g.scene_ui.dim(1,.41)
	# The passenger approaches the kerb side. The driver is already at the wheel.
	flap.rotation.x=PI
	seated=true
	_road(g.stage)
	g.npcs.driver.position=PARK+FLOOR
	g.last_pos.driver=g.npcs.driver.position
	_place(s,Vector3(8.31,0,12.55),-PI/2)
	_cut(s,Vector3(9.82,1.72,13.75),Vector3(9.42,1.38,11.91),55)
	await g.scene_ui.dim(0,.31)
	await s._approach(Vector3(9.21,0,12.285))
	await s.face(-.25)
	var open=g.create_tween().set_trans(Tween.TRANS_SINE)
	open.tween_property(self,"opening",1.,.41)
	open.tween_callback(g.ambience.fx.bind("door",-14,.89))
	open.tween_property(door,"rotation:y",1.17,.86)
	open.parallel().tween_property(self,"opening",0.,.32).set_delay(.23)
	await open.finished
	await s._approach(Vector3(9.70,0,12.21))
	await s.face(0)
	# Match Emil's eyes at the running board, then rise and turn into the seat.
	s.action="climb"
	g.player.hide()
	for item in bags:item.reparent(truck,true)
	truck.position=ROAD_BASE
	g.npcs.driver.position=ROAD_BASE+FLOOR
	g.npcs.driver.reset_physics_interpolation()
	g.last_pos.driver=g.npcs.driver.position
	var eye:=ROAD_BASE+Vector3(1.02,1.53,1.46)
	var inside:=ROAD_BASE+EYE
	_cut(s,eye,eye+Vector3(.02,-.22,-1),74)
	var climb=g.create_tween().set_trans(Tween.TRANS_SINE)
	climb.tween_property(g.cut_cam,"position",eye+Vector3(0,.52,-.31),.54)
	climb.tween_callback(g.ambience.fx.bind("step",-11,.77))
	climb.tween_property(g.cut_cam,"position",inside+Vector3(0,.097,.129),.61)
	climb.tween_property(g.cut_cam,"position",inside,.44)
	climb.parallel().tween_property(g.cut_cam,"rotation",Vector3(-.14,-.242,0),.56)
	climb.parallel().tween_property(door,"rotation:y",0.,.49)
	await climb.finished
	g.ambience.fx("door",-11,.77)

func _drive(s):
	var g=s.g
	# The camera and wheel stay fixed relative to the moving cab.
	var eye:=ROAD_BASE+EYE
	_cut(s,eye,eye+Vector3(.25,-.14,-1),71)
	g.env.fog_density=.015
	g.sun.rotation_degrees=Vector3(-22,-60,0)
	var engine=g.ambience.start("res://core/weather/truck.ogg",-15)
	if engine:engine.pitch_scale=.87
	s.action="road"
	var started:=false
	var quiet:=false
	while rolling<10.1:
		await g.get_tree().process_frame
		rolling+=minf(.08,g.get_process_delta_time())
		var t:=rolling
		var speed:=smoothstep(.58,3.71,t)
		var turn:=smoothstep(.74,3.24,t)
		var glance:=smoothstep(5.95,7.02,t)-smoothstep(7.72,9.02,t)
		scenery.position.x=ROAD_BASE.x-(maxf(0.,t-.58)*.62+maxf(0.,t-1.24)*6.91*speed)
		scenery.position.z=ROAD_BASE.z+sin(t*.83)*speed*.125
		g.cut_cam.position=eye+Vector3(0,sin(t*11.)*.009+sin(t*5.)*.012,sin(t*2.4)*.013)*speed
		var yaw:=lerpf(-.242,-1.36,turn)+.548*glance
		g.cut_cam.rotation=Vector3(-.156+.077*turn,yaw,.007*sin(t*3.21)*speed)
		if engine:engine.pitch_scale=.87+.18*speed+.017*sin(1.87*t)
		if not started and t>=2.1:
			g.ui.show_line("라디오","……이어서 귀향 열차 소식입니다.",false)
			started=true
		if started and t>4.93 and not quiet:
			g.ui.clear_panel()
			quiet=true
	if engine:g.ambience.fade_out(engine)

func depart(s):
	if s.r.step!=5:await _load(s)
	await _board(s)
	await _drive(s)
	s.action=""
