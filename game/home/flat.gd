extends "kit.gd"

const FLOOR="604632"
const INK="28241f"
const OAK="775138"
const PINE="a68456"
const WALNUT="483127"
const EDGE="4c3930"
const PAPER="e7ce9b"
const GOLD="b69357"
const SHEET="c7b596"
const WINE="693831"

var door
var drawer
const PORTRAIT=Vector3(-.604,1.023,-2.089)

func create():
	# Plaster, exposed timber and a dado in the old apartment.
	b(0,-.14,0,15,.21,14,INK)
	collision(0,-.1,0,15,.2,14)
	for j in 70:
		for i in 6:
			var x=-7.5+3.*i-j%3*.91
			var z=-6.95+.20*j
			b(x,-.024,z,2.987,.046,.193,tone(FLOOR,.215))
			if i>0 and i<5:
				for k in 2: b(x+randf2(-.7,.7),.0001,z+randf2(-.07,.07),randf2(.12,1.3),.001,.007,tone(FLOOR,.32))
	b(0,4.25,0,15,.22,14,"9f977c")
	collision(0,4.32,0,15,.3,14)
	_wall(0,-6.85,0,15,true)
	for side in [-1,1]:
		_wall(side*4.23,6.85,PI,6.54)
		b(side*.95,1.5,6.55,.17,3,.38,EDGE)
	b(0,3.52,6.79,2,1.26,.3,EDGE)
	b(0,-.06,8.02,9,.12,3.65,OAK)
	b(0,2,9.79,9,4,.22,"70644d")
	b(0,.55,9.63,9,1.1,.16,WALNUT)
	lamp(-1.21,2.52,7.47,"ffc776",.82,4.)
	_wall(7.45,0,-PI*.5,14)
	_wall(-7.45,0,PI*.5,14)
	for x in [-4.8,0.,4.8]:
		_window(x,-6.55)
		b(x,4.03,0,.19,.3,13.65,EDGE)
	for x in [-2.69,2.69]:
		_wall(x,-5.48,PI*.5,2.7)
		_wall(x-.01,-5.48,-PI*.5,2.7)
		b(x,3.8,-1.72,.4,.55,5.,WALNUT)
		b(x,3.52,-1.72,.52,.11,5.,OAK)
		b(x,2.,.84,.36,4.,.36,EDGE)
		collision(x,2,.84,.38,4,.38)
		b(x,.4,.84,.49,.8,.49,WALNUT)
		b(x,.8,.84,.55,.1,.55,PINE)
		b(x,3.4,.84,.55,.18,.55,PINE)
	place_at(0,0,6.65,PI)
	_entrance()
	end()
	_rug(0,-1.8,4.,4.45,WINE)
	_rug(-4.8,-1.36,2.7,4.66,"454c41")
	_rug(0,3.92,2.24,4.4,"664032")
	_table(0,-2,2.64,1.38)
	_dining()
	place_at(-5.,0,-4.57,-.018)
	_table(0,0,2.46,.94)
	_chair(.28,1.02,-.29)
	_homework()
	end()
	place_at(-6.46,0,.01,0)
	_bed()
	end()
	place_at(5.,0,-4.58,.015)
	_table(0,0,2.6,1.1)
	_camera()
	end()
	place_at(5.,0,.94,-.14)
	_table(0,0,2.45,1.12)
	_chair(.74,1.18,.22)
	_sewing()
	end()
	for side in [-1,1]:
		place_at(side*6.76,0,4.77,-PI*.5*side)
		_shelf()
		end()
		place_at(side*7.11,2.06,1.68,-PI*.5*side)
		_painting(0,0,0)
		end()
		place_at(side*3.69,2.,6.51,PI)
		_painting(0,0,0)
		end()
		b(side*3.4,.1,5.23,.88,.2,.67,WALNUT)
		collision(side*3.4,.23,5.23,.88,.46,.67)
		b(side*3.4,.34,5.23,.87,.3,.64,tone(OAK))
		for dx in [-.29,.29]: b(side*3.4+dx,.265,5.23,.045,.57,.68,EDGE)
	# The eye is led back to the letter by the only lamp left on.
	cyl(0,3.49,-2,.024,1.08,.024,INK)
	shape("taper",0,2.87,-2,.69,.28,.69,"5c513d")
	cyl(0,2.75,-2,.715,.041,.715,GOLD)
	glow(0,2.7,-2,.25,.075,.25,"ffcb77",1.02)
	lamp(0,2.38,-2,"ffce86",1.84,5.1)
	for i in 106:
		var x=pick([-4.8,0.,4.8])+randf2(-1.1,1.1)
		var z=randf2(-6.2,-3.)
		orb(x,randf2(.47,3.68),z,.013,.013,.013,tone("fff6c5"))
	patina(true)
	flush()

