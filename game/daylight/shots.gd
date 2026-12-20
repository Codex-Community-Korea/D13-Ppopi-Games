extends RefCounted

## Film command implementation. All choreography uses the campaign's fixed physics clock.
const SET = preload("res://daylight/water.gd")
var g
var camera:
	get: return g.director
var t:
	get: return camera.clock
var p:
	get: return g.player
var e:
	get: return g.hero
var a:
	get: return g.anna
var props:
	get: return g.water.props
var convoy:
	get: return g.water.convoy
var stats:
	get: return camera.stats

func _init(game):
	g=game

func play(id):
	g.cast.orders.clear()
	g.cast.route_inside.clear()
	match id:
		"pour":await pour()
		"fetch_pail":await doorway(true)
		"pump":await pump()
		"inspect":await inspect()
		"lift":await lift()
		"return_water":await doorway(false)
		"dry":await dry()
		"pack":await pack()

func clear_segment(first:Vector3, last:Vector3, full:bool) -> bool:
	var q:Vector3=props.base
	var u:=Vector2(first.x,first.z)
	var v:=Vector2(last.x,last.z)
	var pump:=Vector2(q.x,q.z)
	if pump.distance_to(Geometry2D.get_closest_point_to_segment(pump,u,v))<.43:return false
	if full:
		var bucket:=pump+Vector2(SET.LANDING.x,SET.LANDING.z)
		if bucket.distance_to(Geometry2D.get_closest_point_to_segment(bucket,u,v))<.426:return false
	return true

func station_path(start:Vector3, finish:Vector3) -> Curve3D:
	var full:bool=camera.film=="lift"
	if clear_segment(start,finish,full):return null
	var bends:Array[Vector3]=[]
	for x in [-.73,.73]:
		for z in [-1.24 if full else -.76,.74]:
			bends.append(props.base+Vector3(x,.018,z))
	var best:Curve3D
	var length:=INF
	for entry in bends:
		if not clear_segment(start,entry,full):continue
		for exit in bends:
			if entry!=exit and not clear_segment(entry,exit,full):continue
			if not clear_segment(exit,finish,full):continue
			var dist:=start.distance_to(entry)+entry.distance_to(exit)+exit.distance_to(finish)
			if dist>=length:continue
			length=dist
			best=Curve3D.new()
			best.add_point(start)
			if start.distance_to(entry)>.001:best.add_point(entry)
			if entry!=exit:best.add_point(exit)
			if exit.distance_to(finish)>.001:best.add_point(finish)
	return best

func approach(emil_at,anna_at,hero_yaw,anna_yaw,seconds,carrying=false,via=null):
	var start=p.position
	var start_a=a.position
	var yaw_e=e.rotation.y
	var yaw_a=a.rotation.y
	var detour:Curve3D
	if camera.film in ["pump","lift"]:
		detour=station_path(start,emil_at)
		if detour:seconds=maxf(seconds,detour.get_baked_length()*.57)
	p.place_at(start,p.facing)
	var from=t
	while t<from+seconds:
		var dt=await camera.next()
		var step=smoothstep(0.,seconds,t-from)
		var prev=p.position
		var prev_a=a.position
		p.position=start.lerp(emil_at,step) if not detour else detour.sample_baked(step*detour.get_baked_length())
		a.position=start_a.lerp(anna_at,step) if via==null else via.sample_baked(via.get_baked_length()*step)
		var v=p.position.distance_to(prev)/dt
		var va=a.position.distance_to(prev_a)/dt
		var k=smoothstep(.07,.77,step)
		if detour and v>.07 and step<.92:
			var walk:Vector3=p.position-prev
			e.rotation.y=lerp_angle(e.rotation.y,atan2(-walk.x,-walk.z),minf(1.,dt*13.))
		elif detour:
			e.rotation.y=lerp_angle(e.rotation.y,hero_yaw,smoothstep(.91,1.,step))
		else:e.rotation.y=lerp_angle(yaw_e,hero_yaw,k)
		a.rotation.y=lerp_angle(yaw_a,anna_yaw,k)
		e.animate(dt,v,"walk" if v>.1 else "idle")
		a.animate(dt,va,"walk" if va>.1 else "idle")
		if g.r.place=="spring":props.boot(e,1. if g.r.step>0 else 0.)
		if carrying:g.water.portage(a,0,va)
		elif camera.film=="return_water":g.water.portage(e,1,v)
	e.rotation.y=hero_yaw
	a.rotation.y=anna_yaw
	p.facing=hero_yaw

