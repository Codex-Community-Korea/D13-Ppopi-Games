extends "res://art/actor.gd"
# Emil Bauer. Coordinates in the sculpting functions are millimetres.
const CM_KEY := "camp/emil_MH_01/"
const ASH := Color("516672")
const BOUND := Color("677e87")
const CLOTH := Color("374953")
const HIDE := Color("604237")
const LINEN := Color("c2a37b")
const SMOKE := Color("463f3d")
const ORE := Color("a08056")
const WAX := Color("886647")
const PACK := Color("897253")
const MOSS := Color("74624c")
const PORT := Color("7f3930")
const LOCKS := Color("3d2c26")
var _seed := RandomNumberGenerator.new()
var _slouch := 0.
var _sigh := 0.
var _spine_scale := 0.97007
var _bag_weight := 0.
var _touch := 0.
var _gaze := Vector2.ZERO
var brows:MeshInstance3D
var lashes:MeshInstance3D
var _mood:="auto"
var _concern:=0.
var _soft:=0.
var _look:=Vector2.ZERO

func set_mood(value:String)->void:
	if value in ["auto","neutral","worried","soft","smile","afraid","sad","relieved","strained"]:
		_mood=value

var _detail=preload("res://art/bauer_face.gd").new()

func set_face_detail(values:Dictionary={},strength:float=1.)->void:
	_detail.configure(values,strength)

func _shape(ob:MeshInstance3D, key:String, amount:float)->void:
	var index=ob.find_blend_shape_by_name(key)
	if index<0:return
	var old:=ob.get_blend_shape_value(index)
	if amount==old:return
	if amount>0. and amount<1. and key!="Blink" and absf(amount-old)<.009:return
	ob.set_blend_shape_value(index,amount)

func expression(blink:float,worry:float,breath:float,smile:float,squint:float,look:Vector2,updating_detail:bool=false)->void:
	if not updating_detail:_detail.reset_shapes(self)
	var close=clampf(blink,0.,1.)
	var strain=clampf(squint,0.,1.)*(1.-close)
	for ob in [head,lashes]:
		_shape(ob,"Blink",close)
	for ob in [head,brows]:
		_shape(ob,"Concern",clampf(worry,0.,1.))
		_shape(ob,"Soft",clampf(smile,0.,1.))
	_shape(lashes,"Soft",clampf(smile,0.,1.))
	for ob in [head,brows,lashes]:_shape(ob,"Squint",strain)
	_shape(head,"Breath",clampf(breath,0.,1.))
	eyes.scale.y=1.
	eyes.material_override.set_shader_parameter("gaze",look.limit_length(2.3))


func part(body:Node3D, tag:String, xyz:Vector3, fn:Callable, key:String="") -> MeshInstance3D:
	var q = piece(body,tag,xyz)
	if g.begin(q,CM_KEY+(tag if key.is_empty() else key)):
		fn.call()
		g.finish()
	return q

func setup(who:String) -> void:
	if rig != null:
		if kind==who:return
		rig.free()
		for arr in [hip,leg,boot,upper,lower,hands]:arr.clear()
		packs.clear()
	kind=who
	feminine=false
	child=true
	skin=Color("d09b80")
	hair=LOCKS
	coat=ASH
	trouser=SMOKE
	blink_offset=1.067
	actor_scale=_spine_scale
	rig=Node3D.new()
	rig.name="Rig"
	add_child(rig)
	rig.scale=Vector3.ONE*actor_scale
	pelvis=Node3D.new()
	pelvis.name="Center"
	rig.add_child(pelvis)
	torso=part(pelvis,"Spine",Vector3.ZERO,jacket)
	_tailor()
	head=piece(torso,"Head",V(0,550,-27))
	var portrait=preload("res://art/emil_face.glb").instantiate()
	head.mesh=portrait.get_node("EmilFace").mesh
	eyes=piece(head,"Eyes")
	eyes.mesh=portrait.get_node("EmilEyes").mesh
	brows=piece(head,"Brow")
	brows.mesh=portrait.get_node("EmilBrow").mesh
	lashes=piece(head,"Lash")
	lashes.mesh=portrait.get_node("EmilLash").mesh
	piece(head,"Hair").mesh=portrait.get_node("EmilHair").mesh
	portrait.free()
	var inside=piece(head,"MouthInterior",V(0,51,-77))
	inside.mesh=SphereMesh.new()
	inside.mesh.radial_segments=18
	inside.mesh.rings=8
	inside.scale=Vector3(.043,.023,.013)
	# The inner neck sits below the imported skin when the head turns.
	part(torso,"Neck",Vector3.ZERO,neck,"neck/face")
	for s in [-1,1]:
		var h = part(pelvis,"Thigh"+str(s),V(78*s,0,0),thigh.bind(s))
		var k = part(h,"Shin",V(0,-390,0),shin)
		var f = part(k,"Shoe"+str(s),V(0,-370,0),shoe.bind(s))
		var a = part(torso,"Shoulder"+str(s),V(s*150,460,0),sleeve.bind(s))
		var b = part(a,"Elbow"+str(s),V(0,-281,0),cuff.bind(s))
		var c = part(b,"Hand"+str(s),V(0,-243,0),hand.bind(s),"hand"+str(s))
		hip.append(h)
		leg.append(k)
		boot.append(f)
		upper.append(a)
		lower.append(b)
		hands.append(c)
		_bind_clasp(c,s)
	scarf_node=part(torso,"Muffler",Vector3.ZERO,muffler)
	strap=part(torso,"Straps",Vector3.ZERO,harness)
	for which in ["anna","emil"]:
		var bag=make_bag(which)
		torso.add_child(bag)
		bag.position=V(0,103,157)
		packs[which]=bag
	var materials=[]
	for i in 7:
		var m=ShaderMaterial.new()
		m.shader=preload("res://art/emil_fibers.gdshader") if i>=5 else preload("res://art/emil.gdshader")
		m.set_shader_parameter("surface_kind",i)
		materials.append(m)
	for section in rig.find_children("*","MeshInstance3D",true,false):
		var index=3
		if section==head:index=0
		elif section==eyes:index=1
		elif section==brows:index=5
		elif section==lashes:index=6
		elif section.name=="Hair":index=2
		elif section.name=="Neck" or section in hands:index=4
		if index in [0,1,5,6]:
			materials[index].set_shader_parameter("map_tex",section.mesh.surface_get_material(0).albedo_texture)
		section.material_override=materials[index]
	inside.material_override=StandardMaterial3D.new()
	inside.material_override.albedo_color=Color("30110f")
	inside.material_override.roughness=1.
	gear("emil",false)
	previous=""
	animate(0.,0.,"idle")

