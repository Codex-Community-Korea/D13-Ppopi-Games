extends Node3D
## The boys' three kicks at the station. The plot director owns the conversation.
signal finished(goals: int)

enum Turn { ARRIVE, AIM, STRIKE, FLY, SETTLE, COAT, COLLECT, PASS, LEAVE }

const KICK := Vector3(-4.62,.166,-10.10)
const NET_X := -9.96
const LINE_X := -9.41
const REST := Vector3(-3.67,.02,-9.81)
const GOAL_WIDTH := .39
const UP := Vector3.UP
const GOLD := Color("e7c797")
const FOG := Color("fbf0dd")
const INK := Color("11171b")

var _game
var _hero
var _boy
var _camera: Camera3D
var _old_camera: Camera3D
var _ball: Node3D
var _coat: Node3D
var _far_coat: Node3D
var _layer: CanvasLayer
var _strip: Control
var _voice: AudioStreamPlayer
var _font: Font
var _poses: Dictionary = {}
var _shows: Dictionary = {}
var _actor_state: Dictionary = {}
var _old_fov: float
var _round := 0
var _goals := 0
var _turn := Turn.ARRIVE
var _t := 0.0
var _elapsed := 0.0
var _aim := 0.0
var _keeper_offset := 0.0
var _keeper_lunge := 0.0
var _keeper_start := Vector3.ZERO
var _keeper_yaw := 0.0
var _rebound := Vector3.ZERO
var _meet := Vector3.ZERO
var _aim_at := Vector3.ZERO
var _flight_end := Vector3.ZERO
var _flight_time := 0.0
var _chase := 0.0
var _text := ""
var _running := false
var _left := false
var _right := false
var _hold := 0.0
var _goal := false
var _save := false
var _off := false
var _first_bounce := false
var _second_bounce := false
var _buffer := false
var _phase := 0.0

func begin(g) -> void:
	if _running:
		return
	_game=g
	_hero=g.hero
	_boy=g.npcs.boy
	_ball=g.stage.get_node("Rags")
	_coat=g.stage.get_node("GreenCoat")
	_far_coat=g.stage.get_node("BrownCoat")
	_camera=g.cut_cam
	_old_camera=get_viewport().get_camera_3d()
	_old_fov=_camera.fov
	_font=g.ui.sans
	if g.stage._kick and g.stage._kick.is_valid():
		g.stage._kick.kill()
		_ball.position=g.stage.points.ball+UP*.145
	for item in [_hero,_boy,_ball,_coat,_camera,_far_coat]:
		_poses[item]=item.transform
		_shows[item]=item.visible
	for actor in [_hero,_boy]:
		_actor_state[actor]={}
		for key in ["clock","step","blend","duck","fast","arm_weight","previous"]:
			_actor_state[actor][key]=actor.get(key)
		for node in actor.find_children("*","Node3D",true,false):
			_poses[node]=node.transform
			_shows[node]=node.visible
	for ui in [g.ui,g.scene_ui]:
		_shows[ui]=ui.visible
		ui.visible=false
	_hero.visible=true
	_boy.visible=true
	_ball.visible=true
	_camera.make_current()
	_hero.gear("none",false)
	var bag = _hero.make_bag("anna")
	add_child(bag)
	bag.position=Vector3(-4.15,.216,-8.87)
	bag.rotation=Vector3(-.2,.52,-.14)
	_create_audio()
	_layer=CanvasLayer.new()
	_layer.layer=9
	add_child(_layer)
	_strip=Control.new()
	_strip.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_strip)
	_strip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_strip.draw.connect(_draw_overlay)
	_running=true
	_change(Turn.ARRIVE)
	_hero.global_position=REST
	_hero.global_rotation=Vector3(0,PI*.5,0)
	_boy.global_position=Vector3(LINE_X,.02,_middle())
	_boy.global_rotation=Vector3(0,-PI*.5,0)
	_ball.position=KICK
	_move_camera()
	set_process_input(true)
	set_process(true)