func pour():
	var pot=props.kettle
	var origin:Vector3=pot.position+SET.WIRE
	var tip:Vector3=SET.SPOUT-SET.WIRE
	var above:Vector3=SET.MUG+Vector3(0,.288,0)
	var full_tilt:=.955
	var goal:=above-Basis(Vector3.BACK,full_tilt)*tip
	g.view(Vector3(.48,1.62,-1.81),Vector3(1.79,1.15,-.76),48.)
	await approach(Vector3(1.555,0,-.584),SET.BY_TABLE,0.,PI,1.17)
	var start=t
	var error:=0.
	var drops:=0
	var close=false
	while t<start+6.1:
		var dt=await camera.next()
		var age=t-start
		var reach=smoothstep(.04,.68,age)*(1.-smoothstep(5.08,5.71,age))
		var tilt=smoothstep(1.38,2.22,age)*(1.-smoothstep(3.81,4.48,age))
		var raise=smoothstep(.79,1.59,age)*(1.-smoothstep(4.38,5.03,age))
		var shift=smoothstep(1.06,2.19,age)*(1.-smoothstep(3.85,4.79,age))
		var position=origin.lerp(goal,shift)+Vector3.UP*(raise-shift)*.117
		pot.rotation.z=tilt*full_tilt
		pot.position=position-pot.basis*SET.WIRE
		e.animate(dt,0.,"idle")
		e.torso.rotation.x-=.142*reach
		e.head.rotation.x-=.28
		a.animate(dt,0.,"idle")
		a.head.rotation.x-=.14
		var gap=camera.contact(e,1,position,Vector3(-.11,-.17,-1.).normalized(),reach)
		if age>=.78 and age<5.04:error=maxf(error,gap)
		if age>1.46 and not close:
			close=true
			g.view(Vector3(.76,1.293,-1.679),SET.MUG+Vector3(.119,.224,-.014),37.)
		for i in props.drip.size():
			var bead=props.drip[i]
			var when:float=age-[2.29,2.81,3.39][i]
			bead.visible=when>=0. and when<.172
			if bead.visible:
				bead.position=pot.to_global(SET.SPOUT)-Vector3.UP*4.905*when*when
			if when>=.172 and drops<=i:
				drops+=1
				g.ambience.fx("leaf_drop",-10.,1.22+.09*i)
		if close and age>4.25:
			g.view(Vector3(.39,1.524,-1.419),Vector3(2.08,1.276,-1.33),53.)
	stats.kettle_gap=error
	stats.kettle_drops=drops

func _pail_bend(dt,depth):
	a.duck=depth
	a.animate(dt,0.,"idle")
	a.torso.rotation.x-=.13*depth
	a.head.rotation.x-=.28*depth