func V(x:float,y:float,z:float)->Vector3:
	return Vector3(x,y,z)*.001

func tone(c:Color,f:float)->Color:
	return Color(c.r*f,c.g*f,c.b*f)

func _gauss(x:float,mu:float,w:float)->float:
	var d=(x-mu)/w
	return exp(-d*d)

# Dense parametric fabric patches and portrait, a colour per vertex.
func sheet(w:int,h:int,f:Callable,flip:bool=false)->void:
	var size=(w+1)*(h+1)
	var pts:=PackedVector3Array()
	var inks:=PackedColorArray()
	var ns:=PackedVector3Array()
	pts.resize(size)
	inks.resize(size)
	ns.resize(size)
	for j in h+1:
		for i in w+1:
			var v=f.call(float(i)/w,float(j)/h)
			var ix=j*(w+1)+i
			pts[ix]=v[0]
			inks[ix]=v[1]
	for j in h+1:
		for i in w+1:
			var k=j*(w+1)+i
			var dv:=pts[k+(w+1 if j<h else 0)]-pts[k-(w+1 if j>0 else 0)]
			var du:=pts[k+(1 if i<w else 0)]-pts[k-(1 if i>0 else 0)]
			ns[k]=dv.cross(du).normalized()*(-1. if flip else 1.)
	for j in h:
		for i in w:
			var a=j*(w+1)+i
			var d=a+w+1
			var ids=[a,a+1,d+1,a,d+1,d] if not flip else [a,d+1,a+1,a,d,d+1]
			for k in ids:
				g.pos.append(pts[k])
				g.norm.append(ns[k])
				g.tint.append(inks[k])

func _profile(y:float,rows:Array)->Vector3:
	var k=0
	while k<rows.size()-2 and rows[k+1][0]<y:k+=1
	var p=rows[maxi(0,k-1)]
	var a=rows[k]
	var b=rows[k+1]
	var c=rows[mini(rows.size()-1,k+2)]
	var t=clampf((y-a[0])/(b[0]-a[0]),0,1)
	var m=Vector3(a[1],a[2],a[3])
	return m.cubic_interpolate(Vector3(b[1],b[2],b[3]),Vector3(p[1],p[2],p[3]),Vector3(c[1],c[2],c[3]),t)

# The front and back seam curves, pockets and elbows follow the same
# tailor's pattern as the coat. Radii in mm; fit accounts for a wool lining.
const CUT := [
	[-137.,188.,-140.,141.],[-127.,186.,-139.,139.],[-80.,172.,-134.,136.],
	[-28.,164.,-125.,125.],[23.,159.,-119.,112.],[87.,147.,-107.,108.],
	[132.,139.,-101.,94.],[168.,137.,-99.,87.],[183.,137.,-103.,93.],
	[192.,139.,-104.,92.],[225.,139.,-100.,97.],[271.,144.,-101.,98.],
	[310.,151.,-106.,100.],[376.,157.,-113.,103.],[417.,161.,-113.,107.],
	[462.,171.,-105.,97.],[484.,172.,-93.,84.],[505.,155.,-82.,71.],
	[528.,90.,-72.,49.],[533.,58.,-69.,37.]]
func form(a:float,y:float)->Vector3:
	var b=a*7.7+.007*y
	var p=_profile(y,CUT)
	var wind=sin(a*5.+.013*y)
	var folds=3.9*sin(b)+1.2*sin(a*17.+.008*y)
	folds*=1.15-.55*_gauss(y,371.,67.)
	folds+=6.2*cos(.058*y-3.*a)*_gauss(y,168.+13.*wind,81.)
	folds-=3.3*_gauss(y,209.+.45*p.x*sin(a),15.)
	var u=sin(a)
	var v=cos(a)
	return V((p.x+folds)*u,y+(sin(a*4.+.6)*3.+3.4*u)*_gauss(y,-137.,81.),(p.y+p.z)*.5-signf(v)*pow(absf(v),.83)*((p.z-p.y)*.5+folds))

func seam(x:float,y:float,bump:float=0.,back:bool=false)->Vector3:
	var a=asin(clampf(x/_profile(y,CUT).x,-.98,.98))
	var p=form(PI-a if back else a,y)
	p.z+=(bump if back else -bump)*.001
	return p

func _wool(u:float,v:float)->Array:
	var a=(u-.5)*TAU
	var y=lerpf(-137.,533.,v)
	var p=form(a,y)
	var c=ASH
	c=tone(c,1.-.24*_gauss(absf(p.x)*1000.,118.,21.)*_gauss(y,371.,139.)-.28*_gauss(y,479.,26.)-.16*_gauss(p.x*1000.,14.,9.))
	# Worn thin near seams, dark with rain and mud along the hem.
	var grime=smoothstep(-15.,-125.,y+17.*sin(a*7.)+sin(a*41.)*6.)
	c=c.lerp(Color("483b32"),grime*.47)
	c=c.lerp(Color("242934"),.52*_gauss(y,436,67)*_gauss(absf(sin(a)),.72,.23))
	c=c.lerp(Color("293441"),.37*_gauss(y,473.,78.)*_gauss(a,0.,.77))
	var dye=.98+.031*sin(a*19.+y*.027)*sin(y*.011-a*9.)+.027*cos(a*27.+.0021*y)
	dye+=.035*sin(a*7.7+.007*y)
	return [p,tone(c,dye)]

func _cord(pts:Array,mm:float,c:Color,tip:float=-1)->void:
	g.stroke(pts,mm*.001,c,tip*.001,6)

func _stitch(pts:Array,col:Color,width:float=.63,gap:float=.008)->void:
	for k in range(1,pts.size()):
		var q:Vector3=pts[k-1]
		var p:Vector3=pts[k]
		var n=maxi(1,roundi(p.distance_to(q)/gap))
		for j in n:
			g.line(q.lerp(p,j/float(n)),q.lerp(p,(j+.47)/n),width*.001,col,-1,4)

func _button(p:Vector3,c:Color,r:float,reverse:bool=false)->void:
	var z=1 if reverse else -1
	g.oval(p,V(r*1.16,r*1.16,r*.34),c.darkened(.44),13,5)
	g.oval(p+V(0,0,z*r*.3),V(r,r,r*.31),c,13,5)
	g.oval(p+V(0,0,z*r*.43),V(r*.72,r*.72,r*.19),c.darkened(.28),11,5)
	g.line(p+V(-r*.29,0,z*r*.63),p+V(r*.29,0,z*r*.63),.00102,LINEN.darkened(.21))