func _restore() -> void:
	if not _running:
		return
	_running=false
	set_process_input(false)
	set_process(false)
	for node in _poses:
		if is_instance_valid(node):
			node.transform=_poses[node]
	for actor in _actor_state:
		if is_instance_valid(actor):
			for key in _actor_state[actor]:
				actor.set(key,_actor_state[actor][key])
	for node in _shows:
		if is_instance_valid(node):
			node.visible=_shows[node]
	if is_instance_valid(_camera):
		_camera.fov=_old_fov
	if is_instance_valid(_old_camera) and _old_camera.is_inside_tree():
		_old_camera.make_current()
	if is_instance_valid(_layer):
		_layer.visible=false
	if is_instance_valid(_voice):
		_voice.stop()
		_voice.stream=null

func _finish() -> void:
	if not _running:
		return
	_restore()
	queue_free()
	finished.emit(_goals)

func _exit_tree() -> void:
	_restore()

func _notification(what:int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		_left=false
		_right=false
		_hold=0.0

func _input(event:InputEvent) -> void:
	if not _running:
		return
	var shoot:=false
	if event is InputEventKey:
		var key=event.physical_keycode if event.physical_keycode!=0 else event.keycode
		if key not in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D,KEY_E,KEY_ENTER,KEY_SPACE,KEY_ESCAPE]:
			return
		get_viewport().set_input_as_handled()
		if event.echo: return
		if key==KEY_ESCAPE and event.pressed:
			_finish()
			return
		if key in [KEY_LEFT,KEY_A]:
			_left=event.pressed
			if _left: _steer(-.087)
		if key in [KEY_RIGHT,KEY_D]:
			_right=event.pressed
			if _right: _steer(.087)
		shoot=event.pressed and key in [KEY_SPACE,KEY_E,KEY_ENTER]
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		shoot=event.pressed
	if shoot:
		if _turn==Turn.AIM:
			_strike()
		elif _turn==Turn.ARRIVE and _t>.35:
			_buffer=true

func _middle() -> float:
	return (_coat.position.z+_far_coat.position.z)*.5

func _steer(d:float) -> void:
	if _turn in [Turn.AIM,Turn.ARRIVE]:
		_aim=clampf(_aim+d,-1.99,1.99)

func _change(turn:int) -> void:
	_turn=turn
	_t=0.0

func _process(dt:float) -> void:
	if not _running:
		return
	dt=minf(dt,.067)
	_t+=dt
	_elapsed+=dt
	var dz:=int(_right)-int(_left)
	_hold=minf(.42,_hold+dt) if dz!=0 else 0.0
	_steer(float(dz)*(1.17+1.86*_hold)*dt)
	var old:Vector3=_boy.global_position
	match _turn:
		Turn.ARRIVE,Turn.AIM:
			_ready_ball(dt)
		Turn.STRIKE:
			_wind_up()
		Turn.FLY:
			_flight()
		Turn.SETTLE:
			_settle()
		Turn.COAT:
			_shorten()
		Turn.COLLECT:
			_collect()
		Turn.PASS:
			_pass_back()
		Turn.LEAVE:
			if _t>=1.34:
				_finish()
				return
	_animate(dt,old)
	_move_camera()
	_strip.queue_redraw()

func _ready_ball(dt:float) -> void:
	_phase+=dt*[1.4,1.68,1.94][_round]
	var reach:=.76-.092*_round
	var target:=_middle()+reach*sin(_phase)
	_boy.global_position.z=move_toward(_boy.global_position.z,target,1.36*dt)
	_boy.global_rotation.y=lerp_angle(_boy.global_rotation.y,-PI*.5,1.0-exp(-10*dt))
	_hero.global_rotation.y=lerp_angle(_hero.global_rotation.y,PI*.5+_aim*.084,1.0-exp(-9*dt))
	if _turn==Turn.ARRIVE and _t>1.82:
		_change(Turn.AIM)
		if _buffer:
			_buffer=false
			_strike()

func _strike() -> void:
	# A positive aim points right in the view down the -X axis.
	_aim_at=Vector3(NET_X,KICK.y,_middle()-_aim)
	_keeper_offset=_boy.global_position.z
	_keeper_start=_boy.global_position
	var ratio:float=(KICK.x-LINE_X)/(KICK.x-NET_X)
	var cross_z:float=lerpf(KICK.z,_aim_at.z,ratio)
	var reach:=.21+_round*.067
	_keeper_lunge=clampf(cross_z-_keeper_offset,-reach,reach)
	_save=absf(cross_z-_keeper_lunge-_keeper_offset)<.397
	_off=_aim_at.z>_coat.position.z-GOAL_WIDTH or _aim_at.z<_far_coat.position.z+GOAL_WIDTH
	_goal=not _off and not _save
	_flight_end=KICK.lerp(_aim_at,ratio) if _save else _aim_at
	_flight_time=.767 if _save else .854
	_first_bounce=false
	_second_bounce=false
	_text=""
	_change(Turn.STRIKE)

