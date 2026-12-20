extends "res://art/actor.gd"
## Anna Bauer, day one and two. Sculpted measurements below are in millimetres.
const ID := "anna43/"
const BARK := Color("70513c")
const OAK := Color("916749")
const CUFF := Color("ae8967")
const TWILL := Color("ac9169")
const THREAD := Color("cfac77")
const RUSSET := Color("954439")
const MAHOGANY := Color("56251f")
const MODES := ["soft","neutral","worried","smile","afraid","sad","relieved","strained"]
var brows:MeshInstance3D
var lashes:MeshInstance3D
var gaze:=Vector2.ZERO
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


var _mood := "soft"
var _incline := 0.0

func setup(who: String = "anna") -> void:
	if who!="anna":
		super.setup(who)
		return
	if rig and kind==who:return
	if rig:
		rig.free()
		for arr in [hip,leg,boot,upper,lower,hands]:arr.clear()
		packs.clear()
	kind=who
	feminine=true
	child=false
	skin=Color("dfa487")
	hair=Color("493027")
	coat=BARK
	trouser=Color("504945")
	blink_offset=.27
	rig=Node3D.new()
	rig.name="Rig"
	add_child(rig)
	pelvis=Node3D.new()
	pelvis.name="Center"
	rig.add_child(pelvis)
	torso=piece(pelvis,"Spine")
	if g.begin(torso,ID+"spine"):
		jacket()
		g.finish()
	_fit_coat()
	var throat=piece(torso,"Neck")
	if g.begin(throat,ID+"throat"):
		g.loft([[.49,.062,.057,-.023],[.54,.049,.05,-.022],[.58,.042,.044,-.022],[.62,.038,.043,-.023]],skin.darkened(.18),30,1.,.95)
		g.finish()
	head=piece(torso,"Head",_p(0,570,27))
	var portrait=preload("res://art/anna_face.glb").instantiate()
	head.mesh=portrait.get_node("AnnaFace").mesh
	eyes=piece(head,"Eyes")
	eyes.mesh=portrait.get_node("AnnaEyes").mesh
	brows=piece(head,"Brow")
	brows.mesh=portrait.get_node("AnnaBrow").mesh
	lashes=piece(head,"Lash")
	lashes.mesh=portrait.get_node("AnnaLash").mesh
	piece(head,"Hair").mesh=portrait.get_node("AnnaHair").mesh
	portrait.free()
	var inside=piece(head,"MouthInterior",_p(0,47,73))
	inside.mesh=SphereMesh.new()
	inside.mesh.radial_segments=18
	inside.mesh.rings=8
	inside.scale=Vector3(.035,.016,.011)
	for s in [-1,1]:
		var h=piece(pelvis,"Thigh"+str(s),_p(85*s,0,0))
		hip.append(h)
		if g.begin(h,ID+"hip"+str(s)):
			thigh(s)
			g.finish()
		var k=piece(h,"Shin",_p(0,-390,0))
		leg.append(k)
		if g.begin(k,ID+"shin"):
			shin()
			g.finish()
		var f=piece(k,"Shoe",_p(0,-370,0))
		boot.append(f)
		if g.begin(f,ID+"shoe"+str(s)):
			shoe(s)
			g.finish()
		var a=piece(torso,"Shoulder"+str(s),_p(167*s,476,1))
		upper.append(a)
		if g.begin(a,ID+"arm"+str(s)):
			sleeve(s)
			g.finish()
		var b=piece(a,"Elbow",_p(0,-281,0))
		lower.append(b)
		if g.begin(b,ID+"forearm"+str(s)):
			cuff(s)
			g.finish()
		var hand_mesh=piece(b,"Hand",_p(0,-243,0))
		hands.append(hand_mesh)
		if g.begin(hand_mesh,ID+"hand"+str(s)):
			hand(s)
			g.finish()
	_build_grip()
	scarf_node=piece(torso,"Muffler")
	if g.begin(scarf_node,ID+"muffler"):
		muffler()
		g.finish()
	strap=piece(torso,"Straps")
	if g.begin(strap,ID+"straps"):
		harness()
		g.finish()
	for type in ["anna","emil"]:
		var bag=make_bag(type)
		torso.add_child(bag)
		bag.position=Vector3(0,.103,.183)
		packs[type]=bag
	var materials=[]
	for i in 7:
		var m=ShaderMaterial.new()
		m.shader=preload("res://art/anna_fibers.gdshader") if i>=5 else preload("res://art/anna.gdshader")
		m.set_shader_parameter("surface_kind",i)
		materials.append(m)
	for section in rig.find_children("*","MeshInstance3D",true,false):
		if section==torso:continue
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
	gear("anna",true)
	actor_scale=1.0
	previous=""
	animate(0,0,"idle")
	# Fit the standing mesh from the outsole to the hairline at the crown.
	var top:float=_extreme(head.get_node("Hair"),true)
	var bottom:float=minf(_extreme(boot[0],false),_extreme(boot[1],false))
	actor_scale=1.67/(top-bottom)
	rig.scale=Vector3.ONE*actor_scale
	rig.position.y=-bottom*actor_scale

