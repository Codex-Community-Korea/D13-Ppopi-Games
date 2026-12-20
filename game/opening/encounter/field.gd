extends Node3D
## The simulation advances only from the main physics tick, so a dialogue
## pauses the patrol, the bell, thrown stones and the grace period together.
signal caught
signal warning
signal sound(id: String)

const Threshold = preload("res://opening/encounter/threshold.gd")
const Footpath = preload("res://encounter/footpath.gd")
const Mist = preload("res://encounter/mist.gd")
const Sentry = preload("res://art/sentry.gd")
enum Watch { PATROL, LISTEN, CHASE, SEARCH, RETURN, STAGGER, GRIP, CAUGHT }

var threat := 0.0
var holding_door := false
var grabbed := false
var chasing: bool:
	get: return _state == Watch.CHASE or _state == Watch.GRIP
var investigating: bool:
	get: return _state == Watch.LISTEN or _state == Watch.SEARCH

var _day := 1
var _points := {}
var _hero: CharacterBody3D
var _mother: Node3D
var _watch: Node3D
var _post: Sentry
var _warned := false
var _divert := 0.0
var _inspect := Vector3.ZERO
var _focus := 0
var _sweep := 0.0
var _gate: Threshold
var _mother_path := Footpath.new()
var _guard_path := Footpath.new()
var _meet_point := Vector3.ZERO
var _meet_left := 0.0
var _last_tick := -1
var _unseen := 0.0
var _walk_target := Vector3.ZERO
var _hold_time := 0.0
var _wait_at_door := false
var _wedged := false
var _crossed := false
var _quiet_time := 0.0
var _lag := 0.0
var _side_pref := 1.0
var _clock := 0.0
var _footbeats := 0.0
var _next_patrol := 1
var _patrol: Array[Vector3] = []
var _last_seen := Vector3.ZERO
var _investigate_at := Vector3.ZERO
var _impulse := Vector3.ZERO
var _state := Watch.PATROL
var _elapsed := 0.0
var _search_yaw := 0.0
var _turn_wait := 0.0
var _lamp: SpotLight3D
var _torch: Node3D
var _mist: Mist
var _stone: MeshInstance3D
var _stone_v := Vector3.ZERO
var _stone_age := 0.0
var _bounces := 0
var _shove_delay := 0.0

func setup(day: int, points: Dictionary, player: CharacterBody3D, anna: Node3D, guard: Node3D) -> void:
	set_physics_process(false)
	_day = day
	_points = points
	_hero = player
	_mother = anna if day <= 4 and not points.has("body") else null
	_watch = guard if day >= 2 and day <= 5 and points.has("patrol_a") and points.has("patrol_b") else null
	if points.has("door") and day >= 2 and day <= 5:
		_gate = Threshold.new()
		add_child(_gate)
		_gate.global_position = points.door
		_gate.build()
	if is_instance_valid(_mother):
		_mother.global_position = _flat(_hero.global_position) + Vector3(-1.06,0,0.43)
		_walk_target = _mother.global_position
	if is_instance_valid(_watch):
		_patrol.assign([points.patrol_a, points.patrol_b])
		_watch.global_position = _patrol[0]
		_watch.rotation.y = _yaw(_patrol[1]-_patrol[0])
		if day == 2 and points.has("post"):
			_post = Sentry.new()
			_post.name = "RoadPost"
			add_child(_post)
			_post.setup("soldier")
			_post.post_detail()
			reset_checkpoint()
		if not _watch.has_method("light_road"):
			_create_lamp()
			_illuminate()

func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x,0,v.z)

func _yaw(dir: Vector3) -> float:
	return atan2(-dir.x,-dir.z)

func _face(actor: Node3D, at: Vector3, amount: float) -> void:
	var dir := _flat(at-actor.global_position)
	if dir.length_squared() > 0.001:
		actor.rotation.y = rotate_toward(actor.rotation.y,_yaw(dir),amount)