func _wall(x,z,yaw,w,printed=false):
	place_at(x,0,z,yaw)
	b(0,2.,0,w,4.25,.21,"8e8267" if printed else "68705c")
	collision(0,2.,.065,w,4.25,.377)
	b(0,.59,.112,w,1.18,.043,EDGE)
	for k in int(w/.55):
		var u=-w*.5+.27+.55*k
		b(u,.6,.139,.503,.89,.019,tone("69533c"))
		b(u,.6,.158,.432,.81,.027,tone("584431",.14))
		for i in 3:
			# Age and moisture at seams.
			var y=rng.randf_range(1.44,3.47)
			b(u+randf2(-.215,.215),y,.107,.022,randf2(.1,.44),.009,tone("766a50" if printed else "5b6152"))
		if printed:
			for i in 6:
				b(u,1.43+.397*i,.11,.071,.071,.01,"75674f",0,0,.785)
		else:
			b(u,2.57,.114,.015,2.68,.009,"73735f")
	for y in [.06,1.17,3.87,3.99]: b(0,y,.178,w,.097,.147,OAK if y==1.17 else WALNUT)
	end()

func _window(x,z):
	place_at(x,0,z)
	collision(0.,1.822,.229,3.33,3.642,.574)
	b(0,2.315,0,2.36,2.61,.09,INK)
	glow(0,2.315,.065,2.14,2.39,.021,"f5deb2",.47)
	for i in 22:
		var u=randf2(-1.,1.)
		var y=randf2(.14,.63)
		b(u,1.11+y/2.,.084,randf2(.1,.19),y,.013,tone("a69779",.18))
	for u in [-1.095,0.,1.095]:
		b(u,2.315,.123,.112,2.58,.146,WALNUT)
		b(u-.012,2.315,.206,.032,2.58,.045,OAK)
	for u in [-.544,.544]: b(u,2.315,.112,.03,2.43,.042,EDGE)
	for y in [1.102,1.866,2.611,3.533]: b(0,y,.149,2.24,.066,.093,WALNUT)
	b(0,1.05,.18,2.57,.116,.58,OAK)
	b(0,3.681,.326,3.19,.05,.049,PINE)
	for side in [-1,1]:
		for i in 8:
			var sun=pick(["927a54","ab9166","c3a472"])
			var u=side*(.815+i*.097)
			var h=3.21-.09*abs(sin(i*.52))
			b(u,3.651-h*.5,.32+sin(i*1.73)*.065,.135,h,.091,sun,sin(i*1.73)*.71,0,-side*.06)
			orb(u,3.67,.31,.088,.098,.055,GOLD)
		b(1.2*side,1.69,.461,.712,.091,.039,GOLD)
	lamp(0,2.68,1.12,"ffdeb7",1.97,5.22)
	end()