func _extreme(part: MeshInstance3D, upper_bound:bool) -> float:
	var basis_row:=Vector3.UP
	var tr:=part.transform
	var node:=part.get_parent()
	while node!=self:
		tr=node.transform*tr
		node=node.get_parent()
	basis_row=Vector3(tr.basis.x.y,tr.basis.y.y,tr.basis.z.y)
	var bound:float=-10.0
	var points:PackedVector3Array=part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var factor:float=1 if upper_bound else -1
	for pos in points:bound=maxf(bound,factor*basis_row.dot(pos))
	return tr.origin.y+factor*bound

func set_mood(id:String) -> void:
	_mood=id if id in MODES else "soft"


func _express(blink:float,delta:float):
	var worry:=.87 if _mood=="worried" else (.09 if _mood=="soft" else .035)
	var warmth:=.78 if _mood=="smile" else (.54 if _mood=="soft" else 0.)
	_detail.update(self,delta,_mood,true,blink,worry,warmth,.055+.05*sin(clock*2.2),.09+warmth*.14,gaze+Vector2(.17*sin(clock*1.6),-.44 if _mood=="soft" else -.1))

func animate(delta:float,speed:float,pose:String) -> void:
	super.animate(delta,speed,pose)
	if pose!="reach" and grip>0.:set_grip(move_toward(grip,0.,delta*6.))
	if not rig or kind!="anna":return
	if pose=="dead":
		expression(1.,0.,0.,0.,0.,Vector2.ZERO)
		return
	_express(clampf((1.-eyes.scale.y)/.955,0.,1.),delta)
	var angle:=.042 if _mood=="worried" else (-.023 if _mood=="smile" else .0)
	_incline=lerpf(_incline,angle,1-exp(-delta*5.7))
	head.rotation.z+=_incline
	head.rotation.x+=.002-_incline*.55
	if pose=="idle":head.rotation.y*=.63
	if _drape:
		_drape.set_shader_parameter("pitch",Vector2(hip[0].rotation.x,hip[1].rotation.x)-Vector2.ONE*torso.rotation.x)
		_drape.set_shader_parameter("crouch",1. if pose=="sit" else duck)

func _p(x:float,y:float,z:float)->Vector3:
	return Vector3(x,y,-z)*.001

func _bell(x:float)->float:
	return exp(-x*x)

func _tr(a:Vector3,b:Vector3,c:Vector3,na:Vector3,nb:Vector3,nc:Vector3,ca:Color,cb:Color,cc:Color) -> void:
	g.tri(a,b,c,na,nb,nc,ca)
	g.tint[-2]=cb
	g.tint[-1]=cc

func _grid(rows:Array, paint:Array, flip:bool=false, loop:bool=false) -> void:
	var normals:=[]
	var count:int=rows[0].size()
	for y in rows.size():
		var line:=PackedVector3Array()
		for x in count:
			var a:=maxi(0,x-1)
			var b:=mini(count-1,x+1)
			if loop:
				a=(x+count-1)%count
				b=(x+1)%count
			var across:Vector3=rows[y][b]-rows[y][a]
			var rise:Vector3=rows[mini(y+1,rows.size()-1)][x]-rows[maxi(y-1,0)][x]
			var n:=rise.cross(across).normalized()
			line.append(-n if flip else n)
		normals.append(line)
	for y in range(1,rows.size()):
		var p:PackedVector3Array=rows[y-1]
		var q:PackedVector3Array=rows[y]
		var np:PackedVector3Array=normals[y-1]
		var nq:PackedVector3Array=normals[y]
		var cp:PackedColorArray=paint[y-1]
		var cq:PackedColorArray=paint[y]
		for x in range(count if loop else count-1):
			var a:int=x if not flip else ((x+1)%count)
			var b:int=(x+1)%count if not flip else x
			_tr(p[a],p[b],q[b],np[a],np[b],nq[b],cp[a],cp[b],cq[b])
			_tr(p[a],q[b],q[a],np[a],nq[b],nq[a],cp[a],cq[b],cq[a])

# Interpolate the coat panel at the requested height.
func _profile(rows:Array,y:float)->Vector3:
	var k:=1
	while k<rows.size()-1 and y>rows[k][0]:k+=1
	var a:Array=rows[k-1]
	var b:Array=rows[k]
	var t:=clampf((y-a[0])/(b[0]-a[0]),.0,1.)
	return Vector3(lerpf(a[1],b[1],t),lerpf(a[2],b[2],t),lerpf(a[3],b[3],t))

