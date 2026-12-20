extends "kit.gd"

const DARK="292929"
const IRON="333432"
const GOLD="b28d50"
const BRASS="d1ac65"
const WHITE="dcc9a0"
const RED="8f2b29"
const WINE="5b1d1b"
const GREEN="434f47"
const STONE="948776"
const BAND="5b554d"
const EDGE="6d6050"
const GLASS="30393f"
const OAK="60402a"
const PINE="94714d"
const SAND="b4a78d"
const OLIVE="485248"
const WALNUT="4d3328"
const SLATE="47484a"
const COAL="373435"

var people
var returning=false
var entry_leaf
var post_lid
var post_origin
var walls=["9e8e74","936e55","7b8071","776750","87847a","a69781","876557","8e7864"]
var roofs=["53372d","4c4744","624236","404339","68473d"]
var tile=["665e55","72675c","72695f","7d7264","8c8172","777067"]

func create(actors,back):
	people=actors
	returning=back
	rng.seed=431191
	_ground()
	_hall()
	_seating()
	_frontages()
	_entry()
	_avenue()
	_square_bench()
	_set_dressing()
	_signs()
	patina(false)
	flush()

func _ground():
	b(-10,-.16,8,85,.278,79,"504941")
	collision(-10,-.12,8,85,.24,79)
	# Offset blocks continue into both alleys. Drain channels and curbs are flush.
	for row in 126:
		var z=-18.+row*.48
		var left=-15.28
		var count=35
		if z>18.5:
			left=-10.46
			count=13
		elif z< -6.1:
			left=-41.8
			count=65
		for i in count:
			var x=left+i*.92-row%2*.46
			b(x,-.041+randf2(-.002,.001),z,.913,.076,.469,tone(pick(tile),.056))
	for x in [-11.6,-5.64,5.64,11.6]:
		for j in 36:
			b(x,.001,-17.5+j,.361,.019,.991,tone(STONE))
		for s in [-1,1]:
			b(x+s*.254,.003,0,.125,.018,36,EDGE)
			for j in 4:
				b(x+s*.254,.013,-15+9*j,.124,.014,.673,IRON)
				for i in 7: b(x+s*.254,.024,-15.27+9*j+.094*i,.133,.014,.024,EDGE)
	for z in [-11.78,11.78]:
		for j in 30: b(-14.5+j,.008,z,.99,.019,.339,tone(STONE))
	for i in 48:
		var a=i*TAU/48.
		b(sin(a)*5.23,.008,cos(a)*5.23,.676,.023,.23,tone(STONE),a)
	for x in [-6.52,-4.08]:
		b(x,.006,29.4,.076,.022,22.6,"434041")
		b(x+.021,.019,29.4,.045,.009,22.6,"9c8b71")
	for z in [-9.51,-11.38]:
		b(-27.,.004,z,28,.027,.083,COAL)
		b(-27.,.019,z,28,.005,.047,"827767")
	for i in 315:
		var x=randf2(-14.5,14.5)
		var z=randf2(-15.,17.)
		if i%5==0:
			x=randf2(-9.,-.5)
			z=randf2(19.,38.)
		if i%6==0:
			x=randf2(-38.,-15.)
			z=randf2(-16.,-7.)
		b(x,.016,z,.087,.014,.033,tone(pick([RED,WHITE,EDGE,BRASS])),randf2(-3.,3.))
	for i in 70:
		var x=randf2(-15.,15.)
		var z=randf2(-15.,17.)
		b(x,.011,z,randf2(.1,.22),.008,.119,tone(SAND),randf2(-3.,3.))
	# Artificial limits behind solid architectural perimeters.
	collision(-12.8,5,-18.22,58,10,.5)
	collision(-40.81,5,-12.,.5,10.,12.)
	collision(-27.92,5,-6.17,26.5,10.,.37)
	collision(-15.3,5,6.1,.6,10.,24.8)
	collision(15.3,5,0,.6,10.,37.)
	collision(7.62,5,18.37,15.46,10.,.77)
	collision(-12.8,5,18.37,5.94,10.,.77)
	collision(-10.3,5,30.,.63,10.,24.)
	collision(.3,5,30.,.63,10.,24.)
	collision(-5,5,40.3,11.,10.,.75)