func _entrance():
	# Stop the orbit at the door panel and coat hooks, not the plaster behind them.
	collision(.864,1.57,.262,4.146,3.14,.745)
	door=preload("kit.gd").new()
	add_child(door)
	door.position=V(-.86,0,6.36)
	door.place_at(.86,0,0,PI)
	door.b(0,1.4,0,1.73,2.8,.085,"332820")
	for x in [-.413,.413]:
		for y in [.65,1.986]:
			door.b(x,y,.063,.74,1.14,.05,OAK)
			door.b(x,y,.09,.627,1.042,.05,EDGE)
			door.b(x,y,.111,.51,.9,.03,WALNUT)
	door.b(-.66,1.09,.15,.18,.33,.048,GOLD)
	door.orb(-.66,1.09,.23,.122,.122,.19,GOLD)
	door.end()
	door.flush()
	glow(0,2.893,.31,1.66,.121,.044,"ecbd77",.4)
	lamp(0,2.61,1.3,"ffc776",.77,4.)
	b(1.97,1.71,.219,1.74,.18,.12,WALNUT)
	for i in 5:
		b(1.36+.32*i,1.66,.354,.056,.146,.213,GOLD)
	orb(2.,1.43,.443,.537,.48,.22,"3c403c")
	shape("taper",2.,.951,.43,.58,.91,.26,"464a42")
	for s in [-1,1]: b(2.+s*.21,1.125,.46,.14,.7,.21,"3d423d",0,0,s*.12)
	for u in [1.85,2.07]:
		orb(u,.089,.63,.17,.192,.321,"30231b")
		cyl(u,.19,.555,.164,.26,.18,"30231b")

func _rug(x,z,w,d,c):
	b(x,.009,z,w,.012,d,c)
	for side in [-1,1]:
		for a in [.098,.221]:
			b(x+side*(w/2-a),.017,z,.043,.005,d-.2,PINE)
			b(x,.018,z+side*(d/2-a),w-.2,.005,.043,PINE)
		for i in int(w*12.):
			b(x-w/2+.04+.083*i,.012,z+side*d/2,.041,.009,.17,tone(SHEET))
	for i in 5:
		for k in 4:
			var u=x+(i-2)*w*.153
			var v=z+(k-1.5)*d*.185
			b(u,.017,v,.168,.006,.168,"a1774c",.785)
			b(u,.021,v,.118,.005,.118,EDGE,.785)

func _table(x,z,w,d):
	collision(x,.418,z,w,.842,d)
	for s in [-1,1]:
		for r in [-1,1]:
			cyl(x+s*(w/2-.116),.398,z+r*(d/2-.093),.094,.796,.094,WALNUT)
			cyl(x+s*(w/2-.116),.23,z+r*(d/2-.093),.114,.089,.114,OAK)
		b(x,.673,z+s*(d/2-.064),w-.121,.162,.098,EDGE)
	b(x,.769,z,w,.067,d,WALNUT)
	for j in 5: b(x,.816,z+d*.2*(j-2),w,.042,d*.197,tone(OAK))

func _chair(x,z,a):
	place_at(x,0,z,a)
	collision(0,.47,0,.51,.94,.51)
	for s in [-1,1]:
		b(s*.203,.242,-.202,.055,.478,.055,WALNUT)
		b(s*.203,.484,.211,.056,.962,.052,EDGE)
	b(0,.459,0,.51,.07,.494,OAK)
	b(0,.902,.215,.487,.14,.061,OAK)
	for j in 3: b((j-1)*.114,.705,.214,.028,.38,.04,OAK)
	end()

