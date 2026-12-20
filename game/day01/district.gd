extends "res://day01/set.gd"

const IRON = "22252d"
const SOOT = "272330"
var beams := []
var smoke := []
var embers := []
var blackout := []
var windows := []
var flashes := []
var wash

func build(_notes):
	rng.seed=7411
	illuminate("1d2c47","a6604c","615360",.009,"94a8c8",.32,"ff9a54",.54,V(-12,-152,0),54.)
	horizon("0c1924","33415d","c47855","e77848",V(.24,.082,-1),.18)
	for i in 5:
		var bank = preload("res://day01/set.gd").new()
		add_child(bank)
		windows.append(bank)
	for row in 5:
		var z=-7.-row*12.
		var count=5+row*2
		for j in range(-count,count+1):
			var x=11.*j+randf2(-1.6,1.6)+4.*(row%2)
			if row in [2,3]:
				_works(x,z,randf2(10.,18.))
			else:
				_house(x,z,randf2(8.,13.9)+row*.68,randf2(-.25,.25))
	_house(11.,2.3,16.5,-.17)
	_water_tower(-8.6,0.,-24.)
	for bank in windows:
		bank.finish()
		blackout.append([bank,1.49+.66*blackout.size()])
	for i in 27:
		b(i*9.-112,1,-88+randf2(-5,5),randf2(7,14),randf2(14,28),9,"473a3e")
	for chimney in [[-31.,-54.,24.],[-20.,-38.,22.],[-13.,-38.,28.],[-6.,-67.,25.],[9.,-44.,21.],[18.,-45.,29.],[32.,-61.,32.],[37.,-57.,26.]]:
		_stack(chimney[0],chimney[1],chimney[2])
	for source in [V(-22,17.,-42.),V(13.,18.,-32.),V(38,17,-73)]:
		var beam_node = veil(source,Vector2(8.4,49.),"ffecc4",.5,2)
		beams.append([beam_node,source])
		veil(source,Vector2(5,5),"fff0be",.68,0)
	for p in [V(8,16,-58), V(-26,14,-36),V(27,14,-27)]:
		veil(p,Vector2(27,15),"f45b29",.63,0)
		var f = veil(p,Vector2(34,34),"ffb561",.96,0)
		flashes.append(f)
	wash = light_at(V(-6,18,-24),"ff743d",0,36)
	# Closest roof, gutter, gutter pins, chimney pots and lines frame the town.
	place_at(-10,0,4.1,-.18)
	b(0,7.5,0,10,14.,7.5,"80534a")
	for s in [-1.,1.]:
		b(0,15.35,s*1.99,10.6,.38,4.65,"242732",0,.49*s)
		for k in 16:b(-5.+k*.66,15.47,s*1.99,.047,.24,4.67,"34373c",0,.49*s)
		b(0,14.29,s*4.,10.71,.35,.21,IRON)
	for x in [-2.3,.5]:
		b(x,16,.25,1.24,3.33,1.01,"673f37")
		b(x,17.61,.25,1.42,.27,1.23,"34343a")
		for dx in [-.29,.29]:cyl(x+dx,18.,.25,.37,.66,.37,SOOT)
	end()
	for s in [-1.,1.]:
		cyl(9.9*s,9,5.,.29,18,.29,IRON)
		for i in 2:
			b(9.9*s,17.6-i*.77,5.,2.05,.116,.141,IRON)
			for n in [-.72,0,.72]:cyl(9.9*s+n,17.78-i*.77,5.,.12,.37,.124,SOOT)
	for i in 2:
		wire(V(-9.9,17.92-i*.77,5),V(9.9,17.92-i*.77,5),1.74+.21*i,.024,IRON)
	for i in 36:
		var p=V(randf2(-14,14),randf2(11,24),randf2(-10,7))
		embers.append([veil(p,Vector2(.09,.08),"ffca74",.87,0),p])
	finish()

func _water_tower(x,y,z):
	place_at(x,y,z)
	for dx in [-1.34,1.34]:
		for dz in [-1.34,1.34]:
			span(V(dx*1.64,6.,dz*1.64),V(dx,18.5,dz),.26,IRON)
			span(V(dx*1.39,12.,dz*1.39),V(-dx,18.5,dz),.12,IRON)
	cyl(0,20.,0,5.,3.8,5.,"4c3740")
	for h in [18.1,18.5,20.8,21.6]:cyl(0,h,0,5.11,.12,5.11,IRON)
	shape("cone",0,22.58,0,5.97,1.65,5.97,"282533")
	cyl(0,18.,0,5.72,.16,5.72,IRON)
	for s in [-1.,1.]:span(V(-2.7+s*.242,14.,.03),V(-2.7+s*.242,22.,.03),.06,IRON)
	for k in 21:b(-2.7,14.+k*.393,.03,.55,.054,.065,IRON)
	end()

