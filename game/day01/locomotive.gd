extends "res://day01/set.gd"

# Local x is the running direction. The crank and both ends of the coupling
# rod are derived from distance travelled on the rail, not from the frame rate.
const STEEL = "303239"
const RUBBER = "20212b"
const BRASS = "b48e56"
const LINING = "af8246"
const WINE = "693331"
const DRIVERS = [-2.08,-.37,1.34,3.05]
const R = .831
var wheels := []
var bar
var steam := []
var light_halo

func build():
	rng.seed = 925
	b(0,1.27,0,10.46,.5,2.61,RUBBER)
	b(0,1.54,0,10.72,.13,2.89,STEEL)
	# Smoke box, firebox, lagging bands and pressure domes.
	cyl(1.1,2.59,0,2.08,7.33,2.08,STEEL,0,0,PI*.5)
	for x in [-2.32,-.97,.35,1.74,3.07,4.67]:
		cyl(x,2.59,0,2.17,.095,2.17,RUBBER,0,0,PI*.5)
	cyl(4.85,2.59,0,1.78,.25,1.78,RUBBER,0,0,PI*.5)
	cyl(5.01,2.59,0,1.16,.13,1.16,STEEL,0,0,PI*.5)
	cyl(5.1,2.59,0,.36,.21,.36,BRASS,0,0,PI*.5)
	cyl(3.63,3.91,0,.72,1.15,.72,RUBBER)
	cyl(3.63,4.47,0,.97,.23,.97,STEEL)
	cyl(3.63,4.31,0,.8,.056,.8,BRASS)
	for x in [-1.5,.52,1.84]:
		cyl(x,3.6,0,.79,.68,.79,STEEL)
		orb(x,3.91,0,.8,.3,.8,STEEL)
		cyl(x,3.69,0,.83,.078,.83,BRASS)
	# Cab roof and inset panes.
	b(-3.89,2.26,0,2.73,1.61,2.76,"282f31")
	b(-3.88,3.53,0,2.49,1.31,2.68,RUBBER)
	b(-3.91,4.19,0,3.33,.23,3.06,STEEL)
	b(-3.91,4.35,0,3.11,.17,2.51,STEEL)
	for s in [-1.,1.]:
		for i in 2:
			lit(-4.45+i*1.13,3.46,s*1.35,.94,.83,.04,"efaf62")
			b(-4.6+i*1.13,3.46,s*1.392,.06,.89,.053,STEEL)
		orb(-3.37,3.37,s*1.399,.37,.39,.035,RUBBER)
		b(-3.49,3.13,s*1.41,.65,.36,.041,RUBBER)
		b(-3.89,2.34,s*1.397,1.33,.55,.045,WINE)
		b(-3.89,2.34,s*1.426,.79,.075,.025,BRASS)
		b(-.06,1.64,s*1.42,10.25,.064,.054,WINE)
		for y in [2.11,2.66]:
			span(V(-2.8,y,s*1.16),V(4.44,y,s*1.16),.069,BRASS if y>2.22 else RUBBER)
			for i in 7:span(V(i-1.86,y-.218,s*.84),V(i-1.86,y,s*1.16),.042,STEEL)
		for i in 3:b(-5.05,.61+i*.31,s*1.45,.69,.091,.39,STEEL)
		b(4.62,.94,s*1.08,.86,.67,.45,STEEL)
		cyl(5.28,1.94,s*1.03,.55,.41,.55,RUBBER,0,0,PI*.5)
		lit(5.5,1.94,s*1.03,.029,.35,.36,"ffffdc")
		for i in 6:span(V(5.02,.97,s*i*.22),V(5.7,.23,s*i*.22),.066,STEEL)
	b(5.21,1.25,0,.29,.33,2.85,WINE)
	b(5.73,.27,0,.17,.12,2.93,RUBBER)
	light_halo=veil(V(5.56,1.94,1.06),Vector2(3.1,2.54),"ffe8ac",.72,0)
	veil(V(5.55,1.94,-1.06),Vector2(2.8,2.18),"ffe8ac",.64,0)
	veil(V(10.5,1.41,1.03),Vector2(2.8,10.4),"ffc265",.39,2,-1.69)
	# Driver spokes and a coupling rod on the camera side.
	for x in DRIVERS:
		var axle = _moving_part()
		axle.position=V(x,R,0)
		for s in [-1.,1.]:
			axle.cyl(0,0,s*1.08,2*R,.23,2*R,RUBBER,0,PI*.5)
			axle.cyl(0,0,s*1.2,1.48,.052,1.48,WINE,0,PI*.5)
			axle.cyl(0,0,s*1.24,1.32,.061,1.32,RUBBER,0,PI*.5)
			for j in 8:
				axle.b(0,0,s*1.29,.092,1.47,.075,"7e3d2f",0,0,j*PI/8)
			axle.cyl(0,0,s*1.36,.33,.14,.33,"998777",0,PI*.5)
		axle.flush()
		wheels.append(axle)
	bar = _moving_part()
	bar.b(.485,0,1.48,5.19,.132,.116,"aa9880")
	for x in DRIVERS:bar.cyl(x,0,1.51,.246,.13,.246,"bca37f",0,PI*.5)
	bar.flush()
	# Coal tender.
	b(-8.24,1.09,0,5.61,.52,2.78,STEEL)
	b(-8.24,2.12,0,5.26,1.79,2.6,"374041")
	b(-8.25,3.01,0,5.53,.18,2.76,RUBBER)
	for i in 74:
		var x=randf2(-10.67,-5.76)
		orb(x,randf2(3.,3.37),randf2(-1.,1.),randf2(.37,.69),.43,.53,tone("25272b",.13))
	for x in [-9.94,-8.64,-7.34,-4.27,4.55]:_bogie(x)
	for j in 7:_passenger_car(-18.62-14.68*j,j)
	for j in 39:
		var puff=veil(V(0,0,0),Vector2.ONE,"5b5350",.79,1,randf2(-3,3))
		steam.append([puff,(j+.11)/39.,randf2(-.4,.4)])
	for j in 16:
		var puff=veil(V(0,0,0),Vector2.ONE,"ffdbb3",.38,1,randf2(-3,3))
		steam.append([puff,(j+.1)/16.,randf2(-.4,.4)])
	finish()

