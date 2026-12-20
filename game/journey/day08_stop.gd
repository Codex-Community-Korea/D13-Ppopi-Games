extends "res://journey/crossing.gd"

# Keep the platform at rest through the message and the player's choice.
var run:=false
var leave:=false
var time:=0.0
var distance_time:=0.0
var on_bridge:=false
var runner_start:=Vector3.ZERO
var watch_time:=0.0

func begin(coach):
	_stage=coach
	_rng.seed=2411
	_world=Node3D.new()
	add_child(_world)
	for strip in coach._landscape:strip.hide()
	_halt()
	runner_start=_runner.position

func waiting():
	time=3.1
	run=true
	_runner.position=runner_start+Vector3(0,0,-7.63)
	_announcer(time,0)

func river(coach):
	on_bridge=true
	_stage=coach
	_rng.seed=2411
	_world=Node3D.new()
	add_child(_world)
	for strip in coach._landscape:strip.hide()
	_bridge()
	_camera=coach.g.cut_cam
	_camera.make_current()
	_river_frame(0)

func _river_frame(dt):
	_world.position.z=time*4.28
	var zoom:=smoothstep(0,1.76,time)
	_camera.position=Vector3(1.38+.49*zoom,2.045+.012*sin(time*11),.45)
	_camera.fov=51-14*zoom
	_camera.look_at(Vector3(9.1,-.06-1.2*(1-zoom),.4+.55*sin(.81*time)))
	_river.set_shader_parameter("current",time)
	for i in _actors.size():
		var a=_actors[i]
		var pace:=.86 if i%3!=2 else .92
		a.position.z+=pace*dt
		a.animate(dt,pace,"walk")
		a.torso.rotation.x-=.093
		a.head.rotation.x-=.09

func _process(dt:float):
	if on_bridge:
		time+=dt
		_river_frame(dt)
		return
	watch_time+=dt
	if not run:
		for i in _actors.size():
			var a=_actors[i]
			a.animate(dt,0,"idle")
			var listen:=smoothstep(.18*float(i%4),1+.18*float(i%4),watch_time)
			a.head.rotation.y+=.46*listen
			a.head.rotation.x+=.28*listen
			a.torso.rotation.y+=.12*listen
		return
	if leave:
		distance_time+=dt
		_world.position.z=.92*distance_time*distance_time
	if time<3.1 or leave:time+=dt
	_announcer(time,dt)
	_wave(time+distance_time,dt)
	if not leave:
		for a in _actors:a.head.rotation.y+=.17*sin(watch_time*1.34+a.position.z)

