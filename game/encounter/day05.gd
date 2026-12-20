extends "res://encounter/field.gd"

var _post: Node3D
var _warned=false
var _divert:=0.
var _sweep=0.
var _focus=0

# The two sentry models already carry a torch, lens, beam and mist.
func _create_lamp() -> void:
	if not _watch.has_method("light_road"):super._create_lamp()

func _illuminate() -> void:
	if _watch.has_method("light_road"):
		_watch.light_road(threat if _focus & 1 else 0.,minf(_divert,1.))
	else:
		super._illuminate()
	if is_instance_valid(_post) and _post.has_method("light_road"):
		_post.light_road(threat if _focus & 2 else 0.,minf(_divert,1.))

func set_post(second):
	_post=second
	_watch.rotation.y=_yaw(Vector3(.68,0,1))
	_post.rotation.y=PI*.5+.2

func shove():
	# The sentries stay at the motor road. No close combat here.
	pass

func mount_leaf():
	# Align both faces to the November 18 latch and add its spring tongue.
	for child in _gate._leaf.get_children():
		var p=child.position
		if (absf(p.x-1.70)<.002 or absf(p.x-1.696)<.002 or absf(p.x-1.77)<.002) and p.y<1.4 and p.y>1.:
			child.position+=Vector3(-.10,-.22,0)
	_gate._block(_gate._leaf,Vector3(1.831,1.401,.082),Vector3(.028,.165,.086),"68492e")
	_gate._block(_gate._leaf,Vector3(1.831,1.45,.156),Vector3(.037,.022,.083),"987447")
	# The common threshold has a closed stop. Keep the open boards solid too.
	var leaf_body=AnimatableBody3D.new()
	leaf_body.sync_to_physics=false
	leaf_body.collision_layer=1
	leaf_body.collision_mask=0
	var block=CollisionShape3D.new()
	block.shape=BoxShape3D.new()
	block.shape.size=Vector3(1.92,2.46,.113)
	block.position=Vector3(.96,1.25,0)
	leaf_body.add_child(block)
	_gate._leaf.add_child(leaf_body)

# A pre-change save can request a wedged or ringing door before the
# director has populated the street. This evening it is already held open.
func restore_door(_mode: String, _pack_left: bool = true) -> void:
	pass

func welcome():
	mount_leaf()
	_gate.push("quiet")
	_gate.tick(9.)
	_gate._bell.rotation.z=0.
	_gate._hammer.rotation.z=0.

func _threshold_tick(_dt: float) -> void:
	pass

func _guard_tick(dt: float, crouched: bool, running: bool) -> void:
	_road_tick(dt,crouched,running)

# Same sightlines and sound diversion as November 18, with existing actors.
func _listen(pos: Vector3, radius: float) -> void:
	if not is_instance_valid(_watch) or _state in [Watch.CAUGHT,Watch.GRIP,Watch.STAGGER,Watch.CHASE]:
		return
	if is_instance_valid(_post):
		# Both soldiers have orders to stay on the road. Only a nearby impact
		# distracts them, and a challenge cannot be cancelled by another throw.
		if not _warned and _divert <= 0.0 and absf(pos.z-_patrol[0].z)<7.5:
			if minf(_watch.global_position.distance_to(pos),_post.global_position.distance_to(pos)) <= radius:
				_investigate_at = _flat(pos)
				# Both sentries turn towards the sound without leaving their posts.
				_divert = 12.5
				_change(Watch.LISTEN)
		return

func _road_sees(soldier: Node3D, p: Vector3, crouched: bool, running: bool) -> bool:
	var a := soldier.global_position
	var dir := p-a
	var d := dir.length()
	var distracted := _divert > 0.0
	var reach := 8.8 if crouched else 11.0
	if distracted:
		reach = 2.35 if crouched else (7.2 if running else 5.3)
	if d > reach:
		return false
	var facing := Vector3.FORWARD.rotated(Vector3.UP,soldier.rotation.y)
	var nearby := 1.22 if not running else 3.1
	if distracted and not crouched and _flat(_hero.velocity).length()>1.2:
		nearby = 5.15
	var cone := 0.86 if distracted else (0.69 if running else 0.79)
	if d > nearby and dir.normalized().dot(facing)<cone:
		return false
	return not _blocked(a+Vector3.UP*1.52,p+Vector3.UP*(0.79 if crouched else 1.35))

func _scan_lane(dt: float) -> void:
	var arc:=2.38 + sin(_sweep*.61)*.53
	_watch.rotation.y=rotate_toward(_watch.rotation.y,-arc,dt*1.45)

func _road_tick(dt: float, crouched: bool, running: bool) -> void:
	if _state == Watch.CAUGHT:
		return
	var p := _flat(_hero.global_position)
	var center := (_patrol[0]+_patrol[1])*0.5
	var dz := p.z-center.z
	_sweep += dt
	_divert = maxf(0.0,_divert-dt)
	if _divert == 0.0 and investigating:
		_change(Watch.PATROL)
	# Geometry occludes the sight cones. The alley, the observation point and
	# the bakery remain entirely outside the restricted stretch of road.
	_focus = 0
	if dz > -7.0 and dz < 9.0 and p.x > center.x-17.1:
		if _road_sees(_watch,p,crouched,running):
			_focus |= 1
		if _road_sees(_post,p,crouched,running):
			_focus |= 2
	if _focus != 0:
		var rate := 0.43 if crouched else (1.04 if running else 0.68)
		if _focus == 3:
			rate *= 1.15
		threat = minf(1.0,threat+dt*rate)
		if not _warned and threat >= 0.16:
			_warned = true
			_divert = 0.0
			_change(Watch.PATROL)
			sound.emit("alert")
			sound.emit("gravel")
		if threat >= 1.0:
			_change(Watch.CAUGHT)
			caught.emit()
			return
	else:
		threat = move_toward(threat,0.0,dt*0.69)
		if threat==0.0:
			_warned = false
	if _focus & 1:
		_face(_watch,p,dt*3.9)
	elif _divert > 0.0:
		_face(_watch,_investigate_at,dt*3.6)
	else:
		_scan_lane(dt)
	if _focus & 2:
		_face(_post,p,dt*3.9)
	elif _divert > 0.0:
		_face(_post,_investigate_at,dt*3.4)
	else:
		var angle := PI*0.5 + 0.20 + 0.42*sin(_sweep*0.78)
		_post.rotation.y = rotate_toward(_post.rotation.y,angle,dt*1.86)