func _hall():
	# Silhouette, copper clock tower and flanking gables.
	b(0,6.74,-23.2,31.,13.5,10.12,"93846f")
	b(0,7.,-18.105,12.,14.,.66,"a29478")
	for side in [-1,1]:
		b(0,14.84,-23.08+side*2.78,31.56,.35,6.53,SLATE,0,side*.48)
		b(0,13.54,-23.08+side*5.34,32.,.32,.67,"4a4337")
		place_at(10.6*side,0,-18.1)
		for j in 3:
			for x in [-2.,0.,2.]: _sash(x,5.1+2.59*j,1.28,2.06,true)
		for i in 8: b(0,12.54+.25*i,.12,8.31-i*.989,.27,.476,tone(STONE))
		for s in [-1,1]: b(1.976*s,13.64,.37,4.68,.26,.47,SAND,0,0,-s*.451)
		cyl(0,13.27,.47,.934,.15,.934,EDGE,0,PI*.5)
		_arch(0,0,.14,4.44,2.2)
		for x in [-3.6,3.6]:
			b(x,6.29,.257,.683,12.62,.731,tone(STONE))
			b(x,1.17,.27,.996,2.34,.883,BAND)
		end()
	for y in [.34,4.31,12.37,13.25]:
		b(0,y,-17.66,31.01,.26,.55,EDGE)
		b(0,y+.183,-17.54,31.02,.13,.65,SAND)
	for i in [-2,-1,1,2]:
		var x=3.13*i
		b(x,7.12,-17.45,.751,12.62,.881,SAND)
		for p in 5: b(x-.25+p*.125,7.13,-16.993,.045,11.91,.067,STONE)
		for j in 4: b(x,12.71+.17*j,-17.374,.892+.13*j,.188,.957+.107*j,tone(STONE))
	# Clock hands are stopped at 12:05.
	b(0,16.89,-23.,6.76,8.75,6.76,"948a79")
	for y in [14.63,19.89,20.25]: b(0,y,-23.,7.31,.26,7.31,EDGE)
	for i in 4:
		place_at(0,17.31,-23.,i*PI*.5)
		cyl(0,0,3.392,4.44,.21,4.44,DARK,0,PI*.5)
		cyl(0,0,3.498,4.137,.196,4.137,"b5aa8b",0,PI*.5)
		for j in 12:
			var a=TAU*j/12.
			b(1.66*sin(a),1.66*cos(a),3.617,.122,.46,.052,EDGE,0,0,-a)
		b(0,.6,3.714,.129,1.28,.092,IRON)
		b(.414,.722,3.699,.086,1.713,.076,IRON,0,0,-.527)
		end()
	orb(0,20.838,-23.,7.678,5.652,7.678,"43534d")
	cyl(0,23.961,-23.,2.935,2.038,2.935,BAND)
	shape("cone",0,27.,-23.,4.16,4.68,4.16,"383f41")
	cyl(0,29.405,-23.,.171,2.284,.171,GOLD)
	orb(0,30.38,-23.,.512,.52,.512,BRASS)
	# Banner and the same statesman as on the road out of town.
	for x in [-6.35,-4.67,4.67,6.35]: _pennant(x,13.,-16.78,1.34,9.88)
	b(0,8.757,-16.785,6.012,8.464,.155,WINE)
	preload("portrait.gd").mount(self,V(0,8.76,-16.686),5.85,8.278,true)
	for y in [4.554,12.965]: b(0,y,-16.499,6.28,.091,.124,GOLD)
	# Podium and stage.
	b(0,.757,-15.,14.211,1.514,5.28,WINE)
	collision(0,.782,-15.,14.211,1.564,5.325)
	b(0,1.492,-15.,14.48,.152,5.4,OAK)
	for i in 34:
		var x=-6.96+i*.422
		b(x,.78,-12.331,.411,1.361,.067,tone(RED,.2))
	for y in [.194,1.343]: b(0,y,-12.247,14.216,.077,.072,BRASS)
	for x in [-5.,-2.5,0.,2.5,5.]:
		b(x,.756,-12.209,.8,.8,.086,WHITE,0,0,.785)
		b(x,.756,-12.151,.642,.642,.058,RED,0,0,.785)
		_seal(x,.741,-12.091,.641)
	for side in [-1,1]:
		for i in 7: b(side*(7.185+.277*i),.111*(7-i),-13.9,.293,.222*(7-i),1.78,EDGE)
		collision(side*8.044,.754,-13.9,1.985,1.512,1.812)
		for i in 3:
			cyl(side*(5.03+.62*i),3.87,-15.45-i*.52,.065,4.656,.065,GOLD)
			orb(side*(5.03+.62*i),6.28,-15.45-i*.52,.181,.194,.181,BRASS)
			_pennant(side*(5.03+.62*i),6.15,-15.45-i*.52,.61,3.467)
		for i in 3:
			people.add_person(V(side*(2.41+i*1.036),1.575,-14.081),PI+.122*side,1.03,13 if i==2 else 14,3 if i==2 else 4)
		for x in [5.68,6.561]:
			b(side*x,2.147,-13.109,.781,1.187,.842,"312b25")
			for y in [1.908,2.409]:
				cyl(side*x,y,-12.65,.465,.125,.465,DARK,0,PI*.5)
				cyl(side*x,y,-12.578,.24,.098,.24,IRON,0,PI*.5)
	b(0,2.044,-13.238,1.321,.932,.73,EDGE)
	b(0,2.526,-13.223,1.605,.134,.919,OAK)
	b(0,2.056,-12.844,1.127,.71,.055,RED)
	_seal(0,2.056,-12.801,.752)
	for s in [-1,1]:
		beam(V(s*.31,2.58,-13.247),V(s*.184,3.065,-13.516),.024,.024,IRON)
		orb(s*.184,3.065,-13.516,.11,.174,.105,COAL)
	people.add_person(V(0,1.567,-13.843),PI,1.048,15,2)