const DRAPE:="""
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D wool : source_color, filter_linear_mipmap;
uniform vec2 pitch;
uniform float crouch;
void vertex(){
	float side=smoothstep(-.083,.083,VERTEX.x);
	float reach=mix(pitch.x,pitch.y,side);
	float across=1.-smoothstep(.169,.231,abs(VERTEX.x));
	float front=1.-smoothstep(-.081,.066,VERTEX.z);
	float hem=1.-smoothstep(-.154,.124,VERTEX.y);
	float knee=clamp(reach-.11,0.,1.45);
	float high=crouch;
	float w=hem*front*across;
	float y=VERTEX.y;
	float z=VERTEX.z;
	float d=min(.27,max(-.17,y));
	float rotation=knee*w*(1.-high*.16);
	VERTEX.y=y*cos(rotation)-z*sin(rotation);
	VERTEX.z=z*cos(rotation)+d*sin(rotation);
	VERTEX.z-=.045*w*sin(rotation*2.);
	VERTEX.z+=max(-sin(reach),0.)*.137*hem*(1.-front)*across;
	VERTEX.y+=high*.052*hem;
	VERTEX.z+=high*.061*hem*front;
}
void fragment(){
	ALBEDO=(OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2)))*texture(wool,UV).rgb;
	SPECULAR=.17;
	ROUGHNESS=.91;
}
"""
var _drape:ShaderMaterial

func _fit_coat()->void:
	var wool:StandardMaterial3D=torso.mesh.surface_get_material(0)
	var shader:=Shader.new()
	shader.code=DRAPE
	_drape=ShaderMaterial.new()
	_drape.shader=shader
	_drape.set_shader_parameter("wool",wool.albedo_texture)
	torso.material_override=_drape

func _strand(points:Array,r:float,c:Color,depth:float=.76)->void:
	var path:=[]
	for p in points:path.append(_p(p[0],p[1],p[2]))
	g.lock(path,r*.001,r*.001*depth,c,8 if r>1 else 4)

const CUT:=[
	[-234,237,162,-181],[-230,238,163,-182],[-223,237,162,-181],[-184,228,157,-175],
	[-135,215,151,-169],[-80,204,144,-160],[-14,188,135,-146],[32,174,124,-132],
	[80,158,112,-117],[121,146,105,-111],[152,143,104,-109],[182,144,105,-109],
	[219,148,108,-110],[263,155,117,-111],[293,162,133,-111],[327,171,142,-112],
	[354,175,141,-113],[392,178,134,-113],[427,179,118,-104],[460,183,106,-98],
	[484,187,96,-90],[502,178,83,-80],[520,143,75,-73],[542,77,65,-61]
]

func _wool(a:float,y:float,section:Vector3) -> Vector3:
	var f:float=(1.-smoothstep(-210.,115.,y))
	var w:float=sin(11.*a+y*.003)*3.6+2.2*sin(17.*a-y*.002)+.84*cos(27.*a-y*.006)
	var x:float=section.x*sin(a)+f*w*sin(a)
	var z:float=lerpf(section.z,section.y,.5+signf(cos(a))*.5*pow(absf(cos(a)),.9))
	var depth:float=cos(a)*(w*f+1.3*sin(a*13.+y*.011)+3.3*sin(y*.11+5.*a)*_bell((y-173.)/51.))
	var hem:float=pow(f,3)*(3.1*sin(a*4.)+1.7*sin(a*9.)+4.*cos(a*2.))
	return _p(x,y+hem,z+depth)

func _press(x:float,y:float,offset:float=0.,back:bool=false)->Vector3:
	var cross_section:=_profile(CUT,y)
	var a:=asin(clampf(x/cross_section.x,-.999,.999))
	if back:a=PI-a
	return _wool(a,y,cross_section)+_p(0,0,-offset if back else offset)

func _strip(path:Array,r:float,color:Color,back:bool=false)->void:
	var out:=[]
	for v in path:out.append(_press(v[0],v[1],v[2],back))
	g.stroke(out,r*.001,color,-1,6)

func _flap(border:Array,c:Color)->void:
	var lines:=[]
	var tint:=[]
	for row in border:
		var pts:=PackedVector3Array()
		var colors:=PackedColorArray()
		for i in 9:
			var t:=i*.125
			var x:=lerpf(row[0],row[2],t)
			var y:=lerpf(row[1],row[3],t)
			pts.append(_press(x,y,row[4]+sin(t*PI)*3.6))
			colors.append(c.lightened(.032*sin(t*PI)))
		lines.append(pts)
		tint.append(colors)
	_grid(lines,tint,border[0][0]>border[0][2])