func neck()->void:
	g.loft([[.493,.048,.049,-.021],[.549,.036,.038,-.021],[.587,.032,.033,-.02]],skin.darkened(.28),28,1.,.94)

func _lapel(s:int,u:float,v:float)->Vector3:
	var inner=-3.+42.*v+6.*sin(v*PI)+s*3.
	var outer=inner+8.+50.*pow(v,.67)+7.*sin(PI*v)-19.*smoothstep(.73,1.,v)
	var y=347.+151.*v+u*15.*sin(PI*v)-u*14.*pow(v,8.)
	var x=s*lerpf(inner,outer,u)
	return seam(x,y,9.+7.*sin(PI*u)+15.*v-5.*u+1.6*sin(v*12.)-17.*u*smoothstep(.77,.98,v))

func _collar(s:int,u:float,v:float)->Vector3:
	var a=lerpf(.44+.34*v,PI,u)
	var x=s*(64.+44.*v+3.*sin(PI*v))*sin(a)
	var y=542.-18.*cos(a)-v*(53.+19.*cos(a))-9.*v*pow(1.-u,13.)+s*2.4*cos(a)*(1.-u)
	var z=-18.-(80.+53.*v+10.*sin(PI*v))*cos(a)-24.*pow(1.-u,6.)
	return V(x,y,z)

func jacket()->void:
	sheet(56,54,_wool)
	# Inside hem.
	var hem=[]
	var turn=[]
	for i in 73:
		var a=(i/72.-.5)*TAU
		hem.append(form(a,-136.))
		turn.append(form(a,-125.))
	_cord(hem,2.8,CLOTH)
	_stitch(turn,BOUND,.89)
	# Back yoke seam, scuffed centre vent, worn left patch.
	var fold=[]
	var edge=[]
	for j in 38:
		var y=-128.+j*16.
		fold.append(seam(-1.5,y,3.8,true))
		edge.append(seam(4.,y,3.,true))
	_cord(fold,2.4,CLOTH)
	_stitch(edge,BOUND,.84)
	for s in [-1,1]:
		var yoke=[]
		for j in 23:
			yoke.append(seam(s*j*6.84,396.+.145*j*j,2.6,true))
		_cord(yoke,2.95,CLOTH)
		_stitch(yoke,BOUND,.88)
		var pleat=[]
		for j in 21:
			var y=-131.+j*25.
			var x=72.+19.*cos(.012*y+.16)+.014*y
			pleat.append(seam(s*x,y,1.6,true))
		_cord(pleat,2.17,BOUND.darkened(.09),1.3)
		# Slanted hand pockets, built from the same cloth surface.
		sheet(12,5,func(u,v):
			var y=43.+u*83.+v*21.
			var x=s*(62.+58.*u-16.*v)
			return [seam(x,y,6+3*sin(v*PI)),CLOTH if v<.15 else BOUND.darkened(.13)]
		,s<0)
		var welt=[]
		for k in 13:welt.append(seam(s*(61.+4.83*k),45.+6.9*k,8))
		_cord(welt,2.1,Color("303638"))
		_stitch(welt,Color("83908e"),.67)
		# Darts into shoulder, slightly worn.
		_cord([V(s*82,522,-35),V(s*121,518,-24),V(s*163,504,-7),V(s*191,484,8)],2.65,BOUND)
	# The insert ends underneath the coat lapels.
	sheet(36,28,func(u,v):
		var t=2.*u-1.
		var y=354.+v*161.
		var x=t*(8.+38.*v)
		var rib=cos(x*1.97+v*3.)
		var p=seam(x,y,4.+.74*rib+1.4*sin(y*.136+x*.03)-7.*pow(v,15.))
		return [p,tone(Color("673f32"),.68+.19*v+.071*rib-.19*absf(t))]
	)
	# High rolled knit. Surface follows the neck instead of crossing the coat opening.
	sheet(136,24,func(u,v):
		var a=TAU*u
		var roll=sin(PI*v)
		var rib=cos(63.*a+v*1.1)
		var rx=71.-25.*v+6.*roll+.85*rib-9.*pow(1.-v,4.)
		var rz=77.-28.*v+6.*roll+.85*rib-12.*pow(1.-v,4.)
		var p=V(rx*sin(a),488.+v*74.-cos(a)*7.+3.*sin(4.*a+v*2.),-25.-rz*cos(a))
		return [p,tone(Color("75483a"),.72+.26*roll+.115*rib+.064*sin(8.*a+v*5.))]
	)
	g.loft([[.549,.048,.055,-.024],[.558,.048,.051,-.024],[.561,.043,.047,-.024]],Color("593128"),48,1.,.89)
	# Inner facing closes the turned collar down to the lining.
	for side in [-1,1]:
		sheet(26,7,func(u,v):
			var p=_collar(side,u,0.)
			var q=Vector3(p.x*.84,.494,(p.z+.018)*.7-.018)
			p=p.lerp(q,.17*pow(1.-u,12.))
			q.x+=side*.024*pow(1.-u,10.)
			return [p.lerp(q,v),tone(CLOTH,.86-.44*v)]
		,side>0)
		var rim=[]
		for step_id in 27:rim.append(_collar(side,step_id/26.,0.))
		_cord(rim,2.55,CLOTH)
	# Folded collar with a stitched edge and asymmetric ends.
	for s in [-1,1]:
		sheet(26,13,func(u,v):return [_collar(s,u,v),tone(ASH,.79+.31*sin(v*PI*.78)-.11*sin(3*PI*u))],s<0)
		var binding=[]
		var piping=[]
		var top=[]
		for j in 27:
			var u=j/26.
			binding.append(_collar(s,u,1.))
			piping.append(_collar(s,u,.91)+V(0,1,-.3))
		for j in 14:top.append(_collar(s,0.,j/13.))
		_cord(binding,2.2,CLOTH)
		_cord(top,2.3,CLOTH)
		_stitch(piping,BOUND,.63,.0055)
		sheet(19,28,func(u,v):
			return [_lapel(s,u,v),tone(ASH,.88+.26*sin(PI*u)+.04*sin(13.*v))]
		,s<0)
		for rim in [0.,1.]:
			var lip=[]
			var stitch=[]
			for j in 29:
				var t=j/28.
				lip.append(_lapel(s,rim,t))
				stitch.append(_lapel(s,lerpf(rim,.5,.155),t)+V(0,0,-1.15))
			_cord(lip,2.6,CLOTH)
			_stitch(stitch,BOUND,.7,.0056)

	var row=[]
	var light=[]
	for i in 30:
		var y=-135.+i*16.
		row.append(seam(17,y,2.2))
		light.append(seam(11,y,3.1))
	_cord(row,2.9,CLOTH)
	_stitch(light,BOUND,.68)
	for i in 6:
		var y=340-75*i
		_button(seam(-4.,y,4.1),Color("6d5945"),10.6)
	_seed.seed=793
	for j in 65:
		var a=_seed.randf_range(-3.1,3.1)
		var y=_seed.randf_range(-127.,-104.)
		g.line(form(a,y),form(a+.02,y+3.4),.00092,tone(Color("948b74"),_seed.randf_range(.65,.96)),.00045)