func _seal(x,y,z,w):
	for s in [-1,1]:
		b(x+s*.198*w,y+.054*w,z,w*.441,w*.079,.023,BRASS,0,0,s*.49)
		b(x+s*.172*w,y-.066*w,z,w*.351,w*.065,.023,GOLD,0,0,s*.47)
	b(x,y-.056*w,z+.016,w*.119,w*.481,.035,BRASS)
	b(x+.053*w,y+.151*w,z+.017,w*.173,w*.094,.039,BRASS)

func _pennant(x,y,z,w,h):
	place_at(x,y,z)
	b(0,.043,0,w+.286,.066,.066,GOLD)
	for i in 9:
		var dx=(i-4)*w/9.
		var depth=sin(1.55*i)*.032*w
		var len1=h-w*.27+abs(dx)*.57
		b(dx,-len1*.5,depth,w*.114,len1,.029,tone(RED,.14))
		if i in [1,7]: b(dx,-len1*.5,depth+.019,w*.025,len1,.027,GOLD)
	b(0,-w*.844,.052*w,w*.442,w*.442,.032,WHITE,0,0,.785)
	b(0,-w*.844,.061*w+.013,w*.39,w*.39,.036,RED,0,0,.785)
	_seal(0,-w*.844,.083*w+.031,w*.565)
	end()

func _seating():
	for block in [-1,1,2]:
		var count=6 if block!=2 else 5
		var cx=block*3.124 if block!=2 else 8.41
		for row in 14:
			var z=-8.362+1.34*row+(1.854 if block==2 else 0.)
			if row in [5,10]: continue
			var w=.676*count
			for k in 3: b(cx,.444,z-.157+k*.15,w,.066,.139,tone(OAK))
			for s in [-1,1]:
				b(cx+s*(w*.5-.31),.213,z,.093,.446,.389,IRON)
				b(cx+s*(w*.5-.31),.637,z+.189,.069,.482,.066,IRON)
			b(cx,.781,z+.209,w,.154,.066,tone(OAK))
			collision(cx,.421,z,w,.851,.471)
			for i in count:
				if rng.randf()<.04: continue
				var x=cx+(.5+i-count*.5)*.675
				people.add_person(V(x,.003,z),atan2(x,z+16)*.18+randf2(-.115,.115),randf2(.921,1.07),rng.randi_range(0,12))
	# Standing onlookers around the aisles, separated from the walking lanes.
	for i in 37:
		var x=randf2(11.2,13.43)
		var z=randf2(-10.,14.)
		if i>16:
			x=randf2(-3.6,10.7)
			z=randf2(12.91,16.46)
		people.add_person(V(x,0,z),atan2(x,z+16)+randf2(-.24,.24),randf2(.88,1.11),16 if i%4==0 else rng.randi_range(0,10),5 if i%4==0 else 1)
	# A ribbon of carpet keeps the center aisle open.
	b(0,.02,.13,1.72,.018,24.11,WINE)
	for s in [-1,1]: b(s*.728,.032,.13,.041,.014,24.09,GOLD)

func _arch(x,y,z,w,h):
	place_at(x,y,z)
	for s in [-1,1]:
		b(s*w*.5,h*.5,0,.358,h,.525,SAND)
		b(s*w*.5,.184,0,.499,.369,.682,BAND)
		b(s*w*.5,h,0,.452,.217,.643,SAND)
	for i in 21:
		var a=PI*(i+.5)/21.
		b(cos(a)*w*.5,h+sin(a)*w*.5,0,.36,w*.083,.567,tone(STONE),0,0,a)
	b(0,h+w*.5,.022,.36,.52,.674,SAND)
	end()

