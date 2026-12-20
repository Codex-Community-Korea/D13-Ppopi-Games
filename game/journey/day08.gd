extends "res://journey/region.gd"

# The entry remains train/0. Numbers 1..5 retain the original save meanings.
const SEAT := Vector3(-1.48,.084,-1.43)
const ELDER := Vector3(-1.38,.106,3.50)
const BAG := Vector3(-1.10,.55,-1.45)
const STAND := Vector3(SEAT.x,.084,-1.86)
const PRINT := Vector3(-1.44,.95,-1.88)
var elder
var passenger
var story
var quick:=false
var current_shot:=""
var track:Tween
var glance:=""
var read_weight:=0.0
var cabin_time:=0.0
var cross
const AISLE := Vector3(0,0,8.88)
const CHECK_POST := Vector3(-3.25,0,11.15)
const TICKET_STOP := CHECK_POST+Vector3(-.78,0,.74)
const ENTRY := Vector3(0,0,11.89)
const TICKET_OFFSET := Vector3(-.35,1.18,.41)
const GRIP := Vector3(-1.83,1.19,-1.71)
const DROP := .24
var g
var r
var door: Node3D
var yard: Node3D
var suitcase: Node3D
var ticket: Node3D
var hole: Node3D
var bag08
var porter
var parent08
var child08
var clerk
var seated := false
var motion := 0.0
var moving := false
var looking_out := false
var pose := ""
var phase := 0.0
var actor_speed := 0.0
var noon
var passenger_time := 0.0
var started := false
var shutter_hand := 0.0
var door_grip := 0.0
var clerk_last:=CHECK_POST
var picture:Node3D
var crust:Node3D
var rest := false
const BAG_HANDLE:=Vector3(.034,.352,-.021)
var bag_start:Transform3D
var case_slide:=0.0
var gaze08:=Quaternion.IDENTITY
var last_mood:=""
var response_time:=0.0
var wipe08:=0.0
var pane_touch:=Vector3.ZERO

# Keep the berth above the passenger free until the case reaches it.
func _suitcase(p:Vector3,width:float) -> void:
	if p.x>0 and is_equal_approx(p.z,6.19) and p.y>2:return
	super._suitcase(p,width)

func _radio_and_frost() -> void:
	points.radio=Vector3(1.53,0,1.12)
	super._radio_and_frost()
	# The lower pane is within reach of a seated passenger. Coordinates below
	# use the same origin and dimensions as the carriage's 1.746 x 1.187 quad.
	_ice.shader.code="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float wipe = 0.0;