func _walk(actor: Node3D, path: Footpath, at: Vector3, speed: float, dt: float) -> float:
	var origin := actor.global_position
	var next := path.waypoint(get_world_3d().direct_space_state,origin,_flat(at),dt)
	var diff := _flat(next-origin)
	if diff.length_squared() < 0.000001:
		return 0.0
	_face(actor, next, dt*7.2)
	var delta_yaw := absf(angle_difference(actor.rotation.y,_yaw(diff)))
	var step := speed * dt * clampf(1.55 - delta_yaw, 0.07, 1.0)
	actor.global_position = origin.move_toward(next,step)
	return actor.global_position.distance_to(origin)

func _blocked(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a,b,1)
	q.hit_from_inside = true
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func tick(dt: float, crouched: bool, running: bool) -> void:
	if dt <= 0.0 or not is_instance_valid(_hero):
		return
	_last_tick = Engine.get_physics_frames()
	_clock += dt
	if is_instance_valid(_gate):
		_threshold_tick(dt)
	if is_instance_valid(_mother):
		_follow(dt, crouched, running)
	if is_instance_valid(_stone):
		_fly(dt)
	if is_instance_valid(_watch):
		if is_instance_valid(_post):
			_road_tick(dt,crouched,running)
			_post.animate(dt,0.0,"idle")
			_post.light_road(threat if _focus & 2 else 0.0,_search_light())
		else:
			_guard_tick(dt, crouched, running)
		if _watch.has_method("light_road"):
			_watch.light_road(threat if _focus & 1 else 0.0,_search_light())
		else:
			_illuminate()

func tick_door(dt: float) -> void:
	_threshold_tick(dt)
	_follow(dt, false, false)

func open_door(mode: String) -> void:
	if not is_instance_valid(_gate) or _gate.opened:
		return
	_gate.push(mode)
	_wedged = mode == "bag"
	_guard_path.clear()
	_mother_path.clear()
	sound.emit("door")
	match mode:
		"anna":
			if is_instance_valid(_mother):
				_meet_left = 0.0
				_hold_time = 0.0
				_wait_at_door = true
				holding_door = true
		"loud":
			sound.emit("bell")
			_listen(_gate.global_position,22.0)

func restore_door(mode: String, pack_left: bool = true) -> void:
	# Returning from the house recreates the market. Rebuild the latch state
	# without sending Anna across the street or replaying the alarm.
	if not is_instance_valid(_gate) or _gate.opened or mode == "":
		return
	_wedged = mode == "bag" and pack_left
	_crossed = true
	_gate.push(mode)
	_gate.tick(9.0)
	if not _wedged:
		_gate.swing(false)
		_gate.tick(9.0)
	_guard_path.clear()
	_mother_path.clear()

func release_bag() -> void:
	_wedged = false
	_quiet_time = 0.0

func _on_swing(actor: Node3D) -> bool:
	if not is_instance_valid(actor):
		return false
	var rel := actor.global_position - _gate.global_position
	return absf(rel.x) < 1.27 and rel.z < 0.46 and rel.z > -2.18

func _threshold_tick(dt: float) -> void:
	if not _gate.opened:
		return
	var pos := _flat(_hero.global_position - _gate.global_position)
	if pos.z < -1.25:
		_crossed = true
	# After the first crossing, the unlocked door can be pushed from either
	# side. Never close on someone or require a second inventory interaction.
	var close_by := absf(pos.x) < 1.82 and pos.z > -2.52 and pos.z < 1.88
	var clear := not close_by and not _on_swing(_watch) and not _on_swing(_mother)
	if clear and not _wedged and not _wait_at_door and _crossed:
		_quiet_time += dt
	else:
		_quiet_time = 0.0
	var changed := false
	if _gate.admitting and _quiet_time >= 0.25:
		_gate.swing(false)
		changed = true
	elif not _gate.admitting and close_by:
		_gate.swing(true)
		changed = true
	if changed:
		if pos.length() < 8.0:
			sound.emit("door")
		_guard_path.clear()
		_mother_path.clear()
	var closed_before := _gate.shut
	_gate.tick(dt)
	if closed_before != _gate.shut:
		_guard_path.clear()
		_mother_path.clear()