func _sash(x,y,w,h,fine):
	place_at(x,y,0)
	b(0,0,.048,w+.178,h+.206,.147,BAND)
	b(0,0,.135,w,h,.052,GLASS)
	for s in [-1,1]:
		for r in [-1,1]:
			b(s*w*.222,r*h*.235,.169,w*.412,h*.411,.023,tone(pick(["50575a","383e40","39464b","434745"])))
		b(s*w*.48,0,.194,.068,h,.084,"9c927d")
		b(0,s*h*.48,.194,w,.069,.084,"9c927d")
	b(0,0,.176,.067,h,.086,EDGE)
	b(0,.121,.191,w,.062,.069,EDGE)
	b(0,-h*.527,.135,w+.309,.149,.427,tone(STONE))
	if fine: b(0,h*.568,.187,w+.342,.159,.291,SAND)
	end()


func _frontages():
	# Shopfronts face into the square, away from the parallel lanes through town.
	_front(-15.2, -2.534,PI*.5,7.94,3,"photo")
	_front(-15.2,5.48,PI*.5,8.11,3,"door")
	_front(-15.2,13.82,PI*.5,8.89,2,"board")
	for i in 4:
		_front(15.2, -13.5+9.*i,-PI*.5,9.086,pick([2,3,4]),["stationer","board","tailor","bakery"][i])
	_front(4.31,18.22,PI,8.91,2,"bakery")
	_front(11.9,18.22,PI,6.83,3,"board")
	_front(-13.18,18.22,PI,6.75,2,"board")
	for i in 3:
		_front(-10.19,21.81+7.41*i,PI*.5,7.49,2+i%2,["bakery","board","tailor"][i])
		_front(.19,21.81+7.41*i,-PI*.5,7.49,2+(i+1)%2,["board","stationer","board"][i])
	_front(-5.,40.25,PI,10.52,3,"stationer")
	_front(-18.875,-18.,0.,7.62,3,"tailor")
	_front(-25.635,-18.,0.,6.19,4,"board")
	_front(-33.,-18.,0.,8.58,3,"house")
	_front(-39.45,-18.,0.,4.55,2,"door")
	for i in 3: _front(-19.444-8.59*i,-6.28,PI,8.63,2+i%2,["door","board","stationer"][i])
	_front(-40.889,-12.22,PI*.5,11.892,3,"door")

