extends RefCounted
# Contact points are hand-local and include the extra rotation of a baker's palm.
# The actor and all targets live in world space; no rig is rescaled to reach a point.
static func anchor(actor, side:int, mode:String="palm")->Vector3:
	var s:=float(side*2-1)
	if actor.get_script().resource_path.ends_with("/baker.gd"):
		match mode:
			"tip":return Vector3(-.025,.007,-.085) if side==1 else Vector3(0,-.023,-.065)
			"grip":return Vector3(0,.019,-.049) if side==1 else Vector3(0,-.018,-.039)
			"knuckle":return Vector3(.014*s,-.008,-.073)
		return Vector3(0,.019,-.034) if side==1 else Vector3(0,-.028,-.028)
	if actor.kind=="anna":
		match mode:
			"tip":return Vector3(-.006*s,-.148,-.025)
			"grip":return Vector3(-.026*s,-.081,-.002)
			"knuckle":return Vector3(.011*s,-.080,-.019)
		return Vector3(-.016*s,-.061,0)
	if actor.kind=="emil":
		match mode:
			"tip":return Vector3(-.0315*s,-.129,-.021)
			"grip":return Vector3(-.024*s,-.081,0)
			"knuckle":return Vector3(.010*s,-.071,-.018)
		return Vector3(-.015*s,-.059,0)
	return Vector3(0,-.1,0)

static func _rotate(link, vector:Vector3, desired:Vector3, weight:float):
	if vector.length_squared()<1e-10 or desired.length_squared()<1e-10:return
	var diff:=Quaternion(vector.normalized(),desired.normalized())
	var parent:Basis=link.get_parent_node_3d().global_basis.orthonormalized()
	link.basis=(parent.transposed()*Basis(Quaternion.IDENTITY.slerp(diff,weight))*parent*link.basis).orthonormalized()

static func reach(actor,side:int,world_target:Vector3,desired_world_hand_basis:Basis,weight:float,local_anchor:Vector3,world_elbow_pole:Vector3=Vector3.ZERO)->float:
	var upper:Node3D=actor.upper[side]
	var lower:Node3D=actor.lower[side]
	var hand:Node3D=actor.hands[side]
	var w:=clampf(weight,0.,1.)
	if w<=0.:return hand.to_global(local_anchor).distance_to(world_target)
	var start:=upper.global_position
	var a:=start.distance_to(lower.global_position)
	var b:=lower.global_position.distance_to(hand.global_position)
	var wanted:=desired_world_hand_basis.orthonormalized()
	var wrist:=world_target-wanted*(local_anchor*hand.global_basis.get_scale().abs())
	var delta:=wrist-start
	if a<.0001 or b<.0001 or delta.length_squared()<1e-10:return hand.to_global(local_anchor).distance_to(world_target)
	var axis:=delta.normalized()
	var length:=clampf(delta.length(),absf(a-b)+.0001,a+b-.0001)
	var forward:float=(a*a-b*b+length*length)/ (2.*length)
	var bend:=world_elbow_pole
	if bend.is_zero_approx():
		bend=Vector3.DOWN+actor.global_basis.x*(.57*(2*side-1))
	bend=bend.slide(axis)
	if bend.length_squared()<1e-7:bend=(lower.global_position-start).slide(axis)
	if bend.length_squared()<1e-7:bend=axis.cross(Vector3.RIGHT if absf(axis.x)<.86 else Vector3.UP)
	var elbow:=start+axis*forward+bend.normalized()*sqrt(maxf(0.,a*a-forward*forward))
	_rotate(upper,lower.global_position-start,elbow-start,w)
	_rotate(lower,hand.global_position-lower.global_position,start+axis*length-lower.global_position,w)
	var parent:=lower.global_basis.orthonormalized()
	hand.basis=hand.basis.orthonormalized().slerp(parent.transposed()*wanted,w).orthonormalized()
	return hand.to_global(local_anchor).distance_to(world_target)

static func aim(actor,side:int,world_target:Vector3,world_direction:Vector3,weight:float,mode:String="palm")->float:
	var local:=anchor(actor,side,mode)
	var hand:Node3D=actor.hands[side]
	var basis:=hand.global_basis.orthonormalized()
	if not world_direction.is_zero_approx():
		var finger:=Vector3.FORWARD if actor.get_script().resource_path.ends_with("/baker.gd") else Vector3.DOWN
		basis=Basis(Quaternion((basis*finger).normalized(),world_direction.normalized()))*basis
	return reach(actor,side,world_target,basis,weight,local)
