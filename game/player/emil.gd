extends CharacterBody3D

## Emil's root remains upright and unrotated. The visible actor follows facing.
signal footstep(fast: bool)

const WALK := 2.45
const SPRINT := 4.70
const SNEAK := 1.24
const STAND_HEIGHT := 1.56
const LOW_HEIGHT := 1.10
const RADIUS := 0.27
const ARM_LENGTH := 3.98
const HOME_PITCH := -0.166
const MAX_REACH := 2.25
const BODY_VIEW_LAYER := 19

var camera: Camera3D
var facing := 0.0
var crouched := false
var want_low := false
var hands_full := false:
	set(value):
		hands_full=value
		if value: want_low=false
var running := false
var speed_scale := 1.0
var sensitivity := 0.0021
var locked := true:
	set(value):
		locked = value
		if value:
			velocity = Vector3.ZERO
			running = false

var _yaw := 0.0
var _pitch := HOME_PITCH
var _shape: CollisionShape3D
var _body: CapsuleShape3D
var _arm: SpringArm3D
var _sweep := PhysicsShapeQueryParameters3D.new()
var _offset := 0.14
var _step_phase := 0.0
var _eye := 1.19
var _just_placed := true
var _close := false
var _actor_layers: Dictionary = {}


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	safe_margin = 0.0025
	floor_max_angle = deg_to_rad(47)
	floor_snap_length = 0.43
	floor_constant_speed = true
	_body = CapsuleShape3D.new()
	_body.radius = RADIUS
	_shape = CollisionShape3D.new()
	_shape.name = "Capsule"
	_shape.shape = _body
	add_child(_shape)
	_set_posture(false)

	_arm = SpringArm3D.new()
	_arm.name = "Orbit"
	_arm.spring_length = ARM_LENGTH
	_arm.margin = 0.035
	_arm.collision_mask = 1
	_arm.add_excluded_object(get_rid())
	# The pivot sweeps to the shoulder, then the arm sweeps backward.
	var probe := SphereShape3D.new()
	probe.radius = 0.105
	_arm.shape = probe
	_sweep.shape = probe
	_sweep.margin = 0.015
	_sweep.collision_mask = 1
	add_child(_arm)
	camera = Camera3D.new()
	camera.name = "Eyes"
	camera.near = 0.036
	camera.far = 260.0
	camera.fov = 58.0
	_arm.add_child(camera)
	camera.position = Vector3.BACK * ARM_LENGTH
	_orbit()


func place_at(pos: Vector3, yaw: float) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	facing = yaw
	_yaw = yaw
	_pitch = HOME_PITCH
	want_low = false
	_set_posture(false)
	running = false
	_step_phase = 0.0
	_eye = 1.19
	_offset = 0.14
	_arm.spring_length = ARM_LENGTH
	camera.fov = 58.0
	_just_placed = true
	_hide_body(false)
	_orbit()
	reset_physics_interpolation()


func _unhandled_input(event: InputEvent) -> void:
	if not locked and not hands_full and event is InputEventKey and event.is_action_pressed("crouch") and not event.echo:
		want_low = not want_low
	if locked or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		var motion: Vector2 = event.screen_relative * sensitivity
		_yaw = wrapf(_yaw - motion.x, -PI, PI)
		_pitch = clampf(_pitch - motion.y, -1.13, 0.53)


func _orbit() -> void:
	_arm.rotation = Vector3(_pitch, _yaw, 0.0)
	_arm.position = Vector3(_offset, _eye, 0.0).rotated(Vector3.UP, _yaw)


func _hide_body(value: bool) -> void:
	if value == _close:
		return
	_close = value
	# Only our own lens hides the actor at wall distance. Cutaway cameras still see him.
	if _close:
		for mesh in find_children("*", "GeometryInstance3D", true, false):
			_actor_layers[mesh] = mesh.layers
			mesh.layers = 1 << (BODY_VIEW_LAYER - 1)
	else:
		for mesh in _actor_layers:
			if is_instance_valid(mesh):
				mesh.layers = _actor_layers[mesh]
		_actor_layers.clear()
	camera.set_cull_mask_value(BODY_VIEW_LAYER, not value)