func _front(x,z,yaw,w,levels,kind):
	place_at(x,0,z,yaw)
	var h=4.43+levels*2.87+randf2(-.16,.225)
	var paint=pick(walls)
	var roof=pick(roofs)
	if kind=="house": paint="9f704e"
	if kind=="office":paint="928b78"
	var shutter=pick(["384849","534138",GREEN,"63493a"])
	b(0,h*.5,-3.67,w,h,7.34,paint)
	# Storefront panels stand in front of the structural wall.
	collision(0,1.79,.176,w,3.58,.746)
	b(0,1.77,-.023,w,3.54,.192,tone(paint,.2))
	b(0,.378,.036,w,.756,.239,BAND)
	# Eaves and slate rooftops.
	b(0,h+.964,-1.648,w,.23,4.81,roof,0,.485)
	b(0,h+.964,-5.768,w,.23,4.81,roof,0,-.485)
	for j in 10: b(0,h-.003+.194*j,.213-.376*j,w,.083,.133,tone(roof,.23),0,.485)
	b(0,h+2.074,-3.706,w+.056,.25,.38,tone(roof))
	var cx=w*.274
	b(cx,h+2.114,-2.12,.69,2.59,.764,"584435")
	b(cx,h+3.413,-2.12,.847,.174,.93,"393434")
	for dx in [-.19,.19]: cyl(cx+dx,h+3.793,-2.12,.286,.572,.29,"654338")
	for y in [.72,3.869,h-.176,h+.068]:
		b(0,y,.12,w,.159,.269,tone(BAND))
		b(0,y+.146,.188,w,.113,.321,tone(SAND))
	for s in [-1,1]:
		var px=(w*.5-.219)*s
		if levels>=3:
			for i in int(h/.516):
				b(px,.272+i*.516,.082,.381+.057*(i%2),.504,.208,tone(STONE))
		else: b(px,h*.5,.092,.278,h,.394,EDGE)
		if s==1:
			cyl(px-.32,h*.48,.278,.082,h*.954,.082,IRON)
			for i in 5: b(px-.32,.81+2.266*i,.246,.146,.064,.119,BAND)
			beam(V(px-.32,.216,.278),V(px-.32,.055,.554),.117,.122,IRON,"cyl")
	var n=maxi(2,roundi(w/2.58))
	for j in levels:
		for k in n:
			var dx=(k-(n-1)*.5)*w/n
			var y=5.453+j*2.869
			_sash(dx,y,1.064,1.786,j<2)
			if rng.randf()<.49:
				for side in [-1,1]:
					b(dx+side*.798,y,.146,.397,1.792,.108,shutter)
					for dy in 7: b(dx+side*.798,y-.755+.253*dy,.198,.371,.042,.033,tone(shutter,.22))
			if rng.randf()<.22:
				b(dx,y-.77,.279,1.399,.121,.081,PINE)
				b(dx,y+.06,.274,1.56,.193,.084,tone(OAK),0,0,.647)
				b(dx,y-.184,.299,1.343,.136,.057,tone(PINE),0,0,-.429)
			if j==0 and k==1 and kind in ["tailor","stationer","house"]:
				b(dx,y-.944,.464,2.016,.159,1.127,SAND)
				b(dx,y+.134,1.007,1.917,.072,.079,IRON)
				for p in 15: b(dx-.89+p*.126,y-.359,.999,.029,1.043,.028,IRON)
	for j in 23:
		var u=randf2(-.442,.442)*w
		var y=randf2(.478,h-.2)
		b(u,y,.008,randf2(.12,.476),randf2(.04,.152),.026,tone(paint,.207),0,0,randf2(-.034,.032))
	if kind=="office":
		b(0,2.08,.1,w-.37,3.3,.247,"70644f")
	elif kind in ["house","door"]:
		_door(0,0,kind=="house")
		for s in [-1,1]:
			_sash(w*.33*s,1.891,1.23,1.67,true)
			for j in 6: b(w*.33*s-.57+.23*j,1.899,.311,.023,1.733,.031,IRON)
	else:
		var sx=-w*.342
		_door(sx,0,false)
		var ww=w*.56
		var xu=w*.109
		b(xu,1.955,.163,ww,2.17,.242,"342e28")
		b(xu,1.955,.303,ww-.184,1.944,.085,GLASS)
		b(xu,1.314,.369,ww-.264,.812,.034,"44403a")
		for i in 4:
			b(xu+(.305-i*.203)*ww,2.454,.365,.199*ww,.751,.027,tone("506269",.169))
		for i in 5: b(xu+(.394-i*.197)*ww,1.95,.416,.069,2.082,.087,EDGE)
		b(xu,2.425,.44,ww,.077,.081,OAK)
		b(xu,.87,.364,ww+.058,.174,.39,STONE)
		var store={"bakery":"제 과 점","tailor":"재 단 소","stationer":"서 점","photo":"사 진 관"}.get(kind,"")
		if kind=="photo":
			_camera_window(xu)
		else:
			for i in 9:
				var u=xu+randf2(-.401,.401)*ww
				b(u,1.494,.383,randf2(.179,.399),randf2(.292,.712),.095,tone(pick([PINE,WHITE,RED,OLIVE])))
			for i in (6 if kind=="board" else 2):
				b(xu+randf2(-.233,.233)*ww,1.445+i*.177,.473+.017*i,randf2(1.427,2.145),randf2(.14,.237),.066,tone(pick([OAK,PINE,BAND])),0,0,randf2(-.7,.7))
		if not store.is_empty():
			b(xu,3.411,.285,ww,.649,.217,shutter)
			for s in [-1,1]: b(xu,3.401+s*.266,.406,ww-.065,.035,.047,GOLD)
			text(xu,3.403,.412,store,.372,WHITE)
		if kind in ["bakery","stationer"]:
			for j in 12:
				var ux=xu+(j-5.5)*ww/12.
				var textile=WHITE if j%2 else (WINE if kind=="bakery" else GREEN)
				b(ux,2.955,.876,ww/12.,.075,1.414,textile,0,.259)
				b(ux,2.617,1.536,ww/12.,.298,.056,textile)
	if kind not in ["office","house"]:
		_pennant(-w*.29,7.171,.433,.937,3.897)
		if kind=="board": _pennant(w*.29,6.861,.411,.844,3.152)
	end()