func _dining():
	_chair(-1.69,-1.98,-PI*.55)
	_chair(.61,-.96,-.14)
	_chair(.11,-3.15,PI)
	b(0,.842,-2,.79,.009,1.37,SHEET)
	for x in [-.315,.315]:
		b(x,.849,-2,.021,.007,1.37,WINE)
		b(x,.716,-1.303,.021,.25,.026,WINE)
	b(0,.712,-1.308,.79,.25,.012,SHEET)
	drawer=preload("kit.gd").new()
	add_child(drawer)
	drawer.position=V(-.607,.65,-1.298)
	drawer.b(0,-.03,-.221,.867,.061,.457,OAK)
	drawer.b(0,0,0,.913,.185,.065,WALNUT)
	drawer.orb(0,0,.062,.06,.065,.087,GOLD)
	for i in 4:
		drawer.b(.077,.017+i*.007,-.201,.362,.005,.19,PAPER,randf2(-.15,.15))
	drawer.flush()
	for i in 8:
		b(.205,.858+i*.009,-2.22,.37,.008,.209,tone(PAPER),randf2(-.19,.19))
	b(.21,.932,-2.22,.02,.019,.24,WINE)
	b(.208,.942,-2.22,.41,.01,.02,"814c2c")
	# A much earlier studio card, separate from Anna's print of the brothers.
	# Keep the frame and its foot behind the writing area, with the print facing Emil.
	place_at(PORTRAIT.x,PORTRAIT.y,PORTRAIT.z)
	b(0,-.004,-.032,.284,.36,.026,WALNUT)
	b(0,-.004,-.015,.259,.335,.011,GOLD)
	b(0,-.004,-.007,.251,.326,.009,PAPER)
	b(0,-.171,-.077,.248,.027,.155,EDGE)
	end()
	var father=Sprite3D.new()
	father.name="AlekseiBauer"
	father.texture=preload("res://continuity/aleksei_print.png")
	father.pixel_size=.000444
	father.position=PORTRAIT
	father.modulate=Color("ddccb0")
	add_child(father)
	cyl(-.941,.928,-2.285,.129,.184,.129,"23242b")
	cyl(-.941,1.042,-2.285,.1,.06,.1,GOLD)
	beam(V(-.933,.972,-2.279),V(-.812,1.411,-2.343),.019,.019,INK)
	cyl(.88,.93,-1.63,.185,.191,.185,"a49e86")
	cyl(.88,1.028,-1.63,.164,.009,.164,"423932")

func _homework():
	b(-.06,.856,.09,.613,.023,.403,INK,-.067)
	for side in [-1,1]:
		place_at(-.066+side*.146,.876,.09,-.067)
		b(0,0,0,.278,.012,.376,PAPER)
		for j in 8:
			b(-.02,.01,.037*j-.141,randf2(.08,.208),.003,.004,"8d826a")
			if j<4: b(.091,.011,.037*j-.141,.023,.003,.006,EDGE)
		end()
	b(.373,.865,.113,.018,.019,.321,"b26732",-.54)
	for i in 4:
		b(-.757,.885+i*.075,-.139,.38,.073,.352,tone(pick([WINE,EDGE,"394744"])),.109*i)
	cyl(.823,1.012,-.131,.154,.352,.154,"353837")
	for i in 7:
		b(.81+randf2(-.061,.056),1.197,-.122,.019,.287,.019,pick([PINE,OAK,GOLD]),0,0,randf2(-.135,.23))

func _bed():
	collision(0,.387,0,1.506,.83,2.451)
	b(0,.373,0,1.482,.187,2.435,WALNUT)
	b(0,.564,0,1.452,.25,2.36,SHEET)
	b(0,.705,0,1.46,.079,2.33,PAPER)
	orb(0,.812,-.777,1.23,.204,.58,"e2cfa5",.117)
	for s in [-1,1]:
		b(0,.642,1.229*s,1.51,.348-.156*s,.094,EDGE)
		for r in [-1,1]:
			cyl(.706*r,.522-.102*s,s*1.236,.102,1.038-.207*s,.103,WALNUT)
			orb(.706*r,1.047-.207*s,s*1.236,.146,.149,.144,OAK)
	for i in 14:
		b(.055,.774+randf2(-.021,.026),-.21+i*.107,1.551,.118,.124,tone("526058"),-.06)
		b(.789,.585,-.21+i*.107,.108,.428,.127,tone("41514c"),0,0,.045)
	b(.048,.845,-.163,1.537,.084,.219,"ab9168",-.06)
	orb(.802,.13,.376,.389,.257,.341,"92664a")
	for i in 6:
		orb(.802+cos(i*1.047)*.156,.142,.376+sin(i*1.047)*.144,.08,.109,.089,"5d432e")

