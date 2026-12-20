extends Node3D

## A single temporary director for the fresh day-one checkpoint. It borrows the
## game's camera and actors and returns them to their original marks on all exits.
const CITY = 9.86
const TRAIN = 14.6
const CAR = 20.7
const ROAD = 26.3
const LENGTH = 35.36
const HOLD = .7
const REMEMBER = Vector3(360,0,0)
const TITLE = preload("res://day01/titles.gd")
const STAGES = [
	preload("res://day01/worktable.gd"),
	preload("res://day01/district.gd"),
	preload("res://day01/viaduct.gd"),
	preload("res://day01/compartment.gd")
]
const TRACKS = [
	["air/city.ogg", .01, 11.7, -12., .7, 2.1],
	["audio/paper.wav", 3.38, .87, -13., .02, .12],
	["core/weather/siren.ogg", 6.42, 8.27, -5.7, 1., 1.8],
	["core/weather/guns.ogg", 10.67, 5.21, -9., .01, 1.23],
	["air/rail.ogg", 13.17, 14.31, -3., 1.3, 1.67],
	["audio/train.wav", 14.93, 4.59, -7.3, .05, 1.15],
	["core/weather/creak.ogg", 21.52, 1.46, -14., .01, .29],
	["air/wind.ogg", 25.78, 8.86, -13., .84, 1.86]
]
var host
var sets := []
var actors := []
var origins := []
var lens
var sunlight := true
var weather := []
var current := -1
var time := 0.
var skip := 0.
var space_held := false
var paused := false
var leaving := false
var titles
var film_color: ColorRect
var sound := []
var step_at := [0.,.31]
const BRIDGE_SCORE_DB = -16. # Same destination as campaign.weather("trail", 0).
var score_db := BRIDGE_SCORE_DB

static func run(game):
	var film = new()
	film.name="DayOneOpening"
	game.add_child(film)
	await film._play(game)
	film.queue_free()

func _play(game):
	host=game
	host.set_mode("film")
	host.director.film="opening"
	host.director.clock=0.
	actors=[host.hero,host.anna]
	actors.append_array(host.cast.refugee)
	for actor in actors:origins.append(actor.global_transform)
	lens=[host.cut_cam.environment,host.cut_cam.far,host.cut_cam.near,host.cut_cam.fov,host.cut_cam.global_transform]
	sunlight=host.sun.visible
	host.sun.hide()
	host.sky_audio.set_process(false)
	for src in host.sky_audio.get_children():
		if src is AudioStreamPlayer and not src.stream_paused:
			weather.append(src)
			src.stream_paused=true
	# A quick Enter may catch the shore music midway through its initial fade.
	if is_instance_valid(host.ambience.music):score_db=host.ambience.music.volume_db
	var layer=CanvasLayer.new()
	layer.layer=2
	add_child(layer)
	film_color=ColorRect.new()
	layer.add_child(film_color)
	film_color.mouse_filter=Control.MOUSE_FILTER_IGNORE
	film_color.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	film_color.material=ShaderMaterial.new()
	film_color.material.shader=preload("res://day01/film.gdshader")
	titles=TITLE.new()
	layer.add_child(titles)
	titles.setup(host.note)
	for script in STAGES:
		var stage=script.new()
		stage.position=REMEMBER
		add_child(stage)
		stage.hide()
		stage.build(host.note)
		sets.append(stage)
	# Warm the actual shots under the existing opaque loading layer. No title,
	# music, footsteps or story time advances before the first visible frame.
	if DisplayServer.get_name()!="headless":
		for index in [1,2,3]:
			_show_shot(index)
			if index==3:sets[index].frame(0.,host,0.)
			else:sets[index].frame(0.,host)
			_finish_frame()
			await get_tree().process_frame
		for j in [0,1]:
			actors[j].global_transform=origins[j]
			actors[j].animate(0.,0.,"idle")
	_prepare_audio()
	_show_shot(0)
	_render(0.)
	host.scene_ui.dim(0,.83)
	while time<LENGTH:
		await get_tree().process_frame
		var dt=minf(get_process_delta_time(),.10)
		skip=minf(HOLD,skip+dt) if space_held else 0.
		if skip>=HOLD:
			leaving=true
			# A short cut to black conceals the reset even during the train close-up.
			for src in sound:
				if is_instance_valid(src) and src.playing:create_tween().tween_property(src,"volume_db",-65.,.16)
			await host.scene_ui.dim(1.,.2)
			break
		if not paused:
			time=minf(time+dt,LENGTH)
			host.director.clock=time
			_render(dt)
		titles.sync(time,LENGTH-time,skip/HOLD,paused)
	leaving=true
	_restore()
	if skip>=HOLD:await host.scene_ui.dim(0.,.38)
	host.director.film=""
	host.director.clock=0.
	host.set_mode("acting")