func _button(x:float,y:float,rad:float)->void:
	var p:=_press(x,y,4.)
	var c:=Color("432e25")
	g.oval(p,_p(rad+2,rad+2,-4),c,12,5)
	g.oval(p+_p(0,0,3.5),_p(rad,rad,-4),Color("a6764c"),13,5)
	g.oval(p+_p(0,0,4.7),_p(rad-1.8,rad-1.8,-3.4),Color("6a4532"),13,5)
	for k in [-1,1]:
		g.oval(p+_p(2.8*k,0,8.4),Vector3.ONE*.0017,c,6,3)
	g.line(p+_p(-2.6,0,8.5),p+_p(2.6,0,8.5),.00078,THREAD)

func jacket()->void:
	var lines:=[]
	var tints:=[]
	for row in CUT:
		var path:=PackedVector3Array()
		var paint:=PackedColorArray()
		var y:float=row[0]
		for j in 60:
			var a:=j*TAU/60.
			path.append(_wool(a,y,Vector3(row[1],row[2],row[3])))
			var wear:float=.16*(1.-smoothstep(-211.,-126.,y))+.074*smoothstep(414.,507.,y)
			var dirt:float=.19*_bell((y+200.-23.*sin(a*6.))/24.)*(.55+.45*sin(7*a))
			var fold:float=sin(a*12.+y*.003)+.6*cos(a*15.-y*.01)+.43*sin(23.*a)
			var c:=BARK.lerp(CUFF,wear+.061*fold+.049*cos(4*a))
			c=c.darkened(dirt+.083*_bell((y-119.)/21.)+.1*_bell((y-488.)/41.))
			paint.append(c)
		lines.append(path)
		tints.append(paint)
	_grid(lines,tints,false,true)
	for i in 60:
		var j:=(i+1)%60
		g.line(lines[0][i],lines[0][j],.0022,Color("53362d"))
		g.line(lines[2][i],lines[2][j],.00135,OAK)
		g.triangle(lines[-1][j],lines[-1][i],_p(0,541,0),BARK)
	
	g.loft([[.482,.098,.091,-.012],[.54,.085,.078,-.01],[.576,.069,.073,-.01],[.58,.058,.062,-.012]],Color("b59672"),24,.91)
	# Wrap front with one row of horn buttons and a curved half belt at the back.
	for s in [-1,1]:
		_flap([[4*s,305.,9*s,309.,6.],[20*s,354.,108*s,405.,11.],[49*s,440.,127*s,458.,13.],[58*s,508.,80*s,504.,9.]],BARK.lightened(.057))
		_strip([[9*s,309.,8.],[108*s,405.,13.],[127*s,458.,15.],[80*s,504.,11.]],2.1,OAK)
		_strip([[97*s,496.,2.],[81*s,390.,2.],[59*s,246.,2.],[61*s,140.,3.],[93*s,-20.,3.],[143*s,-227.,3.]],1.85,Color("50372a"),true)
		_flap([[72*s,26.,80*s,17.,6.],[68*s,52.,95*s,32.,9.],[129*s,114.,146*s,90.,9.],[139*s,115.,146*s,108.,5.]],OAK)
		for k in 13:
			var x:=76.+k*4.8
			g.line(_press(s*x,28.+k*5.,11.),_press(s*(x+2.),30.+k*5.,11.),.0008,TWILL)
		for k in 8:
			_strip([[0,148+k*4,4],[47*s,152+k*4,5],[93*s,161+k*4,5],[126*s,166+k*4,5]],2.6,OAK,true)
		g.oval(_press(s*84.,174.,10.,true),_p(10,10,-4),BRASS)
	for k in 2:
		var edge:=[]
		for row in CUT:
			if row[0]<350:edge.append([32.-row[0]*.052+k*5,row[0],3.])
		_strip(edge,2.1 if k==0 else .85,Color("402b23") if k==0 else CUFF)
	for y in [-114.,-21.,72.,165.,258.,325.]:_button(11.-y*.052,y,11.)

