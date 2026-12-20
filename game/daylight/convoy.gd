extends "res://opening/valley/region.gd"

## The road is part of the same hillside. Trucks pass behind the checkpoint, on its own grade.
const DESK := Vector3(1.56,.0,205.)
const LID_GRIP := Vector3(.21,0,-.36)
var vehicles: Array[Node3D] = []
var engines: Array[AudioStreamPlayer3D] = []
var officer
var civilian
var lid: Node3D
var seen := {}
var check_error := 0.
var noise: AudioStreamPlayer
var stopped := false

func mount(stage) -> void:
	_materials=stage._materials
	_rng.seed=441118
	_body=stage._body
	for i in 3:
		var id := "Transport%d" % i
		stage._start_layer(id)
		stage._truck(V)
		stage._end_layer()
		var van: Node3D = stage._layers[id]
		van.rotation.y=PI*.5-.17
		van.position=Vector3(-60.,.032,stage.ROAD_Z+.64)
		van.visible=false
		vehicles.append(van)
		var motor:=AudioStreamPlayer3D.new()
		van.add_child(motor)
		motor.stream=load("res://core/weather/truck.ogg")
		motor.unit_size=14.
		motor.max_distance=52.
		motor.max_db=-6.
		motor.volume_db=-4.
		motor.pitch_scale=1.06+i*.062
		engines.append(motor)
	_booth()
	_flush(self)
	officer=preload("res://art/sentry.gd").new()
	add_child(officer)
	officer.setup("soldier")
	officer.get_node("Torch").hide()
	officer.position=DESK+X*.698+Z*.079
	officer.rotation.y=PI*.5
	civilian=preload("res://art/actor.gd").new()
	add_child(civilian)
	civilian.setup("man")
	civilian.gear("none",false)
	civilian.position=DESK-X*2.78
	civilian.rotation.y=-PI*.5
	officer.animate(0.,0.,"idle")
	civilian.animate(0.,0.,"idle")
	noise=AudioStreamPlayer.new()
	noise.stream=load("res://core/weather/truck.ogg").duplicate()
	noise.stream.loop=true
	noise.pitch_scale=.89
	noise.volume_db=-40.
	add_child(noise)

func _booth() -> void:
	_local(DESK)
	_board(Y*.793,Vector3(.96,.086,.73),PINE)
	for side in [-1,1]:
		for d in [-1,1]:
			_board(Vector3(side*.361,.39,d*.287),Vector3(.084,.793,.081),TAR)
		_board(Vector3(side*.361,.236,0),Vector3(.065,.06,.605),WOOD)
	_box(Y*.924,Vector3(.566,.178,.383),Color("654432"))
	_box(Y*1.015,Vector3(.519,.011,.34),Color("292720"))
	for i in 3:
		_box(Vector3(-.15+i*.139,1.034,.014),Vector3(.128,.033,.24),CLOTH,false,Y*(i-.8)*.19)
	for x in [-.19,.19]:
		_box(Vector3(x,.928,-.194),Vector3(.041,.183,.017),TAR)
		_box(Vector3(x,.972,-.204),Vector3(.048,.058,.014),Color("b68d46"))
	for side in [-1,1]:
		var a: Vector3 = X*3.15*side+Z*.3
		var b: Vector3 = X*6.12*side+Z*.3
		_board(a+Y*.64,Vector3(.14,1.32,.14),TAR)
		_board(b+Y*.64,Vector3(.14,1.32,.14),TAR)
		for i in 11:
			var point:=a.lerp(b,i*.1)
			_board(point+Y*.96,Vector3(.3,.216,.092),CLOTH if i%2==0 else Color("783e2d"))
	_local()
	_start_layer("Case lid")
	_box(-Z*.19,Vector3(.576,.056,.399),Color("714631"))
	_box(-Z*.19-Y*.031,Vector3(.52,.019,.352),Color("a68051"))
	for x in [-.19,.19]:
		_box(Vector3(x,0,-.191),Vector3(.045,.068,.412),TAR)
	_end_layer()
	lid=_layers["Case lid"]
	lid.position=DESK+Vector3(0,1.085,.19)

func hear_from(z: float) -> void:
	if stopped: return
	if z>149. and not noise.playing: noise.play()
	noise.volume_db=lerpf(-47.,-9.,smoothstep(149.,189.,z))

func move_traffic(g, t: float, dt: float) -> void:
	for i in vehicles.size():
		var vehicle := vehicles[i]
		var x: float = (t-[3.7,7.28,12.6][i])*8.44
		vehicle.position.x=x
		vehicle.position.y=.046+.013*sin(12.*t+i)+.008*sin(5.*t)
		vehicle.visible=absf(x)<54.
		if absf(x)<39. and not engines[i].playing:
			engines[i].play()
		if absf(x)<1.: seen[i]=true
	noise.volume_db=lerpf(-10.,-31.,smoothstep(11.,17.,t))
	var last: Vector3=civilian.position
	var near:=smoothstep(1.36,4.34,t)
	civilian.position=DESK-X*lerpf(2.78,.702,near)
	var speed:=last.distance_to(civilian.position)/maxf(.001,dt)
	civilian.animate(dt,speed,"walk" if speed>.05 else "idle")
	officer.animate(dt,0.,"idle")
	var check:=smoothstep(5.,6.3,t)*(1.-smoothstep(10.22,11.44,t))
	var reach:=smoothstep(4.22,4.96,t)*(1.-smoothstep(11.5,12.33,t))
	var hold:=reach*(1.-smoothstep(6.31,6.92,t)+smoothstep(9.53,10.16,t))
	var bend:=smoothstep(6.2,7.25,t)*(1.-smoothstep(9.28,10.3,t))
	lid.rotation.x=check*1.64
	officer.torso.rotation.x-=.31*bend+.106*reach
	officer.head.rotation.x-=.22*reach
	civilian.head.rotation.x-=.23*reach
	if reach>0.:
		var handle:=lid.to_global(LID_GRIP)
		officer.upper[1].rotation.x=lerpf(.13,officer.upper[1].rotation.x,hold)
		var miss=g.director.contact(officer,1,handle,Vector3(-.5,-.86,0).normalized(),hold)
		if hold>.999: check_error=maxf(check_error,miss)
		g.director.contact(officer,0,DESK+Vector3(.106+.043*cos(5*t),1.071,.017),Vector3(-.72,-.69,0).normalized(),bend)
		g.director.contact(civilian,1,DESK+Vector3(-.257,.958,.115),Vector3(.63,-.77,0).normalized(),reach)

func finish() -> void:
	stopped=true
	noise.stop()
	for i in vehicles.size():
		engines[i].stop()
		vehicles[i].hide()
	civilian.position=DESK-X*.702
	officer.animate(0.,0.,"idle")
	civilian.animate(0.,0.,"idle")
	lid.rotation.x=0.