func doorway(leaving: bool):
	# The unladen hand opens the door. On the return trip Anna takes Emil's place.
	var house=g.stage._shell if leaving else g.stage.get_node("LoggingShelter")
	var door=house._door_hinge
	var start:Vector3
	if leaving:
		g.view(Vector3(1.497,1.41,.482),Vector3(-.92,.798,2.8),54.)
		var path:Curve3D
		var length:float=a.position.distance_to(SET.WAIT_OUT)
		if a.position.z<.35:
			path=Curve3D.new()
			path.add_point(a.position)
			path.add_point(Vector3(.064,0,.72))
			path.add_point(SET.WAIT_OUT)
			length=path.get_baked_length()
		await approach(Vector3(.217,0,2.97),SET.WAIT_OUT,PI,PI,maxf(1.11,length*.54),false,path)
		var from=t
		var sounded=false
		var error:=0.
		g.view(Vector3(-.26,1.09,1.79),Vector3(-1.63,.835,2.72),68.)
		while t-from<2.39:
			var dt=await camera.next()
			var age=t-from
			var grip=smoothstep(.06,.86,age)
			var up=smoothstep(1.11,2.10,age)
			_pail_bend(dt,.72*smoothstep(0.,.86,age)*(1.-up))
			e.animate(dt,0.,"idle")
			var aim=a.to_global(Vector3(-.389,.774,-.036))
			var target=SET.EMPTY.lerp(aim-SET.BAIL-SET.GRIP,up)
			props.pail.position=target
			var gap=g.water.grasp_bar(a,0,props.grip(),PI,grip)
			if grip>.999:error=maxf(error,gap)
			if age>=1.11:
				if not sounded:
					sounded=true
					g.ambience.fx("bucket",-13.,1.12)
				g.water.follow_bar(a,0,.025*sin(5.*up))
		stats.empty_grip=error
		start=p.position
		g.view(Vector3(-1.68,1.42,1.75),Vector3(.14,1.02,3.19),44.)
	else:
		var origin:Vector3=g.pts.cabin_origin
		g.view(origin+Vector3(2.14,1.53,2.55),origin+Vector3(-.13,1.02,.892),51.)
		await approach(origin+Vector3(-.93,.016,1.63),origin+Vector3(.184,.016,.69),0.,0.,1.39)
		start=a.position
	var actor=e if leaving else a
	var when=t
	var creak=false
	var error:=0.
	var initial:float=door.rotation.y
	house.set_process(false)
	while t-when<1.67:
		var dt=await camera.next()
		var age=t-when
		var reach=smoothstep(.04,.57,age)
		var swing=smoothstep(.68,1.64,age)
		var offset=Vector3(.026,0,.474) if leaving else Vector3(-.205,0,.52)
		var pos=start+offset*swing
		var body=p if leaving else a
		var speed=body.position.distance_to(pos)/dt
		body.position=pos
		e.animate(dt,speed if leaving else 0.,"walk" if leaving and speed>.17 else "idle")
		a.animate(dt,0. if leaving else speed,"walk" if not leaving and speed>.17 else "idle")
		if leaving:g.water.portage(a,0,0.)
		else:
			g.water.portage(e,1,0.)
			props.boot(e,1.)
		if age>=.68 and not creak:
			g.sfx("creak")
			creak=true
		door.rotation.y=lerpf(initial,-.53,swing)
		var handle=door.to_global(Vector3(1.068,1.10,-.191 if leaving else .191))
		actor.head.rotation.x-=reach*.178
		var gap=camera.contact(actor,0 if leaving else 1,handle,Vector3(0,-.21,1. if leaving else -1.).normalized(),reach)
		if reach>.999:error=maxf(error,gap)
	stats["depart_grip" if leaving else "return_grip"]=error

func pump():
	var b=props.base
	var base=b+SET.LANDING
	var here=b+Vector3(.985,.018,-.162)
	var beside=b+Vector3(-.654,.018,-.32)
	g.view(b+Vector3(-.57,1.39,-3.45),b+Vector3(.043,.88,-.19),42.)
	await approach(here,beside,PI*.5,-PI*.5,1.57,true)
	var origin:Vector3=props.pail.position
	var old_yaw:float=props.pail.rotation.y
	var start=t
	var miss:=0.
	var other:=0.
	var stroke:=0
	var lever=props.lever
	var wet=false
	var shot=0
	while t<start+13.46:
		var dt=await camera.next()
		var age=t-start
		var down=smoothstep(.13,1.14,age)*(1.-smoothstep(11.53,12.53,age))
		var reach=smoothstep(.52,1.39,age)*(1.-smoothstep(10.84,11.54,age))
		var grip=1.-smoothstep(11.,11.51,age)
		var work=clampf((age-1.63)/2.2,0.,4.)
		var pull=.5-.5*cos(TAU*work)
		lever.rotation.z=.18-.606*pull
		var handle=lever.to_global(SET.HANDLE)
		props.pail.position=origin.lerp(base,smoothstep(.07,1.29,age))
		props.pail.rotation=Vector3(0,lerp_angle(old_yaw,0.,smoothstep(.1,1.34,age)),0)
		props.bail.rotation.z=.84*smoothstep(1.25,1.93,age)
		_pail_bend(dt,.72*down)
		a.torso.rotation.z+=.058*down
		e.animate(dt,0.,"idle")
		e.torso.rotation.x-=(.101+.11*pull)*reach
		e.head.rotation.x-=.182*reach
		var gap=g.water.grasp_bar(e,0,handle,0.,reach,true)
		var gap_a=g.water.grasp_bar(a,0,props.grip(),props.pail.rotation.y,grip)
		if age>=1.6 and age<10.58:
			miss=maxf(miss,gap)
		if age<11.:other=maxf(other,gap_a)
		if work>stroke+.09 and stroke<4:
			stroke+=1
			g.ambience.fx("pump_iron",-9.,.97+.025*stroke)
		var stream=smoothstep(2.43,2.85,age)*(1.-smoothstep(10.1,10.66,age))
		var flinch=smoothstep(3.03,3.36,age)*(1.-smoothstep(3.88,4.53,age))
		e.hip[1].rotation.x-=.081*flinch
		e.leg[1].rotation.x-=.143*flinch
		e.head.rotation.x-=.14*flinch
		var shoe=e.boot[1].to_global(Vector3(0,-.023,-.112))
		var first=smoothstep(2.56,2.87,age)*(1.-smoothstep(3.43,3.82,age))
		props.fill(smoothstep(2.74,10.68,age),fposmod(age*2.64,1.)*stream)
		props.jet(stream*(.63+.37*pull),age,first,shoe)
		props.boot(e,smoothstep(2.86,3.47,age))
		if age>=2.47 and not wet:
			wet=true
			g.ambience.fx("spring_water",-8.)
		if age>2.54 and shot==0:
			shot=1
			g.view(b+Vector3(.75,.41,-1.89),b+Vector3(.481,.227,-.415),35.)
		elif age>4.03 and shot==1:
			shot=2
			g.view(b+Vector3(.66,1.15,-2.74),b+Vector3(.117,.837,-.27),44.)
		elif age>7.52 and shot==2:
			shot=3
			g.view(b+Vector3(-.19,.746,-1.185),b+Vector3(-.07,.363,-.565),38.)
		elif age>10.45 and shot==3:
			shot=4
			g.view(b+Vector3(-.38,1.38,-2.77),b+Vector3(.116,1.126,-.17),44.)
		if age>11.52:
			g.cast.aim(a,p.position,dt)
			g.cast.aim(e,a.position,dt)
	props.park(base)
	p.facing=e.rotation.y
	stats.pump_gap=miss
	stats.pail_gap=other
	stats.strokes=stroke
	stats.wet_shoe=wet and props.spot.visible and props.overshoe.visible