# Loose sleeves are patterned as a continuous tube over the cap.
const ARMCUT:=[
	[-317.,15.,-19.,24.],[-305.,41.,-33.,37.],[-282.,51.,-46.,55.],
	[-261.,56.,-55.,54.],[-239.,63.,-59.,63.],[-216.,54.,-58.,60.],
	[-206.,57.,-63.,66.],[-189.,53.,-59.,61.],[-138.,54.,-61.,59.],
	[-86.,59.,-63.,65.],[-50.,61.,-70.,68.],[-18.,61.,-75.,73.],
	[13.,57.,-70.,68.],[35.,49.,-61.,64.],[51.,36.,-46.,47.],
	[57.,19.,-24.,26.],[58.,1.,-2.,2.]]
func cloth_arm(s:int,y:float,theta:float,offset:float=0.)->Vector3:
	var r=_profile(y,ARMCUT)
	var wrinkle=5.*sin(y*.146+3*sin(theta+.21))*_gauss(y,-226.,40.)
	var w=1.+2.8*sin(theta*6.2+y*.011+float(s)*.4)+1.9*sin(theta*3.2-y*.022)
	w=(w+wrinkle)*clampf(r.x*.019,0,1)+offset
	var x=(r.x+w)*sin(theta)-11.*_gauss(y,60,28)
	var z=(r.y+r.z)*.5-((r.z-r.y)*.5+w)*cos(theta)
	return V(s*x,y,z)

func sleeve(s:int)->void:
	sheet(32,38,func(u,v):
		var a=TAU*u
		var y=lerpf(-317.,58.,v)
		var dye=.953-.17*_gauss(y,-218.,15.)-.13*_gauss(y,21.,26.)+.057*sin(a*3.-y*.012)+.046*sin(a*8.3+y*.01)
		return [cloth_arm(s,y,a),tone(ASH,dye)]
	,s<0)
	var stitch=[]
	var cut=[]
	for j in 33:
		var y=-285.+10.4*j
		stitch.append(cloth_arm(s,y,2.29,2.35))
		cut.append(cloth_arm(s,y,2.2,1.35))
	_cord(cut,1.59,CLOTH)
	_stitch(stitch,BOUND,.66)
	# Frayed cuff repair, high up on his right sleeve.
	if s<0:
		var pts=[]
		for i in 10:
			var a=.76+.096*i
			var y=-99.+4.*sin(a*4.)
			pts.append(cloth_arm(s,y,a,1.))
			g.line(cloth_arm(s,y-5.,a-.05,2.),cloth_arm(s,y+4.,a+.04,2.),.00109,LINEN.darkened(.31),.00072)
		_cord(pts,1.71,CLOTH)

func rings(rows:Array,c:Color,segments:int=20,power:float=1.)->void:
	var converted=[]
	for row in rows:
		var v=[]
		for j in row.size():
			v.append(row[j]*.001 if j<5 else row[j])
		converted.append(v)
	g.loft(converted,c,segments,power,.88)

func cuff(s:int)->void:
	rings([[-265,42,45,-1,0,.76],[-258,49,49],[-232,48,50],[-224,44,45],[-216,45,48,0,0,.8],[-202,52,51],[-188,49,51],[-150,51,52],[-113,54,55],[-83,55,54,-4],[-74,54,51,1,0,.76],[-62,60,59,2],[-43,55,49,4,0,.84],[-29,59,58,3],[-3,56,56],[18,50,51],[33,39,38],[37,23,26]],tone(ASH,.95),24)
	rings([[-260,50,52,-1,0,.89],[-232,51,53],[-227,49,50]],ASH.lightened(.045),24)
	# A curved tab with a single horn button wraps inward.
	for y in [-255,-234]:
		var pts=[]
		for j in 29:
			var a=TAU*j/28.
			pts.append(V(51.*sin(a),y,-53.*cos(a)))
		_stitch(pts,BOUND.lightened(.13))
	var edge=[]
	for j in 15:
		var u=j/14.
		edge.append(V(s*(34.+(1-u)*7.),-231.+u*225.,36.+u*4.))
	_cord(edge,1.58,tone(ASH,.97))
	g.oval(V(s*49,-245,-9),V(3.6,8.4,8.4),Color("443532"),11,6)
	g.oval(V(s*51,-245,-9),V(2.4,7.1,7.3),Color("866951"),11,6)
	g.line(V(s*54,-248,-9),V(s*54,-242,-9),.00094,LINEN)
	# Creases placed at the inside bend of each arm.
	g.lock([V(47*s,-106,-20),V(20*s,-96,-54),V(0,-93,-54),V(-35*s,-88,-39)],.0042,.0018,CLOTH)
	g.lock([V(39*s,-142,35),V(31*s,-133,44),V(14*s,-125,52),V(-26*s,-112,47)],.0033,.0022,tone(BOUND,.97))
	if s>0:
		var x=53.
		g.oval(V(s*x,-52,11),V(7.,44.,22.),Color("4d5c60"),16,10)
		for i in 17:
			var a=TAU*i/17.
			var p=V(s*56,-52.+41.*sin(a),11.+18.*cos(a))
			g.line(p-V(.65,1.9,-.35),p+V(.94,2.1,.54),.00096,Color("978977"))

