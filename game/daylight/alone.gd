extends "res://core/day05.gd"

## The final approach uses the November 18 threshold, on the same terrain.
const SLOPE = preload("res://daylight/path.gd")

var uphill=PackedFloat32Array()

func populate():
	super.populate()
	if r.place!="trail":return
	var shelter=preload("res://valley/hut.gd").mount(g.stage,g.pts.cabin_origin)
	shelter.set_door(false)
	# Cache metres along the climb once. The arrow can still lead each bend.
	uphill.resize(int(SLOPE.REVISIT_START-SLOPE.REVISIT_END)+7)
	uphill[0]=0.
	for i in range(1,uphill.size()):
		var at=SLOPE.REVISIT_END+i
		uphill[i]=uphill[i-1]+g.stage.track(at-1.).distance_to(g.stage.track(at))
	var z = [SLOPE.REVISIT_START,SLOPE.LOWER_TREE-.5,SLOPE.UPPER_TREE-.5][clampi(r.step,0,2)]
	g.player.place_at(g.stage.track(z),g.stage.heading(z,false))
	g.hero.gear("anna",false,f.get("repaired",false))
	g.hero.rotation.y=g.player.facing
	g.env.ambient_light_energy=.56
	g.env.ambient_light_color=Color("bac4c8")
	g.env.fog_light_color=Color("c1c6c9")
	g.env.fog_density=.013
	g.sun.light_energy=.59
	g.sun.light_color=Color("e2e0ce")

func arrive():
	if r.place!="trail":return super.arrive()
	# No subtitle, voice, title card or memory overlay. Tab can still recall the objective.
	notes.clean()
	notes.job="오두막으로 돌아가기"

func options():
	if r.place!="trail":return super.options()
	g.target="solo_end"
	g.goal="오두막으로 돌아가기"

func waypoint():
	if r.place!="trail":return super.waypoint()
	g.pts.water_turn=g.stage.track(maxf(SLOPE.REVISIT_END,g.player.position.z-6.4))
	return "water_turn"

func display(direction,prompt,threat):
	super.display(direction,prompt,threat)
	if r.place!="trail" or not is_instance_valid(notes):return
	var pos=g.player.position
	var u=clampf(pos.z-SLOPE.REVISIT_END,0.,uphill.size()-1.001)
	var index=floori(u)
	var run=lerpf(uphill[index],uphill[index+1],u-index)
	notes.metres=Vector2(run,pos.x-g.stage.center(pos.z)).length()

func walk(dt):
	if r.place!="trail":return super.walk(dt)
	var z=g.player.position.z
	if z<=SLOPE.REVISIT_END+.72:
		plot.tell([["fifth","threshold"],plot.go(5,"cabin")])
		return true
	if r.step==0 and z<SLOPE.LOWER_TREE-.31:
		r.step=1
		save()
	elif r.step==1 and z<SLOPE.UPPER_TREE-.31:
		r.step=2
		save()
	return false