func _camera():
	b(.51,1.057,-.056,.675,.433,.41,EDGE)
	b(.51,1.209,-.034,.688,.18,.476,OAK)
	for x in [.306,.714]:
		b(x,1.031,.207,.067,.232,.032,WALNUT)
		b(x,1.074,.225,.077,.059,.042,GOLD)
	b(.51,1.384,-.04,.268,.051,.058,WALNUT)
	for x in [.404,.62]: b(x,1.323,-.04,.051,.098,.058,WALNUT)
	# Film tins, a strip of negatives and printed photos.
	for i in 4:
		var x=-.289-.15*i
		var z=-.109+sin(i*2.21)*.087
		cyl(x,.934,z,.138,.193,.138,INK)
		cyl(x,.933,z,.141,.088,.141,"c99641")
		cyl(x,1.041,z,.145,.028,.145,GOLD)
	for i in 3:
		place_at(-.43+i*.183,.842+i*.007,.241,randf2(-.3,.42))
		b(0,0,0,.263,.005,.181,PAPER)
		b(0,.004,-.006,.239,.005,.133,"594533")
		orb(0,.009,.029,.167,.009,.041,"99835e")
		orb(-.04,.012,-.019,.034,.005,.058,"ac996d")
		end()
	for i in 4:
		b(-.906,.857,i*.091,.122,.008,.084,"291d1a")
		b(-.906,.864,i*.091,.082,.002,.061,"794d37")

func _sewing():
	b(0,.867,0,.75,.06,.411,WALNUT)
	b(0,.916,0,.687,.036,.373,INK)
	shape("taper",.16,1.061,0,.221,.257,.181,INK)
	orb(.16,1.211,0,.205,.235,.18,INK)
	b(-.046,1.246,0,.464,.15,.144,INK)
	b(-.046,1.252,.075,.464,.016,.004,GOLD)
	cyl(-.25,1.208,0,.119,.235,.117,INK)
	cyl(-.25,1.016,0,.011,.184,.011,GOLD)
	cyl(.326,1.223,0,.31,.062,.31,INK,0,0,PI*.5)
	cyl(.328,1.223,0,.273,.064,.273,GOLD,0,0,PI*.5)
	cyl(.328,1.223,0,.21,.069,.21,INK,0,0,PI*.5)
	cyl(.069,1.374,0,.073,.143,.073,WINE)
	b(-.66,.926,.084,.857,.049,.544,"6e716b")
	for k in 6:
		var x=-.946+.104*k
		b(x,.895,.347,.111,.071,.435,tone("6e716b"))
		b(x,.697,.561,.11,.461,.061,tone("575e5e"))
		b(x,.532,.596,.109,.025,.015,PINE)
	for i in 5:
		cyl(.56+.119*i,.93,.29+sin(i)*.088,.094,.184,.094,pick([PINE,WINE,PAPER,"484f52",INK]))

func _shelf():
	collision(0,1.347,0,3.18,2.694,.65)
	b(0,1.347,-.257,3.18,2.694,.164,INK)
	for x in [-1.516,0.,1.516]: b(x,1.39,0,.078,2.778,.616,WALNUT)
	for j in 6:
		b(0,.201+j*.506,.017,3.114,.073,.641,OAK)
		if j==5: break
		for s in [-1,1]:
			var px=s*.757
			if (j+int(s*3))%3==0:
				b(px,.434+j*.506,.023,.954,.388,.411,tone(PINE))
				b(px,.437+j*.506,.236,.275,.106,.015,SHEET)
				continue
			for k in rng.randi_range(6,13):
				var h=randf2(.229,.439)
				var c=tone(pick(["523629","353c3d",WALNUT,PINE,WINE,"434636"]))
				b(px-.61+k*.096,.241+j*.506+h/2,.091,.09,h,.371,c)
				b(px-.61+k*.096,.297+j*.506,.281,.089,.018,.012,GOLD)

func _painting(x,y,z):
	b(x,y,z,1.223,1.013,.086,EDGE)
	b(x,y,z+.053,1.12,.917,.03,PINE)
	b(x,y,z+.082,1.054,.865,.02,"717773")
	orb(x,y+.121,z+.097,.332,.334,.017,PAPER)
	b(x,y-.24,z+.107,1.024,.335,.024,"384747")
	for i in 7: b(x-.39+i*.111,y-.15+sin(i)*.053,z+.128,.292,.013,.012,PINE)