func hand(s:int,clasp:bool=false)->void:
	var knuckle=skin.lerp(Color("b06049"),.28)
	var blush=tone(knuckle,.945)
	# Flattened metacarpus, the thumb faces forward on a resting hand.
	rings([[-83,11,27,3],[-73,14,33,3],[-50,16,33],[-27,15,28,-1],[-12,16,24],[21,20,25]],skin,21,.91)
	g.oval(V(-s*8,-46,-15),V(14,25,14),tone(skin,.965),14,9)
	var base=V(-s*10,-46,-18)
	var pivot=V(-s*19,-67,-35)
	var tip=V(-s*23,-91,-39)
	if clasp:
		pivot=V(-s*28,-59,-38)
		tip=V(-s*49,-74,-31)
	g.line(base,pivot,.0125,skin,.0098,11)
	g.oval(pivot,V(9.7,10.2,9.7),knuckle,11,7)
	g.line(pivot,tip,.0096,knuckle,.0079,10)
	g.oval(tip,V(8,9,8),skin,11,6)
	g.oval(tip+V(s*1.6,2,-7),V(4.7,7.,1.6),Color("e7b7a0"),9,6)
	for j in 4:
		var z=15.7*j-21.2
		var r=8.4-j*.4
		var a=V(s*1.6,-70.+j*1.1,z)
		var b=a+V(-s*(5.+j*1.4),[-33.,-38.,-35.,-29.][j],2.)
		var c=b+V(-s*(14.2-j*.4),[-17.,-17.,-16.,-13.][j],j-1.)
		var d=c+V(-s*(14.-j),-6.+j*.6,-1.)
		if clasp:
			b=a+V(-s*(18.+j*1.4),-26.+j,1.)
			c=b+V(-s*(22.-j),2.,j-1.)
			d=c+V(-s*4.,13.-j,-1.)
		g.oval(a,V(1.48*r,12,r*1.32),knuckle,11,6)
		g.line(a,b,r*.00112,skin,r*.00092,11)
		g.oval(b,V(r,r,r),knuckle,10,6)
		g.line(b,c,r*.000936,skin,.00088*r,10)
		g.oval(c,V(.89*r,.91*r,.94*r),blush,10,6)
		g.line(c,d,.000886*r,blush,.00081*r,10)
		g.oval(d,V(r*.83,r*.82,r*.82),knuckle,10,6)
		g.oval(d+V(1.8*s,-5.7,-.06),V(6.2,1.33,3.8),Color("e4ab94"),8,4)
		g.lock([V(15*s,-36,z*.66),V(16*s,-51,z*.86),a+V(10*s,4,0)],.0012,.00082,tone(skin,1.026))

func thigh(s:int)->void:
	rings([[-441.,27.,36.],[-426.,51.,57.],[-411.,58.,67.,-1.],[-389.,61.,72.,-3.],[-369.,63.,76.,-3.],[-351.,62.,73.,-1.,0.,.94],[-342.,67.,73.,1.],[-321.,61.,71.,3.,0.,.82],[-306.,65.,73.,4.],[-265.,70.,80.,1.],[-215.,72.,80.,1.],[-150.,71.,78.],[-103.,64.,66.,-1.,-4.*s],[-31.,57.,61.,0.,-13.*s],[33.,48.,56.,0.,-20.*s]],SMOKE,24)
	_cord([V(s*61,-391,1),V(s*65,-345,5),V(s*62,-320,6),V(s*70,-265,7),V(s*73,-211,10),V(s*71,-142,9)],1.96,tone(SMOKE,1.2))
	g.lock([V(s*60,-294,33),V(s*37,-280,73),V(s*5,-291,80),V(-s*41,-301,54)],.0047,.0038,SMOKE.lightened(.024))
	g.lock([V(-55*s,-319,-35),V(-18*s,-330,-72),V(s*16,-338,-69),V(s*46,-360,-52)],.0053,.0054,SMOKE.darkened(.13))
	if s<0:
		# Reinforced knee rubbed pale.
		g.oval(V(s*5,-363,-72),V(30,29,3.5),Color("514846"),14,7)
		for j in 7:
			var x=-24.+j*7.3
			g.line(V(x,-367,-75),V(x+2.,-363,-76),.00115,Color("887461"))

func shin()->void:
	rings([[-281.,41.,46.,-2.,0.,.7],[-277.,42.,49.],[-273.,43.,49.],[-251.,50.,56.,-1.],[-230.,58.,61.,4.],[-217.,54.,55.,5.,0.,.81],[-207.,59.,67.,6.],[-193.,55.,60.,9.],[-160.,59.,66.,12.],[-117.,59.,67.,9.],[-102.,61.,66.,8.],[-85.,57.,60.,8.,0.,.83],[-64.,64.,67.,5.],[-52.,58.,63.,4.,0.,.87],[-32.,59.,66.,2.],[1.,59.,66.,-2.],[29.,54.,64.],[43.,43.,46.]],tone(SMOKE,.95),24)
	rings([[-278,41,44],[-259,45,54],[-253,49,56]],Color("4c443f"),24)
	g.lock([V(50,-234,-29),V(21,-229,-56),V(-11,-223,-56),V(-41,-213,-39)],.0047,.0042,SMOKE.lightened(.04))
	g.lock([V(48,-84,36),V(31,-91,61),V(-2,-86,67),V(-45,-74,49)],.0067,.0042,SMOKE.lightened(.04))

	rings([[-401,29,31],[-390,44,54],[-377,49,59],[-354,48,59],[-318,46,56],[-293,48,57],[-268,50,58],[-249,53,59]],Color("513830"),26,.81)
	rings([[-266,54,61],[-251,55,62],[-246,53,60]],Color("674733"),26)
	for j in 4:
		var y=-355.+18.*j
		for s in [-1,1]:
			g.oval(V(21*s,y,-55),V(4.45,4.7,3.2),WAX,7,4)
			if j<3:_cord([V(21*s,y,-58),V(0,y+8,-62),V(-21*s,y+18,-58)],1.84,LINEN.darkened(.38))
	_cord([V(-20,-301,-58),V(0,-300,-62),V(23,-301,-58)],1.93,LINEN.darkened(.39))