func _door(x,z,home):
	place_at(x,0,z)
	b(0,1.551,.194,1.952,3.109,.127,"41372e")
	var leaf=self
	if home:
		entry_leaf=preload("kit.gd").new()
		add_child(entry_leaf)
		entry_leaf.transform=stack.back()*Transform3D(Basis(),V(-.824,0,.268))
		entry_leaf.place_at(.824,0,-.268)
		leaf=entry_leaf
	leaf.b(0,1.414,.268,1.643,2.828,.121,EDGE)
	for s in [-1,1]:
		b(s*.914,1.533,.304,.157,3.066,.184,SAND if home else OAK)
		leaf.b(s*.36,1.899,.347,.598,1.541,.055,GLASS)
		for y in [.619,1.028,2.721]: leaf.b(s*.372,y,.351,.609,.153,.049,OAK)
		for y in [1.441,2.091]: leaf.b(s*.36,y,.392,.592,.053,.048,WALNUT)
		leaf.b(s*.367,1.824,.39,.052,1.579,.046,OAK)
	b(0,3.085,.268,2.061,.19,.351,SAND)
	leaf.b(.61,1.17,.417,.117,.285,.126,BRASS)
	leaf.orb(.61,1.181,.534,.091,.093,.136,GOLD)
	if home:
		entry_leaf.end()
		entry_leaf.flush()
	if home:
		b(1.43,1.637,.264,.691,.614,.104,"263535")
		text(1.43,1.641,.34,"17",.328,WHITE)
		b(0,3.281,.517,2.483,.117,1.326,EDGE,0,.127)
		glow(-1.33,2.383,.463,.231,.346,.144,"fed188",1.022)
		lamp(-1.338,2.29,.965,"f3b576",1.638,2.731)
		b(-1.33,2.591,.427,.36,.066,.319,IRON)
		b(-1.33,2.174,.427,.304,.055,.232,IRON)
		b(0,.04,.62,1.957,.079,.601,STONE)
		# A recessed brass flap and the three loose letters are separate from the facade.
		post_origin=stack.back()*V(-1.49,1.13,.524)
		place_at(-1.49,1.13,.524)
		b(0,0,-.153,.517,.48,.063,GREEN)
		for side in [-1,1]:
			b(side*.241,0,-.036,.037,.476,.248,IRON)
		b(0,-.202,-.028,.48,.073,.25,IRON)
		b(0,-.111,.084,.47,.204,.036,GREEN)
		b(0,-.12,.107,.342,.093,.014,BRASS)
		text(0,-.12,.119,"바우어",.061,DARK)
		b(0,.238,-.022,.551,.051,.323,EDGE)
		post_lid=preload("kit.gd").new()
		add_child(post_lid)
		post_lid.transform=stack.back()*Transform3D(Basis(),V(0,.207,.111))
		post_lid.b(0,-.104,0,.461,.21,.027,GREEN)
		post_lid.b(0,-.174,.018,.297,.021,.032,BRASS)
		post_lid.b(0,-.058,.017,.297,.024,.012,COAL)
		post_lid.flush()
		end()
		for x1 in [1.26,2.015]:
			shape("taper",x1,.228,.763,.478,.438,.476,"7d4b38",0,PI)
			for k in 15:
				beam(V(x1,.412,.763),V(x1+randf2(-.49,.49),randf2(.53,1.062),.763+randf2(-.31,.31)),.034,.069,tone("5e6038"))
	end()


func _camera_window(x):
	for x1 in [-1.39,1.44]:
		b(x+x1,2.025,.42,.924,1.823,.061,"222526")
		b(x+x1,1.94,.461,.683,1.063,.041,WHITE)
		b(x+x1,1.972,.486,.624,.908,.02,"78715e")
		orb(x+x1,2.062,.495,.242,.317,.015,"42372d")
		orb(x+x1,1.704,.496,.493,.341,.017,"4a4038")
	for side in [-1,1]:
		beam(V(x-.447+side*.266,.943,.797),V(x-.447,1.691,.617),.042,.052,OAK)
	b(x-.447,1.848,.622,.485,.346,.406,DARK)
	cyl(x-.447,1.855,.891,.187,.176,.184,IRON,0,PI*.5)
	cyl(x-.447,1.855,.984,.122,.033,.129,GLASS,0,PI*.5)
	for s in [-1,1]: b(x+.514+s*.167,1.16,.594,.047,.393,.264,OAK)
	b(x+.514,1.329,.594,.479,.077,.302,PINE)
	b(x+.514,1.114,.798,.477,.066,.252,PINE)
	collision(x,.734,.514,4.121,1.47,.7)
	text(x,2.707,.489,"F O T O",.351,WHITE)

func _entry():
	# Cracked brickwork obstructs a diagonal shortcut. The rails continue into the square.
	for i in 110:
		var x=randf2(-3.08,-.19)
		var z=randf2(18.7,23.7)
		var y=randf2(0.,.539)*maxf(0.,x+3.)
		b(x,y,z,.491,.263,.31,tone(pick(["85513b","5b342a",STONE,"64392e"])),randf2(-1.2,1.2),randf2(-.7,.5),randf2(-.7,.7))
	for j in 8:
		b(-1.037,1.635+j*.128,20.381+j*.091,3.3,.112,.182,tone(OAK),-.191,0,.426)
	collision(-1.431,1.19,21.2,2.82,2.38,4.5)
	for i in 14:
		b(-9.619,.231,23.2+i*.76,.651,.492,.73,tone(STONE))
	for z in [20.14,28.24,37.42]:
		_line(V(-9.57,7.448,z),V(-.334,7.09,z-2.5),13,1.)
	for u in [-8.723,-1.066]:
		for j in 4: _lantern(u,19.8+5.76*j)
	for i in 9:
		var x=-7.68 if i%2==0 else -3.88
		var path=11.415+randf2(-.29,.29)
		people.add_person(V(x+randf2(-.23,.23),0.,24.026+i*1.445),randf2(-.034,.034),randf2(.941,1.064),pick([0,2,4,7,9,12]),7,path)
		if i in [1,4,7]:
			people.add_person(V(x+.675,0.,24.09+i*1.445),0.,.747,pick([0,2,9]),7,path)
	for i in 6:
		people.add_person(V(11.514,0.,13.81+i*.61),.019*i,.97,pick([2,4,7,12]),7,16.-i*1.94)
	# A second file walks north past the family, opposite Emil on his return.
	for i in 5:
		var start=12.6+1.62*i
		var lane=-5.837 if returning else -8.057
		people.add_person(V(lane+.041*(i%2),0,start),0.,.98,[2,4,9,0,12][i],7,start+3.81-1.09*i)
	# Abandoned barriers, left and right of the player.
	for i in 6:
		place_at(-9.054,0,29.3+i*.595,randf2(-.31,.31))
		_crate(0,0,0)
		if i%3==0: _crate(0,.575,0)
		end()
	collision(-9.072,.57,30.75,.812,1.14,3.636)