func _house(x,z,h,angle):
	place_at(x,0,z,angle)
	var plaster=tone(pick(["8c7366","73504a","7b6761","71635a"]))
	b(0,h*.5,0,10.27,h,7.9,plaster)
	b(0,h-.18,0,10.6,.34,8.21,"503f3a")
	for k in 7:b(0,h-.16+k*.19,0,10.47,.217,7.53-1.016*k,"594344")
	for s in [-1.,1.]:
		b(0,h+.64,2.05*s,10.85,.36,4.54,tone("39303a"),0,s*.357)
		b(2.83*s,h+1.8,.67,.82,2.,1.08,"70463a")
		b(2.83*s,h+2.75,.67,1.,.29,1.26,"473336")
	b(0,h+1.45,0,10.82,.16,.31,"302631")
	for i in 3:
		var y=h-1.96-i*2.82
		for j in range(-1,2):
			var dz=j*2.17
			b(-5.16,y,dz,.11,1.79,1.12,IRON)
			b(-5.21,y-.94,dz,.24,.11,1.36,"614339")
			if rng.randf()<.62:
				var lights=windows[rng.randi_range(0,4)]
				lights.stack=stack.duplicate()
				for k in [-1.,1.]:lights.lit(-5.24,y,dz+k*.24,.04,1.53,.41,"e79b5c")
	for col in range(-2,3):
		for row in 3:
			var px = col*1.88
			var y = h-1.88-2.89*row
			if y<1:continue
			b(px,y,3.99,1.22,1.92,.14,IRON)
			b(px,y-.98,4.07,1.39,.14,.29,"715247")
			if rng.randf()>.37:continue
			var bank=windows[rng.randi_range(0,4)]
			bank.stack=stack.duplicate()
			for k in [-1.,1.]:bank.lit(px+k*.26,y,4.08,.436,1.63,.035,pick(["ffbe6f","fdd399","daa364"]))
	end()

func _works(x,z,h):
	place_at(x,0,z,.06)
	b(0,h*.5,0,10.92,h,10.4,tone("674c48"))
	for i in 3:
		b(3.67*i-3.67,h+.73,0,4.15,.29,10.55,"30323c",0,0,.46)
		b(3.67*i-2.02,h+.66,0,.2,1.76,10.49,"514449")
		for j in 10:
			var extent=3.52-.348*j
			b(3.67*i-1.88-.5*extent,h+.14*j,0,extent,.18,10.41,"53414a")
	for col in 6:
		var dx=col*1.7-4.25
		b(dx,h-2.5,5.3,1.5,3.45,.25,IRON)
		if rng.randf()>.74:continue
		var bank=windows[rng.randi_range(0,4)] if rng.randf()<.82 else self
		bank.stack=stack.duplicate()
		for i in 3:
			bank.lit(dx,h-1.41-i*1.12,5.441,1.34,.97,.04,tone("db8b45",.2))
		b(dx,h-2.5,5.47,.12,3.45,.09,IRON)
	end()

func _stack(x,z,h):
	place_at(x,0,z)
	shape("taper",0,h*.5,0,2.67,h,2.67,"784236")
	for i in 6:
		var y=h-i*1.49
		var w=1.8+i*.067
		cyl(0,y,0,w,.23 if i>0 else .52,w,IRON)
	cyl(0,h+.31,0,1.46,.3,1.46,SOOT)
	end()
	for j in 13:
		var origin=V(x,h+.04,z)
		var billow=veil(origin,Vector2(5.,5.),"241f2b",.63,1,randf2(-3,3))
		smoke.append([billow,origin,(j+randf2(.0,.4))/13.])

func frame(t,host):
	clouds.set_shader_parameter("sky_clock",t)
	var u = clampf(t/5.6,0.,1.)
	var pos = V(-4.1+8.2*u,16.83+4.8*u,19.1-4.3*u)
	var focus=V(-2.3+5.*u,15.4+3.75*u,-31.2)
	host.view(position+pos,position+focus,37.6+3.2*u)
	for item in blackout:item[0].visible=t<item[1]
	for i in beams.size():
		var a = .85*sin(.78*t-.54+i*2.14)
		beams[i][0].position=beams[i][1]+V(-sin(a),cos(a),0)*24.5
		beams[i][0].rotation.z = a
	for item in smoke:
		var age=fposmod(item[2]+t*.098,1.)
		var w=(2.71+age*10.4)*(1.-smoothstep(.73,1.,age))
		item[0].scale=V(maxf(.01,w*1.8),maxf(.01,w),1.)
		item[0].position=item[1]+V(-age*(8.+19.*age),age*(9.4+sin(item[1].x)*2.85)+sin(item[2]*21.)*age,0.)
	for item in embers:item[0].position=item[1]+V(-t*1.2,.39*t+.22*sin(t*2.+item[1].x),0)
	for i in flashes.size():
		var strike=t-[.72,2.31,4.18][i]
		var f=0. if strike<0 else exp(-strike*3.3)
		flashes[i].scale = Vector3(39,32,1)*maxf(.01,sqrt(f))
		flashes[i].visible=f>.01
		if i==1:wash.light_energy=280*f