func shoe(s:int)->void:
	var sole=Color("291f1e")
	var leather=Color("513830")
	var toe=Color("6a4b38")
	rings([[-84,53,76,-98],[-78,54,76,-98],[-69,55,79,-95]],sole,23,.73)
	rings([[-84,51,46,20],[-73,51,47,20],[-66,52,47,20]],sole,16,.49)
	rings([[-73,56,122,-54],[-68,57,122,-54],[-60,57,121,-54],[-57,55,119,-54]],Color("352822"),26,.76)
	rings([[-62,56,121,-54],[-57,57,121,-54]],WAX.darkened(.23),26,.76)
	rings([[-58,54,119,-54],[-43,54,118,-54],[-29,52,107,-44],[-20,49,86,-27],[-1,48,70,-11],[16,46,60,-4],[27,41,45,-7],[39,30,31,-4],[42,19,21,-3]],leather,26,.8)
	# Oiled cap, a welt around the heel and five pairs of eyelets.
	rings([[-57,49,40,-134],[-48,49,40,-134],[-34,45,33,-131],[-28,37,28,-126],[-25,20,23,-123]],toe,21,.83)
	for i in range(2):
		var y=-9.+i*18.
		var z=[-97.,-77.,-68.,-62.,-60.,-61.][i]
		for t in [-1,1]:
			var x=21.*t
			g.oval(V(x,y,z+4),V(4.5,4.5,2.8),WAX,7,4)
			if i<1:
				var p=[-77.,-68.,-62.,-60.,-61.][i]
				_cord([V(x,y,z),V(0,y+9,z*.5+p*.5-3.),V(-x,y+18,p)],1.82,LINEN.darkened(.35))
	
	_seed.seed=612+s
	for i in 21:
		var a=TAU*i/21.
		var x=55.*signf(cos(a))*pow(absf(cos(a)),.76)
		var z=-54.+119.*signf(sin(a))*pow(absf(sin(a)),.76)
		var r=_seed.randf_range(1.,5.1)
		g.oval(V(x,-61+r,z),V(3+r,r+1.,5+r),WAX.darkened(_seed.randf_range(.08,.44)),6,4)

# Worn leather strip between two rails. Its edges and buckle keeper are part of the geometry.
func _strip(points:Array,axis:Vector3,width:float,shade:Color,stitched:bool=false)->void:
	var edge=[]
	var edge2=[]
	var half=axis.normalized()*width*.0005
	for p in points:
		var slope=Vector3.ZERO
		if stitched and width==29.:
			slope.y=-signf(p.x)*.005*smoothstep(.487,.518,p.y)
			slope.z=signf(p.x)*.007*smoothstep(.245,.34,p.y)*(1.-smoothstep(.485,.522,p.y))
		edge.append(p+half+slope)
		edge2.append(p-half-slope)
	sheet(5,points.size()-1,func(u,v):
		var j=roundi(v*(points.size()-1))
		var p=edge[j].lerp(edge2[j],u)
		return [p,tone(shade,.89+.18*sin(u*PI))]
	)
	_cord(edge,1.83,tone(shade,.9))
	_cord(edge2,1.83,tone(shade,.9))
	if stitched:
		_stitch(edge,LINEN.darkened(.29),.84,.007)
		_stitch(edge2,LINEN.darkened(.29),.84,.007)

func buckle(p:Vector3,x:Vector3,y:Vector3,w:int,h:int)->void:
	var top=p+y*h*.0005
	var low=p-y*h*.0005
	var d=x*w*.0005
	var frame=[low-d,low+d,top+d,top-d,low-d]
	_cord(frame,2.19,ORE)
	_cord([low-d,low+d],2.8,ORE.darkened(.14))
	_cord([low,top-y*.004],1.64,ORE.lightened(.12))

func harness()->void:
	for s in [-1,1]:
		var band=[]
		for j in 15:
			var y=244.+j*18.
			var x=132.-20.*sin(j*PI/22.)+7.*smoothstep(411.,483.,y)
			band.append(seam(x*s,y,17.+10.*smoothstep(360.,444.,y)))
		band.append(V(s*123,508,-74))
		band.append(V(s*123,517,-50))
		band.append(V(s*123,520,-22))
		band.append(V(s*122,519,5))
		band.append(V(s*116,513,47))
		band.append(V(s*99,499,73))
		band.append(V(s*85,466,100))
		band.append(V(s*80,421,117))
		band.append(V(s*73,382,135))
		_strip(band,Vector3.RIGHT,29,HIDE,true)
		buckle(band[6]+V(0,0,-6),Vector3.RIGHT,Vector3(-.091*s,1.,-.11),35,24)
		var lower_strap=[band[0],V(s*144,218,-23),V(s*151,194,14),V(s*145,166,53),V(s*135,148,99),V(s*120,137,152)]
		_strip(lower_strap,Vector3(.16*s,1.,.4),18,HIDE)
		_strip([band[3]+V(0,0,-4),band[4]+V(0,0,-4),band[6]+V(0,0,-3),band[8]+V(0,0,-3)],Vector3.RIGHT,19,WAX)
		for j in 3:
			g.oval(band[3+j]+V(0,0,-5),V(1.8,1.85,1.3),Color("342623"),7,4)

const SACKCUT:=[
	[-3.,93.,-49.,43.],[7.,121.,-59.,56.],[34.,133.,-63.,69.],
	[65.,132.,-64.,75.],[88.,132.,-65.,74.],[124.,131.,-64.,70.],
	[153.,126.,-61.,68.],[172.,124.,-65.,66.],[201.,127.,-66.,69.],
	[231.,121.,-64.,67.],[259.,119.,-65.,58.],[290.,111.,-59.,43.],[304.,90.,-51.,26.],[309.,66.,-30.,19.]]
func _sack(a:float,y:float)->Vector3:
	var p=_profile(y,SACKCUT)
	var sx=sin(a)
	var cz=cos(a)
	var j=3.2*sin(12.*a+y*.012)+1.8*cos(a*17.-y*.009)+4.*_gauss(y,157.+sin(a*5.)*21.,16.)
	var x=(p.x+j)*signf(sx)*pow(absf(sx),.47)
	var z=(p.y+p.z)*.5+((p.z-p.y)*.5+j)*signf(cz)*pow(absf(cz),.54)
	return V(x,y,z)

func _flap(u:float,v:float)->Vector3:
	var t=2.*u-1.
	var x=t*(123.+sin(v*PI)*6.-pow(1.-v,8)*13.-pow(v,7)*25.)
	var y=162.+175.*v+14.*t*t*(1.-v)+2.5*sin(6.*t+v*2.)-8.*v*t*t
	var z=85.-13.*pow(absf(t),3.)-5.*v-116.*pow(v,8.)
	z+=3.1*sin(t*7.+v*1.3)+1.55*sin(t*13.-v*3.)+1.6*cos(2.*v+3.*t)
	return V(x,y,z)

func _flap_edge(v:float,c:Color,edge:bool=false)->void:
	var pts=[]
	for i in 31:pts.append(_flap(i/30.,v)+V(0.,0.,1.))
	if edge:_cord(pts,2.75,c)
	else:_stitch(pts,c,.92)