func _avenue():
	_line(V(-29.,8.046,-6.69),V(-34.614,8.672,-17.42),15,1.19)
	for i in 5:
		_lantern(-16.43-5.652*i,-7.482)
	for i in 20:
		var x=randf2(-39.47,-20.92)
		var z=-16.79 if x> -30. else -7.602
		orb(x,.172,z,.755,.419,.625,tone("807256"),randf2(-.4,.431))
	for x in [-38.64,-25.71]:
		place_at(x,0,-15.115,randf2(-.32,.28))
		for dx in [-.656,0.,.714]: _crate(dx,0.,0.)
		_crate(.276,.61,.013)
		collision(0,.51,0.,2.137,1.081,.824)
		end()
	# Narrow supports left after a burst water main.
	for x in [-24.11,-24.611,-25.14]:
		beam(V(x,.018,-8.346),V(x,4.602,-6.703),.174,.221,tone(OAK))
	collision(-24.61,1.574,-7.352,1.381,3.155,1.896)
	for j in 4: b(-24.46,.68+j*.742,-8.16+j*.247,2.8,.184,.083,tone(PINE),0,0,randf2(-.063,.231))

# Board centre heights and pitch, ordered from the aisle towards the backrest.
const BENCH_SLATS=[Vector2(.368,-.33),Vector2(.408,-.30),Vector2(.432,-.066),Vector2(.436,0.)]

func _square_bench():
	# Leave the seat nearest the aisle empty for Emil.
	if returning:
		b(-6.459,.224,1.135,.517,.439,.303,EDGE)
		for side in [-1,1]:b(-6.459+side*.158,.22,1.135,.049,.449,.322,OAK)
		b(-6.459,.508,1.135,.183,.044,.04,DARK)
	# Roll off the two front boards under the knees. Keep the rear boards level.
	for i in BENCH_SLATS.size():
		var board=BENCH_SLATS[i]
		b(-9.974,board.x,6.815+.114*i,2.699,.062,.109,tone(OAK),0.,board.y)
	for x in [-11.067,-9.846,-8.799]:
		b(x,.18,7.022,.082,.36,.345,IRON)
		b(x,.681,7.252,.071,.512,.067,IRON)
	for j in 2:
		b(-9.974,.726+.157*j,7.243,2.718,.139,.072,tone(OAK))
	# The scripted sit moves over the rail only after the player has stopped.
	collision(-9.974,.447,7.026,2.718,.892,.567)
	if not returning:
		for i in 3:people.add_person(V(-10.683+i*.73,0,7.003),.078,1.,1+i)

func _crate(x,y,z):
	b(x,y+.291,z,.642,.574,.659,OAK)
	for s in [-1,1]:
		for j in 4:
			b(x,y+.081+j*.142,z+s*.33,.662,.126,.043,tone(PINE))
			b(x+s*.325,y+.081+j*.142,z,.042,.129,.649,tone(PINE))
		b(x,y+.302,z+s*.371,.763,.079,.052,BAND,0,0,.664*s)

func _line(a,d,count,drop):
	var last=a
	for i in count:
		var t=(i+1.)/count
		var pos=a.lerp(d,t)+V(0,-sin(t*PI)*drop,0)
		beam(last,pos,.026,.026,DARK)
		var u=(last+pos)*.5
		place_at(u.x,u.y,u.z,atan2(last.z-pos.z,pos.x-last.x),.17,randf2(-.178,.214))
		for j in 6:
			b(0,-.052-.087*j,0,.393-j*.056,.093,.017,RED if i%3 else WHITE)
		end()
		last=pos