func _wind_up() -> void:
	var s:=smoothstep(.06,.79,_t)
	_hero.global_position=REST.lerp(Vector3(-4.197,.02,-9.962),s)
	if _t>=.8:
		_play(.91,-2.3)
		_change(Turn.FLY)

func _fly_to(pos:Vector3) -> void:
	var d := pos-_ball.position
	var axis:=UP.cross(Vector3(d.x,0,d.z))
	if axis.length_squared()>.0000001:
		_ball.rotate(axis.normalized(),axis.length()/.145)
	_ball.position=pos

func _flight() -> void:
	var f:=minf(1,_t/_flight_time)
	# The soft ball loses more than half its vertical speed at each impact.
	var since:=_t
	var velocity:=2.43
	for i in 3:
		var arc:=2.0*velocity/9.81
		if since<=arc: break
		since-=arc
		velocity*=.445
		if i==0 and not _first_bounce:
			_first_bounce=true
			_play(1.18,-8.0)
		if i==1 and not _second_bounce:
			_second_bounce=true
			_play(1.29,-15.0)
	var height:=maxf(0,velocity*since-4.905*since*since)
	_fly_to(KICK.lerp(_flight_end,f)+UP*height)
	_boy.global_position.z=_keeper_offset+_keeper_lunge*smoothstep(.12,.71,_t)
	if f>=1.0:
		if _save:
			_rebound=_flight_end+Vector3(1.34,0,.33*signf(_keeper_lunge))
			_play(.82,-5.5)
			_text="막았다!"
		elif _off:
			_rebound=_flight_end+Vector3(-1.27,0,-signf(_aim)*.47)
			_text="아, 조금만 더 안쪽으로."
		else:
			_rebound=_flight_end+Vector3(-1.67,0,-_aim*.16)
			_goals+=1
			_text="들어갔다!"
		_keeper_start=_boy.global_position
		_change(Turn.SETTLE)

func _settle() -> void:
	var s:=clampf(_t/1.28,0,1)
	_fly_to(_flight_end.lerp(_rebound,1-pow(1-s,3)))
	_hero.global_position=Vector3(-4.197,.02,-9.962).lerp(REST,smoothstep(.5,1.52,_t))
	if _t>1.72:
		_text=""
		_keeper_yaw=_boy.global_rotation.y
		if _round==0:
			_change(Turn.COAT)
		else:
			_start_retrieval()

func _shorten() -> void:
	# The keeper sneaks a jacket a little closer with the inside of his shoe.
	var start:Vector3=_poses[_coat].origin
	var foot:=Vector3(NET_X+.13,.02,start.z-.38)
	_boy.global_position=_keeper_start.lerp(foot,smoothstep(0,1.02,_t))
	_boy.global_rotation.y=lerp_angle(_keeper_yaw,PI*.72,smoothstep(0,.42,_t))
	var drag:=smoothstep(1.17,1.77,_t)
	_coat.position=start+Vector3(.08,0,-.43)*drag
	_coat.rotation.y=-.27*drag
	_boy.global_position.z-=.4*drag
	if _t>2.15:
		_start_retrieval()

func _start_retrieval() -> void:
	_keeper_start=_boy.global_position
	_keeper_yaw=_boy.global_rotation.y
	_meet=Vector3(_rebound.x-.37,.02,_rebound.z+.14)
	_chase=clampf(_keeper_start.distance_to(_meet)*.49,.87,2.35)
	_change(Turn.COLLECT)

func _collect() -> void:
	var d:=_meet-_keeper_start
	_boy.global_position=_keeper_start.lerp(_meet,smoothstep(0,_chase,_t))
	var turn:=lerp_angle(_keeper_yaw,atan2(-d.x,-d.z),smoothstep(0,.34,_t))
	var pass_yaw:=atan2(_meet.x-KICK.x,_meet.z-KICK.z)
	_boy.global_rotation.y=lerp_angle(turn,pass_yaw,smoothstep(_chase*.75,_chase+.31,_t))
	if _t>_chase+.79:
		_play(1.25,-5.4)
		_keeper_yaw=_boy.global_rotation.y
		_change(Turn.PASS)