func inspect():
	var point=g.pts.lookout
	var near=point+Vector3(-1.19,0,.18)
	g.view(point+Vector3(-2.42,1.426,1.68),point+Vector3(-.62,1.21,-.23),46.)
	await approach(point,near,PI,PI,1.38)
	var start=t
	var shot=0
	var desk=convoy.DESK
	while t<start+17.62:
		var dt=await camera.next()
		var age=t-start
		e.animate(dt,0.,"idle")
		a.animate(dt,0.,"idle")
		props.boot(e,1.)
		var point_to=smoothstep(.07,.87,age)*(1.-smoothstep(2.77,3.68,age))
		a.upper[1].rotation.x=lerpf(a.upper[1].rotation.x,1.19,point_to)
		a.lower[1].rotation.x=lerpf(a.lower[1].rotation.x,.19,point_to)
		a.head.rotation.x-=.22
		e.head.rotation.x-=.215*smoothstep(.5,1.4,age)
		convoy.move_traffic(g,age,dt)
		if shot==0 and age>=1.42:
			shot=1
			g.view(point+Vector3(-.59,2.096,-1.32),desk+Vector3.UP,48.)
		if shot==1:
			g.cut_cam.position.y=point.y+2.096+.49*smoothstep(1.42,3.92,age)
			g.cut_cam.look_at(desk+Vector3.UP)
		if shot==1 and age>=4.24:
			shot=2
			g.view(desk+Vector3(-.42,1.69,-3.66),desk+Vector3(0,1.18,0),34.)
		if shot==2:
			g.cut_cam.position=desk+Vector3(-.42,1.69,-3.66).lerp(Vector3(-.36,1.71,-2.32),smoothstep(4.24,9.49,age))
			g.cut_cam.look_at(desk+Vector3(0,1.18,0))
		if shot==2 and age>10.77:
			shot=3
			g.view(desk+Vector3(8.94,4.83,-8.4),desk+Vector3(0,1.28,3.65),36.)
		if shot==3 and age<14.86:
			var pos:Vector3=convoy.vehicles[2].position
			g.cut_cam.look_at(Vector3(clampf(pos.x,-9.,10.)*.79,1.24,pos.z))
		if shot==3 and age>14.88:
			shot=4
			g.view(point+Vector3(-.35,1.54,2.12),point+Vector3(-.62,1.34,.02),39.)
		if age>15.35:
			g.cast.aim(e,a.position,dt*.68)
			if age>16.35:g.cast.aim(a,p.position,dt*.66)
	convoy.finish()
	p.facing=e.rotation.y
	stats.vehicles_seen=convoy.seen.size()
	stats.case_gap=convoy.check_error