func _input(e):
	if leaving or not host or not (e is InputEventKey) or e.echo:return
	var key=e.keycode if e.keycode else e.physical_keycode
	if key==KEY_SPACE:
		space_held=e.pressed
		if e.pressed:titles.prompt=time+2.1
		if not space_held:skip=0.
		get_viewport().set_input_as_handled()
	elif key==KEY_ESCAPE and e.pressed:
		_set_paused(not paused)
		get_viewport().set_input_as_handled()

func _notification(what):
	if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and host and not leaving:
		space_held=false
		skip=0.
		_set_paused(true)

func _set_paused(value):
	paused=value
	for src in sound:
		if is_instance_valid(src) and src.playing:src.stream_paused=value
	if is_instance_valid(host.ambience.music):host.ambience.music.stream_paused=value
	for src in weather:
		if current==4 and is_instance_valid(src):src.stream_paused=value

func _prepare_audio():
	for track in TRACKS:
		var src=AudioStreamPlayer.new()
		add_child(src)
		var path="res://"+track[0]
		if ResourceLoader.exists(path):src.stream=load(path)
		sound.append(src)

func _sound(dt):
	for i in TRACKS.size():
		var cue=TRACKS[i]
		var t=time-cue[1]
		var src=sound[i]
		if not src.stream:continue
		if t>=0 and t<dt+.00001 and not src.playing:src.play()
		if not src.playing:continue
		if t>cue[2]:
			src.stop()
			continue
		var volume=smoothstep(0.,cue[4],t)*smoothstep(0.,cue[5],cue[2]-t)
		if i==4:volume*=1.-.56*smoothstep(CAR-.3,CAR+.38,time)
		src.volume_db=cue[3]+linear_to_db(maxf(.0001,volume))
	if is_instance_valid(host.ambience.music):
		var mix_weight=smoothstep(0.,1.1,time)*smoothstep(0.,1.5,LENGTH-time)
		var duck=smoothstep(5.,9.,time)*(1.-smoothstep(17.8,21.4,time))
		var base=lerpf(score_db,BRIDGE_SCORE_DB,smoothstep(0.,1.,time))
		host.ambience.music.volume_db=lerpf(base,-14.-6.*duck,mix_weight)

func _show_shot(index):
	if current==index:return
	if current>=0 and current<sets.size():sets[current].hide()
	current=index
	if index==sets.size():
		_return_to_road()
		return
	var stage=sets[index]
	stage.show()
	host.cut_cam.environment=stage.atmosphere
	host.cut_cam.far=235.
	if index==3:stage.sit(host)

func _render(dt):
	_sound(dt)
	if time<CITY:
		sets[0].frame(time,host)
	elif time<TRAIN:
		_show_shot(1)
		sets[1].frame(time-CITY,host)
	elif time<CAR:
		_show_shot(2)
		sets[2].frame(time-TRAIN,host)
	elif time<ROAD:
		_show_shot(3)
		sets[3].frame(time-CAR,host,dt)
	else:
		_show_shot(4)
		_road(time-ROAD,dt)
	_finish_frame()