func _pass_back() -> void:
	var u:=minf(_t/2.11,1)
	var home:=Vector3(LINE_X,.02,_middle())
	var progress:=smoothstep(.51,2.26,_t)
	_boy.global_position=_meet.lerp(home,progress)
	_boy.global_rotation.y=lerp_angle(_keeper_yaw,-PI*.5,progress)
	_fly_to(_rebound.lerp(KICK,1-pow(1-u,1.63)))
	if _t>=2.52:
		_round+=1
		if _round>=3:
			_change(Turn.LEAVE)
		else:
			_aim=0
			_change(Turn.AIM)


func _swing(actor, t:float) -> void:
	var wind:=smoothstep(-.5,-.2,t)-smoothstep(-.2,.025,t)
	var kick:=smoothstep(-.21,.055,t)-smoothstep(.093,.46,t)
	actor.hip[1].rotation.x+=-.48*wind+.956*kick
	actor.leg[1].rotation.x-=.99*wind+.19*kick
	actor.boot[1].rotation.x-=.22*kick
	actor.hip[1].rotation.z+=.095*kick
	actor.torso.rotation.x+=.098*wind-.177*kick
	actor.torso.rotation.y+=.21*wind-.23*kick
	actor.upper[0].rotation.x+=.83*wind-.46*kick
	actor.upper[0].rotation.z-=.48*(wind+kick)
	actor.upper[1].rotation.x+=.38*kick-.59*wind
	actor.upper[1].rotation.z+=.27*(wind+kick)

func _animate(dt:float,old:Vector3) -> void:
	var speed:=0.0
	if _turn==Turn.STRIKE: speed=1.25*(1-smoothstep(.17,.61,_t))
	if _turn==Turn.SETTLE and _t>.45 and _t<1.54: speed=.64
	_hero.animate(dt,speed,"idle")
	if _turn==Turn.STRIKE or _turn==Turn.FLY:
		_swing(_hero,_t-.8 if _turn==Turn.STRIKE else _t)
	_hero.head.rotation.x-=.132
	if _turn==Turn.AIM or _turn==Turn.ARRIVE:
		_hero.head.rotation.y+=_aim*.057
	var boy_motion:Vector3=_boy.global_position-old
	var boy_speed:=boy_motion.length()/maxf(dt,.003)
	_boy.animate(dt,minf(boy_speed,3.4),"idle")
	if _turn in [Turn.ARRIVE,Turn.AIM,Turn.STRIKE,Turn.FLY]:
		_boy.torso.rotation.x-=.224
		_boy.head.rotation.x+=.164
		_boy.pelvis.position.y-=.045
		_boy.torso.rotation.z+=clampf(-boy_motion.z*7,-.23,.23)
		for i in 2:
			_boy.upper[i].rotation.z+=(i*2-1)*.77
			_boy.hip[i].rotation.z+=(i*2-1)*.18
			_boy.hip[i].rotation.x+=.23
			_boy.leg[i].rotation.x-=.37
	if _turn==Turn.SETTLE:
		if _save:
			_boy.upper[1].rotation.x+=1.93*sin(minf(_t,1.48)/1.48*PI)
		elif _goal:
			_hero.head.rotation.x+=.14
			_hero.upper[1].rotation.x+=1.17*sin(minf(_t,1.4)/1.4*PI)
			_hero.lower[1].rotation.x+=1.15*sin(minf(_t,1.4)/1.4*PI)
	if _turn==Turn.COAT:
		var drag:=smoothstep(.97,1.22,_t)-smoothstep(1.7,2.09,_t)
		_boy.torso.rotation.x-=.37*drag
		_boy.head.rotation.x-=.18*drag
		_boy.hip[0].rotation.z-=.54*drag
		_boy.upper[1].rotation.z+=.38*drag
	if _turn==Turn.COLLECT or _turn==Turn.PASS:
		_swing(_boy,_t-_chase-.79 if _turn==Turn.COLLECT else _t)