func _update_view(dt: float) -> void:
	var hit := clampf(_arm.get_hit_length(), 0.0, ARM_LENGTH)
	if not _just_placed:
		# Collapse instantly on contact; return gradually as we clear a doorway.
		_arm.spring_length = lerpf(hit, ARM_LENGTH, 1.0 - exp(-11.0 * dt))
		_hide_body(hit < (0.80 if _close else 0.61))
	_just_placed = false
	var blend := 1.0 - exp(-12.0 * dt)
	_eye = lerpf(_eye, 0.79 if crouched else 1.19, blend)
	# Clear space along Emil's right shoulder before passing the pivot to the arm.
	# Re-centre in narrow alleys, ease back off-centre when there's room.
	var width := 0.47
	_sweep.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * _eye)
	_sweep.motion = Vector3.RIGHT.rotated(Vector3.UP, _yaw) * width
	var sweep := get_world_3d().direct_space_state.cast_motion(_sweep)
	var safe := maxf(0.14, width * sweep[0] - 0.016)
	# When one side of a narrow opening would force a sudden close-up,
	# prefer centring the lens until the full boom has passed through it.
	if safe > 0.18:
		var across := _sweep.motion.normalized()
		var origin := _sweep.transform.origin
		_sweep.transform = Transform3D(Basis.IDENTITY, origin + across * safe)
		_sweep.motion = Basis.from_euler(Vector3(_pitch, _yaw, 0.0)).z * ARM_LENGTH
		var outer := get_world_3d().direct_space_state.cast_motion(_sweep)[0]
		if outer < 0.89:
			_sweep.transform = Transform3D(Basis.IDENTITY, origin + across * 0.14)
			if get_world_3d().direct_space_state.cast_motion(_sweep)[0] > outer + 0.1:
				safe = 0.14
	_offset = minf(safe, lerpf(_offset, safe, blend))
	camera.fov = lerpf(camera.fov, 61.0 if running else 58.0, blend)
	_orbit()


func _set_posture(low: bool) -> void:
	crouched = low
	_body.height = LOW_HEIGHT if low else STAND_HEIGHT
	_shape.position.y = _body.height * 0.5


func _physics_process(dt: float) -> void:
	if locked:
		_update_view(dt)
		return
	var low := want_low and not hands_full
	if crouched != low:
		if low or not test_move(global_transform, Vector3.UP * (STAND_HEIGHT - LOW_HEIGHT)):
			_set_posture(low)
	var stick := Input.get_vector("left", "right", "forward", "back")
	var wish := Vector3(stick.x, 0.0, stick.y).rotated(Vector3.UP, _yaw)
	var moving := stick.length_squared() > 0.001
	var sprint := not hands_full and moving and not crouched and Input.is_action_pressed("sprint")
	var pace := SNEAK if crouched else (SPRINT if sprint else WALK)
	var planar := Vector3(velocity.x, 0.0, velocity.z)
	planar = planar.move_toward(wish * pace * clampf(speed_scale, 0.1, 1.5), (19.0 if moving else 29.0) * dt)
	velocity.x = planar.x
	velocity.z = planar.z
	velocity.y = maxf(-26.0, velocity.y - 20.0 * dt) if not is_on_floor() else -0.24
	if moving:
		facing = lerp_angle(facing, atan2(-wish.x, -wish.z), 1.0 - exp(-17.0 * dt))
	var start := global_position
	move_and_slide()
	var delta_pos := global_position - start
	var travel := Vector2(delta_pos.x, delta_pos.z).length()
	running = sprint and travel > 1.75 * dt
	if is_on_floor() and moving and travel > dt * 0.13:
		_step_phase += travel / (0.59 if crouched else (1.13 if running else 0.82))
		if _step_phase >= 1.0:
			_step_phase = fmod(_step_phase, 1.0)
			footstep.emit(running)
	elif not moving:
		_step_phase = 0.45
	_update_view(dt)


## Compare reach with horizontal view alignment. A nearby object behind
## Emil remains usable if it's the only one in range.
func nearest(points: Dictionary, ids: Array) -> String:
	var selected := ""
	var best := INF
	var look := Vector3.FORWARD.rotated(Vector3.UP, _yaw)
	for key in ids:
		if not points.has(key) or not points[key] is Vector3:
			continue
		var offset: Vector3 = points[key] - global_position
		if offset.length_squared() > MAX_REACH * MAX_REACH + 0.0001:
			continue
		var distance := offset.length()
		offset.y = 0.0
		var rank := distance - 0.35 * look.dot(offset.normalized())
		if rank < best:
			best = rank
			selected = str(key)
	return selected


## Trace from the hand rather than from the camera so a blocked shoulder
## cannot throw a stone through the far side of a wall.
func aim_point(distance: float) -> Vector3:
	var origin := global_position + Vector3.UP * (0.85 if crouched else 1.27)
	var ahead := Vector3.FORWARD.rotated(Vector3.UP, _yaw)
	var reach := maxf(0.0, distance)
	if _pitch < -0.36:
		reach = minf(reach, 1.27 / tan(-_pitch) + 0.55)
	var space := get_world_3d().direct_space_state
	var target := origin + ahead * reach
	var trace := PhysicsRayQueryParameters3D.create(origin, target, 1, [get_rid()])
	var obstruction := space.intersect_ray(trace)
	if not obstruction.is_empty():
		target = obstruction.position - ahead * 0.14
	trace.from = target
	trace.to = target + Vector3.DOWN * 6.0
	var ground := space.intersect_ray(trace)
	if ground.is_empty():
		return global_position
	return ground.position