func sleeve(s:int)->void:
	g.loft([[-.311,.044,.048],[-.293,.056,.058],[-.279,.06,.063],[-.26,.059,.064,.003],[-.243,.057,.062,.003,0,.93],[-.22,.059,.061],[-.171,.061,.062],[-.12,.064,.065],[-.058,.067,.069],[-.01,.069,.073],[.016,.062,.068],[.034,.05,.056],[.046,.031,.042],[.048,.015,.026]],BARK,18,1.,.72)
	var seam:=[]
	for j in 14:
		var t:=j/13.
		seam.append(_p(s*(60-9*t),11.-270.*t,-34.))
	g.stroke(seam,.00162,Color("583c30"))
	for j in 3:
		var k:=j*19
		_strand([[s*10.,-161.-k,61],[s*36.,-171.-k,48],[s*56.,-192.-k,21],[s*57.,-209.-k,-17]],5.3-j*.65,BARK.lightened(.04))
	_strand([[s*36.,-43.,60.],[s*7.,-64.,71.],[-s*30.,-78.,58.]],5.4,BARK.darkened(.11))
	g.oval(_p(s*17,-226,-56),_p(35,54,-10),Color("76503a"),14,7)
	for j in 15:
		var t:=TAU*j/15.
		g.line(_p(s*17+33*cos(t),-226+49*sin(t),-62),_p(s*17+33*cos(t+.2),-226+49*sin(t+.2),-62),.001,Color("ab8661"))

func cuff(s:int)->void:
	g.loft([[-.242,.04,.043],[-.193,.044,.049],[-.176,.051,.052],[-.143,.051,.054],[-.109,.055,.056],[-.084,.054,.056,0,0,.94],[-.053,.058,.059],[-.021,.059,.062],[.01,.06,.062],[.034,.047,.049]],BARK,18,1.,.7)
	g.loft([[-.25,.037,.037],[-.241,.043,.045],[-.226,.042,.046]],Color("b69f7c"),18)
	g.loft([[-.244,.046,.048],[-.24,.048,.049],[-.193,.05,.054],[-.191,.047,.052]],BARK.lightened(.045),18,1.,.72)
	g.loft([[-.238,.0485,.05],[-.235,.0486,.05]],Color("5e4231"),18)
	g.loft([[-.196,.051,.054],[-.192,.051,.054]],Color("51372b"),18)
	g.oval(_p(s*49,-217,0),_p(4,10,-10),Color("432d24"),10,6)
	g.oval(_p(s*52,-217,0),_p(3,8,-8),Color("916746"),10,6)
	for j in 10:
		var a:=j*.29
		g.line(_p(s*49*sin(a),-201.,53*cos(a)),_p(s*49*sin(a+.12),-201.,53*cos(a+.12)),.001,Color("b58a5d"))
	_strand([[-s*33,-52.,48],[s*4,-73.,54],[s*37,-108.,43],[s*51,-122.,9]],4.7,BARK.lightened(.058))
	_strand([[s*57,-71.,14],[s*53,-90.,30],[s*25,-121.,48],[s*8,-161.,44]],4.7,BARK.darkened(.092))
	_strand([[s*51,-139.,6],[s*41,-161.,30],[s*20,-171.,45]],4.8,BARK.lightened(.052))
	if s==1:
		for j in 5:
			var a:=j*.12+.41
			g.line(_p(48*sin(a),-245.+cos(j)*3,50*cos(a)),_p(48*sin(a+.09),-229.+cos(j)*4,50*cos(a+.09)),.0013,TWILL)

var grip:=0.0
func set_grip(amount:float)->void:
	grip=clampf(amount,0.,1.)
	if hands.size()==2 and kind=="anna":
		hands[1].set_blend_shape_value(0,grip)

func _build_grip(side:int=1):
	var source=hands[side].mesh.surface_get_arrays(0)
	var closed=MeshInstance3D.new()
	if g.begin(closed,ID+"hand_closed"+str(side)):
		hand(2*side-1,true)
		g.finish()
	var end=closed.mesh.surface_get_arrays(0)
	closed.free()
	var delta=[]
	delta.resize(Mesh.ARRAY_MAX)
	for slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL]:
		var d:PackedVector3Array=end[slot]
		for i in d.size():d[i]-=source[slot][i]
		delta[slot]=d
	var mesh=ArrayMesh.new()
	mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_RELATIVE
	mesh.add_blend_shape("Grip")
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,source,[delta])
	hands[side].mesh=mesh
	if side==1:set_grip(grip)

func _finger(j:int,s:int,closed:bool,shade:Color):
	var rows:=[]
	var colors:=[]
	var length:float=[.068,.076,.069,.054][j]
	var z:=.0255-.017*j
	for i in 27:
		var t:float=i/26. if i<24 else [0.94,0.981,1.][i-24]
		var arc:=length/.030 if closed else .32+.07*j
		var theta:=arc*t
		var radius:=length/arc
		var center:=Vector3(s*(.005+radius*(cos(theta)-1.)),-.081-radius*sin(theta),-z)
		var axis:=Vector3(s*cos(theta),-sin(theta),0.)
		var r:float=(.0097-.003*t+.0006*cos(4*PI*t))*sqrt(maxf(.0001,1.-pow(maxf(0.,(t-.9)*10.),2.)))
		var line:=PackedVector3Array()
		var tint:=PackedColorArray()
		for k in 18:
			var a:=k*TAU/18.
			var normal:=axis*cos(a)+Vector3.BACK*sin(a)
			var point:=center+r*normal
			if i==0:point.y=-.068
			line.append(point)
			var nail:=cos(a)>.7 and i in [22,23,24]
			tint.append(Color("e8b7a4") if nail else shade.darkened(.048*t))
		rows.append(line)
		colors.append(tint)
	_grid(rows,colors,s>0,true)