func rucksack(mother:bool)->void:
	var main=MOSS if not mother else Color("786153")
	var flap=PACK if not mother else Color("915d48")
	var binding=Color("412f2a")
	# Expandable canvas body, double bottom and crown handle.
	sheet(44,19,func(u,v):
		var a=(u-.5)*TAU
		var y=lerpf(-3.,309.,v)
		var c=tone(main,.91+.049*sin(7.*a+.023*y)+.04*sin(13.*a-.012*y))
		return [_sack(a,y),c]
	,true)
	rings([[-6,100,57],[-3,110,58],[6,124,65],[16,132,70],[27,134,72],[31,133,71]],HIDE.darkened(.21),28,.52)
	var handle=[V(-53,312,-13),V(-44,344,-20),V(-32,354,-22),V(-7,359,-24),V(20,358,-22),V(43,349,-21),V(54,324,-19)]
	_strip(handle,Vector3.BACK,21,HIDE)
	# Deep front pleat with a folded drawstring tucked behind the flap.
	for s in [-1,1]:
		var binding_line=[]
		for j in 21:binding_line.append(_sack(1.18*s,16.+j*13.))
		_cord(binding_line,2.39,tone(main,1.12))
		_stitch(binding_line,LINEN,.84)
		var pleat=[]
		for j in 12:pleat.append(_sack(.31*s,29.+j*13.)+V(0,0,2.3))
		_cord(pleat,2.54,tone(main,.78))
	sheet(30,26,func(u,v):
		var k=.94+.08*sin(4.*u+v*6.)+.021*sin(u*25.+v*3.)
		return [_flap(u,v),tone(flap,k)]
	,true)
	_flap_edge(0.,binding,true)
	_flap_edge(.047,LINEN)
	for s in [-1,1]:
		var u=.5+.5*s
		var rim=[]
		for i in 22:rim.append(_flap(u,i/21.))
		_cord(rim,2.93,tone(main,.74))
		var strap_u=.5+.302*s
		var strap_curve=[]
		for j in 18:strap_curve.append(_flap(strap_u,j/17.)+V(0.,2.,3.7))
		_strip(strap_curve,Vector3.RIGHT,19,HIDE,true)
		var root=strap_curve[0]
		var tail=[root+V(-1,-61,-3),root+V(-2,-49,-2),root+V(-1,-21,1),root+V(0,-7,2),root+V(0,5,2)]
		_strip(tail,Vector3.RIGHT,19,HIDE)
		var under=[V(72*s,25,68),V(71*s,65,78),V(70*s,110,79),root+V(0,-12,-3)]
		_strip(under,Vector3.RIGHT,23,HIDE.darkened(.22))
		buckle(root+V(0,-11,6),Vector3.RIGHT,Vector3.UP,26,23)
		for j in 3:
			g.oval(root+V(-1,-29.-11.*j,2),V(1.87,2.,1.1),Color("291d17"),7,4)
		_strip([root+V(-14,-28,4),root+V(14,-28,4)],Vector3.UP,7,WAX)
		g.oval(under[1]+V(0,0,3),V(3.89,4.,2.5),ORE,9,4)
		g.oval(strap_curve[5]+V(0,0,3),V(4.3,4.3,2.5),ORE.darkened(.16),9,4)
		# Slim side pockets taper at the foot.
		var x=s*132
		rings([[40,12,21,3,x],[49,21,38,4,x],[90,24,42,5,x],[126,21,38,3,x],[164,20,35,4,x],[173,14,31,2,x]],tone(main,1.11),17,.6)
		rings([[133,24,41,2,x],[143,25,43,2,x],[166,23,39,2,x],[176,20,34,1,x],[181,13,20,0,x]],flap,17,.62)
		g.oval(V(s*158,150,1),V(2.6,5.,5.),ORE,9,4)
	# A flat field pocket, lined flap, a brass snap and a mismatched mending stitch.
	rings([[33,36,13,74],[39,56,17,76],[55,58,18,77],[104,57,17,77],[121,55,16,77]],tone(main,1.09),21,.37)
	rings([[91,41,17,81],[99,58,20,81],[110,61,20,81],[124,55,18,80],[129,41,13,79]],flap,20,.53)
	_button(V(2,105,102),ORE,6.,true)
	var sew=[V(-50,57,95),V(-45,47,95),V(-13,45,95),V(38,46,95),V(50,53,95)]
	_stitch(sew,LINEN,.91,.006)
	for i in 7:
		var a=-37.+7.*i
		g.line(V(a,60,96),V(a+3,65+.1*a,96.5),.00094,WAX)
	# Handle and two hand-sewn initials under the rain flap.
	var badge=_flap(.5,.44)+V(0,0,7)
	g.block(badge,V(51.,22.,3.),HIDE,Vector3(-.09,0,.015))
	for p in [[-5,6,-13,6],[-13,6,-13,-6],[-13,0,-7,0],[-13,-6,-5,-6],[2,-6,2,6],[2,6,9,6],[9,6,12,4],[12,4,12,2],[12,2,8,0],[8,0,2,0],[8,0,12,-2],[12,-2,12,-4],[12,-4,9,-6],[9,-6,2,-6]]:
		g.line(badge+V(p[0],p[1],2.),badge+V(p[2],p[3],2.),.00086,LINEN)
		
func make_bag(type:String,repaired:bool=false)->Node3D:
	var bag=MeshInstance3D.new()
	bag.name="Bag_"+type
	if g.begin(bag,CM_KEY+"sack/"+type):
		rucksack(type=="anna")
		g.finish()
	var patch=part(bag,"Patch",V(-11,70,97),_repair,"repair")
	patch.visible=repaired
	return bag

func _repair()->void:
	g.block(Vector3.ZERO,V(68,34,3.9),PORT.darkened(.21),Vector3(0,0,.04))
	_stitch([V(-31,12,3),V(30,14,3),V(31,-12,3),V(-29,-15,3),V(-31,12,3)],LINEN,.92,.006)

# Three relative corrective shapes move the hem without twisting his upper body.
# These are cached once, and evaluated on the GPU during locomotion.
static var tailored:ArrayMesh
func _tailor()->void:
	if tailored:
		torso.mesh=tailored
		return
	var cloth: ArrayMesh=torso.mesh
	var data=cloth.surface_get_arrays(0)
	var source:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var deltas:Array[Array]=[]
	var cloth_mesh=ArrayMesh.new()
	cloth_mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_RELATIVE
	for side in [-1,1,0]:
		cloth_mesh.add_blend_shape("Fold"+str(side))
		var ds=PackedVector3Array()
		var ns=PackedVector3Array()
		ds.resize(source.size())
		ns.resize(source.size())
		for i in source.size():
			var p=source[i]
			if p.y>.226:continue
			var hem=smoothstep(.19,-.151,p.y)
			var front=smoothstep(.027,-.062,p.z)
			var side_amount=smoothstep(-.078,.078,p.x*side)
			if side==0:
				var f=smoothstep(.046,-.064,p.z)*smoothstep(.256,-.137,p.y)
				f*=.93+.07*smoothstep(.185,.152,absf(p.x))
				ds[i]=Vector3(p.x*.128*hem*(1.-smoothstep(.01,.138,p.z)),(.303-.009*p.y)*f+.04*(1.-front)*hem,-.113*f-.06*hem*(1.-front))
			else:
				var f=hem*side_amount
				ds[i]=Vector3(.026*p.x*hem*4.*side_amount,.04*front*f,-.139*front*f+.034*(1.-front)*hem*(1.-side_amount))
		var delta=[]
		delta.resize(Mesh.ARRAY_MAX)
		delta[Mesh.ARRAY_VERTEX]=ds
		delta[Mesh.ARRAY_NORMAL]=ns
		deltas.append(delta)
	cloth_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,deltas)
	cloth_mesh.surface_set_material(0,cloth.surface_get_material(0))
	tailored=cloth_mesh
	torso.mesh=tailored

