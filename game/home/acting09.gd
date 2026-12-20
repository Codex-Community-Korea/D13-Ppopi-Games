extends "kit.gd"

# World-space blocking for the adult and boy actors already present in this build.
var host
var walk_rate=0.
var cue_name=""
var cue_time=0.
var contact={}
var bars
var border
var bar_mix=0.

func _pause(seconds):
	await get_tree().create_timer(seconds).timeout

func _ease(property,to,duration):
	var t=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(self,property,to,duration)
	await t.finished

func _turn_to(g,yaw):
	var start=g.player.facing
	var delta=angle_difference(start,yaw)
	if absf(delta)<.04:return
	var t=create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(g.player,"facing",start+delta,clampf(absf(delta)*.22,.14,.72))
	await t.finished

func _walk_to(g,point,angle):
	var start=g.player.position
	var delta=point-start
	var distance=delta.length()
	if distance>.028:
		var heading=atan2(-delta.x,-delta.z)
		if distance<.23:heading=angle
		await _turn_to(g,heading)
		g.forced_pose="walk"
		var duration=maxf(.27,distance/1.53+.12)
		var elapsed=0.
		var previous=start
		while elapsed<duration:
			await get_tree().physics_frame
			var dt=g.get_physics_process_delta_time()
			elapsed=minf(duration,elapsed+dt)
			var u=elapsed/duration
			# A short acceleration at each end preserves a full stride in the middle.
			var ramp=.21
			var t=(u-ramp*.5)/(1.-ramp)
			if u<ramp:t=u*u/(2.*ramp*(1.-ramp))
			if u>1.-ramp:t=1.-(1.-u)*(1.-u)/(2.*ramp*(1.-ramp))
			var next=start.lerp(point,t)
			walk_rate=previous.distance_to(next)/dt
			g.player.position=next
			previous=next
		walk_rate=0.
	g.forced_pose=""
	await _turn_to(g,angle)
	g.player.place_at(point,angle)

func _shot(g,eye,focus,fov):
	g.cut_cam.position=eye
	g.cut_cam.look_at(focus)
	g.cut_cam.fov=fov
	g.cut_cam.make_current()
	g.ui.toast("")

func _home_title(g):
	# This caption is attached to the room, and disappears even on a mid-cut reload.
	var layer=CanvasLayer.new()
	layer.layer=2
	add_child(layer)
	var panel=Control.new()
	layer.add_child(panel)
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.anchor_left=.075
	panel.anchor_top=.61
	panel.anchor_bottom=.61
	panel.anchor_right=.075
	var lines=[["1944년 11월 25일    ·    정오 무렵",19,0,"e4c698"],["바우어 가족의 집",48,31,"fff3df"]]
	for row in lines:
		var label=g.scene_ui.label(panel,row[0],Vector2(0,row[2]),row[1],Color(row[3]),g.scene_ui.letter)
		label.add_theme_constant_override("outline_size",5)
		label.add_theme_color_override("font_outline_color",Color("18140dd0"))
		label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var tween=create_tween().set_trans(Tween.TRANS_SINE)
	panel.modulate.a=0.
	tween.tween_property(panel,"modulate:a",1.,.32)
	tween.tween_interval(2.31)
	tween.tween_property(panel,"modulate:a",0.,.52)
	tween.tween_callback(layer.queue_free)

func _frame_bars(dt):
	if not is_instance_valid(bars):
		bars=CanvasLayer.new()
		bars.layer=-1
		add_child(bars)
		border=Control.new()
		bars.add_child(border)
		border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		border.mouse_filter=Control.MOUSE_FILTER_IGNORE
		for top in [true,false]:
			var rect=ColorRect.new()
			border.add_child(rect)
			rect.color=Color.BLACK
			rect.anchor_top=0. if top else .945
			rect.anchor_bottom=.055 if top else 1.
			rect.anchor_right=1.
			rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var cinematic=(host.cut_cam.current or host.mode=="end") and host.mode in ["waiting","end","dialog"] and host.ui.kind!=host.ui.PanelKind.PAGE
	bar_mix=move_toward(bar_mix,1. if cinematic else 0.,dt*5.5)
	border.modulate.a=bar_mix
	border.visible=cinematic or bar_mix>0.