func lift():
	var b=props.base
	var origin=b+SET.LANDING
	var stance=b+Vector3(-.502,.019,-.687)
	var at=b+Vector3(1.85,0,-.92)
	g.view(b+Vector3(-.61,1.74,-3.84),b+Vector3(.36,.73,-.29),45.)
	await approach(stance,at,-PI*.5,PI*.447,1.22)
	g.view(b+Vector3(.345,.944,-1.953),b+Vector3(.141,.592,-.38),49.)
	var start=t
	var miss:=0.
	var handed=false
	while t<start+4.33:
		var dt=await camera.next()
		var age=t-start
		var lean=smoothstep(0.,.65,age)*(1.-smoothstep(1.67,2.71,age))
		var grasp=smoothstep(.18,.864,age)
		var up=smoothstep(1.45,2.37,age)
		var rise=smoothstep(.868,1.46,age)
		var moving=smoothstep(2.46,4.22,age)
		var last=p.position
		p.position=stance.lerp(g.stage.track(180.32),moving)
		e.rotation.y=lerp_angle(-PI*.5,0.,smoothstep(2.49,3.54,age))
		var speed=last.distance_to(p.position)/dt
		e.animate(dt,speed,"crouch" if age>.076 and age<1.87 else ("walk" if speed>.12 else "idle"))
		props.boot(e,1.)
		e.head.rotation.x-=.175*lean
		g.cast.aim(a,p.position,dt)
		a.animate(dt,0.,"idle")
		props.bail.rotation.z=lerpf(.84,0.,rise)
		var desired=e.to_global(Vector3(.389,.769,-.036))
		props.pail.position=origin.lerp(desired-SET.GRIP-SET.BAIL,up)
		props.pail.rotation.y=lerp_angle(0.,e.rotation.y,up)
		var gap=g.water.grasp_bar(e,1,props.grip(),props.pail.rotation.y,grasp)
		if age>.861:
			miss=maxf(miss,gap)
			if age>1.45:
				g.water.follow_bar(e,1,.027*sin(e.step),props.pail.rotation.y)
		if age>.98 and not handed:
			handed=true
			g.ambience.fx("bucket",-12.,1.13)
		if age>1.52:
			g.view(b+Vector3(1.58,1.43,-3.47),p.position+Vector3(.318,.939,0),45.)
	p.place_at(p.position,0.)
	stats.lift_gap=miss
	stats.water_at_lift=props.level