float grain(vec2 cell) {
	return fract(sin(dot(cell, vec2(41.31, 89.17))) * 15427.37);
}
void fragment() {
	vec2 loc = vec2(4., 1.669) + (.5-UV)*vec2(1.746,1.187);
	float snow=grain(floor(UV*415.))*.23+grain(floor(UV*148.))*.14;
	float edge=smoothstep(.08,.71,length((UV-.5)*vec2(1.65,1.)));
	float d=clamp(3.758-loc.x,0.,.255*wipe);
	vec2 swipe=vec2(3.758-d,1.456+.054*sin(11.*d));
	float fog=1.-smoothstep(.044,.092,distance(swipe,loc)+.015*snow);
	ALBEDO=vec3(.65,.73,.77)+snow*.37;
	ALPHA=(.21+snow+.26*edge)*(1.-.94*fog*smoothstep(0.,.05,wipe));
}
"""

func build(place:String, day:int, flags:Dictionary) -> void:
	super.build(place,day,flags)
	points.spawn=Vector3(-5.52,0,15.9)
	yaw=-.46
	points.gate=(CHECK_POST+TICKET_OFFSET)*Vector3(1,0,1)
	points.seat=SEAT
	points.window=GRIP*Vector3(1,0,1)
	points.bank=Vector3(1.55,0,.45)
	points.photo=SEAT
	_flush()
	_part("Case",Vector3.ZERO)
	suitcase=_dynamic
	_suitcase(Vector3.ZERO,.53)
	_flush()
	ticket=_part("OneWay",Vector3.ZERO)
	_box(Vector3.ZERO,Vector3(.152,.004,.085),0xeec995,"cloth")
	for i in 3:
		_box(Vector3(-.015,.003,.016*(i-1)),Vector3(.077,.002,.005),TEAL)
	_flush()
	hole=_part("Punch",Vector3.ZERO)
	_item("tube",Vector3(.054,.004,0),Vector3(.015,.004,.015),CHARCOAL,"steel")
	_flush()
	hole.reparent(ticket,false)
	hole.hide()
	ticket.hide()
	picture=_part("FamilyPrint",PRINT)
	_box(Vector3.ZERO,Vector3(.203,.005,.144),PALE,"cloth")
	_box(Vector3(0,.004,0),Vector3(.185,.004,.129),0x948574,"cloth")
	for j in 3:
		var x:float=(j-1)*.05
		_item("ball",Vector3(x,.008,-.017),Vector3(.035,.003,.038),0xccac87,"cloth")
		_box(Vector3(x,.007,.023),Vector3(.044,.004,.047),0x574942,"cloth")
	_flush()
	picture.rotation.x=.68
	picture.hide()
	crust=_part("Crust",BAG)
	_item("pebble",Vector3.ZERO,Vector3(.085,.052,.077),0x9d602f,"cloth")
	_box(Vector3(0,.012,-.004),Vector3(.052,.04,.052),0xe0b67c,"cloth")
	_flush()
	crust.hide()
	_box(Vector3(1.18,.26,6.39),Vector3(.86,.52,.64),WOOD)
	_flush()
	_departure()
	for n in get_children():
		if n is OmniLight3D:n.light_energy*=.54
	# Only the sliding door blocks this threshold. The actor crosses when clear.
	var body:=AnimatableBody3D.new()
	body.sync_to_physics=false
	door.add_child(body)
	var panel:=CollisionShape3D.new()
	var slab:=BoxShape3D.new()
	slab.size=Vector3(1.52,2.54,.12)
	panel.shape=slab
	body.add_child(panel)
	panel.position.y=1.27
	_solid(CHECK_POST+Vector3.UP*.9,Vector3(.59,1.8,.62))
	_solid(Vector3(1.37,.9,2.52),Vector3(1.18,1.8,1.14))
	_solid(Vector3(1.29,.9,6.48),Vector3(1.27,1.8,.79))

func vestibule08():
	for side in [-1,1]:
		_block(Vector3(side*1.44,1.68,10.13),Vector3(1.4,3.4,.17),TEAL)
		_box(Vector3(side*.76,1.28,10.24),Vector3(.11,2.56,.11),BRASS,"steel")
		_stem(Vector3(side*.89,.53,10.35),Vector3(side*.89,1.53,10.35),.043,BRASS)
	_box(Vector3(0,2.96,10.13),Vector3(1.5,.8,.17),TEAL)
	_flush()
	door=_part("SlidingDoor",Vector3(0,0,10.01))
	_box(Vector3(0,1.27,0),Vector3(1.52,2.54,.12),WALNUT)
	for side in [-1,1]:
		_box(Vector3(side*.32,1.78,0),Vector3(.56,1,.15),0xc4ba93,"light")
	_box(Vector3(.57,1.1,.165),Vector3(.067,.39,.083),BRASS,"steel")
	_flush()

func _bench(side:int,z:float) -> void:
	if side==1 and is_equal_approx(z,-.4):
		super._bench(1,-2.4)
		_box(Vector3(1.46,.0275,-2.95),Vector3(1.08,.055,.5),0x664332)
	var at:float=-1.36 if side==-1 and is_equal_approx(z,-.4) else z
	super._bench(side,at)
	# Short passengers rest both boots on the board joining the bench legs.
	var height:float=.106 if is_equal_approx(at,3.6) else (.055 if side==1 and is_equal_approx(at,7.6) else .084)
	var x:=side*1.459
	_box(Vector3(x,height*.5,at-.55),Vector3(1.08,height,.48),0x60412d)
	for k in 4:
		_box(Vector3(x,height-.004,at-.714+k*.103),Vector3(1.06,.008,.09),_tone(0x936748))

func _sliding_frame(side:int,z:float) -> void:
	if side!=-1 or z!=-2:
		super._sliding_frame(side,z)
		return
	for h in [1.055,1.68,2.29]:
		_box(Vector3(-1.978,h,z),Vector3(.096,.072,1.76),WOOD)
	_box(Vector3(-1.978,1.66,z),Vector3(.064,1.35,.064),WOOD)
	# Two leather tails meet at the brass stud. The loop belongs to the sash.
	var anchor:=Vector3(-1.913,1.65,GRIP.z)
	_box(anchor,Vector3(.07,.092,.12),BRASS,"steel")
	for side08 in [-1,1]:
		var end:=GRIP+Vector3(0,0,.043*side08)
		_stem(anchor,end,.032,0x673724)
		_stem(end,GRIP+Vector3.DOWN*.028,.035,0x965932)
	_stem(anchor,anchor+Vector3.RIGHT*.061,.039,0xefd49b)

func _boarding_car():
	# A short enclosed vestibule connects the side entrance to the sliding aisle door.
	_planks(0,11.56,4.32,2.84)
	_block(Vector3(0,1.57,12.96),Vector3(4.32,3.19,.15),TEAL)
	_block(Vector3(2.11,1.57,11.55),Vector3(.17,3.19,2.84),TEAL)
	_box(Vector3(0,3.37,11.54),Vector3(2.64,.15,2.92),0x968473,"wall")
	_box(Vector3(0,3.46,1.41),Vector3(2.62,.11,23.28),COAL,"steel")
	_box(Vector3(0,3.18,13),Vector3(2.77,.56,.19),TEAL)
	_box(Vector3(0,1.4,13.06),Vector3(1.58,2.8,.11),COAL,"steel")
	_box(Vector3(0,1.31,13.14),Vector3(1.36,2.58,.08),WALNUT)
	_box(Vector3(0,-.22,13.08),Vector3(4.24,.39,.26),0x302e2d,"steel")
	_box(Vector3(0,-.44,13.41),Vector3(.34,.31,.82),STEEL,"steel")
	for k in [-1,1]:
		_box(Vector3(k*1.61,3.19,1.41),Vector3(1.44,.12,23.28),COAL,"steel",Vector3(0,0,-.443*k))
		_box(Vector3(k*.325,1.73,13.2),Vector3(.52,.95,.06),0xe2a65a,"light")
		_box(Vector3(k*1.51,.78,13.06),Vector3(1.29,.06,.048),OCHRE,"steel")
		_box(Vector3(k*1.51,2.37,13.06),Vector3(1.29,.05,.048),OCHRE,"steel")
		_box(Vector3(k*1.41,1.54,13.08),Vector3(.51,.56,.23),COAL,"steel")
		_item("tube",Vector3(k*1.41,1.54,13.22),Vector3(.32,.13,.32),0xd44323,"light",Vector3(PI/2,0,0))
		_item("tube",Vector3(k*1.12,-.28,13.35),Vector3(.28,.52,.28),STEEL,"steel",Vector3(PI/2,0,0))
		_item("tube",Vector3(k*1.12,-.28,13.66),Vector3(.53,.12,.53),COAL,"steel",Vector3(PI/2,0,0))
		for j in 5:
			_box(Vector3(k*1.09,-.44-.097*j,11.38+j*.27),Vector3(.52,.22,.38),COAL,"steel")
	_box(Vector3(.48,1.07,13.25),Vector3(.26,.054,.08),BRASS,"steel")
	for k in [-1,1]:
		_box(Vector3(k*1.6,3.09,11.56),Vector3(1.33,.16,2.92),COAL,"steel",Vector3(0,0,-.443*k))
		var edge:float=11.58+1.08*k
		_box(Vector3(-2.12,1.42,edge+.16*k),Vector3(.21,2.9,.69),TEAL)
		_box(Vector3(-2.19,1.32,edge-.16*k),Vector3(.13,2.65,.092),BRASS,"steel")
		_stem(Vector3(-2.31,.54,edge),Vector3(-2.31,1.8,edge),.055,BRASS)
		for y in [.54,1.8]:_stem(Vector3(-2.31,y,edge),Vector3(-2.19,y,edge),.055,BRASS)
	_box(Vector3(-2.12,2.72,11.58),Vector3(.22,.47,2.06),TEAL)
	_box(Vector3(-2.25,2.7,11.58),Vector3(.06,.34,1.61),COAL,"steel")
	_sign(Vector3(-2.29,2.7,11.58),"3 등 객 차",.24,LINEN,-PI/2)
	_box(Vector3(0,1.63,12.86),Vector3(1.58,1.26,.13),WALNUT)
	for k in [-1,1]:_box(Vector3(k*.35,1.63,12.78),Vector3(.64,1.09,.06),0x29303a,"steel")
	_box(Vector3(-2.33,-.045,11.58),Vector3(.49,.09,1.74),BRASS,"steel")
	_solid(Vector3(-2.35,-.14,11.58),Vector3(.7,.28,1.82))
	# Painted carriage sides, window surrounds and a steel underframe at rail height.
	for side in [-1,1]:
		var x:float=side*2.25
		_box(Vector3(x,.47,0),Vector3(.1,1.02,20.38),TEAL)
		_box(Vector3(x,2.59,0),Vector3(.1,.68,20.38),TEAL)
		_box(Vector3(x,2.94,1.4),Vector3(.21,.13,23.25),COAL,"steel")
		for y in [.14,.91,2.37]:
			_box(Vector3(x+side*.06,y,0),Vector3(.043,.045,20.38),OCHRE,"steel")
		for j in range(-4,5):
			_box(Vector3(x,1.61,j*2+1),Vector3(.13,1.35,.22),TEAL)
		_box(Vector3(x,1.61,9.61),Vector3(.14,1.35,1.14),TEAL)
		_box(Vector3(x,1.61,-9.61),Vector3(.14,1.35,1.14),TEAL)
		_box(Vector3(side*1.85,-.26,1.37),Vector3(.32,.38,23.17),COAL,"steel")
		for z in [-8.5,-6.66,10.16,12.0]:
			_item("tube",Vector3(side*.86,-.68,z),Vector3(.94,.19,.94),COAL,"steel",Vector3(0,0,PI/2))
			_item("tube",Vector3(side*.98,-.68,z),Vector3(.42,.22,.42),STEEL,"steel",Vector3(0,0,PI/2))
	_box(Vector3(-2.33,.53,7.38),Vector3(.06,.5,2.37),COAL,"steel")
	_sign(Vector3(-2.37,.53,7.38),"종 착 역 행",.26,LINEN,-PI/2)
	_item("ball",Vector3(-1.14,2.95,11.58),Vector3(.34,.23,.34),LAMP,"light")
	_light(Vector3(-1.39,2.51,11.6),0xffca84,3.45,5)
	_flush()

func _departure():
	_boarding_car()
	# The platform runs alongside the left wall. Only the ticketed walk crosses its edge.
	_solid(Vector3(-5.82,-.13,12.45),Vector3(6.53,.26,12.7))
	_rim(-9.02,-2.56,7.76,18.37)
	yard=_part("DeparturePlatform",Vector3.ZERO)
	_box(Vector3(0,-1.62,0),Vector3(68,.36,112),0x474745,"stone")
	_box(Vector3(1.4,-1.48,0),Vector3(8.2,.36,96),0x544e4b,"stone")
	for side in [-1,1]:
		for j in 19:
			_pine(Vector3(_rand(-16,16),-1.46,side*_rand(31,43)),_rand(5.,13.))
		for j in 11:
			_pine(Vector3(_rand(7,13),-1.45,side*(j*3.8+1)),_rand(6.,12.))
		for j in 4:
			var z:float=side*(14.9+j*6.34)
			_stem(Vector3(3.2,-1.35,z),Vector3(3.2,4.9,z),.18,WALNUT)
			_box(Vector3(3.2,4.48,z),Vector3(2.01,.1,.12),WOOD)
			for x in [2.45,3.95]:
				_stem(Vector3(x,4.61,z),Vector3(x,4.61,z+side*6.34),.025,COAL)
	_box(Vector3(-5.28,.41,21.5),Vector3(5.51,.094,.16),WALNUT)
	for x in [-7.94,-5.31,-2.74]:_box(Vector3(x,.44,21.5),Vector3(.16,1.03,.17),WALNUT)
	_box(Vector3(-5.28,.91,21.5),Vector3(5.51,.09,.19),WOOD)
	_stem(Vector3(2.8,-1.31,18.28),Vector3(2.8,2.66,18.28),.146,STEEL)
	_box(Vector3(2.8,2.17,18.28),Vector3(.59,1.58,.37),COAL,"steel")
	for j in 2:
		_item("tube",Vector3(2.8,2.5-.61*j,18.04),Vector3(.35,.24,.35),0xe54a22 if j==0 else CHARCOAL,"light" if j==0 else "steel",Vector3(PI/2,0,0))
	for x in [-.86,.86]:
		_box(Vector3(x,-1.21,0),Vector3(.11,.14,96),STEEL,"steel")
	for j in 116:_box(Vector3(0,-1.31,j*.83-48),Vector3(2.61,.13,.24),WALNUT)
	_box(Vector3(5.83,-.43,0),Vector3(1,1.93,49),0x605c52,"wall")
	for j in 5:
		var facade:=Vector3(7.42,1.53,j*7.5-17)
		_box(facade,Vector3(3.83,5.84,6.5),_tone(0x776754),"wall")
		_box(facade+Vector3(0,3,0),Vector3(4.2,.26,6.97),COAL,"steel")
		for k in 3:
			var w:=facade+Vector3(-1.94,.51,1.99*(k-1))
			_box(w,Vector3(.1,1.53,1.29),WALNUT)
			for s in [-1,1]:_box(w+Vector3(-.06,0,.29*s),Vector3(.08,1.29,.51),0xd39557 if (j+k)%3==0 else 0x33383c,"light" if (j+k)%3==0 else "steel")
	_box(Vector3(-6.9,-.38,0),Vector3(8.7,.66,44),0x907e66,"stone")
	_box(Vector3(-2.68,-.024,0),Vector3(.19,.05,44),LINEN)
	for j in 9:
		var z:=j*4.8-19
		if j!=3:_stem(Vector3(-6.87,0,z),Vector3(-6.87,3.94,z),.146,STEEL)
		_box(Vector3(-4.93,3.83,z),Vector3(4.65,.16,.13),STEEL)
		_box(Vector3(-4.7,3.43,z),Vector3(.25,.28,.27),LAMP,"light")
	_box(Vector3(-5,4,0),Vector3(5.1,.15,44),GREEN)
	for tile in 25:
		for band in 4:
			_box(Vector3(-3.55-1.86*band,-.04,1.7*tile-20),Vector3(1.85,.045,1.68),_tone(0x957d61,.85,1.02),"stone")
	_box(Vector3(-10.44,1.75,-4.6),Vector3(2.25,3.68,34),0xb2997b,"wall")
	_box(Vector3(-9.31,.26,-4.6),Vector3(.1,.61,34),0x4c6357)
	_box(Vector3(-9.31,2.98,-4.6),Vector3(.11,.12,34),WALNUT)
	for j in 12:
		var z:=j*2.64-19.36
		var entrance:=j in [3,7,10]
		_box(Vector3(-9.29,1.46,z),Vector3(.2,2.83 if entrance else 1.93,1.67),TEAL)
		for k in [-1,1]:
			_box(Vector3(-9.15,1.68,z+k*.379),Vector3(.14,1.28,.68),0xe8ab61 if j%3 else 0x596563,"light" if j%3 else "steel")
			_box(Vector3(-9.06,1.62,z+k*.379),Vector3(.07,.058,.72),WALNUT)
		_box(Vector3(-9.13,1.68,z),Vector3(.12,1.36,.09),WALNUT)
		if entrance:
			_stem(Vector3(-9,.98,z),Vector3(-9,.76,z),.07,BRASS)
		else:_box(Vector3(-9.06,.62,z),Vector3(.42,.12,1.94),LINEN)
	for z in [-12.2,-8.34,.12,4.53]:
		_box(Vector3(-8.26,.43,z),Vector3(.61,.12,2.49),WALNUT)
		_box(Vector3(-8.54,.82,z),Vector3(.12,.72,2.49),WOOD)
		for side in [-1,1]:
			_box(Vector3(-8.27,.2,z+side*1.04),Vector3(.53,.41,.14),STEEL)
		_suitcase(Vector3(-7.44,-.014,z+.5),.72)
	_suitcase(Vector3(-4.12,0,1.57),.75)
	_suitcase(Vector3(-4.09,0,-9.5),.55)
	_flush()
	_sign(Vector3(-9.01,2.68,-3.54),"대   합   실",.226,0x462f22,PI/2)
	get_child(-1).reparent(yard,false)
	for z in [-4.3,-10.8,2.4,9.8,14.6]:
		_light(Vector3(-4.7 if z>7 else -7.7,3.12 if z>7 else 2.57,z),0xffce84,2.48,5.5)
		get_child(-1).reparent(yard,false)

func populate(game):
	g=game
	r=g.r
	story=preload("res://journey/day08_story.gd").new()
	add_child(story)
	story.setup(self)
	_coach_light(r.step in [0,6,8,1])
	for label in find_children("*","Label3D",true,false):label.font=g.ui.sans
	elder=g.spawn("woman","woman",ELDER,0)
	elder.gear("none",true)
	passenger=g.spawn("reader08","man",Vector3(1.43,.055,-2.48),0)
	clerk=g.spawn("clerk","clerk",CHECK_POST,2.41)
	porter=g.spawn("case08","man",Vector3(.86,.52,6.48),-PI/2)
	parent08=g.spawn("parent08","woman",Vector3(.36,0,2.6),-PI/2)
	child08=g.spawn("child08","boy",Vector3.ZERO,0)
	child08.scale=Vector3.ONE*.63
	# Keep the worn pack's active shader, patch, visibility and scale.
	bag08=g.hero.packs.anna.duplicate()
	bag08.scale=g.hero.packs.anna.global_basis.get_scale()
	bag08.rotation=Vector3.ZERO
	_mood08()
	add_child(bag08)
	bag08.position=BAG
	bag08.hide()
	if r.step!=0:hole.show()
	if r.step==8:
		g.player.place_at(TICKET_STOP,-.73)
	elif r.step==6:
		clerk.hide()
		passenger_time=1.55
		g.player.place_at(AISLE,0)
		_aisle_camera()
	elif r.step!=0:
		clerk.hide()
		passenger_time=8
		_seat()
		moving=true
		motion=0 if r.step==1 else 12
		yard.visible=r.step==1
		if r.step in [9,10,11]:
			_platform()
			if r.step!=9:noon.waiting()
		elif r.step in [12,13]:
			picture.show()
			read_weight=1.0
			_view_print()
		elif r.step==5:_night()
	if r.step in [0,6,1,8]:
		for strip in _landscape:strip.hide()
	started=true
	cast08(0)

func _seat():
	seated=true
	g.player.place_at(SEAT,0)
	g.hero.rotation.y=0
	g.hero.gear("none",false)
	g.forced_pose="sit"
	g.hero.animate(0,0,"sit")
	gaze08=g.hero.torso.quaternion*g.hero.head.quaternion
	bag08.position=BAG
	bag08.show()
	_window_camera()

func _camera(at:Vector3,focus:Vector3,fov:=52.0):
	g.cut_cam.position=at
	g.cut_cam.look_at(focus)
	g.cut_cam.fov=fov
	g.cut_cam.make_current()

func _window_camera():
	_camera(Vector3(-.29,1.53,-2.34),Vector3(-1.66,1.31,-1.57),52)

func _process(dt:float) -> void:
	if not started or g.paused or _viewing:return
	cabin_time+=dt
	if r.step==6 or pose=="aisle":passenger_time+=dt
	if not moving:return
	# Keep the train at shunting speed until the optional departure glance.
	# Opening a notebook or the bag cannot run the station past the window.
	if r.step==1 and not looking_out and g.mode not in ["walk","train_view"]:return
	motion+=dt
	if r.step==1 and not looking_out:motion=minf(motion,.68)
	var dz:=7.7*smoothstep(0,6,motion)*dt
	yard.position.z+=dz
	if yard.position.z>25 and yard.visible:
		yard.hide()
		for strip in _landscape:strip.show()
	super._process(dz/7.7)


func _coach_light(boarding:bool):
	g._light("market" if boarding else "train", 7 if boarding else 8)
	g.env.tonemap_exposure=1.02 if boarding else .92
	g.env.ambient_light_energy=.44 if boarding else .36
	g.env.ambient_light_color=Color("8da3c9") if boarding else Color("b2becf")
	g.sun.light_energy=.18 if boarding else .34
	if boarding:g.env.fog_density=.012

func remind08():
	var when:="20:20   ·   승강장"
	match r.step:
		6,8:when="20:25   ·   3등 객차"
		1:when="20:30   ·   출발역"
		2,7:when="오전   ·   상류 철교"
		3,9,10:when="정오   ·   작은 역"
		4,11,12,13:when="오후   ·   귀향 열차"
		5:when="밤   ·   귀향 열차"
	g.ui.toast(("11월 23일   " if g.intro_day==7 else "11월 24일   ")+when+("     "+g.goal if g.mode=="walk" else ""))

func arrive08():story.arrive()
func options08():
	# The controller copied points at build time. Refresh its live target
	# before nearest() and aim() so both use the same ticket handoff.
	if r.step==0:
		g.pts.gate=(clerk.global_position+TICKET_OFFSET)*Vector3(1,0,1)
	elif r.step==1:
		g.pts.window=_sash.to_global(GRIP)*Vector3(1,0,1)
	story.options()
func act08(id):story.act(id)
func guide08():return g.target
func walk08(dt:float):return story.walk(dt)

func _radio_music():
	g.ambience.quiet_music()
	g.ambience.music=g.ambience.start("res://audio/march.ogg",-18)
	g.ambience.last_tune="march"

func _night():
	g.env.background_energy_multiplier=.09
	g.env.ambient_light_energy=.20
	g.env.ambient_light_color=Color("7d98cc")
	for light in get_children():
		if light is OmniLight3D:light.light_energy*=.55
	g.sun.light_energy=.075
	for strip in _landscape:
		_dynamic=strip
		for i in 5:
			var p:=Vector3(-8,-.17,i*6-13)
			_box(p,Vector3(2,3,3.5),0x353b47)
			for k in [-1,1]:
				_box(p+Vector3(1.03,.68,k*.79),Vector3(.07,.83,.55),0xffc472,"light")
		_flush()

func _track()->Tween:
	track=create_tween()
	if quick:track.set_speed_scale(100)
	return track

func skip_shot():
	if quick or current_shot=="":return
	story.cut.show()
	quick=true
	if is_instance_valid(track) and track.is_valid():track.set_speed_scale(100)

func _turn(angle:float,duration:=.37):
	var from:float=g.player.facing
	if absf(angle_difference(from,angle))<.015:return
	await _track().tween_property(g.player,"facing",from+angle_difference(from,angle),duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).finished

func _approach(dest:Vector3,pace:=1.54):
	var start:Vector3=g.player.position
	var distance:=start.distance_to(dest)
	if distance<.015:return
	await _turn(atan2(start.x-dest.x,start.z-dest.z),.29)
	actor_speed=pace
	await _track().tween_property(g.player,"position",dest,distance/pace).finished
	actor_speed=0

func _beat(name08:String,duration:float):
	pose=name08
	phase=0
	await _track().tween_property(self,"phase",1.0,duration).finished
	pose=""

func _move_sash(y:float):
	_sash.position.y=y
	_reach(g.hero,0,GRIP+_sash.position,1)

func _pull(open:bool):
	_camera(Vector3(-1.17,1.47,-2.44),Vector3(-1.72,1.22,-1.62),47)
	pose="pull"
	var tween:=_track()
	tween.tween_property(self,"shutter_hand",1.0,.46).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(.08)
	tween.tween_callback(func():g.ambience.fx("door",-19,1.5))
	tween.tween_method(_move_sash,_sash.position.y,-DROP if open else 0.0,.63).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_interval(.08)
	tween.tween_property(self,"shutter_hand",0.0,.32)
	await tween.finished
	pose=""
	_window_camera()

func _slide(open:bool):
	if open:
		await _track().tween_property(clerk,"rotation:y",TAU-PI/2,.42).finished
		await _track().tween_property(clerk,"position",Vector3(-.49,0,11.32),1.46).finished
		clerk.rotation.y=-PI/2
		await _track().tween_property(clerk,"rotation:y",-.87,.2).finished
		await _track().tween_property(clerk,"position",Vector3(.395,0,10.61),.68).finished
		await _track().tween_property(clerk,"rotation:y",0.0,.14).finished
		_camera(Vector3(1.48,1.41,11.55),Vector3(.40,1.18,10.36),36)
		await _track().tween_property(self,"door_grip",1.0,.44).finished
		await _beat("hold",.09)
	g.ambience.fx("door",-11)
	var slide:=_track().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	slide.tween_property(door,"position:x",-1.55 if open else 0.0,1.16)
	slide.parallel().tween_property(clerk,"position:x",-1.155 if open else .395,1.16)
	await slide.finished
	if not open:
		await _track().tween_property(self,"door_grip",0.0,.31).finished

func _aisle_camera():
	_camera(Vector3(-.45,1.58,9.64),Vector3(.1,1.27,4.95),55)

func _platform():
	yard.hide()
	moving=false
	noon=preload("res://journey/day08_stop.gd").new()
	add_child(noon)
	noon.begin(self)
	_camera(Vector3(-1.8,1.93,-2.47),Vector3(-6.7,1.77,-1.81),55)

func _view_print():
	_camera(Vector3(-.75,1.66,-1.23),Vector3(-1.42,.98,-1.82),48)

func respond(photo:bool):
	response_time=0.0
	glance="photograph" if photo else "sea"
	if photo:_camera(Vector3(-.78,1.38,-2.52),Vector3(-1.39,1.14,-1.66),44)
	else:_camera(Vector3(-.61,1.49,-2.44),Vector3(-1.76,1.28,-1.63),49)
	g.ambience.fx("paper" if photo else "train",-15)

func shot(which:String):
	current_shot=which
	quick=false
	g.input_block=.2
	g.player.velocity=Vector3.ZERO
	if g.player.crouched:g.player.place_at(g.player.position,g.player.facing)
	await _play(which)
	if quick:
		if which in ["board","sit"]:passenger_time=1.55 if which=="board" else 9.0
		await get_tree().process_frame
		story.cut.hide()
	quick=false
	current_shot=""
	# Space held through a cut must not dismiss the next subtitle.
	g.input_block=.32

# Solve to the palm instead of forcing the hand to point away from the
# shoulder. The hand and forearm form a triangle with a small wrist bend.
func _reach(a,index:int,target:Vector3,weight:float,bend_axis:=Vector3.DOWN):
	if weight<=0:return
	var upper:Node3D=a.upper[index]
	var lower:Node3D=a.lower[index]
	var hand:Node3D=a.hands[index]
	var initial:=[upper.quaternion,lower.quaternion,hand.quaternion]
	var origin:=upper.global_position
	var dir:=origin.direction_to(target)
	var l1:=origin.distance_to(lower.global_position)
	var fore:=lower.global_position.distance_to(hand.global_position)
	var grip:=.093*hand.global_basis.y.length()
	var flex:=deg_to_rad(19.)
	var l2:=sqrt(fore*fore+grip*grip+2*fore*grip*cos(flex))
	var span:=clampf(origin.distance_to(target),absf(l1-l2)+.001,l1+l2-.0001)
	var along:=(span*span+l1*l1-l2*l2)/(2*span)
	var bend:=bend_axis.slide(dir).normalized()
	if bend.length_squared()<.5:bend=Vector3.RIGHT.slide(dir).normalized()
	var joint:=origin+dir*along+bend*sqrt(maxf(0,l1*l1-along*along))
	var axis:=dir.cross(bend).normalized()
	var reach:=joint.direction_to(origin+dir*span)
	var offset:=atan2(grip*sin(flex),fore+grip*cos(flex))
	_turn_joint(upper,Quaternion(origin.direction_to(lower.global_position),origin.direction_to(joint)))
	_turn_joint(lower,Quaternion(lower.global_position.direction_to(hand.global_position),reach.rotated(axis,-offset)))
	_turn_joint(hand,Quaternion(-hand.global_basis.y.normalized(),reach.rotated(axis,flex-offset)))
	if weight<1:
		var limb:=[upper,lower,hand]
		for i in 3:limb[i].quaternion=initial[i].slerp(limb[i].quaternion,weight)

func _mood08():
	var next:="sad"
	if r.step in [9,10,11]:next="relieved"
	elif r.step in [4,13,12,5]:next="soft"
	if next!=last_mood:
		g.hero.set_mood(next)
		last_mood=next

# Preserve the direction of the head in the seated actor's frame, including
# when the body turns before the photograph leaves the bag.
func _look08(h,dt:float):
	var target:Quaternion=(h.torso.quaternion*h.head.quaternion).normalized()
	if dt<=0 or quick:gaze08=target
	else:
		var angle:=gaze08.angle_to(target)
		var blend:=minf(1.-exp(-12.*dt),3.8*dt/maxf(angle,.001))
		gaze08=gaze08.slerp(target,blend).normalized()
	h.head.quaternion=h.torso.quaternion.inverse()*gaze08
	if last_mood!="sad" and pose not in ["sleep","wake","relief"]:
		var gaze:Vector2=h.eyes.material_override.get_shader_parameter("gaze")
		var at_print:=read_weight if glance!="sea" else 0.
		gaze.y=lerpf(.07,-.53,at_print)+.046*sin(cabin_time*1.57)
		gaze.x=gaze.x*.28-.13*(1.-at_print)
		h.eyes.material_override.set_shader_parameter("gaze",gaze)

func _turn_joint(joint:Node3D,q:Quaternion):
	var parent_basis:Basis=joint.get_parent_node_3d().global_basis.orthonormalized()
	joint.basis=(parent_basis.transposed()*Basis(q)*parent_basis*joint.basis).orthonormalized()

func palm(a,index:int) -> Vector3:
	return a.hands[index].global_position-a.hands[index].global_basis.y*.093

func cast08(dt:float):
	if not started:return
	var h=g.hero
	_mood08()
	var t:=smoothstep(0,1,phase)
	var arc:=sin(PI*t)
	if seated:
		var across:float=1.0 if r.step in [2,7] else (t if pose=="turn_bank" else 0.0)
		h.head.rotation.y=lerpf(.72,-.65,across)+sin(cabin_time*.88)*.044
		h.head.rotation.x=.03
		h.torso.rotation.y=lerpf(.19,-.22,across)
		h.torso.rotation.z+=.015*sin(cabin_time*3.5)
	match pose:
		"unstrap":
			h.torso.rotation.y=-.25*t
			h.torso.rotation.z-=.09*t
			h.head.rotation.x-=.32*t
			_reach(h,1,h.packs.anna.to_global(BAG_HANDLE),t,Vector3(1,-.75,-.22))
		"bag","release_bag":
			var w:=1.0 if pose=="bag" else 1.0-t
			# Swing around the right flank, clear the hem, then settle on the seat.
			var origin:=bag_start.origin
			var side:=Vector3(-1.06,.83,-1.59)
			var lift:=smoothstep(0,.63,phase) if pose=="bag" else 1.
			var set_down:=smoothstep(.63,1.,phase) if pose=="bag" else 1.
			bag08.position=origin.bezier_interpolate(Vector3(-1.47,.95,-1.42),Vector3(-1.11,.92,-1.46),side,lift).lerp(BAG,set_down)
			bag08.quaternion=bag_start.basis.get_rotation_quaternion().slerp(Quaternion.IDENTITY,lift)
			h.torso.rotation.y=(-.25-.16*lift)*w
			h.head.rotation.x-=.32*w
			h.torso.rotation.z-=(.09+.09*set_down)*w
			_reach(h,1,bag08.to_global(BAG_HANDLE),w,Vector3(1,-.75,-.22))
		"sit":
			g.player.position=STAND.lerp(SEAT,t)
			h.pelvis.position=Vector3(0,lerpf(.842,.559,t),0)
			h.torso.rotation.x=lerpf(-.07,-.156,t)-arc*.34
			h.head.rotation.x=-.12-arc*.13
			for j in 2:
				var forward:=t*(.392-.057*(2*j-1))
				var leg:Vector2=h._joint(h.pelvis.position.y-.084,forward,.39,.37)
				h.hip[j].rotation=Vector3(leg.x,0,0)
				h.leg[j].rotation=Vector3(leg.y,0,0)
				h.boot[j].rotation=Vector3(-leg.x-leg.y,0,0)
				h.upper[j].rotation=Vector3(-.14+.51*t+.49*arc,0,(j*2-1)*.18)
				h.lower[j].rotation.x=.23+.69*t
		"pull":
			h.head.rotation.x=-.24
			_reach(h,0,GRIP+_sash.position,shutter_hand)
		"cold":
			h.torso.rotation.x-=.32*arc
			h.head.rotation.x-=.34*arc
			h.upper[1].rotation.x+=.63*arc
		"relief":
			h.torso.rotation.x+=.13*arc
			h.head.rotation.x+=.17*arc
			h.head.rotation.y-=.49*arc
			h.expression(.87*arc,.11,.12+.18*arc,.27+.14*t,.07,Vector2.ZERO)
			for j in 2:h.upper[j].rotation.z+=(2*j-1)*.078*arc
		"wave":
			var w:=smoothstep(0,.19,t)-smoothstep(.8,1,t)
			h.upper[0].rotation=Vector3(.37+1.28*w,.49*w,-.41*w)
			h.lower[0].rotation=Vector3(.92+.71*w,0,.48*w*sin(phase*19))
		"sleep","wake":
			if pose=="wake":t=1.0-t
			h.expression(.96*t,.27,.12,0.,.08,Vector2.ZERO)
			h.head.rotation.z=.17*t
			h.head.rotation.x=-.38*t
			h.head.rotation.y=.72*(1-t)
			h.torso.rotation.y=.19-.19*t
			h.torso.rotation.z=-1.02*t
			h.torso.rotation.x=-.16+.16*t
			_reach(h,1,BAG+Vector3(-.17,.20,-.26),t,Vector3.DOWN.lerp(Vector3(.98,.13,-.7),t))
			_reach(h,0,SEAT+Vector3(.02,.67,-.32),t)
		"snack":
			var search:=smoothstep(.0,.3,phase)
			var bite:=smoothstep(.34,.69,phase) if "식량" in r.items else 0.0
			var weight:=search-smoothstep(.79,1,phase)
			h.torso.rotation.y-=.63*weight*(1-bite)
			h.head.rotation.x-=weight*(.53-.31*bite)
			h.head.rotation.y=lerpf(-.65,-.27+.36*bite,weight)
			var mouth:Vector3=h.head.to_global(Vector3(.031,.04,-.16))
			var point:Vector3=(BAG+Vector3(0,.31,-.10)).lerp(mouth,bite)
			point.z-=sin(PI*bite)*.13
			_reach(h,1,point,weight,Vector3(.33,-1,-.95))
			crust.visible=bite>0 and phase<.78
			crust.position=palm(h,1)+Vector3(-.025,.013,.012)
		"release_print":
			h.head.rotation=Vector3(lerpf(-.45,.03,t),lerpf(-.42,.72,t),0)
			h.torso.rotation.y=lerpf(-.32,.19,t)
			_reach(h,1,BAG+Vector3(.097,.25,-.14),1.-t)
		"find_print":
			h.head.rotation.x=lerpf(.03,-.45,t)
			h.head.rotation.y=lerpf(.72,-.42,t)
			h.torso.rotation.y=lerpf(.19,-.32,t)
			_reach(h,1,BAG+Vector3(-.02,.26,-.1),t)
	if picture.visible:
		var v:=smoothstep(0,1,read_weight)
		var lift:=.0
		if glance!="":response_time+=dt
		var reaction:=smoothstep(0,.39,response_time)
		if glance=="photograph":lift=.11*reaction*(1.-t if pose=="photograph" else 1.)
		var look:=0.0
		if glance=="sea":look=reaction*(1.-smoothstep(.45,1,t) if pose=="sea" else 1.)
		h.head.rotation=Vector3(-.45-.13*v+.72*look+lift,lerpf(-.42,0.,v)+.75*look,0)
		h.torso.rotation.y=lerpf(-.32,.03,v)+.21*look
		picture.position=(BAG+Vector3(0,.25,-.14)).lerp(PRINT+Vector3(0,lift-.14*look,.05*look),v)
		picture.rotation.x=.66+lift*2-.34*look
		for j in 2:_reach(h,j,picture.position+Vector3(.097*(j*2-1),0,0),v if j==0 else 1.0)
	if seated:_look08(h,dt)
	# The existing clothed actors keep the actual bench and footboard contact.
	elder.animate(dt,0,"sit")
	elder.torso.rotation.x-=.043
	var notice:=smoothstep(5.46,6.04,passenger_time)-smoothstep(6.52,7.31,passenger_time)
	var reach:=smoothstep(3.87,4.39,passenger_time)-smoothstep(4.99,5.51,passenger_time)
	wipe08=smoothstep(4.48,4.95,passenger_time)
	_ice.set_shader_parameter("wipe",wipe08)
	pane_touch=Vector3(-1.927,1.456+.054*sin(11*.255*wipe08),3.758-.255*wipe08)
	elder.head.rotation.y=1.12*reach-.55*notice
	elder.head.rotation.x+=.13*notice+.12*reach
	elder.torso.rotation.y+=.57*reach
	elder.torso.rotation.z+=.21*reach
	for j in 2:
		var fold:=ELDER+Vector3((2*j-1)*.047,.635+.015*j,-.283)
		_reach(elder,j,fold.lerp(pane_touch,reach) if j==0 else fold,1)
	passenger.animate(dt,0,"sit")
	var listening:float=1.0 if r.step in [9,10,11] else 0.0
	passenger.head.rotation.y=.42+.33*listening+.075*sin(cabin_time)
	passenger.head.rotation.x+=.24*listening
	passenger.torso.rotation.y=.17
	if clerk.visible:
		var clerk_speed:=clerk_last.distance_to(clerk.position)/maxf(.001,dt)
		clerk_last=clerk.position
		clerk.animate(dt,clerk_speed if door_grip<.8 else 0,"walk" if clerk_speed>.12 and door_grip<.8 else "idle")
		if door_grip>.8:
			# Side steps run across the threshold, not through the sliding door.
			for j in 2:
				var stride:=smoothstep(0,.84,clerk_speed)*sin(door.position.x*TAU/.78+j*PI)
				clerk.hip[j].rotation.z=.16*stride+(j*2-1)*.11
				clerk.leg[j].rotation.x-=.24*maxf(0,stride)
		if door_grip>0:
			_reach(clerk,1,door.position+Vector3(.57,1.1,.165),door_grip)
		if pose in ["pocket","pocket_out"]:
			_reach(h,1,h.torso.to_global(Vector3(.12,.27,-.15)),t if pose=="pocket" else 1-t)
		if pose in ["ticket","return","pinch"]:
			var w:=t if pose=="ticket" else (1.0 if pose=="pinch" else 1.0-t)
			var exchange:Vector3=clerk.global_position+TICKET_OFFSET
			var origin:Vector3=h.torso.to_global(Vector3(.12,.27,-.15))
			_reach(h,1,origin.lerp(exchange+Vector3(-.057,0,.033),w),1)
			_reach(clerk,1,exchange+Vector3(.057,0,-.033),w)
			ticket.position=palm(h,1)+Vector3(.058,0,-.031)
			ticket.rotation=Vector3(-.23,.65,.18)
	# The passenger carrying the child takes one step into the empty bay.
	var u:=smoothstep(2.67,4.13,passenger_time)
	var prev:Vector3=parent08.position
	var face:=smoothstep(4.2,5.03,passenger_time)
	var ready:=smoothstep(4.09,5.0,passenger_time)
	var sit:=smoothstep(5.12,6.37,passenger_time)
	parent08.position=Vector3(.36+.99*u,.106*ready,2.6+.49*ready+.41*sit)
	parent08.rotation.y=lerpf(-PI/2,0,face)
	var speed:=prev.distance_to(parent08.position)/maxf(dt,.001)
	parent08.animate(dt,speed if sit==0 else 0,"walk" if speed>.1 and sit==0 else "idle")
	if sit>0:_sit_passenger(parent08,sit)
	parent08.head.rotation.x=-.39
	# The child is carried in both arms, then rests across the seated adult's lap.
	child08.position=parent08.to_global(Vector3(.02,.81+.013*sin(parent08.step)*(1-sit)-.419*sit,-.256))
	child08.rotation=Vector3(.13*(1-sit),parent08.rotation.y+PI-.5*PI*sit,0)
	child08.animate(dt,0,"sit")
	child08.eyes.scale.y=.035
	child08.head.rotation.x=-.44
	child08.head.rotation.z=-.32*sit
	for j in 2:
		var cradle:=Vector3((j*2-1)*.096,.205 if j==0 else .31,-.04)
		_reach(parent08,j,child08.position+parent08.basis*cradle,1)
	# Bring one foot off the box, then the other, before taking the seat.
	var down:=smoothstep(4.93,5.89,passenger_time)
	var settle:=smoothstep(6.05,7.32,passenger_time)
	porter.position=Vector3(.86+.5*down,.52-.465*down,6.48+.62*down+.41*settle)
	porter.rotation.y=lerpf(-PI/2,0,smoothstep(4.65,5.62,passenger_time))
	porter.animate(dt,0,"idle")
	if down>0 and settle==0:
		porter.torso.rotation.x-=.2*sin(PI*down)
		for j in 2:
			var foot:=smoothstep(.0 if j==0 else .37,.63 if j==0 else 1.0,down)
			_place_boot(porter,j,.52-.465*foot+.098*sin(PI*foot),.15*(foot-down))
	if settle>0:_sit_passenger(porter,settle)
	var lift:=smoothstep(1.8,3.56,passenger_time)
	var push:=smoothstep(3.56,4.12,passenger_time)
	var grab:=1-smoothstep(4.12,4.64,passenger_time)
	# Hold the underside clear of the first rail. Draw the palms back to
	# the near lip as the base moves across the top of the rack.
	case_slide=push
	var lean_back:=1.-smoothstep(.87,1.,lift)
	porter.torso.rotation.x+=.37*lean_back-push*grab*.31
	suitcase.position=Vector3(1.12+.51*push,1.55+.77*lift-.05*push,6.48)
	porter.head.rotation.x=.41*lift*grab-.22*lean_back
	for j in 2:
		_reach(porter,j,case_contact(j),grab,Vector3(-.38,-1,(j*2-1)*.59))

func case_contact(j:int)->Vector3:
	return suitcase.position+Vector3(lerpf(-.056,-.245,case_slide),-.003,(j*2-1)*.19)

func _place_boot(actor,j:int,floor_y:float,forward:float):
	var height:float=(actor.pelvis.global_position.y-floor_y)/actor.actor_scale-.084
	var leg:Vector2=actor._joint(height,forward,.39,.37)
	actor.hip[j].rotation=Vector3(leg.x,0,0)
	actor.leg[j].rotation=Vector3(leg.y,0,0)
	actor.boot[j].rotation=Vector3(-leg.x-leg.y,0,0)

func _sit_passenger(actor,t:float):
	actor.pelvis.position.y=lerpf(.842,.559,t)
	actor.torso.rotation.x=-.07-.086*t-.22*sin(PI*t)
	for j in 2:
		_place_boot(actor,j,actor.position.y,(.392-.057*(j*2-1))*t)
		actor.upper[j].rotation.x=lerpf(-.16,.37,t)
		actor.lower[j].rotation.x=lerpf(.218,.92,t)

func _play(which:String):
	match which:
		"punch":
			if g.player.position.z<TICKET_STOP.z and g.player.position.x>CHECK_POST.x-.55:
				await _approach(Vector3(-4.09,0,g.player.position.z))
			await _approach(TICKET_STOP)
			await _turn(-.73)
			_camera(Vector3(-4.83,1.66,10.24),Vector3(-3.61,1.27,11.54),45)
			await _beat("pocket",.49)
			ticket.position=palm(g.hero,1)+Vector3(.058,0,-.031)
			ticket.rotation=Vector3(-.23,.65,.18)
			ticket.show()
			await _beat("ticket",.86)
			hole.show()
			g.ambience.fx("knock",-9,1.65)
			await _beat("pinch",.25)
			await _beat("return",.68)
			ticket.hide()
			await _beat("pocket_out",.33)
		"board":
			_camera(Vector3(-6.48,1.58,14.21),Vector3(-2.09,1.33,10.43),56)
			await _turn(-PI/2)
			await _slide(true)
			_camera(Vector3(-6.21,1.66,12.35),Vector3(-1.81,1.33,11.49),53)
			pose="board"
			await _approach(ENTRY,1.78)
			_camera(Vector3(1.73,1.61,12.54),Vector3(-.32,1.17,10.46),63)
			await _approach(AISLE)
			_aisle_camera()
			pose="aisle"
			await _slide(false)
			pose=""
			clerk.hide()
		"sit":
			g.ui.toast("20:25   ·   3등 객차")
			_aisle_camera()
			await _approach(Vector3(0,0,6.01))
			_camera(Vector3(-.50,1.37,.49),Vector3(.73,1.10,3.31),53)
			await _approach(Vector3(0,0,4.67))
			_camera(Vector3(.37,1.32,1.42),Vector3(-.69,1.02,3.55),54)
			await _approach(Vector3(0,0,3.20))
			_camera(Vector3(.43,1.6,4.59),Vector3(-.37,1.08,.65),48)
			await _approach(Vector3(0,0,STAND.z))
			_camera(Vector3(.34,1.23,-3.13),Vector3(-1.04,.91,-1.72),56)
			await _approach(Vector3(-.69,0,STAND.z),1.12)
			await _approach(STAND,1.03)
			await _turn(0,.52)
			await _beat("unstrap",.41)
			bag08.show()
			bag_start=g.hero.packs.anna.global_transform
			bag08.global_transform=bag_start
			g.hero.gear("none",false)
			await _beat("bag",1.34)
			bag08.position=BAG
			bag08.quaternion=Quaternion.IDENTITY
			g.ambience.fx("step",-20,.72)
			await _beat("release_bag",.36)
			await _beat("sit",1.17)
			_seat()
			g.ambience.change("train",8)
			moving=true
			g.ui.toast("20:30   ·   출발")
		"morning","passing":
			if which=="morning":await _pull(true)
			looking_out=true
			motion=1.38
			g.ambience.fx("train",-13)
			_camera(Vector3(-2.24,1.91,-2.48),Vector3(-7.45,.30,-2.96),51)
			await _beat("yard",2.47)
			# With the window closed, fade directly from the passing platform.
			if which=="morning":
				_window_camera()
				await _beat("cold",.66)
				await _pull(false)
		"bridge_time":
			_camera(Vector3(-.35,1.49,-2.99),Vector3(-1.38,1.09,-1.52),43)
			await _beat("sleep",1.85)
			await _track().tween_interval(.41).finished
			await g.scene_ui.dim(1,.71)
			yard.hide()
			for strip in _landscape:strip.show()
			motion=7
			_coach_light(false)
			g.intro_day=8
			await g.scene_ui.card(8,"아침   ·   창가 자리")
			_camera(Vector3(.12,1.39,-2.78),Vector3(-1.84,1.13,-2.03),44)
			g.ambience.fx("step",-16,.66)
			await g.scene_ui.dim(0,.61)
			await _beat("wake",1.08)
			g.ui.toast("오전   ·   상류 철교")
			await _beat("turn_bank",.69)
		"river":
			cross=preload("res://journey/day08_stop.gd").new()
			add_child(cross)
			cross.river(self)
			await _beat("crossing",7.13)
			cross.queue_free()
			for strip in _landscape:strip.show()
			_window_camera()
		"nap","sleep":
			_camera(Vector3(-.35,1.49,-2.99),Vector3(-1.38,1.09,-1.52),43)
			await _beat("sleep",1.62)
			pose="sleep"
			await g.scene_ui.dim(1,.56)
			pose=""
		"snack":
			_camera(Vector3(-.29,1.46,-2.76),Vector3(-1.34,1.04,-1.48),44)
			await _beat("snack",2.33 if "식량" in r.items else 1.38)
			crust.hide()
			if r.take("식량"):
				g.health.eat()
				g.ui.toast("남은 빵을 한입에 먹었다.")
			else:g.ui.toast("부스러기만 남았다.")
		"stop":
			if not rest:await g.scene_ui.dim(1,.32)
			_seat()
			g.ambience.change("station",8)
			_platform()
			g.sfx("train")
			g.ui.toast("정오   ·   작은 역")
			await g.scene_ui.dim(0,.43)
			await _beat("steam",.85)
		"runner":
			noon.run=true
			await _beat("runner",2.84)
			noon.waiting()
			g.ambience.fx("applause",-16)
		"release":
			if r.flags.wave:
				await _pull(true)
				g.ambience.fx("crowd",-5)
			else:g.ambience.fx("crowd",-19)
			_camera(Vector3(-1.06,1.48,-2.61),Vector3(-1.5,1.32,-1.53),45)
			g.ambience.fx("breath",-13)
			await _beat("relief",1.43)
			noon.leave=true
			g.ambience.change("train",8)
			_window_camera()
			await _beat("wave" if r.flags.wave else "look",3.41)
			if r.flags.wave:await _pull(false)
			noon.queue_free()
			for strip in _landscape:strip.show()
			moving=true
			motion=7
			tune_radio()
			_radio_music()
		"picture":
			await _beat("find_print",.54)
			g.sfx("paper")
			picture.position=BAG+Vector3(0,.25,-.14)
			picture.show()
			pose="read_print"
			await _track().tween_property(self,"read_weight",1.0,.7).set_trans(Tween.TRANS_SINE).finished
			_view_print()
			await _beat("read_print",.47)
		"photograph","sea":
			await _beat(which,1.52)
			glance=""
			await _track().tween_property(self,"read_weight",0.0,.59).finished
			picture.hide()
			await _beat("release_print",.54)
			_window_camera()
		"evening":
			g.ambience.quiet_music()
			await g.scene_ui.dim(1,.44)
			_night()
			_window_camera()
			g.ui.toast("밤   ·   내일이면 집이다.")
			await g.scene_ui.dim(0,.54)
			await _beat("lights",1.1)