func _align(segment,child,point,weight):
	var axis=segment.global_position.direction_to(child.global_position)
	var aim=segment.global_position.direction_to(point)
	var q=Quaternion.IDENTITY.slerp(Quaternion(axis,aim),weight)
	segment.global_basis=Basis(q.normalized())*segment.global_basis
	# Actor.animate resets angles only. Never let an approximate world-to-local
	# conversion feed scale back into the next frame of the arm chain.
	segment.basis=segment.basis.orthonormalized()

func _touch(point,normal,weight):
	return _reach(host.hero,1,point,normal,weight,.107)

func _reach(actor,index,point,normal,weight=1.,finger=.075):
	var arm=actor.upper[index]
	var fore=actor.lower[index]
	var palm=actor.hands[index]
	var scale_factor=palm.global_basis.y.length()
	var target=point-normal*finger*scale_factor
	var a=arm.global_position
	var l1=a.distance_to(fore.global_position)
	var l2=fore.global_position.distance_to(palm.global_position)
	var dir=a.direction_to(target)
	var length=clampf(a.distance_to(target),.07,l1+l2-.001)
	var along=(l1*l1-l2*l2+length*length)/(2.*length)
	var out=(Vector3.DOWN+actor.global_basis.x*.54*(2*index-1)+actor.global_basis.z*.18).slide(dir).normalized()
	_align(arm,fore,a+dir*along+out*sqrt(maxf(0,l1*l1-along*along)),weight)
	_align(fore,palm,a+dir*length,weight)
	var rotate=Quaternion(-palm.global_basis.y.normalized(),normal)
	palm.global_basis=Basis(Quaternion.IDENTITY.slerp(rotate,weight).normalized())*palm.global_basis
	palm.basis=palm.basis.orthonormalized()
	return palm.to_global(V(0,-finger,0)).distance_to(point)

func _grasp(actor,index,point,weight=1.,label=""):
	var arm=actor.upper[index]
	var toward=arm.global_position.direction_to(point)
	var fingers=toward.lerp(-actor.global_basis.z,.24).normalized()
	var error=_reach(actor,index,point,fingers,weight)
	if weight>.999 and not label.is_empty():contact[label]=maxf(contact.get(label,0.),error)
	return error

func _aim(actor,target,amount):
	var offset=actor.global_basis.inverse()*(target-actor.eyes.global_position)
	var angle=atan2(-offset.x,-offset.z)
	var tilt=atan2(offset.y,Vector2(offset.x,offset.z).length())
	actor.head.rotation.y=lerp_angle(actor.head.rotation.y,clampf(angle,-.74,.74),amount)
	actor.head.rotation.x=lerp_angle(actor.head.rotation.x,clampf(tilt-actor.torso.rotation.x,-.6,.4),amount)

const SEAT_STEP=.38

func _sit_bones(t,chair):
	# Feet stay on the paving while the hips move over the front rail.
	var a=host.hero
	host.player.position=chair+V(0,0,SEAT_STEP*(t-1.))
	var y=lerpf(.842,.559,t)
	a.pelvis.position.y=y
	a.torso.rotation.x=-.07-.086*t-.30*sin(t*PI)
	for i in 2:
		var side=2*i-1
		# Set the stagger before taking weight, then keep the feet on those points.
		var planted=.392-.057*side-SEAT_STEP*(1.-t)/a.actor_scale
		var fwd=lerpf(-side*.03,planted,smoothstep(0.,.28,t))
		var leg=a._joint(y-.084,fwd,.39,.37)
		a.hip[i].rotation=V(leg.x,0,side*.025)
		a.leg[i].rotation=V(leg.y,0,0)
		a.boot[i].rotation=V(-leg.x-leg.y,-side*.063,-side*.025)