func hand(s:int,closed:bool=false)->void:
	if s==1:
		_strand([[17.45,-52,8],[18,-49,4],[18,-48,1],[18,-45,-2],[17.5,-43,-7]],1.15,Color("9b5147"))
		_strand([[17.7,-56,5],[18,-54,1],[17.8,-53,-2]],.67,Color("ae6656"))
	var hand_color:=skin.lerp(Color("a66952"),.22)
	g.loft([[-.087,.007,.031,0,.003*s],[-.082,.012,.035,0,.003*s],[-.076,.014,.036,0,.002*s],[-.065,.017,.036,0,.002*s],[-.036,.018,.033],[-.014,.019,.027],[.009,.023,.025],[.032,.024,.027]],hand_color,36,.65,.91)
	for j in 4:
		_finger(j,s,closed,hand_color)
		if j==2 and s<0:
			g.line(_p(-4,-96,-8.5),_p(-4,-101,-8.5),.0098,Color("bb9058"),.0097,18)
	if closed:
		_strand([[-10,-34,15],[-22,-45,29],[-35,-49,33],[-45,-54,26],[-51,-62,14]],11.,hand_color)
		g.oval(_p(-45,-54,26),_p(9,12,-8),hand_color,12,8)
	else:
		_strand([[-10*s,-34,15],[-18*s,-53,29],[-22*s,-73,39],[-24*s,-87,39],[-23*s,-99,36]],11.,hand_color)
		g.oval(_p(-23*s,-87,39),_p(9,12,-8),hand_color,12,8)
	g.oval(_p(-8*s,-43,21),_p(15,25,-13),hand_color,14,8)

func shin()->void:
	g.loft([[-.326,.047,.053],[-.208,.054,.062,.006],[-.166,.059,.066,.009],[-.121,.06,.065,.01],[-.105,.061,.066,.01],[-.08,.056,.061,.01,0,.92],[-.063,.061,.067,.008],[-.026,.057,.065],[-.007,.062,.07,-.004],[.029,.056,.066]],trouser,16,1.,.7)
	g.loft([[-.39,.054,.062],[-.347,.055,.061],[-.318,.052,.062],[-.291,.056,.066],[-.277,.055,.063],[-.259,.06,.066,.003],[-.19,.061,.069,.007],[-.182,.06,.068,.007]],Color("4d3327"),16,.95,.84)
	g.loft([[-.202,.063,.071,.006],[-.18,.063,.071,.006]],Color("613e2c"),16)
	for j in 3:
		var k:=11.*j
		_strand([[-45.,-274.+k,36.],[-22.,-285.+k,55.],[27.,-284.+k,50.],[50.,-291.+k,31.]],4.3,Color("65422f"))
	g.line(_p(0,-195,-78),_p(0,-344,-62),.0026,Color("765341"))

func thigh(s:int)->void:
	g.loft([[-.426,.047,.06],[-.39,.065,.074],[-.368,.063,.079,-.007],[-.342,.068,.077],[-.323,.065,.072,.002,0,.88],[-.29,.072,.08],[-.256,.073,.083],[-.159,.073,.074],[-.101,.069,.061],[-.04,.068,.054],[.031,.06,.049]],trouser,16,.98,.74)
	g.lock([Vector3(-.025*s,-.302,.071),Vector3(.016*s,-.28,.078),Vector3(.059*s,-.251,.053)],.006,.006,trouser.lightened(.056))
	g.line(Vector3(.071*s,-.112,.007),Vector3(.068*s,-.344,.003),.0019,trouser.lightened(.091))
	g.stroke([Vector3(.063*s,-.291,-.03),Vector3(.023*s,-.32,-.073),Vector3(-.027*s,-.336,-.068)],.0041,trouser.lightened(.043),.0008)

