extends RefCounted
## A small local grid only when the route is obstructed. No baked map or nav links
## are required in a freshly rebuilt district. This assumes ground level Y = 0.
const GRID := 0.49
const SIDE := 0.215
var _route := PackedVector3Array()
var _index := 0
var _check_in := 0.0
var _old_goal := Vector3.INF
var _last_start := Vector3.INF
var _solid := {}
var _body := PhysicsShapeQueryParameters3D.new()

func _init() -> void:
	var shape := CapsuleShape3D.new()
	shape.height = 1.28
	shape.radius = 0.261
	_body.shape = shape
	_body.collision_mask = 1

func clear() -> void:
	_solid.clear()
	_route.clear()
	_check_in = 0.0
	_index = 0

func _free(world: PhysicsDirectSpaceState3D, pos: Vector3) -> bool:
	_body.transform = Transform3D(Basis.IDENTITY, pos + Vector3(0,0.82,0))
	return world.intersect_shape(_body,1).is_empty()

func corridor(world: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> bool:
	if a.distance_squared_to(b) < 0.0001:
		return true
	var shoulder := (b-a).normalized().cross(Vector3.UP)*SIDE
	for offset: Vector3 in [Vector3.UP*0.99,Vector3.UP*0.42+shoulder,Vector3.UP*0.42-shoulder]:
		var query := PhysicsRayQueryParameters3D.create(a+offset,b+offset,1)
		query.hit_from_inside = true
		if not world.intersect_ray(query).is_empty():
			return false
	return true

func _id(pos: Vector3) -> Vector2i:
	return Vector2i(roundi(pos.x/GRID), roundi(pos.z/GRID))

func _square(id: Vector2i) -> Vector3:
	return Vector3(float(id.x)*GRID,0.0,float(id.y)*GRID)

func _path(world: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> PackedVector3Array:
	var start := _id(a)
	var end := _id(b)
	var local := Rect2i(start,Vector2i.ONE).expand(end).grow(7)
	var result := PackedVector3Array()
	if local.get_area() > 5100:
		return result
	var field := AStarGrid2D.new()
	field.region = local
	field.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	field.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	field.update()
	for x in range(local.position.x,local.end.x):
		for y in range(local.position.y,local.end.y):
			var point := Vector2i(x,y)
			if point == start:
				continue
			if not _solid.has(point):
				_solid[point] = not _free(world,_square(point))
			if _solid[point]:
				field.set_point_solid(point)
	var ids := field.get_id_path(start, end, true)
	for i in range(1,ids.size()):
		result.append(_square(ids[i]))
	return result

func waypoint(world: PhysicsDirectSpaceState3D, start: Vector3, target: Vector3, dt: float) -> Vector3:
	if corridor(world,start,target):
		_check_in = 0.0
		return target
	_check_in -= dt
	if _check_in <= 0.0 or _old_goal.distance_to(target) > 1.3 or _last_start.distance_to(start) > 5.0:
		_old_goal = target
		_last_start = start
		_index = 0
		_route = _path(world,start,target)
		_check_in = 1.05
	while _index < _route.size() and _route[_index].distance_to(start) < 0.14:
		_index += 1
	for i in range(mini(_route.size()-1, _index+6), _index-1, -1):
		var point := _route[i]
		if corridor(world,start,point):
			_index = i
			return point
	return start
