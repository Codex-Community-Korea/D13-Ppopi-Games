extends RefCounted

const CENTER:=Vector3(0,0,-1.10)
const HALF:=Vector3(.62,0,1.25)
const BOTTOM:=-1.46
var center:Vector3
var coffin:Node3D
var lid:Node3D
var rests:Node3D
var closing:=true
var straps:Array[Node3D]=[]
var strain:=1.0
var spade:Node3D
var working:=false
var shovel_weight:=0.0
var bend:=0.0
var fill:Node3D
var dirt:Node3D
var clods:Array[Node3D]=[]
var piles:Node3D

# The level floor really stops at the lip. Four slabs and a recessed bed leave
# a 1.24 x 2.50 metre opening. The plug stays in place on subsequent visits.
static func ground(stage,post:Vector3):
	var p:=post+CENTER
	for side in [-1,1]:
		var x:float=p.x+side*HALF.x
		var z:float=p.z+side*HALF.z
		stage._block(Vector3((x+side*34)*.5,-.76,0),Vector3(34-side*x,1.52,68),0x736d53,"soil")
		stage._block(Vector3(p.x,-.76,(z+side*34)*.5),Vector3(2*HALF.x,1.52,34-side*z),0x736d53,"soil")
		for i in 6:
			var y:float=-.13-i*.254
			var c:int=[0x5e5039,0x59452f,0x54412e,0x4d3c2d,0x46372a,0x362a21][i]
			stage._box(p+Vector3(side*.619,y,0),Vector3(.014,.258,2.5),c,"soil")
			stage._box(p+Vector3(0,y,side*1.249),Vector3(1.24,.258,.014),c,"soil")
	stage._box(p+Vector3.UP*(BOTTOM-.035),Vector3(1.24,.07,2.5),0x30241e,"soil")
	stage._flush()
	stage._part("BurialSoil",p)
	stage._box(Vector3(0,-.28,0),Vector3(1.238,.56,2.498),0x736d53,"soil")
	stage._flush()

func _join(stage,part:Node3D,parent:Node3D):
	stage._flush()
	part.reparent(parent,false)

func _build(s):
	var stage=s.g.stage
	center=s.POST+CENTER
	fill=stage.get_node("BurialSoil")
	coffin=stage._part("AnnaCoffin",center+Vector3.UP*.17)
	stage._box(Vector3(0,.036,0),Vector3(1.02,.072,2.23),0x573c29)
	for side in [-1,1]:
		for i in 3:
			var y:=.146+i*.153
			stage._box(Vector3(.479*side,y,0),Vector3(.04,.151,2.19),0x795538)
			stage._box(Vector3(0,y,1.086*side),Vector3(.97,.151,.039),0x715035)
		for z in [-.91,.91]:
			stage._box(Vector3(.501*side,.285,z),Vector3(.027,.44,.095),0x563a26)
	stage._flush()
	lid=stage._part("CoffinLid",Vector3(0,.18,.715))
	for j in 5:
		stage._box(Vector3(.20*(j-2),.553,0),Vector3(.198,.061,2.23),[0x936c48,0x896244,0x906744,0x926e50,0x876141][j])
	for z in [-.82,.82]:
		stage._box(Vector3(0,.603,z),Vector3(.96,.04,.12),0x67492e)
		for x in [-.39,.0,.39]:
			stage._item("tube",Vector3(x,.627,z),Vector3(.024,.009,.024),0x413828,"steel")
	_join(stage,lid,coffin)
	rests=stage._part("Crossbars",center)
	for z in [-.84,.84]:
		stage._box(Vector3(0,.085,z),Vector3(1.59,.17,.14),0x503729)
	stage._flush()
	# Retain the same shroud and wool inside the wooden case through interment.
	s.bier.get_node("AnnaSheet").reparent(coffin,false)
	s.cloth.reparent(coffin,false)
	s.bier.hide()
	for side in [-1,1]:
		for i in 2:
			var strap=stage._part("Webbing",Vector3.ZERO)
			stage._box(Vector3.ZERO,Vector3(.024,1,.066),0x967553,"cloth")
			stage._flush()
			strap.hide()
			straps.append(strap)
	spade=stage._part("GravesideSpade",Vector3.ZERO)
	spade.rotation_order=EULER_ORDER_ZXY
	stage._box(Vector3.ZERO,Vector3(.238,.04,.30),0x48413b,"steel")
	stage._stem(Vector3(.12,0,0),Vector3(1.22,.03,0),.043,0x886039,"tube","wood")
	stage._stem(Vector3(1.22,.03,-.103),Vector3(1.22,.03,.103),.045,0x62442d,"tube","wood")
	stage._flush()
	dirt=stage._part("SpadeSoil",Vector3(0,.066,0))
	stage._item("pebble",Vector3.ZERO,Vector3(.27,.15,.28),0x68503a,"stone")
	_join(stage,dirt,spade)
	spade.hide()
	for i in 9:
		var clod=stage._part("Earth",Vector3.ZERO)
		stage._item("pebble",Vector3.ZERO,Vector3(.125,.09,.107)*(1.-.05*i),0x694f36 if i%2 else 0x58412f,"stone")
		stage._flush()
		clod.hide()
		clods.append(clod)
	piles=stage._part("FirstEarth",center+Vector3.UP*(BOTTOM+.604))
	for i in 6:
		stage._item("pebble",Vector3(.15+.09*sin(i*3.0),0,.22+.16*cos(i*2.0)),Vector3(.31,.16,.32),0x5f4936,"stone")
	stage._flush()
	piles.hide()