func _moving_part():
	var part = preload("res://home/kit.gd").new()
	add_child(part)
	return part

func _bogie(x):
	for s in [-1.,1.]:
		cyl(x,.51,1.08*s,1.02,.23,1.02,RUBBER,0,PI*.5)
		cyl(x,.51,1.2*s,.68,.17,.68,"454244",0,PI*.5)
		b(x,.57,1.29*s,.48,.43,.18,STEEL)

func _passenger_car(x,index):
	place_at(x,0,0)
	b(0,1.1,0,14.23,.41,2.77,RUBBER)
	b(0,2.6,0,13.82,2.73,2.82,tone("3e4a47"))
	b(0,4.03,0,14.08,.29,3.05,STEEL)
	b(0,4.25,0,13.96,.25,2.52,STEEL)
	b(0,4.41,0,13.71,.14,1.87,STEEL)
	b(7.19,2.38,0,.82,2.25,1.82,RUBBER)
	for j in 4:
		cyl(-4.8+3.2*j,4.52,0,.47,.22,.47,STEEL)
	for side in [-1.,1.]:
		b(0,2.17,1.425*side,13.81,.065,.068,LINING)
		b(0,3.7,1.425*side,13.86,.066,.068,LINING)
		for end_x in [-6.1,6.1]:
			b(end_x,2.45,1.435*side,1.13,2.44,.05,"2d3935")
			b(end_x,1.22,1.56*side,1.24,.105,.34,STEEL)
		for j in 11:
			var w = j*1.22-6.1
			var tint = tone(pick(["ffd797","e69257","d7965a","eeb779"]),.14)
			lit(w,2.95,1.48*side,.93,1.04,.047,tint)
			b(w,3.25,1.516*side,.95,.047,.051,"564432")
			if rng.randf()<.74:
				var px=w+randf2(-.29,.29)
				orb(px,2.85,1.54*side,.28,.354,.062,"483737")
				orb(px-.058,2.52,1.56*side,.57,.46,.05,"443432")
		for k in [-1.,1.]:b(k*4.6,.76,side*1.18,3.3,.29,.44,"36343a")
	for j in [-5.6,-3.6,3.6,5.6]:_bogie(j)
	if index==0:b(-1,1.72,1.422,1.51,.28,.045,LINING)
	end()

func travel(t:float,speed:float):
	var angle=-speed*t/R
	for wheel in wheels:wheel.rotation.z=angle
	bar.position=V(.46*cos(angle),R+.46*sin(angle),0.)
	for i in steam.size():
		var item=steam[i]
		var vapor = i>=39
		var life = 1.22 if vapor else 4.63
		var age = fposmod(item[1]+t/life,1.)
		var bias = item[2]
		var r = ((.82 if vapor else 1.72)+(2.12 if vapor else 7.63)*age)*(1.-smoothstep(.78,1.,age))
		item[0].visible=r>.012
		item[0].scale=V(maxf(r*1.77,.01),maxf(.01,r*(1.+bias*.39)),1.)
		item[0].position=V(3.84-(speed+1.18)*age*life,(1.14 if vapor else 4.65)+age*(1.02 if vapor else 7.33)+age*bias*2.8,(1.62 if vapor else .0)+bias)