func muffler()->void:
	var weave:=[]
	var tint:=[]
	for j in range(24):
		var row:=PackedVector3Array()
		var paint:=PackedColorArray()
		var t:=j/23.
		for k in range(48):
			var a:=k*TAU/48.
			var ridge:=sin(19*t+3.15*sin(a)+.5*cos(a*3.))
			var overlap:=pow(absf(sin(11.*t+a*.7)),.85)
			var w:float=lerpf(142.,91.,t)+ridge*4.+overlap*4.
			var y:=t*124.+470.+sin(a)*17.*cos(PI*t)-8.*cos(2.*a)
			var depth:float=(w+7.)*cos(a)+26.-6.*t
			row.append(_p(w*sin(a),y,depth))
			var shade:float=.08*ridge+.04*overlap
			var rust:=RUSSET.lightened(maxf(shade,0.)*.67).darkened(maxf(-shade,0.))
			paint.append(rust if j>0 else MAHOGANY)
		weave.append(row)
		tint.append(paint)
	_grid(weave,tint,false,true)
	for i in 48:
		var k:=(i+1)%48
		g.triangle(weave[-1][i],weave[-1][k],_p(0,560.,16.),MAHOGANY)
		g.triangle(weave[0][k],weave[0][i],_p(0,506.,16.),MAHOGANY)
	for j in [2,4,19,21]:
		var border:=[]
		for i in 49:border.append(weave[j][i%48])
		g.stroke(border,.0018,Color("a14d3b"),-1,4)
	g.oval(_p(-75,485,155),_p(51,43,-36),RUSSET.darkened(.13),16,8)
	_strand([[-48,510,172],[-46,488,183],[-73,468,187],[-104,468,172]],10.4,RUSSET.lightened(.034))
	_strand([[-62,518,159],[-96,513,175],[-115,491,160],[-120,473,142]],8.8,RUSSET)
	for k in 2:_fringe(k)

func _fringe(side:int)->void:
	var path:=[]
	var colors:=[]
	var length:=278.-side*103.
	for j in 28:
		var row:=PackedVector3Array()
		var tint:=PackedColorArray()
		var t:=1.-j/27.
		for i in 11:
			var u:=i/5.-1.
			var x:float=-76.+side*27.+(u*39.+sin(PI*t)*12.-t*12.)+side*t*32.
			var y:float=481.-length*t+u*8.+sin(3.*u)*t*4.
			var z:float=166.+side*20.+4.*sin(6.*u+2.7*t)-19.*t+6.*cos(t*11.)
			row.append(_p(x,y,z))
			var shade:float=.05+.035*cos(u*9.)+.023*sin(t*12.)
			var c:=RUSSET.darkened(shade+.04*(1.-side))
			if j==2 or j==4:c=Color("c68658")
			if j==3:c=Color("753425")
			tint.append(c)
		path.append(row)
		colors.append(tint)
	_grid(path,colors)
	for i in 11:
		var a:Vector3=path[0][i]
		var b:=a+_p(sin(i)*4.,-13.-2.5*sin(i),.0)
		g.stroke([a,b,b+_p(-2.+cos(i)*4,-11.-4*sin(i*1.9),2.5*sin(i*2.5))],.0029,RUSSET,.0012,6)

func harness()->void:
	for s in [-1,1]:
		var pts:=[_p(106*s,395,-152),_p(115*s,482,-103),_p(125*s,515,-58),_p(135*s,528,13),_p(136*s,504,71),_p(135*s,454,96),_p(137*s,399,108),_p(141*s,342,105),_p(149*s,279,80),_p(156*s,223,14),_p(151*s,198,-54),_p(127*s,176,-115),_p(106*s,176,-148)]
		var path:=[]
		var paint:=[]
		var trim:=[]
		for j in range(73):
			var t:=j/6.
			var i:=mini(int(t),11)
			var center:Vector3=pts[i].cubic_interpolate(pts[i+1],pts[maxi(i-1,0)],pts[mini(12,i+2)],t-i)
			var tangent:Vector3=(pts[mini(12,i+1)]-pts[maxi(0,i-1)]).normalized()
			var across:=Vector3.RIGHT.slide(tangent).normalized()
			var out:=tangent.cross(across)
			var row:=PackedVector3Array()
			var colors:=PackedColorArray()
			for k in 16:
				var a:=TAU*k/16.
				row.append(center+.019*across*signf(cos(a))*pow(absf(cos(a)),.55)+.009*out*signf(sin(a))*pow(absf(sin(a)),.54))
				colors.append(Color("805336") if k%8 in [1,7] else Color("573626").lightened(.045*sin(t*5.)))
			path.append(row)
			paint.append(colors)
			trim.append(center+across*.013*s-out*.0096)
		_grid(path,paint,false,true)
		for j in range(1,71,2):g.line(trim[j],trim[j].lerp(trim[j+1],.73),.00082,TWILL)
		g.block(_p(138*s,371.,119),_p(36,36,-10),Color("b48655"),Vector3(0,-.46*s,.086*s))
		g.block(_p(138*s,371.,126),_p(26,26,-8),Color("563624"),Vector3(0,-.46*s,.086*s))