func _hand(actor,side:int,to:Vector3,w:float,s):
	if actor.kind=="baker":
		s.Contact.aim(actor,side,to,Vector3.DOWN,w,"grip")
	else:s._touch(actor,side,to,w)

func pose(s):
	var g=s.g
	g.hero.head.rotation.x-=.38
	for j in 2:
		var side:=float(2*j-1)
		var actor=g.npcs["clerk" if j==0 else "bearer"]
		actor.rotation.y=side*PI*.5+(.47 if working and j==1 else 0.)
		if j==0 and actor.kind=="baker":
			s._drape(actor)
			if strain==0.:
				actor.upper[0].rotation.x=.1
				actor.lower[0].rotation.x=.42
		actor.head.rotation.x-=.23
		for i in 2:
			var z:=side*(1-2*i)*.245
			if closing:
				var edge:=lid.to_global(Vector3(.47*side,.589,z+.08-.77*lid.position.z))
				_hand(actor,i,edge,1.,s)
			elif strain>0.0:
				var a:=center+Vector3(.52*side,coffin.position.y+.007,z)
				var hand:=center+Vector3(side*.70,.89-bend*.38,z)
				var b:=a.lerp(hand,strain)
				var strap:=straps[j*2+i]
				strap.transform=Transform3D(Basis(Quaternion(Vector3.UP,(b-a).normalized())).scaled_local(Vector3(1,maxf(.001,a.distance_to(b)),1)),(a+b)*.5)
				_hand(actor,i,hand,minf(1,strain*4),s)
			if j==1 and working:
				var handle:=spade.to_global(Vector3(.92 if i==0 else .52,.025,0))
				s._touch(actor,i,handle,shovel_weight)

func _scoop(s):
	var g=s.g
	working=true
	spade.position=center+Vector3(.30,.26,.25)
	spade.rotation.z=.73
	spade.show()
	var scoop=g.create_tween().set_trans(Tween.TRANS_SINE)
	scoop.tween_property(self,"shovel_weight",1.,.47)
	scoop.tween_property(spade,"position",center+Vector3(.15,.56,.24),.93)
	scoop.parallel().tween_property(spade,"rotation:z",.42,.93)
	scoop.parallel().tween_property(self,"bend",.25,.93)
	scoop.tween_property(spade,"rotation:x",1.35,.47)
	await scoop.finished
	dirt.hide()
	var fall=g.create_tween().set_parallel()
	for i in clods.size():
		var c:=clods[i]
		c.position=spade.position+Vector3(.07*sin(i*3.),0,.07*cos(i*2.))
		c.show()
		var target:=piles.position+Vector3(.10*sin(i*3.),.03,.22+.15*cos(i*2.))
		fall.tween_property(c,"position",target,.49).set_delay(i*.023).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await s._pause(.49)
	g.ambience.fx("gravel",-16,.75)
	piles.scale=Vector3.ONE*.12
	piles.show()
	var grow=g.create_tween()
	grow.tween_property(piles,"scale",Vector3.ONE,.38)
	await grow.finished
	await s._pause(.61)