func meet(pos: Vector3) -> void:
	if not is_instance_valid(_mother):
		return
	_meet_point = _flat(pos)
	if _meet_point.distance_to(_flat(_hero.global_position)) < 0.69:
		_meet_point += Vector3.RIGHT*0.92
	_meet_left = 3.0
	set_physics_process(true)
	_wait_at_door = false
	holding_door = false
	_mother_path.clear()

# The exchange at the hillside starts immediately after meet(). Keep Anna
# walking to her mark while dialogue pauses every part of the encounter.
func _physics_process(dt: float) -> void:
	if _meet_left <= 0.0 or not is_instance_valid(_mother) or not is_instance_valid(_hero):
		set_physics_process(false)
		return
	if _last_tick != Engine.get_physics_frames():
		_follow(dt, false, false)

func _in_view(pos: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	return camera.is_position_in_frustum(pos + Vector3.UP) and not _blocked(camera.global_position,pos+Vector3.UP)

func _rejoin(at: Vector3) -> void:
	# A visible companion should walk, even if the player doubles back.
	if _lag < 1.1 or _in_view(_mother.global_position) or _in_view(at):
		return
	var world := get_world_3d().direct_space_state
	if _mother_path._free(world,at):
		_mother.global_position = at
		_lag = 0.0
		_mother_path.clear()

func _follow(dt: float, crouched: bool, running: bool) -> void:
	var p := _flat(_hero.global_position)
	var a := _mother.global_position
	var d := a.distance_to(p)
	var velocity := _flat(_hero.velocity)
	var pace := velocity.length()
	var speed := 1.55 if crouched else (4.95 if running else 2.85)
	var moving_to_mark := false
	if _wait_at_door:
		# Stay outside by the brass until Emil has gone past the threshold.
		if not _crossed:
			return
		_wait_at_door=false
		holding_door=false
		_mother_path.clear()
	elif _meet_left > 0.0:
		_walk_target = _meet_point
		_meet_left = maxf(0.0,_meet_left-dt)
		moving_to_mark = true
		speed = 3.3
		if a.distance_to(_walk_target) < 0.19:
			_face(_mother,p,5.2*dt)
			return
	else:
		if d < 1.62 and d > 0.56 and pace < 0.24:
			_face(_mother,p,3.9*dt)
			return
		var heading := velocity.normalized() if pace > 0.25 else (p-a).normalized()
		if heading.length_squared() < 0.01:
			heading = Vector3.FORWARD
		var fallback := p-heading*1.13
		# Tuck in as the way narrows. Stay to one side of Emil's camera.
		var side := Vector3.UP.cross(heading)
		var world := get_world_3d().direct_space_state
		var lateral := (a-p).dot(side)
		var ahead := (a-p).dot(heading)
		if absf(lateral) > 0.31 and ahead > -0.72:
			_side_pref = signf(lateral)
		side *= _side_pref
		# Step aside rather than crossing directly through someone turning back.
		if d < 1.14 and ahead >= -0.28 and absf(lateral) < 0.66 and pace > 0.25:
			var to_side := p + side*0.75 + heading*maxf(0.0,ahead)
			if _mother_path._free(world,to_side) and _mother_path.corridor(world,a,to_side):
				_mother.global_position = a.move_toward(to_side,dt*maxf(2.85,pace+0.83))
				_face(_mother,p,dt*4.55)
				return
		_walk_target = p
		for opt: Vector3 in [fallback+side*0.77, fallback, fallback-side*0.68]:
			if _mother_path._free(world,opt) and _mother_path.corridor(world,p,opt):
				_walk_target = opt
				break
		if d < 0.56:
			var away := p + (a-p).normalized()*0.87 if d > 0.01 else p-heading*0.87
			if not _mother_path._free(world,away):
				return
			_walk_target = away
		var error := _walk_target.distance_to(a)
		if error < 0.07 or (_walk_target == p and d < 0.85):
			return
		if pace > 0.25 and d < 3.1:
			speed = clampf(pace + (error-0.26)*3.1,0.42,speed)
	if d > 4.1:
		speed = minf(6.05, maxf(maxf(speed, pace+0.92), 3.42))
	var moved := _walk(_mother,_mother_path,_walk_target,speed,dt)
	if moved < dt*0.1 or d > 8.0:
		_lag += dt
		_rejoin(_walk_target if moving_to_mark else p + Vector3(-0.92,0,0.31))
	else:
		_lag = 0.0

# Detection has two independent channels. Sound moves the patrol but never
# establishes sight; losing sight freezes the last seen position.
func _change(next: Watch) -> void:
	if _state != next:
		_state = next
		_elapsed = 0.0
		_turn_wait = 0.0
		grabbed = _state == Watch.GRIP
		if next == Watch.SEARCH:
			_search_yaw = _watch.rotation.y
		if next == Watch.CHASE:
			sound.emit("alert")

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
	if _watch.global_position.distance_to(pos) > radius:
		return
	_investigate_at = _flat(pos)
	_elapsed = 0.0
	_change(Watch.LISTEN)
	threat = maxf(threat,0.22)

# On the second night, being positively identified cuts back to the junction.
# No grab, attack, pursuit or independent movement into the civilian quarter.
# The main scene places Emil and Anna at the fork if it reuses the same map.
func reset_checkpoint() -> void:
	if not is_instance_valid(_post):
		return
	_state = Watch.PATROL
	_next_patrol = 1
	_turn_wait = 0.0
	_focus = 0
	_sweep = 0.0
	_divert = 0.0
	_footbeats = 0.0
	_warned = false
	grabbed = false
	threat = 0.0
	_watch.global_position = _patrol[0]
	_watch.rotation.y = _yaw(Vector3(.68,0,1))
	_post.global_position = _points.post
	_post.rotation.y = PI*0.5 + 0.20
	if is_instance_valid(_stone):
		_stone.queue_free()
		_stone = null
	_mother_path.clear()
	_meet_left = 0.0
	_lag = 0.0

func _search_light() -> float:
	return smoothstep(0.0,0.65,_divert)*smoothstep(0.0,0.4,12.5-_divert)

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
			warning.emit()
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

func _under_awning(crouched: bool, running: bool) -> bool:
	# First visit only. The overhang and Anna cover the narrow stretch
	# leading to the latch, but sprinting or an active pursuit are still risky.
	if _day != 2 or running or chasing or not is_instance_valid(_gate):
		return false
	var local := _hero.global_position - _gate.global_position
	if absf(local.x) > 2.23 or local.z > 5.9 or local.z < -3.15:
		return false
	return crouched or _wait_at_door

func _can_see(crouched: bool, running: bool) -> bool:
	var p := _hero.global_position
	var a := _watch.global_position
	var dir := _flat(p-a)
	var dist := dir.length()
	var reach := (5.15 if crouched else (11.75 if running else 9.05))
	if _state == Watch.CHASE:
		reach += 3.25
	elif _under_awning(crouched,running):
		reach *= 0.68 if crouched else 0.77
	if dist > reach:
		return false
	var facing := Vector3.FORWARD.rotated(Vector3.UP,_watch.rotation.y)
	var angle_limit := 0.42 if _state == Watch.CHASE else 0.75
	if dist > 1.14 and facing.dot(dir.normalized()) < angle_limit:
		return false
	return not _blocked(a+Vector3.UP*1.51,p+Vector3.UP*(0.79 if crouched else 1.31))

func _guard_tick(dt: float, crouched: bool, running: bool) -> void:
	_elapsed += dt
	_shove_delay = maxf(0,_shove_delay-dt)
	var p := _flat(_hero.global_position)
	var a := _watch.global_position
	var dist := a.distance_to(p)
	match _state:
		Watch.CAUGHT:
			return
		Watch.GRIP:
			_face(_watch,p,dt*7.0)
			if _elapsed >= 1.65:
				_change(Watch.CAUGHT)
				caught.emit()
			return
		Watch.STAGGER:
			threat = move_toward(threat,0.0,dt*0.67)
			if _elapsed < 0.39:
				var next := a + _impulse*dt
				if _guard_path.corridor(get_world_3d().direct_space_state,a,next+_impulse.normalized()*0.19):
					_watch.global_position = next
				_impulse = _impulse.move_toward(Vector3.ZERO, dt*12.5)
			if _elapsed >= (2.69 if _day == 2 else 2.55):
				_change(Watch.SEARCH)
			return

	var seen := _can_see(crouched,running)
	_unseen = 0.0 if seen else _unseen + dt
	if seen:
		_last_seen = p
		var rate := 0.41 if crouched else (1.34 if running else 0.87)
		if _day == 2:
			rate *= (0.46 if _under_awning(crouched,running) else 0.77)
		if dist < 2.0:
			rate *= 1.9
		threat = minf(1.0,threat + dt*rate)
		if threat >= 1.0 and not chasing:
			_change(Watch.CHASE)
	elif _state != Watch.CHASE:
		threat = move_toward(threat,0.13 if investigating else 0.0,dt*0.39)
		if running and dist <= 5.8 and _state in [Watch.PATROL,Watch.RETURN]:
			_listen(p,5.8)

	var walked := 0.0
	if seen and not chasing:
		# A briefly exposed silhouette makes him hesitate and turn.
		_face(_watch,p,dt*3.45)
		if threat > 0.42:
			_investigate_at = p
			_change(Watch.LISTEN)
	elif _state == Watch.CHASE:
		if seen and dist <= 1.04:
			_change(Watch.GRIP)
			return
		if not seen and (a.distance_to(_last_seen)<0.64 or _unseen > 5.25):
			_change(Watch.SEARCH)
		else:
			walked = _walk(_watch,_guard_path,_last_seen,3.29,dt)
	elif _state == Watch.SEARCH:
		_watch.rotation.y = _search_yaw + 1.23*sin(_elapsed*2.44)
		if _elapsed >= 2.56:
			_change(Watch.RETURN)
	elif _state == Watch.LISTEN:
		if a.distance_to(_investigate_at) < 0.70 or _elapsed > 5.4:
			_change(Watch.SEARCH)
		else:
			walked = _walk(_watch,_guard_path,_investigate_at,1.94,dt)
	else:
		# Return to a projection on the route, rather than cutting through walls.
		var target: Vector3 = _patrol[_next_patrol]
		if _state == Watch.RETURN:
			target = Geometry3D.get_closest_point_to_segment(a,_patrol[0],_patrol[1])
			if a.distance_to(target) < 0.38 or _elapsed > 4.8:
				_change(Watch.PATROL)
		if a.distance_to(target) > 0.17:
			walked = _walk(_watch,_guard_path,target,1.33,dt)
		elif _state == Watch.PATROL:
			_turn_wait += dt
			_face(_watch,a+Vector3.BACK,dt*2.3)
			if _turn_wait > 1.14:
				_turn_wait = 0.0
				_next_patrol = 1-_next_patrol
	_footbeats += walked
	if _footbeats > 1.39:
		_footbeats = 0.0
		if dist < 7.8:
			sound.emit("gravel")

func shove() -> void:
	if is_instance_valid(_post):
		return
	if not is_instance_valid(_watch) or _state in [Watch.CAUGHT,Watch.STAGGER] or _shove_delay > 0.0:
		return
	var origin := _flat(_hero.global_position)
	var other := _watch.global_position
	if not grabbed and (origin.distance_to(other)>1.4 or _blocked(origin+Vector3.UP,other+Vector3.UP)):
		return
	_change(Watch.STAGGER)
	_impulse = (other-origin).normalized()*5.01
	if _impulse.length_squared() < 0.1:
		_impulse = Vector3.BACK.rotated(Vector3.UP,_watch.rotation.y)*5.01
	_shove_delay = 2.13
	threat = 0.48
	sound.emit("shove")

func toss(target: Vector3, palm: Vector3 = Vector3.INF) -> void:
	if grabbed or not is_instance_valid(_watch) or _state == Watch.CAUGHT or not target.is_finite():
		return
	if is_instance_valid(_stone):
		if _stone_age < 0.86:
			return
		_stone.queue_free()
	_stone = MeshInstance3D.new()
	var pebble := SphereMesh.new()
	pebble.radius = 0.066
	pebble.height = 0.090
	pebble.radial_segments = 6
	pebble.rings = 3
	pebble.material = _finish("b5b09f",0.12)
	_stone.mesh = pebble
	add_child(_stone)
	var safe_origin := _hero.global_position + Vector3.UP*(.81 if _hero.crouched else 1.14)
	_stone.global_position = palm if palm.is_finite() and not _blocked(safe_origin,palm) else safe_origin
	var aim := (target-_stone.global_position).limit_length(11.0)
	var time := clampf(_flat(aim).length()*0.089,0.29,0.90)
	_stone_v = aim/time + Vector3.UP*4.905*time
	_stone_age = 0.0
	_bounces = 0

func _fly(dt: float) -> void:
	_stone_age += dt
	if _stone_age > 2.23:
		_stone.queue_free()
		_stone = null
		return
	if _bounces >= 3:
		return
	var start := _stone.global_position
	var next := start+_stone_v*dt+Vector3.DOWN*4.905*dt*dt
	_stone_v += Vector3.DOWN*9.81*dt
	_stone.rotate_x(dt*9.0)
	var query := PhysicsRayQueryParameters3D.create(start,next,1)
	var impact := get_world_3d().direct_space_state.intersect_ray(query)
	if not impact.is_empty() or next.y <= 0.044:
		var normal: Vector3 = impact.get("normal", Vector3.UP)
		var point: Vector3 = impact.get("position",_flat(next))
		next = point + normal*0.048
		if _bounces == 0:
			sound.emit("stone")
			_listen(next,15.5)
		_stone_v = _stone_v.bounce(normal)*0.32
		_bounces += 1
	_stone.global_position = next

func _finish(hex: String, glow: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(hex)
	mat.emission_enabled = true
	mat.emission = Color(hex)
	mat.emission_energy_multiplier = glow
	return mat

func _create_lamp() -> void:
	_torch = Node3D.new()
	add_child(_torch)
	for lens in [false,true]:
		var rim := MeshInstance3D.new()
		var shell := CylinderMesh.new()
		shell.radial_segments = 10
		shell.rings = 1
		shell.top_radius = 0.047 if lens else 0.058
		shell.bottom_radius = 0.047 if lens else 0.036
		shell.height = 0.013 if lens else 0.192
		shell.material = _finish("ffedbb",3.8) if lens else _finish("39352f",0.125)
		rim.mesh = shell
		rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_torch.add_child(rim)
		rim.rotation.x = -PI/2
		rim.position.z = -0.099 if lens else 0.0
	_lamp = SpotLight3D.new()
	_torch.add_child(_lamp)
	_lamp.position.z = -0.126
	_lamp.light_color = Color("ffddab")
	_lamp.light_energy = 5.2
	_lamp.spot_range = 11.6
	_lamp.spot_angle = 23.0
	_lamp.spot_angle_attenuation = 1.62
	_lamp.spot_attenuation = 0.87
	_lamp.shadow_enabled = true
	_lamp.shadow_bias = 0.055
	_mist = Mist.new()
	_torch.add_child(_mist)
	_mist.position.z = -0.122

func _illuminate() -> void:
	var yaw := _watch.rotation.y
	var wave := sin(_clock*2.93)
	if "hands" in _watch and _watch.hands.size() > 1:
		_torch.global_position = _watch.hands[1].to_global(Vector3(0,-0.066,0))
	else:
		_torch.global_position = _watch.global_position + Vector3(0.212,1.21+wave*0.022,-0.159).rotated(Vector3.UP,yaw)
	var pitch := -0.199 + 0.036*wave
	if _state == Watch.STAGGER:
		pitch = -0.69
	if chasing:
		pitch = -0.105
	_torch.rotation = Vector3(pitch,yaw+0.085*sin(_clock*1.75),0)
	_lamp.light_energy = 5.2 + threat * 2.5
	if _clock > 0.0:
		_mist.clip()