func _lantern(x,z):
	place_at(x,0,z)
	cyl(0,.35,0,.256,.717,.256,IRON)
	cyl(0,1.975,0,.103,3.944,.103,IRON)
	for h in [.79,2.835,3.472]: cyl(0,h,0,.175,.089,.175,BAND)
	shape("taper",0,3.876,0,.398,.732,.398,"b79b69",0,PI)
	for s in [-1,1]:
		for t in [-1,1]:
			b(.139*s,3.895,.139*t,.029,.753,.031,DARK)
	shape("cone",0,4.333,0,.677,.318,.677,IRON)
	cyl(0,4.487,0,.034,.27,.034,BAND)
	orb(0,4.616,0,.089,.126,.088,GOLD)
	collision(0,1.772,0,.225,3.544,.223)
	end()

func _set_dressing():
	for x in [-12.,12.]:
		for z in [-14.481,14.361]:
			_lantern(x,z)
	for x in [-13.78,13.792]:
		for z in [-12.656,12.911]:
			_tree(x,z,randf2(5.6,7.53))
	for x in [-11.,11.]:
		_line(V(x*1.25,7.44,-13.912),V(x*1.29,6.914,13.76),31,.673)
	for side in [-1,1]:
		for i in 5:
			var x=side*(17.85+i*4.87)
			var z=-27.56-randf2(.54,10.)
			var h=randf2(10.,19.)
			b(x,h*.45,z,5.887,h,8.21,tone("635b50"))
			b(x-1.21,h,z,.58,4.135,.681,BAND)
			for k in 3: b(x+1.41*k-1.41,h*.8,z+4.147,.781,1.216,.112,GLASS)
			shape("cone",x,h,z,6.711,4.018,8.731,tone("454545"))

func _tree(x,z,h):
	place_at(x,0,z)
	cyl(0,.087,0,1.553,.188,1.552,EDGE)
	cyl(0,.19,0,1.368,.053,1.37,DARK)
	for i in 11:
		var a=i*TAU/11.
		b(cos(a)*.746,.243,sin(a)*.746,.221,.466,.42,tone(STONE),-a)
	collision(0,.763,0,.811,1.523,.8)
	shape("taper",0,h*.222,0,.452,.461*h,.449,OAK)
	for i in 14:
		var a=i*2.382
		var p=V(cos(a)*randf2(.53,1.862),h*randf2(.56,.79),sin(a)*randf2(.66,1.777))
		beam(V(0,h*.348,0),p,.139,.139,EDGE,"cyl")
		for k in 4:
			var v=p+V(randf2(-.615,.785),randf2(.447,1.477),randf2(-.571,.553))
			beam(p,v,.058,.054,OAK)
			for j in 4:
				var w=v+V(randf2(-.434,.459),randf2(-.167,.441),randf2(-.349,.472))
				beam(v,w,.022,.028,OAK)
				orb(w.x,w.y,w.z,.33,.156,.297,tone(pick(["996128","b67837","925433","70402a","a27b30"])),0,randf2(-.436,.41),randf2(-.672,.36))
	for i in 92:
		b(randf2(-2.418,2.525),.029,randf2(-2.075,2.371),.094,.011,.071,tone(pick([OAK,"b3662b","964928"])),randf2(-2.,2.),.11,randf2(-.32,.43))
	end()


func _signs():
	# Old street signs bracket the passage into the residential district.
	place_at(-13.65,0,-7.089,.398)
	_arrow("주 택 가",false)
	end()
	place_at(-29.43,0,-8.654,PI+.178)
	_arrow("중 앙 광 장",false)
	end()
	for x in [-12., -8.4]:
		b(x,.044,-8.442,1.98,.037,.215,tone(PINE))
		for s in [-1,1]:
			b(x-.798,.052,-8.442+s*.324,1.086,.052,.218,tone(PINE),s*.697)
	for x in [-18.,-21.,-27.,-33.]:
		cyl(x,.036,-12.71,.113,.082,.117,BAND)
		orb(x,.187,-12.71,.272,.297,.238,tone("6c6253"))
		orb(x+.167,.098,-12.78,.182,.196,.166,tone("605547"))

func _arrow(caption,right):
	cyl(0,1.367,0,.132,2.733,.131,"58452f")
	orb(0,2.841,0,.165,.23,.156,PINE)
	b(0,2.383,0,2.418,.647,.088,OAK)
	for s in [-1,1]:
		b(0,2.383+s*.282,.05,2.329,.025,.026,GOLD)
	var dir=1. if right else -1.
	text(-dir*.246,2.383,.082,caption,.296,WHITE)
	b(dir*.812,2.383,.071,.524,.056,.042,WHITE)
	for s in [-1,1]:
		b(dir*.989,2.383+s*.081,.082,.237,.056,.042,WHITE,0,0,-s*dir*.786)
	collision(0,1.367,0,.165,2.72,.169)