func _finish_frame():
	# Keep the original horizontal composition at 4:3 or 16:10. Blend this
	# compensation out before the normal play camera is made current.
	var size=get_viewport().get_visible_rect().size
	var factor=clampf((16./9.)*size.y/maxf(size.x,1.),1.,4.)
	var mix_weight=1.-smoothstep(ROAD+5.85,ROAD+8.83,time)
	if factor>1.0001:
		var vfov=host.cut_cam.fov
		var wider=rad_to_deg(2.*atan(factor*tan(deg_to_rad(vfov)*.5)))
		host.cut_cam.fov=lerpf(vfov,wider,mix_weight)
	var tone=film_color.material
	tone.set_shader_parameter("amount",mix_weight)
	tone.set_shader_parameter("sun",[.38,.02,.59,.39,.18][current])
	tone.set_shader_parameter("halation",[.25,1.,.85,.57,.43][current])
	tone.set_shader_parameter("exposure",[.967,1.02,.97,1.,1.][current])

func _return_to_road():
	host.sun.visible=sunlight
	host.cut_cam.environment=lens[0]
	host.cut_cam.far=lens[1]
	for src in weather:
		if is_instance_valid(src):src.stream_paused=false
	host.hero.gear("emil",false)
	host.anna.gear("anna",true)
	for i in actors.size():
		actors[i].global_transform=origins[i]
		actors[i].animate(0.,0.,"idle")

func _road(t,dt):
	# The player body stays pinned at the checkpoint. The visible actors walk
	# into their existing positions, leaving the real queue's clock untouched.
	for i in actors.size():
		var actor=actors[i]
		var duration=7.43-.12*i
		var dist=[4.38,4.74,3.45,4.1,3.51,2.98,1.86,1.06][i]
		var a=clampf(t/duration,0.,1.)
		var remaining=dist*(1.-a)*(1.-a*a)
		var pace=dist*(1.+2.*a-3.*a*a)/duration
		actor.global_position=origins[i].origin+Vector3.BACK*remaining
		actor.animate(dt,pace,"walk" if pace>.12 else "idle")
		if i<2 and pace>.28 and t>=step_at[i]:
			host.ambience.fx("step",-18. if i==0 else -23.,.94 if i==0 else 1.05)
			step_at[i]+=.664/maxf(.48,pace)
		if i==1:
			var check=smoothstep(3.83,5.06,t)*(1.-smoothstep(5.7,7.31,t))
			actor.head.rotation.y-=.87*check
			actor.torso.rotation.y-=.25*check
		elif i>=2:
			actor.head.rotation.y+=.22*sin(i*1.93+t*.98)
	var shoulder = host.player.camera
	var center = host.hero.global_position
	if t<2.65:
		var glide=t/2.65
		var eye=center+Vector3(2.85-.17*glide,1.07+.29*glide,-3.92+1.81*glide)
		var focus=center+Vector3(-.23,.921-.041*glide,-1.49)
		host.view(eye,focus,40.+5.6*glide)
	else:
		var a=.53*smoothstep(2.65,8.86,t)+.47*clampf((t-2.65)/6.21,0.,1.)
		var eye=center+Vector3(-1.41+1.71*a,5.13-3.1*a,6.14-2.14*a)
		host.view(eye,center+Vector3(.12,.83+.4*a,-6.1+2.1*a),53.+4.*a)
		var handoff=smoothstep(5.85,8.84,t)
		host.cut_cam.global_transform=host.cut_cam.global_transform.interpolate_with(shoulder.global_transform,handoff)
		host.cut_cam.fov=lerpf(host.cut_cam.fov,shoulder.fov,handoff)

func _restore():
	_set_paused(false)
	for src in sound:src.stop()
	titles.hide()
	film_color.hide()
	for stage in sets:stage.hide()
	_return_to_road()
	host.sky_audio.set_process(true)
	for id in host.faces:host.cast.last[id]=host.faces[id].position
	host.cut_cam.near=lens[2]
	host.cut_cam.fov=lens[3]
	host.cut_cam.global_transform=lens[4]
	host.follow_cam()
	if is_instance_valid(host.ambience.music):host.ambience.music.volume_db=BRIDGE_SCORE_DB