func _move_camera() -> void:
	var passage:=0.0
	match _turn:
		Turn.FLY: passage=.28*smoothstep(0,.854,_t)
		Turn.SETTLE: passage=lerpf(.28,1.0,smoothstep(0,1.46,_t))
		Turn.COAT: passage=1.0
		Turn.COLLECT: passage=1-.56*smoothstep(0,_chase+.79,_t)
		Turn.PASS: passage=.44*(1-smoothstep(0,1.72,_t))
	var enter:=1.0-smoothstep(0,1.82,_elapsed)
	var breathe:=.016*sin(_elapsed*1.67)
	var p:=Vector3(-1.07,1.505+breathe,-10.88)
	var target:=Vector3(-7.59,.593,-10.18)
	p=p.lerp(Vector3(-5.62,1.133,-11.91),passage)
	target=target.lerp(Vector3(-10.071,.663,-10.025),passage)
	p+=Vector3(-.4,.63,-.917)*enter
	_camera.position=p
	_camera.fov=50.0+enter*4.0-passage*5.0
	_camera.look_at(target)

func _create_audio() -> void:
	_voice=AudioStreamPlayer.new()
	add_child(_voice)
	var clip:=AudioStreamWAV.new()
	clip.mix_rate=22050
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	var data:=PackedByteArray()
	data.resize(5880*2)
	var rng:=RandomNumberGenerator.new()
	rng.seed=7005
	var grain:=0.0
	for i in 5880:
		var time:=i/22050.0
		grain=grain*.48+rng.randf_range(-.48,.48)
		var drum:=sin(TAU*(72.0*time+.77*(1.0-exp(-time*86.0))))
		var pulse:=.62*drum*exp(-time*28.0)+grain*.41*exp(-time*56)
		data.encode_s16(2*i,int(pulse*30750))
	clip.data=data
	_voice.stream=clip

func _play(pitch:float,volume:float) -> void:
	_voice.pitch_scale=pitch
	_voice.volume_db=volume
	_voice.play()

func _line(words:String,center:Vector2,font_size:int,tint:Color) -> void:
	var size:=_font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size)
	var p:=center+Vector2(-size.x*.5,font_size*.35)
	_strip.draw_string_outline(_font,p,words,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,4,Color(INK,.86))
	_strip.draw_string(_font,p,words,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,tint)

func _draw_overlay() -> void:
	if not _running or not is_instance_valid(_camera):
		return
	var screen:=_strip.size
	var scale_ui:=clampf(screen.y/720.0,.85,1.55)
	var m:=screen*.5
	var fade:=smoothstep(0,.44,_elapsed)
	_strip.draw_rect(Rect2(0,0,screen.x,screen.y*.046),Color(INK,.92*fade))
	_strip.draw_rect(Rect2(0,screen.y*.925,screen.x,screen.y*.075),Color(INK,.92*fade))
	var hint:="Esc   그만하기"
	if _turn in [Turn.AIM,Turn.ARRIVE]:
		var a:=KICK
		var b:=Vector3(NET_X,KICK.y,_middle()-_aim)
		# A chalk line in perspective, with no points or game clock.
		for i in 9:
			var s:float=.135+.093*i
			var at:=a.lerp(b,s)
			at.y=.066
			var direction:Vector3=(b-a).normalized()
			var p0:=_camera.unproject_position(at)
			var p1:=_camera.unproject_position(at+direction*.19)
			_strip.draw_line(p0,p1,Color(INK,.51*fade),4*scale_ui,true)
			_strip.draw_line(p0,p1,Color(FOG,.85*fade),2*scale_ui,true)
		var target:=_camera.unproject_position(b)
		_strip.draw_arc(target,8.5*scale_ui,0,TAU,28,Color(INK,.52*fade),4.0*scale_ui,true)
		_strip.draw_arc(target,8.5*scale_ui,0,TAU,28,Color(GOLD,fade),2.0*scale_ui,true)
		hint="A · D   방향       Space   공 차기       Esc   그만하기"
		if _turn==Turn.ARRIVE:
			_line("외투 사이로 차면 돼!",Vector2(m.x,screen.y*.16),roundi(23*scale_ui),Color(FOG,fade))
	if _text!="":
		_line(_text,Vector2(m.x,screen.y*.145),roundi(24*scale_ui),Color(FOG,fade))
	_line(hint,Vector2(m.x,screen.y*.96),roundi(17*scale_ui),Color(GOLD,fade))