const Mourning=preload("res://art/emil_sob.gd")
var _mourning=false

func sample_sob(seconds:float)->void:
	if not _mourning:
		animate(0.,0.,"idle")
		_mourning=true
	Mourning.sample(self,clampf(seconds,0.,Mourning.DURATION))

# Hands open at the start of each pose pass. The director applies the
# weight after animate, so skipping a film never carries a fist into walking.
static var clasp_meshes:Dictionary={}
func _bind_clasp(part_node:MeshInstance3D,s:int)->void:
	if not clasp_meshes.has(s):
		var closed=MeshInstance3D.new()
		if g.begin(closed,CM_KEY+"clasp"+str(s)):
			hand(s,true)
			g.finish()
		var rest=part_node.mesh.surface_get_arrays(0)
		var end=closed.mesh.surface_get_arrays(0)
		closed.free()
		var offset=[]
		offset.resize(Mesh.ARRAY_MAX)
		for k in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL]:
			var dst:PackedVector3Array=end[k]
			var src:PackedVector3Array=rest[k]
			assert(dst.size()==src.size())
			for i in dst.size():dst[i]-=src[i]
			offset[k]=dst
		var moving=ArrayMesh.new()
		moving.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_RELATIVE
		moving.add_blend_shape("Grip")
		moving.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,rest,[offset])
		moving.surface_set_material(0,part_node.mesh.surface_get_material(0))
		clasp_meshes[s]=moving
	part_node.mesh=clasp_meshes[s]

func set_grip(side:int,amount:float)->void:
	if side>=0 and side<hands.size() and hands[side].get_blend_shape_count()>0:
		hands[side].set_blend_shape_value(0,clampf(amount,0.,1.))

func animate(delta:float,speed:float,pose:String)->void:
	for side in 2:set_grip(side,0.)
	if _mourning:
		_mourning=false
		Mourning.reset(self)
		delta=0.
	super.animate(delta,speed,pose)
	if not rig:return
	if pose=="dead":
		expression(1.,0.,0.,0.,0.,Vector2.ZERO)
		return
	var k=1. if delta<=0. else 1.-exp(-7.3*delta)
	var sitting=pose=="sit"
	var look_down=pose=="reach" or sitting
	var stride=sin(step)*blend
	var tired=1.-blend
	_slouch=lerpf(_slouch,0.765 if sitting else duck,k)
	_touch=lerpf(_touch,1. if look_down else 0.,k)
	_bag_weight=lerpf(_bag_weight,1. if strap.visible else 0.,k)
	_sigh=sin(clock*1.94)+.22*sin(clock*4.1)
	var glance=Vector2(.097*sin(clock*1.06+.4)+.039*cos(clock*3.21),.041*sin(clock*1.38+.68)-.032)
	_gaze=_gaze.lerp(glance*(1.-.71*blend),k)
	if delta<=0. and clock==0.:_gaze=Vector2.ZERO
	torso.rotation.x+=.105*duck
	torso.rotation.x-=.016*_bag_weight+.015*_sigh*tired
	torso.rotation.z+=.007*sin(clock*.91)+.013*stride
	head.rotation.x+=_gaze.y-.123*arm_weight+.014*cos(step*2.-.9)*blend
	head.rotation.y+=_gaze.x-.051*stride+.065*_touch
	head.rotation.z+=.016*sin(clock*.67)-.037*_touch
	head.position.z-=.004*_sigh*tired
	var shut=clampf((1.-eyes.scale.y)/.955,0.,1.)
	var concern=clampf(.11+.06*sin(clock*.83)+.14*_touch+.55*duck+.31*fast,0.,1.)
	var gentle=.16 if sitting else 0.
	if _mood!="auto":
		concern=.85 if _mood=="worried" else .02
		gentle=.89 if _mood=="smile" else (.31 if _mood=="soft" else 0.)
	_concern=lerpf(_concern,concern,k)
	_soft=lerpf(_soft,gentle,k)
	var target=Vector2(.55*tanh(3.1*sin(clock*1.06))+.13*sin(clock*4.3),-.91*_touch-.18*sin(clock*1.38))
	_look=_look.lerp(target,k)
	_detail.update(self,delta,_mood,false,shut,_concern,_soft,clampf(.07+.061*_sigh+.36*fast+.086*blend,0.,1.),.085*fast+.14*duck,_look)
	for item in packs.values():
		var bag:Node3D=item
		bag.rotation.x=-.014*blend*(1.+sin(step*2.+.27))
		bag.rotation.y=.034*stride
		bag.rotation.z*=.75
		bag.position.z=.157+.006*blend*(.5+.5*cos(step*2.))
	for i in 2:
		var s=float(2*i-1)
		var side_move=1.-(arm_weight if i==1 else 0.)
		var panic=sin(clock*2.1+s*1.55)+.1*sin(clock*6.4)
		upper[i].position.y=.45+.0044*_sigh+.004*stride*s
		upper[i].rotation.z+=s*.01*sin(clock*1.35+s)*side_move
		lower[i].rotation.x+=.076*panic*tired*side_move+.096*duck
		hands[i].rotation.x+=.03*panic
		hands[i].rotation.z+=s*(.065*stride+.051*tired*sin(clock*2.+s))
		if sitting:
			upper[i].rotation.z+=s*.064
			lower[i].rotation.y+=s*.12
		var flex=maxf(hip[i].rotation.x-torso.rotation.x-.12,0.)*maxf(0.,1.-_slouch*1.3)
		torso.set_blend_shape_value(i,clampf(flex*1.17,0.,1.16))
	torso.set_blend_shape_value(2,_slouch)