func inter(s):
	var g=s.g
	_build(s)
	s.action="farewell"
	bend=.42
	s.bearing=false
	var emil:Vector3=s.END+Vector3(-.14,0,.13)
	g.player.place_at(emil,0)
	g.hero.rotation.y=0
	for j in 2:
		var id:="clerk" if j==0 else "bearer"
		var side:=float(2*j-1)
		var actor=g.npcs[id]
		actor.position=center+Vector3.RIGHT*side*.959
		actor.rotation.y=side*PI*.5
		g.last_pos[id]=actor.position
	# The scarf stays in frame while the two neighbours close the lid.
	s._camera(center+Vector3(.39,2.11,-2.16),center+Vector3(0,.64,-.36),48)
	await g.scene_ui.dim(0,.54)
	await s._pause(1.13)
	var close=g.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	close.tween_property(lid,"position:z",0.,1.47)
	close.tween_property(lid,"position:y",0.,.72)
	await close.finished
	g.ambience.fx("knock",-21,.62)
	await s._pause(.71)
	await g.scene_ui.dim(1,.31)
	closing=false
	bend=0.
	rests.hide()
	for strap in straps:strap.show()
	s.action="resting"
	s._camera(center+Vector3(.94,2.17,-2.28),center+Vector3(0,.67,.25),51)
	await g.scene_ui.dim(0,.40)
	await s._pause(.71)
	g.ambience.fx("shove",-23,.65)
	var low=g.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	low.tween_property(coffin,"position:y",BOTTOM,3.64)
	low.parallel().tween_property(self,"bend",1.,3.64)
	low.parallel().tween_property(g.cut_cam,"position",center+Vector3(.43,2.96,-1.06),3.64)
	while low.is_running():
		await g.get_tree().process_frame
		g.cut_cam.look_at(center+Vector3(0,coffin.position.y+.49,.12))
	g.ambience.fx("knock",-23,.68)
	await s._pause(.89)
	# Show the resting coffin before the time cut to the first shovelful.
	await g.scene_ui.dim(1,.44)
	strain=0.
	for band in straps:band.hide()
	s.action="earth"
	bend=.62
	s._camera(center+Vector3(-.39,2.48,-1.53),center+Vector3(.15,-.16,.17),52)
	working=true
	spade.position=center+Vector3(.30,.26,.25)
	spade.rotation.z=.73
	spade.show()
	shovel_weight=1.
	await g.scene_ui.dim(0,.47)
	await _scoop(s)
	# Compress the repeated digging, retaining the same coffin below the soil.
	await g.scene_ui.dim(1,.56)
	fill.position.y=-.77
	fill.show()
	spade.hide()
	working=false
	shovel_weight=0.
	bend=0.
	s._camera(center+Vector3(-.93,2.25,-1.73),center+Vector3(0,.32,.47),49)
	var mound=g.stage.get_node("AnnaEarth")
	mound.position.y=-.81
	mound.show()
	var cover=g.create_tween().set_trans(Tween.TRANS_SINE)
	cover.tween_property(fill,"position:y",0.,1.61)
	cover.parallel().tween_property(mound,"position:y",0.,2.39)
	for i in 3:
		g.ambience.fx("gravel",-18-i,.8+i*.08)
		if i==0:await g.scene_ui.dim(0,.54)
		else:await s._pause(.79)
	if cover.is_running():await cover.finished
	await s._pause(1.57)
	await s._line("주민","에밀아, 저 나무 밑에서 어머니 팻말을 받아 오렴.",3.03)
	await g.scene_ui.dim(1,.65)
	for id in ["bearer","clerk"]:
		g.npcs[id].queue_free()
		g.npcs.erase(id)
		g.last_pos.erase(id)
	g.player.place_at(Vector3(-.86,0,4.72),0)
	g.hero.rotation.y=0