func make_bag(type:String,repaired:bool=false)->Node3D:
	if type!="anna":return super.make_bag(type,repaired)
	var bag:=MeshInstance3D.new()
	bag.name="Bag_anna"
	if g.begin(bag,ID+"satchel"):
		_satchel()
		g.finish()
	var patch:=piece(bag,"Patch",Vector3(.003,.083,.099))
	if g.begin(patch,ID+"patch"):
		g.loft([[-.05,.051,.009],[-.04,.061,.018],[.03,.061,.021],[.052,.06,.014]],OAK,12,.49)
		g.line(Vector3(-.05,.025,.021),Vector3(.05,.025,.021),.0023,THREAD)
		g.oval(Vector3(.0,.019,.022),Vector3(.009,.009,.004),BRASS)
		g.finish()
	patch.visible=repaired
	return bag

func _satchel()->void:
	var leather:=Color("543327")
	var deep:=Color("654833")
	var trim:=Color("826346")
	# Folded blanket lashed under the canvas flap.
	g.line(_p(-178,42,-78),_p(178,42,-78),.043,Color("6b6252"),.044,32)
	for s in [-1,1]:
		g.line(_p(s*93,42,-78),_p(s*113,42,-78),.046,deep,.046,24)
		var spiral:=[]
		for k in 64:
			var r:=3.+k*.59
			spiral.append(_p(179*s,42+r*sin(k*.34),-78+r*cos(k*.34)))
		g.stroke(spiral,.0019,TWILL)
	g.loft([[.003,.126,.047],[.013,.15,.064],[.025,.168,.074],[.047,.17,.079],[.066,.168,.075],[.108,.164,.078],[.137,.17,.082],[.17,.168,.079],[.198,.168,.078],[.225,.162,.073],[.25,.15,.065],[.278,.139,.058],[.294,.106,.054]],TWILL,28,.57,.74)
	g.loft([[.001,.135,.051],[.007,.151,.066],[.028,.171,.076],[.039,.173,.082]],leather,26,.53)
	g.loft([[.162,.145,.06,.03],[.179,.16,.077,.024],[.198,.166,.085,.018],[.219,.169,.086,.015],[.24,.16,.078,.011],[.281,.148,.069,.002],[.299,.129,.058],[.305,.119,.047]],Color("a5855d"),26,.56,.77)
	var rim:=[]
	for i in range(-16,17):
		var t:=float(i)/16.
		var y:=.168+.024*pow(absf(t),3.)
		var z:=.1-.012*pow(absf(t),4.)
		rim.append(Vector3(.147*t,y,z))
		if i%2==0:g.line(Vector3(.147*t-.003,y+.012,z+.005),Vector3(.147*t+.003,y+.012,z+.005),.0015,THREAD)
	g.stroke(rim,.0038,deep)
	g.stroke([Vector3(-.072,.294,.0),Vector3(-.056,.336,.0),Vector3(-.031,.347,.0),Vector3(.032,.347,.0),Vector3(.054,.336,.0),Vector3(.073,.294,.0)],.011,leather)
	for s in [-1,1]:
		var x:float=s*.108
		g.block(Vector3(x,.088,.077),Vector3(.032,.113,.009),deep,Vector3(.094,-.093*s,0))
		g.block(Vector3(x,.171,.098),Vector3(.032,.072,.009),deep,Vector3(.13,-.093*s,0))
		g.block(Vector3(x,.224,.1),Vector3(.032,.052,.009),deep,Vector3(-.13,-.093*s,0))
		g.block(Vector3(x,.263,.078),Vector3(.032,.051,.009),deep,Vector3(-.61,-.093*s,0))
		g.block(Vector3(x,.144,.109),Vector3(.043,.041,.014),Color("b38a54"))
		g.block(Vector3(x,.144,.116),Vector3(.032,.03,.01),leather)
		g.block(Vector3(x,.144,.122),Vector3(.005,.02,.008),BRASS)
		g.oval(Vector3(x,.083,.084),Vector3(.007,.007,.004),Color("b58b5a"))
		_strand([[s*169,44,-12],[s*164,127,-19],[s*165,193,-26],[s*144,257,-29]],4.6,trim)
		_strand([[s*163,68,-17],[s*169,87,-8],[s*168,143,5],[s*154,174,-7]],4.6,Color("846548"))
		for j in 5:
			var y:=.051+j*.022
			g.line(Vector3(.17*s,y,.012),Vector3(.17*s,y+.009,.012),.0016,THREAD)
	g.block(Vector3(-.012,.23,.109),Vector3(.092,.04,.008),leather,Vector3(.04,.05,-.064))
	g.block(Vector3(-.012,.23,.114),Vector3(.075,.03,.004),Color("d5bd8e"))
	for j in 3:
		g.line(Vector3(-.039,.235-.006*j,.118),Vector3(.015-.01*j,.235-.006*j,.118),.0013,Color("5c4835"))