func dry():
	# The arrival is shown once, before the table checkpoint. Only the stove and the last
	# motor in the valley carry over the cut from wet boots to sunset.
	var motor=AudioStreamPlayer.new()
	motor.stream=load("res://core/weather/truck.ogg").duplicate()
	motor.stream.loop=true
	motor.pitch_scale=.81
	g.stage.add_child(motor)
	motor.play()
	var end:=Vector3(-1.257,0,-2.16)
	var boot_start:=Vector3(.1,0,-1.97)
	g.view(Vector3(1.045,1.21,-2.057),Vector3(-.55,.96,.024),56.)
	g.anna.position=SET.BY_TABLE
	a.rotation.y=PI
	g.cast.orders.clear()
	g.cast.last.anna=a.position
	var lowered=false
	var stove=false
	var last=p.position
	while t<12.34:
		var dt=await camera.next()
		motor.volume_db=lerpf(-16.,-61.,smoothstep(1.6,10.1,t))
		var sun=smoothstep(4.8,10.95,t)
		props.sunbeam.light_color=Color("ffdaa9").lerp(Color("ff8938"),sun)
		props.sunbeam.light_energy=1.08+sun*.91
		props.dusk.position.x=-.65*sun
		if t<3.76:
			var bend=smoothstep(1.15,2.94,t)
			p.position=Vector3(lerpf(.124,end.x,bend),0,lerpf(2.29,end.z,smoothstep(.0,3.7,t)))
			e.rotation.y=.58*sin(bend*PI)
			var speed=p.position.distance_to(last)/dt
			e.animate(dt,speed,"walk" if speed>.15 else "idle")
			var aim=e.to_global(Vector3(.389,.763,-.036))
			g.water.grasp_bar(e,1,aim,e.rotation.y,1.)
			g.water.follow_bar(e,1,.059*sin(e.step))
			last=p.position
			if t>1.64:
				g.view(Vector3(-2.76,1.22,-.99),p.position+Vector3(.27,.81,0),48.)
		elif t<6.21:
			var down=smoothstep(3.8,4.77,t)
			var bend=1.-smoothstep(5.1,5.98,t)
			var release=smoothstep(4.9,5.61,t)
			e.animate(dt,0.,"crouch" if t<5.29 else "idle")
			e.head.rotation.x-=.18*bend
			props.park(Vector3(-.87,.257,-2.196).lerp(SET.STORED,down),1.48*release)
			g.water.grasp_bar(e,1,props.grip(),0.,bend)
			if t>=4.75 and not lowered:
				lowered=true
				g.ambience.fx("bucket",-8.,.86)
				g.sfx("stove")
			g.view(Vector3(-2.176,.666,-.964),SET.STORED+Vector3(.02,.46,0),44.)
		else:
			if not stove:
				stove=true
				p.place_at(boot_start,0.)
				e.rotation.y=0.
			e.animate(dt,0.,"idle")
			e.head.rotation.x-=.29
			var up=smoothstep(6.42,7.17,t)*(1.-smoothstep(9.68,10.38,t))
			e.hip[1].rotation.x+=.393*up
			e.leg[1].rotation.x-=.082*up
			e.boot[1].rotation.x+=.12*up
			e.boot[1].rotation.z+=.088*up*sin(4.76*t)
			if t<10.44:
				g.view(Vector3(-.58,.361,-2.234),Vector3(.18,.238,-2.29),41.)
			else:
				g.view(Vector3(-2.74,1.382,-.15),Vector3(.855,1.11,-2.17),48.)
				e.rotation.y=lerp_angle(0.,-PI/2,smoothstep(10.55,11.49,t))
				p.position=boot_start.lerp(Vector3(.06,0,-1.487),smoothstep(10.46,11.64,t))
		a.animate(dt,0.,"idle")
		props.boot(e,1.-smoothstep(6.82,9.76,t))
		g.cast.aim(a,p.position,dt)
	motor.stop()
	motor.queue_free()
	p.place_at(p.position,-PI/2)
	stats.put_down=lowered and props.pail.position.distance_to(SET.STORED)<.01
	stats.shoe_dry=not props.overshoe.visible

func pack():
	# Legacy saves from before the water walk still enter at the original bag step.
	if props.satchel==null:return
	var towel=props.towel
	var from:Vector3=towel.position
	var folded:=Vector3(1.895,1.185,-1.273)
	var to:=Vector3(1.936,1.068,-1.307)
	var start:Vector3=p.position
	var rustle=false
	while t<4.84:
		var dt=await camera.next()
		a.animate(dt,0.,"sit")
		e.animate(dt,0.,"sit")
		var reach=smoothstep(.37,1.17,t)*(1.-smoothstep(3.55,4.47,t))
		var raised=smoothstep(1.19,2.47,t)
		var slip=smoothstep(2.6,3.54,t)
		var fold=smoothstep(1.13,1.94,t)
		if t<1.1:
			g.view(Vector3(1.282,1.058,-.738),Vector3(1.895,.991,-1.364),34.)
		else:
			g.view(Vector3(.689,1.389,-.568),Vector3(1.837,1.076,-1.135),43.)
		p.position=start+Vector3(.086,0,-.174)*reach
		e.torso.rotation.x-=.274*reach
		e.torso.rotation.y-=.21*reach
		e.head.rotation.x-=.22*reach
		towel.scale=Vector3(1.-.54*fold,1.+2.62*fold,1.-.51*fold)
		towel.position=from.lerp(folded,raised).lerp(to,slip)+Vector3.UP*.081*sin(PI*raised)
		towel.rotation.z=fold*.199-slip*.114
		towel.visible=slip<.97
		var target=towel.position+Vector3(.012,.02,.048)
		var grip=camera.contact(e,0,target,Vector3(.12,.07,-.98).normalized(),reach)
		if reach>.99 and slip<.97:stats.towel_gap=maxf(stats.get("towel_gap",0.),grip)
		if fold>.52 and not rustle:
			rustle=true
			g.ambience.fx("paper",-15.,.73)
		if props.dusk!=null:props.sunbeam.light_energy=1.99*(1.-smoothstep(1.74,4.39,t))
	g.r.flags.towel_packed=true
	g.look_shot("table")
	if props.dusk!=null:props.dusk.hide()
	props.satchel.hide()
	stats.packed=rustle and not towel.visible
