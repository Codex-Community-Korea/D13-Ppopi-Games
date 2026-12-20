extends Node3D

# Four visits to the mountains. Local model coordinates in metres.
var points: Dictionary = {}
var yaw: float = 0.0
var _rng := RandomNumberGenerator.new()
var _day := 1
var _flags := {}
var _origin := Transform3D.IDENTITY
var _body: StaticBody3D
var _parts := {}
var _layers := {}
var _saved_parts := {}
var _current_layer: Node3D
var _approach_lamp: SpotLight3D
var _advance := 0.0
var _materials := {}
var _heat: Array[OmniLight3D] = []
var _clock := 0.0
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const V := Vector3.ZERO
const WOOD := Color("6c4e37")
const PINE := Color("947252")
const TAR := Color("332924")
const IRON := Color("383938")
const ASH := Color("716963")
const DUST := Color("927e66")
const OCHRE := Color("a95b36")
const CLOTH := Color("bfaf8d")
const OLIVE := Color("57543d")
const GLASS := Color("4b656d")
const FIRE := Color("ffbb6b")
const ROCK := Color("686765")

func build(place: String, day: int, flags: Dictionary) -> void:
	_day = day
	_flags = flags
	_rng.seed = 3651944
	_body = StaticBody3D.new()
	add_child(_body)
	_body.name = "Architecture"
	_materials_init()
	match place:
		"market": _market()
		"cabin": _cabin()
		"trail": _trail()
		"crater": _crater()
	if place=="trail":
		_wind(Vector3(9,5.15,10),Vector3(18,1,13),Color("855937"),62)
	elif place=="market":
		_wind(Vector3(-2,4.83,3),Vector3(14,1.4,18),Color("9d6d4d"),42)
	elif place=="crater" and day==4:
		_wind(Vector3(-2,4.31,-1),Vector3(6,1,5),Color("514c47"),54)
	_flush(self)
	_refresh_layers()

func _flush(owner_node:Node3D) -> void:
	for key in _parts:
		var part: SurfaceTool = _parts[key]
		var m := MeshInstance3D.new()
		m.mesh = part.commit()
		if key.z > 0:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		owner_node.add_child(m)
	_parts.clear()

func _start_layer(key:String) -> void:
	_saved_parts=_parts
	_parts={}
	_current_layer=Node3D.new()
	_current_layer.name=key
	_layers[key]=_current_layer
	add_child(_current_layer)

func _end_layer() -> void:
	_flush(_current_layer)
	_current_layer=null
	_parts=_saved_parts
	_saved_parts={}

func _refresh_layers() -> void:
	if _layers.has("stove"):
		var cloth:String=str(_flags.get("cloth",""))
		_layers.stove.visible=bool(_flags.get("fire",false))
		_layers.embers.visible=not _layers.stove.visible
		_layers.stock.visible=not _flags.get("cache",[]).is_empty() and _day<7
		_layers.curtain.visible=cloth=="window"
		_layers.uncovered.visible=cloth!="window"
		_layers.blanket.visible=cloth=="bed"
		_layers.linen.visible=cloth==""
		_layers.scarf.visible=(_day==5 or (_day==4 and _flags.get("blast",false))) and not _flags.get("scarf",false)
		_layers.mud.visible=_day>=4 and not _flags.get("swept",false)
	if _layers.has("cart_logs"):
		var trip:=int(_flags.get("trip",0))
		var stolen:=bool(_flags.get("stolen",false))
		_layers.cart_logs.visible=_day<=3 and not stolen
		_layers.cart_first.visible=_day==3 and trip<2
		_layers.cart_second.visible=_day==3 and trip<4
		_layers.bakery_first.visible=_day==3 and trip>=3
		_layers.bakery_second.visible=_day==3 and trip>=5
		var helped:=bool(_flags.get("water_help",false))
		_layers.spare.visible=not bool(_flags.get("canteen",false)) and not helped
		_layers.returned.visible=helped and _day>=4
		_layers.delivered.visible=helped and _day<4
		_layers.cart_first.position.y=-.235 if stolen else 0.0
		_layers.cart_second.position.y=-.235 if stolen else 0.0

func _process(dt: float) -> void:
	_clock += dt
	_refresh_layers()
	if _approach_lamp!=null:
		_advance=minf(_advance+dt,13.0)
		var ratio:=smoothstep(0.0,11.0,_advance)
		_approach_lamp.position=Vector3(1.55+sin(_advance*.62),1.31+.06*sin(_advance*7.0),12.25-6.15*ratio)
		_approach_lamp.light_energy=2.7+ratio*2.7
		_approach_lamp.look_at(to_global(Vector3(-3.52+sin(_advance*1.75)*2.89,.67+sin(_advance*2.4)*.50,.52)),Y)
	for i in _heat.size():
		var lamp := _heat[i]
		var t := _clock + i
		lamp.light_energy = float(lamp.get_meta("power"))*(1.0 + sin(t*3.9)*0.046 + sin(t*11.0)*0.025)

func _materials_init() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.044
	noise.fractal_octaves = 5
	var tex := noise.get_seamless_image(256,256)
	var pixels := tex.get_data()
	for i in pixels.size():
		pixels[i] = 164+int(pixels[i]*.292)
	tex.set_data(256,256,false,tex.get_format(),pixels)
	tex.generate_mipmaps()
	var img := ImageTexture.create_from_image(tex)
	for key in [0,1,2,3]:
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if key == 0:
			m.albedo_texture = img
			m.albedo_color = Color(1.24,1.24,1.24)
			m.roughness = 0.89
			m.metallic_specular = 0.23
		if key == 1:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if key==3:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_materials[key] = m

func _r(a:float,b:float) -> float:
	return _rng.randf_range(a,b)

func _tone(c:Color, k:float) -> Color:
	return Color(c.r*k,c.g*k,c.b*k)

func _local(o:Vector3=V, spin:float=0.0) -> void:
	_origin = Transform3D(Basis(Y,spin),o)

func _at(v:Vector3, kind:int) -> SurfaceTool:
	var key := Vector3i(floori(v.x/20),floori(v.z/20),kind)
	if not _parts.has(key):
		var part := SurfaceTool.new()
		part.begin(Mesh.PRIMITIVE_TRIANGLES)
		part.set_material(_materials[kind])
		_parts[key]=part
	return _parts[key]

func _face(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color,elong:bool=false) -> void:
	var ab := b-a
	var ad := d-a
	var n := ab.cross(ad).normalized()
	var u := ab.length()*0.53
	var v := ad.length()*0.53
	if elong:
		if u>v: v*=8.2
		else: u*=8.2
	var uv0 := Vector2(fposmod(a.z+a.x,1.0),fposmod(a.y,1.0))
	var uv1 := uv0+Vector2(u,0)
	var uv2 := uv0+Vector2(u,v)
	var uv3 := uv0+Vector2(0,v)
	st.set_normal(n)
	st.set_color(tint)
	st.set_uv(uv0)
	st.add_vertex(a)
	st.set_uv(uv2)
	st.add_vertex(c)
	st.set_uv(uv1)
	st.add_vertex(b)
	if c!=d:
		st.set_uv(uv0)
		st.add_vertex(a)
		st.set_uv(uv3)
		st.add_vertex(d)
		st.set_uv(uv2)
		st.add_vertex(c)

func _poly(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color,kind:int=0) -> void:
	var start:Vector3=_origin*a
	_face(_at(start,kind),start,_origin*b,_origin*c,_origin*d,tint)

func _solid(p:Vector3,s:Vector3,basis:Basis=Basis.IDENTITY) -> void:
	var shape := BoxShape3D.new()
	shape.size=s
	var node := CollisionShape3D.new()
	node.shape=shape
	node.transform = _origin*Transform3D(basis,p)
	_body.add_child(node)

func _box(p:Vector3,s:Vector3,tint:Color,block:bool=false,rot:Vector3=V,grain:bool=false,kind:int=0) -> void:
	var basis := Basis.from_euler(rot)
	if block: _solid(p,s,basis)
	var pos:Vector3=_origin*p
	var st := _at(pos,kind)
	var axis := _origin.basis*basis
	var x := axis.x*s.x*0.5
	var y := axis.y*s.y*0.5
	var z := axis.z*s.z*0.5
	var a := pos-x-y-z
	var b := pos+x-y-z
	var c := pos+x+y-z
	var d := pos-x+y-z
	var e := pos-x-y+z
	var f := pos+x-y+z
	var g := pos+x+y+z
	var h := pos-x+y+z
	_face(st,e,f,g,h,tint,grain)
	_face(st,b,a,d,c,tint,grain)
	_face(st,f,b,c,g,tint,grain)
	_face(st,a,e,h,d,tint,grain)
	_face(st,h,g,c,d,tint,grain)
	_face(st,a,b,f,e,tint,grain)

func _board(p:Vector3,s:Vector3,tint:Color=WOOD,rot:Vector3=V) -> void:
	_box(p,s,tint,false,rot,true)

func _line(a:Vector3,b:Vector3,w:float,tint:Color,d:float=-1.0) -> void:
	var lead := b-a
	if lead.length_squared()<0.0001:return
	var rot := Basis.looking_at(lead, X if absf(lead.normalized().y)>0.995 else Y)
	_box((a+b)*0.5,Vector3(w,w if d<0.0 else d,lead.length()),tint,false,rot.get_euler(),true)

func _tube(a:Vector3,b:Vector3,r1:float,r2:float,tint:Color,sides:int=8,kind:int=0,cap:bool=true) -> void:
	var from:Vector3=_origin*a
	var to:Vector3=_origin*b
	var axis := (to-from).normalized()
	var u := axis.cross(X if absf(axis.y)>0.9 else Y).normalized()
	var v := axis.cross(u)
	var st := _at(from,kind)
	var pre := u
	for i in range(1,sides+1):
		var t := TAU*float(i)/sides
		var nxt := cos(t)*u+sin(t)*v
		var tone := _tone(tint,1.0 if kind==1 else 1.0-0.06*(i%3))
		if r2>0.001:
			_face(st,from+pre*r1,from+nxt*r1,to+nxt*r2,to+pre*r2,tone,true)
			if cap:_face(st,to,to+pre*r2,to+nxt*r2,to+nxt*r2,tint)
		else:
			_face(st,from+pre*r1,from+nxt*r1,to,to,tone)
		pre=nxt

func _light(p:Vector3,power:float,radius:float,c:Color=FIRE,alive:bool=false) -> void:
	var l:=OmniLight3D.new()
	l.position=_origin*p
	l.light_color=c
	l.light_energy=power
	l.omni_range=radius
	l.omni_attenuation=1.13
	l.light_specular=0.36
	if _current_layer==null: add_child(l)
	else: _current_layer.add_child(l)
	if alive:
		l.set_meta("power",power)
		_heat.append(l)

func _lamp(p:Vector3,power:float=1.1) -> void:
	_tube(p-Y*.19,p-Y*.10,.108,.088,IRON)
	_tube(p-Y*.11,p+Y*.11,.072,.063,Color("ffdb8f"),8,1)
	_tube(p+Y*.11,p+Y*.20,.116,.04,IRON)
	for i in [-1,1]: _line(p+X*.085*i-Y*.13,p+X*.085*i+Y*.15,.017,IRON)
	_light(p+Z*.22,power,4.7,FIRE,true)

func _disc(p:Vector3,w:float,h:float,tint:Color,angle:float=0.0,sides:int=9) -> void:
	var center:Vector3=_origin*p
	var st := _at(center,2)
	var rot := _origin.basis*Basis(Y,angle)
	var pre := rot.x*w
	for i in range(1,sides+1):
		var t := TAU*float(i)/sides
		var nxt := cos(t)*rot.x*w+sin(t)*rot.z*h
		_face(st,center,center+nxt,center+pre,center+pre,tint)
		pre=nxt

func _point(key:String,x:float,z:float) -> void:
	points[key] = Vector3(x,0,z)

func _fence(a:Vector3,b:Vector3,h:float=1.15,fill:bool=false) -> void:
	var n:= ceili(a.distance_to(b)/2.55)
	var dir:Vector3=(b-a).normalized()
	var turn:=atan2(dir.x,dir.z)
	_solid((a+b)*.5+Y*h*.48,Vector3(.17,h*1.02,a.distance_to(b)),Basis(Y,turn))
	for i in range(n+1):
		var p:=a.lerp(b,float(i)/n)
		_board(p+Y*h*.5,Vector3(.145,h+_r(.05,.22),.14),TAR)
	for v in [.38,.88]:
		_line(a+Y*h*v,b+Y*h*v,.08,WOOD,.125)
	if fill:
		for i in ceili(a.distance_to(b)/.24):
			var p:Vector3=a+dir*i*.24
			_board(p+Y*h*.47,Vector3(.055,h*_r(.85,1.15),.195),_tone(WOOD,_r(.73,1.22)),Vector3(_r(-.06,.06),turn,0))

func _crate(p:Vector3,w:float=1.0) -> void:
	if p.y<.09:_contact(p,1.08*w,.96*w)
	_box(p+Y*.4*w,Vector3(w,.8*w,.9*w),TAR,true)
	for i in 4:
		var k := _tone(PINE,_r(.65,.94))
		for d in [-1,1]:
			_board(p+Vector3(0,.10+i*.20,d*.46)*w,Vector3(1,.187,.04)*w,k)
			_board(p+Vector3(d*.507,.10+i*.20,0)*w,Vector3(.04,.187,.9)*w,k)
		_board(p+Vector3(.245*i-.37,.8,0)*w,Vector3(.233,.042,.9)*w,k)
	for d in [-1,1]:
		_board(p+Z*.495*w*d+Y*.39*w,Vector3(1.14,.087,.05)*w,WOOD,Z*.599)
		for i in [-1,1]:
			_board(p+Vector3(i*.48,.4,d*.45)*w,Vector3(.09,.85,.09)*w,WOOD)

func _barrel(p:Vector3,w:float=.98) -> void:
	_contact(p,.72*w,.72*w)
	_tube(p,p+Y*.45*w,.31*w,.36*w,WOOD,12)
	_tube(p+Y*.45*w,p+Y*.9*w,.36*w,.31*w,PINE,12)
	for y in [.11,.42,.735,.877]:
		var r:float=(.375-absf(.45-y)*.1)*w
		_tube(p+Y*y*w,p+Y*(y+.044)*w,r,r,IRON,12,0,false)
	_solid(p+Y*.45*w,Vector3(.65,.9,.65)*w)

func _sack(p:Vector3,w:float=1.0,c:Color=CLOTH) -> void:
	_tube(p,p+Y*.20*w,.24*w,.30*w,c)
	_tube(p+Y*.20*w,p+Y*.49*w,.30*w,.20*w,c)
	_tube(p+Y*.49*w,p+Y*.55*w,.20*w,.07*w,c)
	_tube(p+Y*.55*w,p+Y*.61*w,.07*w,.09*w,TAR)
	_tube(p+Y*.61*w,p+Y*.67*w,.09*w,.13*w,c)


func _stone(p:Vector3,w:float,h:float,c:Color=ROCK,block:bool=false) -> void:
	if p.y==0 and w>.37:_contact(p,w*1.53,w*1.55,.83)
	var top:=p+Y*h
	var m:=p+Y*h*.63+X*w*.14
	var col:=_tone(c,_r(.75,1.17))
	var axis:=X
	for i in range(1,8):
		var next:=Basis(Y,TAU*i/7.0).x
		var a:=p-Y*h*.18+axis*w
		var b:=p-Y*h*.18+next*w
		var u:=m+axis*w*.86
		var v:=m+next*w*.86
		var s:=top+axis*w*.48
		var t:=top+next*w*.48
		_poly(a,b,v,u,_tone(col,.90+.04*(i%3)))
		_poly(u,v,t,s,_tone(col,.97+.04*(i%4)))
		_poly(s,t,top,top,col)
		axis=next
	if block:_solid(p+Y*h*.44,Vector3(w*1.4,h*.9,w*1.4))

func _pine(p:Vector3,h:float,simple:bool=false) -> void:
	var trunk:=p+Vector3(_r(-.65,.65),h,_r(-.65,.65))
	var foliage:=_tone(Color("293c34"),_r(.68,1.04))
	var w:=h*_r(.12,.181)
	_tube(p-Y*.25,p.lerp(trunk,.94),h*.022,.03,TAR,7)
	var levels:=5 if simple else 8
	var sides:=8 if simple else 14
	for i in levels:
		var f:=float(i)/(levels-1)
		var base:=p.lerp(trunk,.26+f*.60)
		var tip:=p.lerp(trunk,.58+.42*f)
		var start:=_r(0,PI)
		var last:=V
		var first:=V
		for j in range(sides+1):
			var d:=Basis(Y,start+TAU*j/sides)
			var r:=w*(1-.75*f)*_r(.70,1.17)*(1.04 if j%2==1 else .83)
			var a:=base+d.z*r-Y*_r(.21,.60)*r
			if j==0:
				first=a
			else:
				if j==sides:a=first
				var col:=_tone(foliage,_r(.79,1.24))
				var mid:=(a+last)*.5
				var apex:=mid+Vector3(0,-r*.16,0)+(mid-base)*.28
				_poly(tip,last,a,a,col)
				_poly(base,a,last,last,_tone(col,.65))
				if not simple:
					_poly(tip.lerp(base,.61),last,apex,apex,_tone(col,.82))
					_poly(tip.lerp(base,.61),apex,a,a,col)
			last=a

func _tree(p:Vector3,h:float,dead:bool=false) -> void:
	var trunk:=p+Vector3(_r(-.3,.3),h*.52,_r(-.3,.3))
	_tube(p-Y*.28,trunk,h*.029,h*.015,TAR)
	for j in 8:
		var base:=p.lerp(trunk,.50+.07*j)
		var out:=Basis(Y,j*2.413)
		var joint:=base+out.z*h*_r(.09,.16)+Y*h*.115
		var end:=joint+(Y*_r(.14,.27)+out.z*.07+out.x*_r(-.08,.08))*h
		var joint2:=joint.lerp(end,.41)
		var col:=_tone(TAR,_r(.83,1.15))
		_tube(base,joint,h*.015,h*.01,col,5)
		_tube(joint,end,h*.011,h*.002,col,5)
		_tube(joint2,end+out.x*.09*h-Y*.03*h,h*.006,0,col,5)
		_tube(joint,end-out.x*.125*h-Y*.1*h,h*.006,0,col,5)
		if not dead:
			for k in 14:
				var a:=end+Vector3(_r(-.085,.085),_r(-.09,.06),_r(-.08,.08))*h
				_poly(a,a+Y*.13-out.x*.115,a+X*.15+Z*.21,a+X*.15+Z*.21,_tone(OCHRE,_r(.62,1.44)))
	_contact(p,.97,1.04,.68)
	_solid(p+Y*1.55,Vector3(.38,3.1,.38))

func _fringe(p:Vector3,count:int=10,scale:float=1.0) -> void:
	for i in count:
		var axis:=Basis(Y,_r(-PI,PI))
		var root:=p+axis.x*_r(.0,.23)*scale
		var tip:=root+(Y*_r(.10,.44)+axis.x*_r(.07,.30))*scale
		_poly(root-axis.z*.018,root+axis.z*.018,tip,tip,_tone(DUST,_r(.58,1.10)),2)

func _backdrop(p:Vector3,rad:float) -> void:
	for i in 21:
		var frame:=Basis(Y,TAU*i/21.0)
		var b:=p+frame.z*_r(rad,rad+19)
		_tube(b-Y*5,b+Vector3(_r(-4,4),_r(5,24),_r(-2,2)),_r(12,24),_r(2,6),_tone(Color("485453"),_r(.66,1.08)),7)
	for i in 57:
		var b:=p+Basis(Y,TAU*i/57.0).z*_r(rad*.77,rad+.8)
		_pine(b,_r(8.8,19.0),true)

func _ground(p:Vector3,w:float,d:float,col:Color) -> void:
	_box(p-Y*.64,Vector3(w,1.28,d),col,true)
	for i in (w*d*.6) as int:
		var a:=p+Vector3(_r(-w*.49,w*.49),.009,_r(-d*.49,d*.49))
		var b:=Basis(Y,_r(-PI,PI)).x*_r(.02,.13)
		var tone:=_tone([TAR,ASH,OCHRE,ROCK,WOOD][_rng.randi_range(0,4)],_r(.64,1.12))
		_poly(a-b,a+Y*.024+b.cross(Y)*.36,a+b,a+b*.1-b.cross(Y)*.66,tone,2)

func _bounds(x0:float,x1:float,z0:float,z1:float) -> void:
	for x in [x0,x1]:
		_solid(Vector3(x,2,(z0+z1)*.5),Vector3(.18,6.0,z1-z0+2))
	for z in [z0,z1]:
		_solid(Vector3((x0+x1)*.5,2,z),Vector3(x1-x0+2,6.0,.18))

func _path(curve:Array,w:float,col:Color) -> void:
	# Worn ruts follow a common centreline. Adjacent panels always share their edges.
	var route:=Curve3D.new()
	for i in curve.size():
		var prev:Vector3=curve[maxi(i-1,0)]
		var nxt:Vector3=curve[mini(i+1,curve.size()-1)]
		var dir:=prev.direction_to(nxt)
		var p:Vector3=curve[i]
		route.add_point(p,-dir*p.distance_to(prev)*.33,dir*p.distance_to(nxt)*.33)
	var steps:=ceili(route.get_baked_length()/.94)
	var t_last:=V
	var ring:Array[Vector3]=[]
	for i in range(0,steps+1):
		var t:=float(i)/steps*route.get_baked_length()
		var ahead:=route.sample_baked(minf(route.get_baked_length(),t+.18))
		var behind:=route.sample_baked(maxf(t-.18,0))
		var axis:=behind.direction_to(ahead).cross(Y)
		var p:=route.sample_baked(t)
		if i>0 and p.distance_to(t_last)<.012:continue
		var y:=.005 if w>3.0 else .008
		var r:float=w*.25+sin(t*.79)*.053
		var r2:float=w*.25+sin(t*.68+.7)*.035
		var a:=p+Y*y
		var next_ring:Array[Vector3]=[
			a-axis*w*_r(.48,.59), a-axis*(r+.205),a-axis*(r+.06),
			a-axis*(r-.06),a-axis*(r-.171),
			a+axis*(r2-.18),a+axis*(r2-.058),
			a+axis*(r2+.061),a+axis*(r2+.19),a+axis*w*_r(.48,.59)]
		if i>0:
			var k:=_r(.91,1.01)
			for j in 9:
				var tint:Color
				match j:
					0,8:tint=_tone(col,k*.79)
					2,6:tint=_tone(col,k*.69)
					1,3,5,7:tint=_tone(col,k*.89)
					_:tint=_tone(col,k*.96)
				_poly(ring[j],ring[j+1],next_ring[j+1],next_ring[j],tint)
			for j in [0,9]:
				var edge:Vector3=next_ring[j]
				if i%3==0:_fringe(edge,8,_r(.64,1.16))
				for k2 in 3:
					var pos:=edge.lerp(ring[j],_r(0,1))+axis*_r(-.26,.26)
					_disc(pos+Y*(.003+.0002*k2),_r(.047,.136),_r(.043,.122),_tone(col,_r(.66,.87)),_r(0,PI),5)
		ring=next_ring
		t_last=p

func _roof(p:Vector3,w:float,d:float,rise:float,c:Color) -> void:
	var a:=atan2(rise,w*.5)
	var length:=sqrt(rise*rise+w*w*.25)
	for side in [-1,1]:
		var left:Vector3=p+X*w*.5*side
		var top:=p+Y*rise
		_box((top+left)*.5,Vector3(length,.17,d),c,false,-Z*a*side)
		var count:=ceili(length/.31)
		for i in count:
			var h:=left.lerp(top,float(i)/count)
			_board(h+Y*.118,Vector3(length/count+.05,.074,d+.04),_tone(c,_r(.89,1.09)),-Z*(a+.1)*side)
		for k in [-1,1]:
			_line(left+Z*k*d*.5,top+Z*k*d*.5,.24,TAR,.21)
		_board(left,Vector3(.14,.28,d+.22),TAR)
	_tube(p+Y*(rise+.05)-Z*d*.51,p+Y*(rise+.05)+Z*d*.51,.17,.17,TAR)

func _sash(p:Vector3,lit:bool=false,shutters:bool=true) -> void:
	_board(p,Vector3(1.24,1.60,.12),TAR)
	if lit:
		_box(p+Z*.062,Vector3(1.07,1.42,.02),_tone(FIRE,_r(.48,.78)),false,V,false,1)
	else:
		_box(p+Z*.062,Vector3(1.07,1.42,.02),GLASS)
	for i in [-1,0,1]:
		_board(p+Z*.085+X*i*.56,Vector3(.052,1.55,.08),WOOD)
		_board(p+Z*.085+Y*i*.73,Vector3(1.19,.067,.08),WOOD)
	_board(p+Z*.04-Y*.806,Vector3(1.38,.1,.36),ASH)
	if shutters:
		for side in [-1,1]:
			for j in 3:
				_board(p+X*(.737+.169*j)*side+Z*.063,Vector3(.163,1.44,.087),_tone(OLIVE,_r(.7,1.03)))
			for k in [-1,1]:
				_board(p+X*.877*side+Y*k*.49+Z*.10,Vector3(.57,.078,.05),TAR)

func _door(p:Vector3) -> void:
	_box(p+Y*1.13,Vector3(1.57,2.26,.15),TAR)
	for i in 7:
		_board(p+Y*1.065+X*.19*(i-3)+Z*.085,Vector3(.175,2.1,.063),_tone(WOOD,_r(.82,1.1)))
	for k in [0.34,1.82]:
		_board(p+Y*k+Z*.12,Vector3(1.32,.134,.056),TAR)
	_line(p+Vector3(-.54,.41,.15),p+Vector3(.55,1.81,.15),.11,WOOD,.054)
	_tube(p+Vector3(.5,1,.16),p+Vector3(.5,1,.24),.06,.048,IRON)
	_board(p+Vector3(0,2.38,.27),Vector3(1.91,.14,.82),TAR,X*.15)

func _house(p:Vector3,turn:float,w:float,d:float,h:float,c:Color,lit:bool,door:bool=true) -> void:
	_local(p,turn)
	for i in 4:_contact(Vector3(w*(i-1.5)*.24,0,-.34),w*.31,1.82,.54)
	var b:=-Z*d*.5
	var rise:=w*_r(.28,.42)
	_box(b+Y*h*.51,Vector3(w,h,d),c,true)
	_box(b+Y*.28,Vector3(w+.13,.56,d+.13),ROCK)
	_poly(Vector3(-w*.5,h,0),Vector3(w*.5,h,0),Y*(h+rise),Y*(h+rise),c)
	var rear:=-Z*d
	_poly(rear+X*w*.5+Y*h,rear-X*w*.5+Y*h,rear+Y*(h+rise),rear+Y*(h+rise),c)
	_roof(b+Y*h,w+.96,d+.89,rise+.38,_tone(Color("584039"),_r(.74,1.04)))
	var chimney:=b+X*w*.24+Z*d*.21
	_box(chimney+Y*(h+rise*.5),Vector3(.69,rise+1.2,.8),OCHRE)
	_box(chimney+Y*(h+rise+.60),Vector3(.89,.23,.95),IRON)
	for side in [-1,1]:
		var side_x:Vector3=X*(w*.5-.06)*side
		_board(side_x+Y*h*.5,Vector3(.18,h,.23),TAR)
		_board(b+side_x+Y*2.73,Vector3(.29,.21,d),TAR)
		var bay:float=w*.312*side
		_sash(X*bay+Y*1.55,lit and side==-1,w>=7.4)
		if h>=5.0:
			_sash(X*bay+Y*4.16,lit and side==1)
			_line(Y*2.78+X*bay+Z*.082,Y*(h-.1)+X*(w*.49)*side+Z*.082,.108,WOOD)
		for i in 3:
			_board(side_x+Z*(-d*.25*i)+Y*h*.5,Vector3(.16,h,.16),TAR)
	if h>=5.0:
		_board(Y*2.74,Vector3(w+.18,.21,.17),TAR)
		_sash(Y*4.16,false,false)
	_board(Y*h,Vector3(w,.16,.18),TAR)
	_board(Y*(h+rise*.5),Vector3(.15,rise,.16),TAR)
	if door:_door(V)
	_local()

func _cart(p:Vector3,turn:float,logs:bool=false) -> void:
	_local(p,turn)
	_contact(V,1.68,1.95)
	_solid(Y*.663,Vector3(1.72,1.326,2.22))
	for i in 7:
		_board(Y*.55+X*(i-3)*.19,Vector3(.18,.084,2.15),_tone(PINE,_r(.73,1.0)))
	for s in [-1,1]:
		_board(Vector3(s*.61,.50,.8),Vector3(.1,.12,4.01),WOOD)
		for k in 3:
			_board(Vector3(s*.68,.72+k*.178,0),Vector3(.072,.153,2.22),_tone(WOOD,_r(.9,1.2)))
			_board(Vector3(s*.69,.84,(k-1)*.94),Vector3(.11,.73,.12),TAR)
		var center:=Vector3(.80*s,.55,0)
		for j in 14:
			var pre:=center+Basis(X,j*TAU/14.0).y*.53
			var nxt:=center+Basis(X,(j+1)*TAU/14.0).y*.53
			_line(center,pre,.035,PINE)
			_line(pre,nxt,.085,TAR)
		_tube(center-X*.16*s,center+X*.14*s,.095,.094,TAR)
		if not logs:_sack(Vector3(.21*s,.56,-.22),1.10)
	for i in 3:
		_board(Vector3(0,.68+.17*i,-1.05),Vector3(1.33,.16,.066),WOOD)
	if logs:
		for k in 3:
			_start_layer(["cart_logs","cart_second","cart_first"][k])
			for i in 4:
				var q:=Vector3((i-1.5)*.28,.73+k*.235,_r(-.14,.14))
				_tube(q-Z*.79,q+Z*.79,.138,.128,TAR)
				_tube(q+Z*.79,q+Z*.8,.113,.113,PINE)
			_end_layer()
	_local()


func _pole(p:Vector3,to:Vector3) -> void:
	_tube(p,p+Y*6.7,.121,.073,TAR)
	_board(p+Y*6.25,Vector3(1.45,.08,.12),WOOD)
	for k in [-1,1]:
		var q:=p+Vector3(k*.56,6.38,0)
		_tube(q-Y*.17,q,.047,.065,ASH)
		var prev:=q
		for i in range(1,10):
			var t:=i/9.0
			var nxt:=q+(to-p)*t-Y*4*t*(1-t)*.85
			_line(prev,nxt,.021,IRON)
			prev=nxt
	_solid(p+Y*1.7,Vector3(.24,3.4,.24))

func _well(p:Vector3) -> void:
	_local(p)
	for k in 3:
		for i in 14:
			var ang:float=TAU*(i+.5*(k%2))/14.0
			var q:=Basis(Y,ang).z*(.905 if k<2 else .917)
			_box(q+Y*(.138+k*.28),Vector3(.394,.264,.24+.05*k),_tone(ROCK,_r(.67,1.15)),false,Y*ang)
	_tube(V,Y*.43,.8,.8,GLASS,14)
	_contact(V,1.92,1.92)
	_solid(Y*.43,Vector3(1.76,.86,1.76))
	for side in [-1,1]:
		_board(X*side*1.17+Y*1.21,Vector3(.13,2.42,.17),WOOD)
		_line(X*side*.78+Y*2.33,X*side*1.17+Y*1.86,.091,TAR)
	_tube(Vector3(-1.56,1.61,0),Vector3(1.34,1.61,0),.098,.098,TAR)
	_tube(Vector3(-.30,1.61,0),Vector3(.30,1.61,0),.14,.14,CLOTH)
	_line(Y*1.61,Y*.38,.024,CLOTH)
	_line(Vector3(-1.56,1.61,0),Vector3(-1.56,1.27,0),.056,IRON)
	_box(Vector3(-1.65,1.27,0),Vector3(.23,.063,.063),WOOD)
	_roof(Y*2.23,3.1,1.75,.76,TAR)
	_tube(Vector3(-.62,0,1.10),Vector3(-.62,.35,1.10),.125,.177,IRON)
	_lamp(Vector3(-1.4,1.07,.28),.78)
	_local()

func _awning(p:Vector3,w:float,d:float) -> void:
	for i in [-1,1]:
		for k in [-1,1]:
			_board(p+Vector3((w*.5-.18)*i,1.25,(d*.5-.20)*k),Vector3(.105,2.5,.12),TAR)
	for i in 12:
		var a:=p+X*w*(i-5.5)/12.0
		var c:=_tone(OCHRE if i%2==0 else CLOTH,_r(.69,.9))
		_box(a+Y*2.54,Vector3(w/12.0,.065,d),c,false,X*.15)
		_board(a+Vector3(0,2.46-d*.072,d*.49),Vector3(w/12.0,_r(.19,.284),.03),c)

func _market() -> void:
	_point("spawn",0,25)
	_point("mountain",0,29)
	_point("rock",-2,38)
	_point("door",0,0)
	_point("inside",0,-3.6)
	_point("bread",-9,11)
	_point("wood",-6.95,20.7)
	_point("baker",-8,7)
	_point("well",6,16)
	_point("store",-4,-6)
	_point("alley",14,0)
	_point("school",3,-21)
	_point("patrol_a",-6,4)
	_point("patrol_b",10,4)
	_point("house",11,13)
	_ground(Vector3(0,0,9),83,87,Color("584f43"))
	_bounds(-32.0,17.1,-23,41.5)
	_solid(Vector3(-15.6,2,-10.6),Vector3(.18,6.0,25.0))
	_solid(Vector3(-15.6,2,35.0),Vector3(.18,6.0,13.4))
	_solid(Vector3(-23.8,2,1.79),Vector3(16.66,6,.22))
	_solid(Vector3(-23.8,2,28.41),Vector3(16.66,6,.22))
	_backdrop(Z*8,46.0)
	_path([Z*44,Z*33,X*1.7+Z*23,Z*20,Z*6,Z*(-4),X*3-Z*14,X*3-Z*24],3.63,Color("887766"))
	_path([Vector3(-12,0,11),Vector3(-6,0,9),Vector3(6,0,5),Vector3(14,0,4),Vector3(14,0,-6),Vector3(2,0,-14)],2.66,ASH)
	for j in 15:
		for i in 56:
			var p:=Vector3(-9+i*.348+.17*(j%2),.018,j*.38+1)
			var dx:=X*_r(.141,.172)
			var dz:=Z*_r(.168,.18)
			_poly(p-dx+dz,p+dx+dz,p+dx-dz,p-dx-dz,_tone(ASH,_r(.64,1.08)))
	# East-facing bakery: a cart at the alley, the shuttered counter on the street.
	_house(Vector3(-10.3,0,12),PI*.5,8.45,5,5.7,Color("ac8c6b"),true)
	_local(Vector3(-10.3,0,12),PI*.5)
	_board(Vector3(0,1.51,.15),Vector3(.77,.56,.025),CLOTH)
	for i in 4:
		_board(Vector3(0,1.65-.09*i,.166),Vector3(_r(.42,.64),.032,.013),TAR)
	_line(Vector3(1.75,2.93,0),Vector3(1.75,2.93,1.4),.064,IRON)
	_board(Vector3(1.75,2.41,.87),Vector3(.083,.79,1),TAR)
	for i in [-1,1]:
		_tube(Vector3(1.75,2.46,.89),Vector3(1.81+i*.14,2.46,.89),.19,.22,PINE)
		for k in range(-2,3):
			_line(Vector3(1.75+i*.052,2.29,.85+.135*k),Vector3(1.75+i*.052,2.6,.93+.135*k),.043,CLOTH)
	_board(Vector3(1,1.15,1.12),Vector3(.92,.17,.44),PINE)
	for i in [-1,1]:
		_board(Vector3(1+i*.34,.55,1.12),Vector3(.11,1.14,.35),TAR)
	_lamp(Vector3(1,1.43,1.13),1.56)
	_solid(Vector3(1,.62,1.12),Vector3(.94,1.24,.40))
	_local()
	_delivery_rack()
	_fence(Vector3(-13,0,17),Vector3(-10,0,17),1.36,true)
	if _day<4 or not _flags.get("stolen",false):
		_fence(Vector3(-10,0,17),Vector3(-8.71,0,17),1.36,true)
	else:
		for i in 4:
			_board(Vector3(-9.7+.33*i,.22,17),Vector3(.11,_r(.48,.8),.11),WOOD,Z*_r(-.4,.4))
	_barrel(Vector3(-9.4,0,14))
	_tree(Vector3(-8.54,0,17.33),8)
	_house(Vector3(11.8,0,13),-PI*.5,9.2,6.8,6.0,Color("847668"),true)
	_house(Vector3(13.2,0,22),-PI*.5,8.6,6,4.93,Color("a7987a"),false)
	_house(Vector3(-8.5,0,21.6),PI*.5,7.2,7,5.71,ASH,false)
	_cart(Vector3(-6.95,0,20.70),PI*.90,true)
	_lamp(Vector3(-6.1,1.22,19.89),1.74)
	_crate(Vector3(-3.55,0,16),1.48)
	_crate(Vector3(-4.86,0,15.8),1.13)
	_crate(Vector3(-4.86,.927,15.8),.76)
	_crate(Vector3(-5.15,0,14.55),.85)
	_well(Vector3(6,0,16))
	_tree(Vector3(8.87,0,18.2),8.7)
	_fence(Vector3(7,0,21),Vector3(12.5,0,21),1.45,true)
	_fence(Vector3(7,0,20.9),Vector3(7,0,22.5))
	_barrel(Vector3(9.6,0,10.1))
	_crate(Vector3(9.2,0,8.3),1.32)
	for i in 3:
		_pole(Vector3(-3.6,0,27.96 if i==0 else 26-i*11),Vector3(-3.6,0,15-i*11))
	# Through the market, or all the way around the storerooms. No step at the threshold.
	_house(Vector3(-8.0,0,1.5),0,7.8,5.67,5.6,Color("93755e"),false)
	_house(Vector3(7.43,0,1),0,7.25,7,4.07,Color("958270"),false)
	_house(Vector3(21,0,0),-PI*.5,14,6,5.6,ASH,true)
	_solid(Vector3(-14,1.4,0),Vector3(5,2.8,.51))
	for side in [-1,1]:
		_box(Vector3(2.57*side,1.50,0),Vector3(3.14,3,.24),TAR,true)
		for i in 13:
			_board(Vector3((1.12+.24*i)*side,1.47,.125),Vector3(.226,2.94,.065),_tone(WOOD,_r(.74,1.18)))
		_line(Vector3(1.19*side,.15,.17),Vector3(3.85*side,2.65,.17),.132,TAR)
		_board(Vector3(side*1.084,1.44,.11),Vector3(.16,2.88,.33),PINE)
		_board(Vector3(side*3.6,1.44,.11),Vector3(.25,2.88,.33),TAR)
		for k in [.4,2.54]:
			_board(Vector3(2.4*side,k,.21),Vector3(2.9,.12,.055),WOOD)
	_box(Vector3(0,2.85,0),Vector3(8.6,.50,.41),TAR,true)
	_board(Vector3(0,3.21,.4),Vector3(8.8,.16,2.33),IRON,X*.18)
	for i in 7:
		_board(Vector3((i-3)*.4,2.86,.25),Vector3(.36,.32,.08),_tone(OLIVE,_r(.76,1.1)))
	_lamp(Vector3(-1.52,1.94,.48),2.16)
	_light(Vector3(0,2,-2),1.0,4.1,Color("a2b8cd"))
	_light(Vector3(13.5,1.7,.73),1.75,6.5,Color("a3b6cc"))
	_crate(Vector3(-3.04,0,.84),1.23)
	_sack(Vector3(-3.04,1.023,.84))
	_barrel(Vector3(3.02,0,1.03))
	# The storeroom shelf holds the last two rolls of fabric.
	_local(Vector3(-3.76,0,-6.23),.83)
	_supply_shelf()
	_local()
	_awn_market()
	# School wing: tall rows of dark windows, one lit office and a courtyard.
	_house(Vector3(3,0,-22.87),0,12.1,8,6.1,Color("9c907c"),true)
	for x in [-8.5,14.5]:
		_house(Vector3(x,0,-21),0,9.34,7,6.7,Color("8e897f"),false,false)
	for side in [-1,1]:
		var p:=Vector3(3+side*2.08,0,-19.42)
		_box(p+Y*1.18,Vector3(.79,2.36,.79),ROCK,true)
		_box(p+Y*2.4,Vector3(.95,.14,.95),ASH)
		_fence(p,p+X*side*13.7,1.65)
		_lamp(p+Y*2.67,1.12)
	_tree(Vector3(-1,0,-17),11,true)
	_tree(Vector3(9,0,-16),10)
	_border_market()
	_local()
	_west_court()

func _supply_shelf() -> void:
	_awning(Vector3(0,0,-.31),4,2.25)
	_solid(Y*.77,Vector3(3.17,1.54,.86))
	for i in [-1,1]:
		for j in [-1,1]:
			_board(Vector3(i*1.52,1.15,j*.34),Vector3(.085,2.31,.085),TAR)
	for k in 3:
		_board(Y*(.34+.68*k),Vector3(3.08,.095,.83),PINE)
	for k in 10:
		_board(Vector3((k-4.5)*.30,1.12,-.40),Vector3(.276,2.20,.074),WOOD)
	for i in 3:
		_sack(Vector3(-1.13+i*.53,.39,0),.78)
	for j in 2:
		for i in 3:
			_board(Vector3(-.7+1.26*j,1.13+.139*i,0),Vector3(.89,.145,.62),CLOTH if j==0 else Color("526866"))
		for s in [-1,1]:
			_board(Vector3(-.7+1.26*j+s*.27,1.306,.01),Vector3(.052,.467,.66),TAR)
	_lamp(Vector3(.03,1.94,.452),1.59)
	_signal_supply()
	_contact(V,2.84,1.8,.74)


func _awn_market() -> void:
	_awning(Vector3(6,0,-8.4),5.9,2.38)
	_box(Vector3(6,.49,-8.4),Vector3(5.5,.98,1.73),WOOD,true)
	for j in 9:
		_board(Vector3(3.6+j*.6,1.0,-8.4),Vector3(.59,.08,1.84),PINE)
	for i in 5:
		_sack(Vector3(3.74+i*.6,1.045,-8.1),.71,OLIVE)
	_barrel(Vector3(7.54,0,-10.2),1.31)
	_crate(Vector3(11.2,0,-8))
	_crate(Vector3(11.24,0,-9.05),1.27)
	_crate(Vector3(11.24,1.044,-9.05),1)
	_house(Vector3(-9.63,0,-12.45),PI*.5,9.8,6.4,4.8,Color("998571"),false)
	_fence(Vector3(-7,0,-11),Vector3(-3,0,-11),1.3,true)
	_cart(Vector3(-6,0,-13),-PI*.35)

func _border_market() -> void:
	for j in 2:
		var side:float=-1 if j==0 else 1
		for i in 6:
			var p:=Vector3(side*_r(4.4,8),0,27.5+i*2.57)
			if j==0 and i==0:p.z+=1.87
			_stone(p,_r(1.67,2.58),_r(1.4,3.34),ROCK,true)
			_pine(p+X*side*.82,_r(8.0,13),i%2==0)
		for i in 6:
			var p:=Vector3(side*17,0,-14+i*7)
			_tree(p,_r(6,11),true)
		for i in 45:
			_fringe(Vector3(side*_r(3.3,6.7),0,_r(24,41)),9)
	_stone(Vector3(-2.61,0,38.26),1.25,.81,ASH,true)
	_stone(Vector3(-3.8,0,37.6),.68,.56,ASH)
	_fence(Vector3(-6,0,41),Vector3(6,0,41))
	for i in 70:
		_fringe(Vector3(_r(-12,14),0,_r(-21,24)),4,.70)


func _hook_scarf(p:Vector3) -> void:
	for j in 2:
		var end:=p+Vector3(.105*j,.30*j-1.22,.02+j*.064)
		var start:=p+Y*.02
		for i in 18:
			var finish:=p.lerp(end,float(i+1)/18.0)
			finish+=Vector3(.027*sin(i*.51),0,.024*sin(i*.77))
			_line(start,finish,.172,Color("874330") if i not in [14,16] else CLOTH,.052)
			start=finish
		for i in 8:
			var fringepos:=start+X*(i-3.5)*.022
			_line(fringepos,fringepos-Y*_r(.062,.108),.013,OCHRE)

func _mug(p:Vector3,c:Color) -> void:
	_tube(p,p+Y*.135,.065,.071,c,12,0,false)
	_tube(p+Y*.13,p+Y*.143,.074,.074,IRON,12,0,false)
	_tube(p+Y*.01,p+Y*.126,.055,.062,TAR,12)
	for y in [.032,.116]:_line(p+Y*y+X*.063,p+Y*y+X*.112,.011,c)
	_line(p+Vector3(.112,.116,0),p+Vector3(.112,.032,0),.011,c)

func _hearth() -> void:
	# Stove with cold ash or a low coal fire seen through the grate.
	var q:=Vector3(-3.52,0,-2.31)
	_solid(q+Y*.60,Vector3(1.07,1.2,1.01))
	_box(q+Y*.04,Vector3(1.35,.08,1.47),ROCK)
	for a in [-1,1]:
		for b in [-1,1]:
			_box(q+Vector3(a*.39,.18,b*.35),Vector3(.13,.36,.14),IRON)
	_box(q+Y*.61,Vector3(.96,.77,.94),IRON)
	_box(q+Y*.19,Vector3(1.02,.1,.99),TAR)
	_box(q+Y*1.015,Vector3(1.115,.1,1.062),TAR)
	_tube(q+Vector3(-.26,.83,-.21),q+Vector3(-.26,4.69,-.21),.136,.128,IRON,12)
	for i in 4:
		var r:=q+Vector3(-.26,1.13+i*.76,-.21)
		_tube(r,r+Y*.078,.155,.155,TAR,12)
	_box(q+Z*.47+Y*.61,Vector3(.77,.50,.047),Color("111410"))
	_start_layer("embers")
	for k in 6:
		_stone(q+Vector3(_r(-.29,.29),.414,.512),.062,.083,ASH)
	_end_layer()
	_start_layer("stove")
	_box(q+Z*.503+Y*.61,Vector3(.68,.38,.014),Color("e57433"),false,V,false,1)
	for j in 7:
		var s:=q+Vector3((j-3)*.086,.418,.521)
		_tube(s,s+Y*_r(.09,.29),.043,0,Color("ffe9a5"),4,1)
	_light(q+Vector3(.08,.74,.87),2.24,5.7,Color("ff9149"),true)
	_end_layer()
	for i in 8:
		_box(q+Vector3((i-3.5)*.092,.615,.53),Vector3(.033,.47,.044),TAR)
	var kettle:=q+Vector3(.13,1.07,.09)
	_tube(kettle,kettle+Y*.18,.176,.196,ASH,12)
	_tube(kettle+Y*.18,kettle+Y*.27,.196,.108,IRON,12)
	_tube(kettle+Y*.27,kettle+Y*.301,.136,.135,ASH,12)
	_tube(kettle+Y*.301,kettle+Y*.343,.041,.048,TAR)
	_tube(kettle+Vector3(.16,.14,.0),kettle+Vector3(.29,.26,.03),.063,.036,IRON)
	for i in [-1,1]:
		_line(kettle+X*i*.17+Y*.18,kettle+X*i*.14+Y*.43,.018,TAR)
	_line(kettle+X*.14+Y*.43,kettle-X*.14+Y*.43,.025,WOOD)
	if _day==3:return # Day 3 supplies its own empty wood tray and missing sock.
	if _day==4:return # Day four supplies the actual household fuel and socks.
	for i in 11:
		var base:=q+Vector3(.90+.18*(i%3),.098+.164*floori(i/3.0),_r(-.09,.07))
		_tube(base-Z*.39,base+Z*.39,.09,.091,TAR)
		_tube(base+Z*.39,base+Z*.399,.071,.066,PINE)
	_solid(q+X*1.09+Y*.32,Vector3(.53,.64,.87))
	if _day>=3 and _day<5:
		for i in 2:
			var pos:=q+Vector3(.19+i*.22,1.78,-.84)
			_board(pos,Vector3(.15,.28,.04),CLOTH)
			_board(pos+Vector3(.05,-.126,.003),Vector3(.26,.11,.048),CLOTH)
			_board(pos+Y*.14,Vector3(.16,.052,.057),OLIVE)
		_line(q+Vector3(-.50,1.86,-.84),q+Vector3(1.48,2.12,-.84),.024,WOOD)

func _sewing_table() -> void:
	var p:=Vector3(-3.52,0,1.16)
	_solid(p+Y*.44,Vector3(1.2,.88,2.45))
	for i in [-1,1]:
		for j in [-1,1]:
			_board(p+Vector3(i*.43,.39,j*1.09),Vector3(.14,.78,.14),WOOD)
		_board(p+Vector3(i*.43,.64,0),Vector3(.087,.16,2.31),TAR)
	for i in 5:
		_board(p+Vector3((i-2)*.238,.792,0),Vector3(.231,.105,2.5),_tone(PINE,_r(.74,.94)))
	_line(p+Vector3(.38,.17,1.11),p+Vector3(.38,.57,-1.07),.101,WOOD)
	if _day==3 and not _flags.get("d3_home",false):
		var wax:=p+Vector3(-.236,.848,.28)
		_tube(wax,wax+Y*.012,.077,.081,IRON,14)
		_tube(wax+Y*.012,wax+Y*.162,.04,.031,Color("e0d7b9"),14)
		_tube(wax+Y*.16,wax+Y*.175,.003,.002,TAR)
		_light(wax+Vector3(.63,.73,.36),.44,2.23,Color("c2d8ed"))
	else:_lamp(p+Vector3(-.17,1.03,.31),1.12)
	_mug(p+Vector3(.24,.844,-.51),Color("828787"))
	_mug(p+Vector3(.24,.844,.81),CLOTH)
	for i in 3:
		var page:=p+Vector3(.14,.852+i*.011,-.127)
		_box(page,Vector3(.39,.008,.47),_tone(CLOTH,1.09),false,Y*_r(-.19,.19))
	var pad:=p+Vector3(-.24,.873,-.77)
	_box(pad,Vector3(.47,.074,.51),TAR)
	for k in 5:
		var a:=pad+Vector3((k%3-1)*.126,.049,floori(k/3.0)*.12)
		_tube(a,a+Y*.127,.041,.044,WOOD)
		_tube(a+Y*.012,a+Y*.102,.046,.046,[OCHRE,OLIVE,CLOTH,GLASS,DUST][k])
	var sill:=Vector3(-4.191,1.52,1.05)
	# Split casement beyond the supper table, with birch twigs outside.
	_board(sill,Vector3(.062,1.14,1.71),Color("302d29"))
	for side in [-1,1]:
		_board(sill+Y*.596*side,Vector3(.145,.091,1.93),WOOD)
		_board(sill+Z*.886*side,Vector3(.139,1.26,.093),WOOD)
		for level in [-1,1]:
			var pane:=sill+Vector3(.041,.274*level,.43*side)
			var tint:=Color("253347") if _day==5 else Color("64757a") if _flags.get("d3_home",false) else Color("829397")
			_board(pane,Vector3(.015,.501,.794),_tone(tint,1.06 if level==1 else .82))
			var twig:=pane+Vector3(.019,-.254,-side*.21)
			_line(twig,twig+Vector3(0,.49,.276*side),.02,TAR)
			_line(twig+Vector3(0,.20,.116*side),twig+Vector3(0,.28,.42*side),.012,TAR)
	_board(sill+X*.055,Vector3(.115,.061,1.74),TAR)
	_board(sill+X*.055,Vector3(.115,1.17,.052),WOOD)
	_board(sill+Vector3(.088,-.62,0),Vector3(.32,.069,2.02),PINE)
	var peg:=sill+Vector3(.15,.425,1.412)
	_tube(peg-X*.23,peg,.031,.034,WOOD,9)
	for loop in [0,1]:
		for i in 28:
			var a:=i*TAU/28.
			var b:=(i+1)*TAU/28.
			var c:=peg+Vector3(.017*loop,-.245,.008*loop)
			_line(c+Vector3(0,cos(a)*.272,sin(a)*.109),c+Vector3(0,cos(b)*.272,sin(b)*.109),.011,Color("b29160"))

func _bed() -> void:
	var p:=Vector3(3.366,0,-1.68)
	_solid(p+Y*.266,Vector3(1.86,.532,2.67))
	for j in [-1,1]:
		for k in [-1,1]:
			_board(p+Vector3(j*.87,.334,k*1.28),Vector3(.127,.76 if k==1 else 1.39,.129),TAR)
		_board(p+Vector3(.86*j,.327,0),Vector3(.105,.19,2.63),WOOD)
	for i in 14:
		_board(p+Vector3(0,.40,(i-6.5)*.182),Vector3(1.86,.067,.166),_tone(WOOD,_r(.78,1.08)))
	for i in 3:
		_board(p+Vector3(0,.556+i*.19,-1.26),Vector3(1.83,.177,.081),PINE)
	_box(p+Y*.495,Vector3(1.79,.145,2.36),DUST)
	_start_layer("linen")
	_box(p+Vector3(-.72,.21,0),Vector3(.57,.29,1.12),CLOTH)
	for i in 3:
		_box(p+Vector3(-1.02,.12+i*.098,0),Vector3(.022,.023,1.14),WOOD)
	_end_layer()
	_start_layer("blanket")
	var color:=Color("98734f")
	for j in 24:
		var q:=p+Vector3(.024,.574+.029*sin(j*.86),.349+(j-11)*.083)
		var over:=q-X*.95
		_board(q,Vector3(1.95,.064,.089),_tone(color,_r(.88,1.06)))
		_board(over-Y*.165,Vector3(.065,.35+.077*sin(j*.57),.09),_tone(color,.88))
	for j in 3:
		var b:=p+Vector3((j-1)*.50,.622,0.304)
		_board(b,Vector3(.048,.04,1.944),CLOTH)
	_board(p+Vector3(0,.621,.887),Vector3(1.84,.03,.04),OCHRE)
	_end_layer()
	for j in 2:
		_box(p+Vector3((j-.5)*.865,.625,-.835),Vector3(.74,.147,.48),_tone(CLOTH,_r(.81,1.06)),false,Y*_r(-.19,.18))

func _window() -> void:
	var p:=Vector3(-1.0,1.73,-3.904)
	for i in [-1,1]:
		_board(p+X*1.25*i,Vector3(.17,1.89,.246),PINE)
		_board(p+Y*.89*i,Vector3(2.68,.16,.23),WOOD)
	_board(p-Y*.91+Z*.133,Vector3(2.968,.146,.54),PINE)
	_board(p,Vector3(.099,1.8,.16),TAR)
	_board(p+Y*.135,Vector3(2.52,.075,.137),TAR)
	_start_layer("curtain")
	for j in 20:
		var a:=p+Vector3((j-9.5)*.136,-.024,.175+.038*sin(j*1.7))
		_box(a,Vector3(.166,1.989+_r(-.125,.023),.045),_tone(Color("ae906c"),.88+.12*sin(j*1.76)),false,Y*(.18*sin(j)))
	_board(p+Y*.99+Z*.23,Vector3(2.826,.109,.082),TAR)
	_light(p+Z*.87,.64,4.14,FIRE)
	_end_layer()
	_start_layer("uncovered")
	_light(p+Z*.87,2.64,6.66,Color("a1c6ef"))
	for i in 12:
		_disc(Vector3(_r(-1.88,-.55),.018+.0005*i,_r(-3.7,-3.05)),_r(.12,.55),_r(.12,.43),_tone(Color("4e514f"),_r(.81,1.04)))
	_end_layer()
	_line(p+Vector3(.48,-.78,.091),p+Vector3(1.25,-.46,.091),.143,_tone(PINE,.72),.094)
	_mug(p+Vector3(-.84,-.83,.157),ASH)
	for j in 10:
		var tree_pos:=Vector3(_r(-12,11),-2,_r(-26,-13.3))
		_pine(tree_pos,_r(8,15),j>3)

func _cabin() -> void:
	_point("spawn",0,.15)
	_point("window",-1,-3.7)
	_point("bed",3.4,-1.7)
	_point("stove",-3.6,-2.3)
	_point("table",-3.4,1)
	_point("hook",2.4,3.6)
	_point("cache",3.62,1.20)
	_point("exit",0,3.8)
	_box(Vector3(0,-.112,0),Vector3(9,.187,8.5),TAR)
	_solid(-Y*.3,Vector3(8.9,.6,8.7))
	for i in 29:
		var x:=(i-14)*.305
		var seam:=_r(-2.6,2.6)
		for bounds in [[-4.14,seam],[seam+.014,4.14]]:
			_board(Vector3(x,-.035,(bounds[0]+bounds[1])*.5),Vector3(.299,.068,bounds[1]-bounds[0]),_tone(WOOD,_r(.79,1.13)))
		for z in [-3.73,-1.60,1.8,3.72]:
			for k in [-1,1]:
				_disc(Vector3(x+k*.096,.001,z),.009,.011,IRON)
	for side in [-1,1]:
		_box(X*side*4.54+Y*2.17,Vector3(.22,4.35,8.42),TAR,true)
		for j in 16:
			_board(Vector3(4.39*side,.134+j*.266,0),Vector3(.158,.251,8.31),_tone(WOOD,_r(.68,1.02)))
			_board(Vector3(0,.134+j*.266,4.007),Vector3(8.84,.254,.18),_tone(WOOD,_r(.73,1.05)))
		for z in [-3.71,-.82,2.07,3.69]:
			_board(Vector3(4.18*side,2.00,z),Vector3(.26,4.77,.26),TAR)
			_line(Vector3(side*4.13,2.78,z),Vector3(side*2.94,3.86,z),.187,WOOD)
			_board(Vector3(0,3.795,z),Vector3(8.73,.245,.292),TAR)
	_solid(Vector3(0,2.1,3.87),Vector3(8.75,4.4,.78))
	_solid(Vector3(0,2.1,-3.91),Vector3(8.75,4.4,.69))
	_solid(Vector3(0,2.44,3.52),Vector3(2.04,.46,.7))
	_solid(Vector3(-4.2,2,0),Vector3(.48,4.2,8.3))
	_solid(Vector3(4.2,2,0),Vector3(.48,4.2,8.3))
	_box(Vector3(0,2.11,4.19),Vector3(8.8,4.22,.128),TAR)
	_box(Vector3(-3.33,2.13,-4.151),Vector3(2.24,4.3,.135),TAR)
	_box(Vector3(2.34,2.13,-4.151),Vector3(4.27,4.3,.135),TAR)
	_box(Vector3(-1,3.44,-4.151),Vector3(2.52,1.64,.135),TAR)
	_box(Vector3(-1,.38,-4.151),Vector3(2.52,.81,.135),TAR)
	for j in 16:
		var p:=Vector3(0,.134+j*.266,-4.015)
		if j>=3 and j<=9:
			_board(p-X*3.34,Vector3(2.141,.255,.218),_tone(WOOD,_r(.73,1.09)))
			_board(p+X*2.36,Vector3(4.27,.255,.218),_tone(WOOD,_r(.73,1.09)))
		else:
			_board(p,Vector3(8.84,.255,.218),_tone(WOOD,_r(.73,1.05)))
	for z in [-4,4]:
		for x in [-2.58,.62,2.09]:
			_board(Vector3(x,2.12,z*.957),Vector3(.20,4.34,.22),TAR)
	_box(Y*4.17,Vector3(9,.22,8.6),WOOD,true)
	for i in 30:
		_board(Vector3((i-14.5)*.304,4.025,0),Vector3(.294,.119,8.23),_tone(WOOD,_r(.68,1.0)))
	_local(Vector3(0,0,3.877),PI)
	_door(V)
	_local()
	_window()
	_bed()
	_hearth()
	_sewing_table()
	_linen_specs()
	_board(Vector3(2.91,1.787,3.75),Vector3(2.5,.169,.094),PINE)
	for x in [1.83,2.42,3.0,3.6]:
		_tube(Vector3(x,1.783,3.77),Vector3(x,1.833,3.536),.037,.031,TAR)
	_start_layer("scarf")
	_hook_scarf(Vector3(2.42,1.822,3.535))
	_end_layer()
	_crate(Vector3(3.56,0,2.95))
	_barrel(Vector3(3.83,0,1.18),.93)
	_start_layer("stock")
	_sack(Vector3(3.76,1.00,1.17),.50,CLOTH)
	_end_layer()
	_lamp(Vector3(3.34,1.02,2.94),.49)
	_start_layer("mud")
	for i in 8:
		var foot:=Vector3(.12+.27*i+.11*(i%2),.017,3.6-.42*i)
		_disc(foot,.08,.122,TAR,-.63)
		if i%2==0:_disc(foot+Vector3(-.096,0,.14),.072,.04,TAR,-.64)
		for j in 4:
			_disc(foot+Vector3(_r(-.235,.235),.001,_r(-.193,.202)),_r(.009,.027),.013,TAR)
	_end_layer()
	if _day==4:_start_layer("broom")
	_line(Vector3(.93,.07,3.64),Vector3(1.45,1.59,3.699),.038,PINE)
	_tube(Vector3(.93,.025,3.64),Vector3(1.014,.34,3.65),.144,.044,DUST)
	_tube(Vector3(.986,.20,3.65),Vector3(1.0,.247,3.65),.091,.078,TAR)
	if _day==4:_end_layer()
	_light(Vector3(.32,2.94,.9),.48,8,Color("ffd4a6"))


var _spans: Array[Node3D] = []
var _plume: CPUParticles3D
var _flash: OmniLight3D
var _broken:=false

func _puffs(p:Vector3,c:Color,w:float,n:int,life:float=3.2) -> CPUParticles3D:
	var cloud:=CPUParticles3D.new()
	cloud.position=p
	cloud.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	cloud.emission_box_extents=Vector3(.44,.15,.32)*w
	cloud.direction=Vector3(.31,1,.015)
	cloud.spread=29
	cloud.gravity=Vector3(.31,.10,-.013)
	cloud.initial_velocity_min=1.1
	cloud.initial_velocity_max=2.1
	cloud.angular_velocity_min=-96.0
	cloud.angular_velocity_max=138.0
	cloud.lifetime=life
	cloud.preprocess=life
	cloud.amount=n
	cloud.scale_amount_min=w*.72
	cloud.scale_amount_max=w*1.64
	cloud.color=c
	var gradient:=Gradient.new()
	gradient.set_color(0,Color(1,1,1,.36))
	gradient.set_color(1,Color(1,1,1,0))
	cloud.color_ramp=gradient
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var shape:=SphereMesh.new()
	shape.radial_segments=6
	shape.rings=3
	shape.material=m
	cloud.mesh=shape
	cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cloud)
	return cloud

func _bridge() -> void:
	for k in [-1,1]:
		for j in range(3):
			var piers:=Vector3(k*2.39,-3.45,4.54-j*7.10)
			_box(piers,Vector3(.784,6.57,.995),ROCK)
			_box(piers+Y*2.87,Vector3(1.06,.64,1.29),ASH)
			_box(piers-Y*2.43,Vector3(1.49,.96,2.12),TAR)
		for xz in [4.75,-10.75]:
			_board(Vector3(k*2.58,.38,xz),Vector3(.39,1.48,.47),WOOD)
			_box(Vector3(k*2.58,1.14,xz),Vector3(.46,.12,.52),IRON)
	_board(Vector3(0,-.14,4.47),Vector3(5.53,.38,.49),TAR)
	# Each timber span is an independent pivot. The path remains blocked by the river.
	var outside:=_parts
	for j in range(2):
		var slab:=Node3D.new()
		slab.position=Vector3(0,0,4.32 if j==0 else -9.68)
		slab.rotation.y=PI*j
		add_child(slab)
		_spans.append(slab)
		_parts={}
		for k in [-1,1]:
			_board(Vector3(k*2.35,-.32,-3.5),Vector3(.42,.42,7),TAR)
			_board(Vector3(k*2.35,.93,-3.5),Vector3(.143,.12,7),WOOD)
			for i in 4:
				_board(Vector3(k*2.35,.49,-.4-i*1.95),Vector3(.13,1.13,.13),WOOD)
			_line(Vector3(k*2.35,-2.01,0),Vector3(k*2.35,-.46,-2.56),.19,TAR)
		for i in 25:
			_board(Vector3(0,-.078,-.14-i*.28),Vector3(_r(5.15,5.31),.18,.267),_tone(PINE,_r(.68,1.03)))
		for key in _parts:
			var node:=MeshInstance3D.new()
			node.mesh=_parts[key].commit()
			slab.add_child(node)
	_parts=outside
	_plume=_puffs(Vector3(-.4,-1.5,-2.88),Color("5d5752"),2.81,68,5.2)
	_plume.emitting=false
	_plume.visible=false
	_flash=OmniLight3D.new()
	_flash.position=Vector3(0,2,-2.22)
	_flash.omni_range=24
	_flash.light_color=Color("ffa956")
	_flash.light_energy=0
	add_child(_flash)

func break_bridge() -> void:
	if _broken or _spans.size()!=2:return
	_broken=true
	_flash.light_energy=38
	_plume.visible=true
	_plume.emitting=true
	_plume.restart()
	var tween:=create_tween().set_parallel()
	tween.tween_property(_flash,"light_energy",0.0,.51).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(_spans[0],"rotation:x",-1.24,.77).set_delay(.13).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_property(_spans[0],"rotation:z",.25,.76).set_delay(.13)
	tween.tween_property(_spans[1],"rotation:x",-.92,1.06).set_delay(.27).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_property(_spans[1],"rotation:z",-.39,1.11).set_delay(.27)

func _trail() -> void:
	_point("spawn",0,24)
	_point("bridge",0,7)
	_point("refugee1",-1.6,20)
	_point("refugee2",1.8,17)
	_point("refugee3",-1.4,15)
	_point("refugee4",1.6,10)
	_point("refugee5",-1.8,9)
	_point("refugee6",1.9,6)
	_point("poster",-2.25,13.1)
	_point("cloth",26,-3)
	_point("cabin",30,-6)
	_box(Vector3(0,-3.5,21),Vector3(85,7,33),Color("656049"),true)
	_box(Vector3(30,-3.5,-10.4),Vector3(27,7,29.8),Color("655a49"),true)
	_box(Vector3(-10,-3.45,-19.94),Vector3(52.9,6.97,20.4),Color("565848"),true)
	_box(Vector3(-14,-5.68,-3),Vector3(67,.21,17),GLASS)
	_bounds(-6.91,36.8,-14.5,29.4)
	_solid(Vector3(4.6,2,4.63),Vector3(24.8,5,.21))
	_solid(Vector3(16.56,2,-5.51),Vector3(.26,5,20.4))
	_backdrop(Vector3(13,-1,6.3),46)
	_path([Vector3(.5,0,33),Z*22,Z*8,Z*4.66],4.65,Color("88765b"))
	_path([Vector3(.5,0,7.6),Vector3(9,0,8),Vector3(16,0,7.6),Vector3(21,0,4.5),Vector3(24,0,-2),Vector3(27,0,-2.7),Vector3(30,0,-6)],2.54,Color("7b6d55"))
	_bridge()
	_cart(Vector3(3.42,0,17.61),-.085)
	_cart(Vector3(-3.31,0,7.23),.19)
	_crate(Vector3(-3.45,0,22.55))
	_sack(Vector3(-3.67,.822,22.71))
	_barrel(Vector3(-2.65,0,23.67))
	_sack(Vector3(-3.95,0,23.62))
	_fence(Vector3(-5.52,0,4.9),Vector3(-2.5,0,4.9))
	_fence(Vector3(2.62,0,4.9),Vector3(12.52,0,4.9))
	_fence(Vector3(12.52,0,4.9),Vector3(16.56,0,5.02))
	# Poster board and peeling notices. The repeating portrait is attached by the common scene.
	_local(Vector3(-2.25,0,13.1))
	for k in [-1,1]:
		_board(Vector3(.478*k,1.1,-.14),Vector3(.132,2.2,.151),TAR)
	_board(Vector3(0,1.415,-.069),Vector3(1.08,1.564,.088),WOOD)
	_board(Vector3(0,2.25,.016),Vector3(1.319,.118,.50),TAR,.118*X)
	_board(Vector3(0,1.472,-.019),Vector3(.823,1.196,.012),DUST)
	_solid(Vector3(0,1.11,-.074),Vector3(1.12,2.21,.16))
	_box(Vector3(.04,.761,-.004),Vector3(.87,.257,.018),CLOTH,false,Z*.046)
	for i in 4:
		_board(Vector3(.00,.815-.046*i,.01),Vector3(_r(.535,.691),.018,.014),TAR,Z*.046)
	_local()
	for j in 2:
		var side:float=-1 if j==0 else 1
		for i in 7:
			var q:=Vector3(side*_r(5.49,8),0,11.7+i*2.4)
			_stone(q,_r(1.41,2.63),_r(.95,2.1),OLIVE,true)
			_pine(q+X*side*_r(.29,1.14),_r(8.9,14.5),i%3!=1)
			_pine(q+X*side*4.1+Z*.8,_r(10.2,16.9),true)
			for k in 12:
				_fringe(q-X*side*_r(1.5,3.44)+Z*_r(-1.6,1.6),9)
		_tree(Vector3(side*4.77,0,14.56),9)
	for i in 21:
		var p:=Vector3(_r(-17,16),0,_r(-19,-10.3))
		if p.x > -11 and p.x<2:p.x+=14
		if p.x>2 and p.x<13:p.z-=6.71
		_pine(p,_r(7.7,12.8),true)
		_stone(p-Z*.29,_r(.57,2.01),_r(.68,2.45))
	_house(Vector3(-6.27,0,-13.61),0,8.5,7,4.57,ASH,true)
	for i in 18:
		var q:=Vector3(_r(-14,16),-4.06,_r(-9.17,-8.21))
		_stone(q,_r(1,2.52),_r(2.63,4.61))
	var cut_a:=Vector3(11.82,.47,5.51)
	var cut_b:=Vector3(8.77,4.52,11.41)
	_tube(cut_b,cut_a,.24,.42,TAR)
	_tube(cut_a,cut_a+Vector3(.11,-.06,-.16),.33,.36,PINE)
	for i in 12:
		var p:=cut_a.lerp(cut_b,_r(.39,.99))
		_tube(p,p+Vector3(_r(-1.65,.23),_r(.52,1.33),_r(.11,.61)),.093,0.0,WOOD,5)
	_stone(Vector3(9.0,0,11.31),2.1,3.48,ROCK,true)
	for i in 12:
		var p:=Vector3(11+i*2.21,0,_r(10.6,14.2))
		_stone(p,_r(1.88,3.14),_r(1.34,3.04),ROCK,true)
		_pine(p+Y*.47,_r(7.95,13.4),i%2==0)
		_tree(p+Vector3(-.54,.15,-1.66),_r(7,10),i%3!=1)
	for i in 13:
		for side in [-1,1]:
			var p:=Vector3((15.8 if side==-1 else 36.5)+_r(-.2,1.06),0,1.3-i*1.55)
			if side==-1 and p.z < 1.1 and p.z > -11.4:continue
			_pine(p,_r(9.6,13.4),i%5!=0)
			_stone(p,_r(1.09,2.5),_r(.78,2.75),ROCK,true)
	for i in 10:
		_pine(Vector3(21+i*1.47,0,_r(-18.5,-14.8)),_r(9.6,16.2),true)
	_tree(Vector3(21.5,0,-2.5),9)
	_tree(Vector3(26.5,0,1.34),11,true)
	_woodcutter_hut()
	_overlook()
	for i in 1000:
		var p:=Vector3(_r(-5.5,35.0),.012,_r(-5,26))
		if p.x<16.57 and p.z<4.7:continue
		var v:=Vector3(_r(-.077,.108),.0,_r(-.048,.098))
		_poly(p-v,p+Y*.019+v.cross(Y)*.42,p+v,p-v.cross(Y)*.46,_tone([OCHRE,WOOD,PINE,OLIVE][i%4],_r(.67,.98)),2)
		if i%4==0 and p.z<12:_fringe(p,6,.7)

func _woodcutter_hut() -> void:
	_local(Vector3(30,0,-6.60))
	_box(Vector3(0,1.635,-3.51),Vector3(8.4,3.27,7.02),TAR,true)
	for i in 14:
		_board(Vector3(0,.119+i*.235,0),Vector3(_r(8.45,8.75),.216,.19),_tone(WOOD,_r(.65,.95)))
		for side in [-1,1]:
			_board(Vector3(4.204*side,.119+i*.235,-3.52),Vector3(.18,.22,_r(7.26,7.41)),_tone(WOOD,_r(.71,1)))
	_board(Vector3(0,.095,.15),Vector3(8.9,.22,.23),ROCK)
	_poly(Vector3(-4.2,3.27,0),Vector3(4.2,3.27,0),Y*5.52,Y*5.52,WOOD)
	_roof(Vector3(0,3.27,-3.47),9.47,8.37,2.42,Color("423b32"))
	for i in 16:
		var p:=Vector3(_r(-4,-2.1),0,_r(-5.81,.12))
		p.y=5.74+p.x*.52
		_board(p,Vector3(_r(.98,1.34),.097,.34),TAR,Vector3(_r(.04,.12),.04,_r(-.15,.45)))
	_box(Vector3(2.54,4.58,-3.77),Vector3(.61,2.17,.73),ASH)
	_tube(Vector3(2.54,5.67,-3.77),Vector3(2.54,6.18,-3.77),.26,.26,IRON)
	_door(Z*.085)
	_sash(Vector3(-2.42,1.57,.08),false,false)
	_sash(Vector3(2.42,1.57,.08),false,false)
	for i in [-1,1]:
		_board(Vector3(i*2.45,1.39,.213),Vector3(1.67,.17,.098),PINE,Z*(.27*i))
		_board(Vector3(i*1.86,1.55,.31),Vector3(.154,3.07,.175),TAR)
	_line(Vector3(-1.85,2.81,.39),Vector3(1.85,2.81,.39),.156,TAR)
	_board(Vector3(0,2.88,.84),Vector3(4.52,.106,1.81),TAR,X*.12)
	_board(Vector3(-4.03,.45,1.89),Vector3(.18,.93,.21),TAR)
	_line(Vector3(-4.03,.86,1.89),Vector3(-4.89,.09,1.38),.139,WOOD)
	for i in 12:
		var a:=Vector3(-4.04,.88,.97+i*.111)
		var b:=a+X*.06-Y*.17
		_poly(a-Z*.068,b-Z*.068,b+Z*.068,a+Z*.068,_tone(CLOTH,_r(.82,1.0)))
		_board(b+Vector3(.027,-.28,0),Vector3(.041,_r(.51,.61),.124),_tone(CLOTH,_r(.77,.99)),Z*.064)
	_solid(Vector3(-4.05,.41,1.68),Vector3(.28,.88,1.22))
	_crate(Vector3(-3.49,0,.58),.76)
	_barrel(Vector3(3.66,0,.77),.89)
	_local()


func _impact(p:Vector3,w:float) -> void:
	# A low rim hides the bottom beyond the trail.
	_disc(p+Y*.025,w*1.18,w*1.10,Color("40382f"),0,21)
	_disc(p+Y*.028,w,w,Color("231f1b"),0,25)
	var prev_rim:=p+X*w+Y*.35
	var prev_far:=p+X*w*1.24
	for i in range(1,26):
		var frame:=Basis(Y,i*TAU/25.0)
		var rim:=p+frame.x*w*_r(.85,1.15)+Y*_r(.23,.57)
		var far:=p+frame.x*w*_r(1.21,1.56)
		var inside:=p.lerp(rim,.58)
		var inside_prev:=p.lerp(prev_rim,.58)
		inside.y=.03
		inside_prev.y=.03
		_poly(inside_prev,prev_rim,rim,inside,Color("2d2620"))
		_poly(prev_rim,prev_far,far,rim,_tone(Color("574537"),_r(.63,1.04)))
		_stone(rim-Y*.28,_r(.17,.63),_r(.23,.53),_tone(ASH,.54))
		prev_rim=rim
		prev_far=far
	_solid(p+Y*.33,Vector3(w*1.86,.65,w*2.1))

func _fallen(p:Vector3,t:Vector3) -> void:
	_tube(t,p,.162,.39,TAR)
	_tube(p,p+Vector3(-.021,.036,.024),.326,.348,PINE)
	for i in 8:
		var a:=t.lerp(p,_r(.11,.89))
		var tip:=a+Vector3(_r(-.27,.34),_r(.64,1.38),_r(-.81,.81))
		_tube(a,tip,.101,.037,WOOD,5)
		_tube(tip,tip+Vector3(.023,.1,.028),.038,0,PINE,5)

func _crater() -> void:
	_point("spawn",0,12)
	_point("body",-1,0)
	_point("bag",-5,-3)
	_point("escape",-3,-21)
	_point("resident",3,5)
	_point("rock",-2,-16)
	_bounds(-9.7,10.6,-24,15.3)
	_ground(Vector3(0,0,-5),45,58,Color("494339"))
	_path([Z*17,Z*10,Z*2,Vector3(-2,0,-7),Vector3(-1,0,-11),Vector3(-3.34,0,-19),Vector3(-3,0,-25)],3.95,Color("64574a"))
	_backdrop(-Z*4,33.7)
	_impact(Vector3(5.95,0,-.69),3.54)
	_fallen(Vector3(-2.74,.28,-.76),Vector3(-8.35,1.49,3.29))
	_contact(points.body,.92,1.18,.48)
	_contact(points.bag,.72,.49,.37)
	for i in 4:_contact(Vector3(-2.92-i*1.27,0,-.61+i*.88),1.16,1.11,.48)
	_solid(Vector3(-5.56,.62,1.38),Vector3(6.81,1.3,.67),Basis(Y,-2.196))
	_tree(Vector3(-8.32,0,3.6),8,true)
	_stone(Vector3(-8,0,2.17),1.66,1.95,ASH,true)
	for i in 12:
		var p:=Vector3(-4.85+_r(-.87,.78),0,-3.71+_r(-.27,.41))
		var end:=p+Vector3(_r(-.5,.5),_r(.33,.97),_r(-.66,.19))
		_tube(p,end,.034,.016,TAR,5)
		_tube(p.lerp(end,.47),end+X*_r(-.36,.35)+Z*.11,.024,0,TAR,5)
		_fringe(p,12)
	for i in 46:
		var base:=Vector3(5.95,0,-.69)+Basis(Y,_r(-PI,PI)).x*_r(3.46,9.12)
		if base.distance_to(points.body) < 1.44 or base.distance_to(points.resident)<.81:continue
		var end:=base+Vector3(_r(-.61,.61),_r(.14,.3),_r(-.74,.74))
		_tube(base,end,.058,.013,TAR,5)
		_stone(base,_r(.081,.22),_r(.087,.19),TAR)
	_disc(points.body+Vector3(-.146,.023,-.15),.437,.19,_tone(Color("4f2621"),.72 if _day==5 else .94),.57)
	for i in 16:
		var p:Vector3=points.body+Vector3(_r(-.67,.12),.024+.0001*i,_r(-.45,.23))
		_disc(p,_r(.014,.091),_r(.011,.08),Color("452823"))
	for k in [-1,1]:
		for i in 19:
			var p:=Vector3(_r(6.9,10.27)*k,0,-24+i*2.19)
			if p.z<=4 and p.z>=-5:continue
			_stone(p,_r(1.17,2.48),_r(.96,2.86),ROCK,true)
			_pine(p+X*k*1.17,_r(7.8,13.1),i%2==1)
			if i%3==0:_tree(p-X*k*1.5,_r(7.4,13.4),true)
	for i in 28:
		var p:=Vector3(_r(9.43,15),0,_r(-15.52,14.12))
		if i%2==0:p.x=-p.x
		_tube(p-Y*.14,p+Vector3(_r(-1.8,1.8),_r(1.6,7.85),_r(-.29,1.45)),_r(.17,.36),.106,TAR,7)
	for i in 8:
		_pine(Vector3(-9+i*2.37,0,_r(-31,-26)),_r(8.5,13.2),false)
	_stone(Vector3(-1.8,0,-16.03),1.23,.78,ASH,true)
	_stone(Vector3(-.65,0,-16.88),.71,.48)
	_fence(Vector3(-7.81,0,-22.3),Vector3(-7.81,0,-11.5))
	_fence(Vector3(3.21,0,-15.63),Vector3(3.21,0,-8.91))
	for i in 124:
		_fringe(Vector3(_r(3.83,7.8)*(-1 if i%2==0 else 1),0,_r(-22.7,14.1)),8)
	if _day==4:
		_puffs(Vector3(4.3,0,-.52),Color("362f2b"),1.31,34)
		for i in 10:
			var p:=Vector3(3.24,0,-.95)+Vector3(_r(-.63,.67),.23,_r(-.57,.75))
			_tube(p,p+Vector3(.01,_r(.12,.38),0),_r(.05,.15),0,[Color("a33619"),Color("d26b29"),Color("9a3b21")][i%3],5,1)
		_light(Vector3(2.43,1.17,-.56),2.3,7.2,Color("ff793a"),true)
		_light(Vector3(-2.52,2.32,1.6),.92,6.79,Color("acbdce"))
	else:
		_puffs(Vector3(4.93,0,-.52),Color("575251"),.69,9)
		_cart(Vector3(5.22,0,7.42),.41)
		_rescue_site()
		_lamp(Vector3(4.36,1.13,7.81),.47)


func approach() -> void:
	if _approach_lamp!=null or _day!=4 or not points.has("body"):return
	_approach_lamp=SpotLight3D.new()
	_approach_lamp.spot_range=18.0
	_approach_lamp.spot_angle=15
	_approach_lamp.spot_angle_attenuation=.66
	_approach_lamp.spot_attenuation=.72
	_approach_lamp.light_color=Color("ffe2b1")
	_approach_lamp.light_specular=.22
	_approach_lamp.shadow_enabled=true
	_approach_lamp.position=Vector3(2.1,1.33,12.26)
	add_child(_approach_lamp)
	var glow:=MeshInstance3D.new()
	var lens:=SphereMesh.new()
	lens.radius=.074
	lens.height=.148
	var glass:=StandardMaterial3D.new()
	glass.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_color=Color("ffebce")
	lens.material=glass
	glow.mesh=lens
	glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_approach_lamp.add_child(glow)

func _rescue_site() -> void:
	# Daybreak. One empty stretcher, and a blanket left on the cart.
	_local(Vector3(5.22,0,7.42),.41)
	for s in [-1,1]:
		_board(Vector3(.51*s,1.195,0),Vector3(.074,.074,2.88),PINE)
		_board(Vector3(.45*s,1.208,0),Vector3(.089,.087,2.061),DUST)
	for i in 11:
		_board(Vector3(.078*(i-5),1.19-.051*sin(i*.31),0),Vector3(.085,.056,1.99),CLOTH)
	for j in 6:
		_board(Vector3(0,1.24+.011*sin(j*.83),-.88+j*.085),Vector3(.88,.167,.092),OLIVE)
	_local()
	for i in 13:
		var foot:=Vector3(.16+i*.30,_r(.014,.018),.25+.41*i)
		_disc(foot,.085,.197,Color("383328"),.52)
		_disc(foot+X*.57,.074,.166,Color("383328"),.41)

func _signal_supply() -> void:
	# A dim pennant faces the entrance above the cloth, so the shelf reads edge-on too.
	_board(Vector3(1.17,2.06,.62),Vector3(.055,.69,.053),TAR)
	for j in 5:
		var t:=Vector3(.98+j*.104,1.802,.658)
		_board(t,Vector3(.118,.72+sin(j*.91)*.054,.044),CLOTH)
		_board(t+Y*.25+Z*.029,Vector3(.109,.052,.028),OCHRE)
		_board(t-Y*.25+Z*.029,Vector3(.109,.052,.028),OCHRE)
	for i in [-1,1]:
		var x:float=.69*i
		for j in 2:
			var a:=Vector3(x,1.898+j*.221,-.01)
			_tube(a-X*.45,a+X*.45,.115,.115,Color("8c653d") if i==1 else Color("6b8a7d"),10)
			for k in [-1,1]:
				_tube(a+X*k*.21,a+X*k*.26,.121,.121,CLOTH,10,0,false)


func _contact(p:Vector3,a:float,b:float,depth:float=.59,indoors:bool=false) -> void:
	# Contact falloff under objects keeps moonlit feet anchored on unshadowed sides.
	var center:Vector3=_origin*(p+Y*(.012 if indoors else .027))
	var st:=_at(center,3)
	for i in 14:
		var t:=TAU*i/14.0
		var u:=TAU*(i+1)/14.0
		var v1:=_origin.basis*Vector3(a*cos(t),0,b*sin(t))
		var v2:=_origin.basis*Vector3(a*cos(u),0,b*sin(u))
		st.set_normal(Y)
		st.set_color(Color(.049,.033,.026,depth))
		st.add_vertex(center)
		st.set_color(Color(.071,.048,.035,0))
		st.add_vertex(center+v1)
		st.add_vertex(center+v2)

func _wind(p:Vector3,area:Vector3,c:Color,count:int) -> void:
	var leaves:=CPUParticles3D.new()
	leaves.position=p
	leaves.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	leaves.emission_box_extents=area
	leaves.direction=Vector3(.81,-.43,.29)
	leaves.spread=24
	leaves.gravity=Vector3(.06,-.21,.032)
	leaves.initial_velocity_min=.74
	leaves.initial_velocity_max=1.72
	leaves.angular_velocity_min=-150
	leaves.angular_velocity_max=169
	leaves.lifetime=7.26
	leaves.preprocess=6.25
	leaves.amount=count
	leaves.scale_amount_min=.53
	leaves.scale_amount_max=1.18
	leaves.color=c
	var ramp:=Gradient.new()
	ramp.set_color(0,Color(.81,.79,.78,.08))
	ramp.add_point(.33,Color(1,1,1,.64))
	ramp.add_point(.72,Color(.91,.94,.84,.79))
	ramp.set_color(ramp.get_point_count()-1,Color(.85,.76,.67,.00))
	leaves.color_ramp=ramp
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	var leaf:=BoxMesh.new()
	leaf.size=Vector3(.055,.011,.12)
	leaf.material=m
	leaves.mesh=leaf
	leaves.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(leaves)

func _linen_specs() -> void:
	# Mended trouser patches, pins and an unfinished jacket waiting for another morning.
	var p:=Vector3(-3.412,.871,1.617)
	for k in 5:
		var tone:=_tone(Color("415754"),1-.04*k)
		_box(p+Y*.013*k,Vector3(.295,.011,.376),tone,false,-Y*.23)
	for i in 11:
		_board(p+Vector3(.112,.059,-.134+.023*i),Vector3(.015,.004,.007),CLOTH)
	var rim:=Vector3(-3.307,.905,1.242)
	for s in [-1,1]:
		var base:Vector3=rim+Z*.032*s
		for k in 8:
			var p0:=base+Vector3(cos(TAU*k/8.0)*.043,0,sin(TAU*k/8.0)*.024)
			var p1:=base+Vector3(cos(TAU*(k+1)/8.0)*.043,0,sin(TAU*(k+1)/8.0)*.024)
			_line(p0,p1,.008,TAR)
		_line(base-X*.043,rim-X*.167-Z*s*.01,.011,ASH)
	_tube(rim-X*.105,rim-X*.105+Y*.008,.01,.009,PINE)
	_contact(Vector3(-3.49,0,1.2),1.76,1.98,.82,true)
	_contact(Vector3(-3.32,0,-2.18),1.64,1.51,.68,true)
	_contact(Vector3(3.34,0,-1.51),1.82,2.2,.94,true)
	_contact(Vector3(3.56,0,2.96),1.32,1.22,.78,true)
	_contact(Vector3(.13,0,3.86),1.33,.93,.39,true)
	# The dark gap inside the logs holds a thin strip of sky.
	for j in 29:
		var q:=Vector3(_r(-3.48,3.41),.015,_r(-2.85,2.77))
		if absf(q.x)<2.38:continue
		for k in 3:
			_disc(q+Vector3(_r(-.14,.17),.00027*k,_r(-.23,.18)),.015,.008,TAR,_r(0,PI),5)


func _overlook() -> void:
	# A fork just past the bridge leads to a bench. The opposite bank still has a hearth.
	_point("lookout",19,-6.6)
	_path([Vector3(21,0,4.4),Vector3(21.0,0,1.2),Vector3(19.41,0,-3.4),Vector3(19,0,-6.4)],1.49,Color("77664c"))
	_fence(Vector3(16.81,0,-1.65),Vector3(16.81,0,-9.84),.81)
	_local(Vector3(19.66,0,-6.94),-1.85)
	for a in [-1,1]:
		_board(Vector3(.93*a,.47,-.28),Vector3(.115,.94,.11),TAR,X*-.125)
		_board(Vector3(.93*a,.22,.16),Vector3(.14,.44,.13),TAR)
	for k in 3:
		_board(Vector3(0,.437,k*.143-.14),Vector3(2.45,.094,.129),PINE)
		_board(Vector3(0,.625+.14*k,-.27-.018*k),Vector3(2.45,.122,.077),_tone(WOOD,.84+.135*k),X*-.141)
	_solid(Vector3(0,.44,-.05),Vector3(2.36,.88,.57))
	_contact(V,1.66,.78,.72)
	_local()
	_house(Vector3(8.1,0,-11.3),0,6.89,5,3.82,Color("94805e"),true)
	_puffs(Vector3(9.7,6.31,-12.75),Color("a7a7a0"),.88,41,5.89)
	_light(Vector3(6.0,1.53,-10.78),1.6,4.54,FIRE,true)
	_fence(Vector3(4,0,-10.2),Vector3(11,0,-10.2),.77)
	for j in 35:
		_fringe(Vector3(_r(16.7,17.9),0,_r(-8.66,-2.50)),10)
	_tree(Vector3(21.56,0,-9.45),7,true)
	_stone(Vector3(21.61,0,-9.28),1.11,.69,ASH,true)
	_local()


func _delivery_rack() -> void:
	_local(Vector3(-10.075,0,6.29),PI*.5)
	_solid(Y*.46,Vector3(1.32,.92,1.33))
	_contact(V,1.23,1.25)
	for k in [-1,1]:
		for j in [-1,1]:
			_board(Vector3(k*.639,.46,j*.494),Vector3(.104,.92,.106),WOOD)
		_board(Vector3(0,.12,k*.48),Vector3(1.34,.128,.119),TAR)
		_board(Vector3(k*.644,.832,0),Vector3(.074,.097,1.12),PINE)
	for k in 2:
		_start_layer("bakery_first" if k==0 else "bakery_second")
		for i in 4:
			var q:=Vector3((i-1.5)*.28,.31+k*.235,.037*sin(i*4.13))
			_tube(q-Z*.69,q+Z*.71,.138,.131,TAR)
			_tube(q+Z*.71,q+Z*.72,.118,.112,PINE)
		_end_layer()
	_local()


func _west_court() -> void:
	# Two ways round the back of the bakery. A lantern under each notice marks the lane.
	_point("west",-13,4)
	_point("southwest",-10,26.65)
	_point("ration",-27,11)
	_point("can",-22,18)
	_point("local",-20,8)
	_path([Vector3(-10,0,4),Vector3(-16,0,4.13),Vector3(-21,0,6),
		Vector3(-24,0,8),Vector3(-27,0,11)],2.05,Color("806e5b"))
	_path([Vector3(-3.3,0,25.94),Vector3(-10,0,26.66),Vector3(-16,0,26.3),
		Vector3(-19.62,0,23),Vector3(-19.8,0,14),Vector3(-19.85,0,6)],1.73,Color("867159"))
	_fence(Vector3(-11.87,0,.27),Vector3(-15.66,0,.27),2.17,true)
	_fence(Vector3(-15.47,0,.26),Vector3(-15.47,0,1.77),2.17,true)
	_fence(Vector3(-15.6,0,1.78),Vector3(-32.11,0,1.78),2.36,true)
	_fence(Vector3(-32.11,0,1.78),Vector3(-32.11,0,28.38),2.36,true)
	_fence(Vector3(-32.11,0,28.38),Vector3(-9.03,0,28.38),1.32)
	_fence(Vector3(-26.25,0,16.82),Vector3(-32.11,0,16.82),1.86,true)
	_fence(Vector3(-26.25,0,5.14),Vector3(-32.11,0,5.14),1.86,true)
	_house(Vector3(-29.14,0,21.75),PI*.5,9.07,5.35,5.34,Color("877357"),false,false)
	_house(Vector3(-22.5,0,-.31),0,9.88,6.41,5.87,Color("866c5f"),false)
	_house(Vector3(-23,0,30.72),PI,8.44,5.17,3.69,Color("78624c"),true)
	_ration_marker(Vector3(-10,0,2.34),PI*.16)
	_ration_marker(Vector3(-8.35,0,25.16),PI*.18)
	_light(Vector3(-17.13,2.03,25.62),1.21,7.02,Color("a4bfd8"))
	_light(Vector3(-13.05,2.56,4.76),.87,7.46,Color("88aad0"))
	_local(Vector3(-27.61,0,11),PI*.5)
	_ration_hall()
	_local()
	_local(Vector3(-22.03,0,18.09),PI*.22)
	_joint_pump()
	_local()
	_contact(Vector3(-20,0,8),.59,.53)
	_local(Vector3(-20,0,6.37),PI*.36)
	_solid(Vector3(-.81,.29,-.83),Vector3(.58,.62,.86))
	_board(Vector3(-.81,.59,-.83),Vector3(.58,.11,.86),PINE)
	for j in [-1,1]:
		for k in [-1,1]:
			_board(Vector3(-.81+.22*j,.298,-.83+.33*k),Vector3(.089,.601,.087),WOOD)
	_start_layer("delivered")
	_water_can(Vector3(-.81,.66,-.83),true)
	_end_layer()
	_board(Vector3(-.54,.99,-.83),Vector3(.11,.71,.81),WOOD)
	_light(Vector3(.99,1.95,1.48),.91,4.16,FIRE)
	_local()
	# Exposed cooking shed and covered supper tins on the other side of the old fence.
	_awning(Vector3(-25.95,0,22.62),4.12,2.32)
	_crate(Vector3(-26.75,0,22.4),1.17)
	_crate(Vector3(-25.12,0,22.4),1.17)
	_barrel(Vector3(-27.83,0,21.84))
	_lamp(Vector3(-26.36,1.16,22.52),.78)
	for k in 5:
		var q:=Vector3(-25.55+(k%3)*.35,.96,22.14+.37*floorf(k/3.0))
		_tube(q,q+Y*.14,.128,.126,IRON,10)
		_tube(q+Y*.14,q+Y*.17,.142,.132,ASH,10)
		_tube(q+Y*.17,q+Y*.218,.039,.048,TAR,8)
	# Queue posts deliberately leave the middle of the path open.
	for side in [-1,1]:
		var previous:=V
		for k in 4:
			var p:=Vector3(-26.05+1.38*k,0,11+1.28*side)
			_tube(p,p+Y*.12,.184,.15,IRON)
			_tube(p,p+Y*.92,.06,.053,WOOD)
			_tube(p+Y*.76,p+Y*.86,.068,.068,CLOTH)
			if _day>=4 and k>0:
				var mid:=p.lerp(previous,.5)+Y*.58
				_line(previous+Y*.81,mid,.027,DUST)
				_line(mid,p+Y*.81,.027,DUST)
			previous=p
		if _day>=4:
			_solid(Vector3(-24.0,.43,11+1.28*side),Vector3(4.22,.86,.11))
	if _day>=4:
		for i in 39:
			var q:=Vector3(_r(-26.23,-21.62),.019+_r(.0,.005),_r(9.07,13.08))
			_box(q,Vector3(.084,.005,.129),_tone(CLOTH,_r(.73,1.03)),false,Y*_r(-PI,PI))
		for i in 3:
			var p:=Vector3(-26.36+.725*i,0,14.04)
			_tube(p,p+Y*.39,.239,.317,WOOD,12,0,false)
			for y in [.14,.34]:
				_tube(p+Y*y,p+Y*(y+.036),.326,.327,TAR,12,0,false)
			_tube(p,p+Y*.052,.235,.237,TAR,12)
		_solid(Vector3(-25.64,.21,14.04),Vector3(2.17,.42,.69))
	_pole(Vector3(-18.26,0,13.78),Vector3(-18.8,0,22.6))
	_pole(Vector3(-18.8,0,22.6),Vector3(-15.15,0,26.96))
	_board(Vector3(-15.15,3.24,26.96),Vector3(.16,6.48,.16),TAR)
	_crate(Vector3(-16.37,0,15),.99)
	_crate(Vector3(-16.36,0,13.99),1.19)
	_sack(Vector3(-16.21,1.0,14.07),.71)
	for k in 8:
		var p:=Vector3(-29.0+k*.86,0,27.73)
		_fringe(p,14,1.26)
		_pine(p+Z*3.0,_r(7.7,11.5),true)
	for i in 45:
		_fringe(Vector3(-16.3+_r(-.55,.61),0,_r(8,24)),6,_r(.76,1.44))
	_local()

func _ration_marker(p:Vector3,angle:float) -> void:
	_local(p,angle)
	_solid(Y*1.04,Vector3(.29,2.1,.33))
	_board(Y*1.03,Vector3(.107,2.07,.111),TAR)
	_board(Y*1.812+Z*.064,Vector3(1.16,.375,.087),WOOD)
	_board(Y*1.808+Z*.116,Vector3(.789,.066,.038),CLOTH)
	for j in [-1,1]:
		_line(Vector3(-.47,1.81,.121),Vector3(-.28,1.81+j*.116,.121),.043,CLOTH)
	_board(Vector3(.351,1.81,.121),Vector3(.22,.39,.043),OCHRE)
	_board(Vector3(.351,1.81,.146),Vector3(.129,.042,.018),CLOTH)
	_line(Vector3(.021,1.415,.081),Vector3(.027,1.414,.32),.044,TAR)
	_lamp(Vector3(.026,1.213,.274),1.17)
	_local()

func _ration_hall() -> void:
	_box(Vector3(0,2.05,-2.68),Vector3(11.72,4.11,5.36),Color("73634e"),true)
	_box(Vector3(0,.32,-2.68),Vector3(11.87,.64,5.55),ROCK)
	_roof(Vector3(0,4.15,-2.68),12.61,6.13,2.12,Color("584940"))
	_poly(Vector3(-5.86,4.11,0),Vector3(5.86,4.11,0),Y*6.24,Y*6.24,DUST)
	for i in range(-5,6):
		_board(Vector3(i,4.16+.177*(5-absi(i)),.026),Vector3(.148,.23+.68*(5-absi(i)),.101),WOOD)
	_board(Vector3(0,4.11,.057),Vector3(11.97,.171,.129),TAR)
	for j in [-1,1]:
		_sash(Vector3(3.965*j,1.826,.062),_day>=4,false)
		for k in 5:
			_board(Vector3(3.965*j+(k-2)*.215,1.83,.191),Vector3(.036,1.68,.046),IRON)
		_board(Vector3(2.199*j,1.96,.139),Vector3(.243,3.93,.28),TAR)
		_board(Vector3(1.62*j,1.36,.14),Vector3(.19,2.72,.22),PINE)
		_board(Vector3(5.694*j,1.96,.106),Vector3(.215,3.96,.21),TAR)
		_contact(Vector3(2.66*j,0,.091),3.87,1.46,.85)
		_box(Vector3(5.69*j,3.12,-2.1),Vector3(.54,2.73,.65),ASH)
	_board(Vector3(0,2.96,.366),Vector3(3.689,.137,1.56),IRON,X*.122)
	for k in 16:
		var tint:=_tone(Color("55564d"),_r(.72,1.11))
		_board(Vector3((k-7.5)*.19,1.355,.065),Vector3(.176,2.716,.109),tint)
	for i in [-1,1]:
		_line(Vector3(.093*i,.2,.144),Vector3(1.44*i,2.54,.144),.092,TAR)
		_board(Vector3(.817*i,2.56,.135),Vector3(1.51,.15,.11),TAR)
		_board(Vector3(.817*i,.26,.135),Vector3(1.51,.15,.11),TAR)
	_board(Vector3(0,1.04,.15),Vector3(3.23,.173,.086),TAR)
	for side in [-1,1]:
		_tube(Vector3(.134*side,1.046,.16),Vector3(.134*side,1.046,.292),.057,.057,IRON)
	_line(Vector3(-.147,1.057,.287),Vector3(.123,.988,.265),.038,ASH)
	_box(Vector3(.021,.923,.271),Vector3(.173,.14,.118),Color("977036"))
	_solid(Vector3(0,1.343,.187),Vector3(3.53,2.74,.44))
	_lamp(Vector3(-1.356,2.3,.383),1.51)
	_ration_notice()
	# Repeated diamond and sheaf symbol identifies the relief depot from the road.
	_board(Vector3(0,3.613,.169),Vector3(2.53,.85,.105),OCHRE)
	for i in [-1,1]:
		_line(Vector3(.24*i,3.61,.229),Vector3(0,3.97,.229),.037,CLOTH)
		_line(Vector3(.24*i,3.61,.229),Vector3(0,3.26,.229),.037,CLOTH)
		for k in 3:
			_line(Vector3(.53*i,3.48+.12*k,.229),Vector3(1.06*i,3.48+.12*k,.229),.036,CLOTH)
	_line(Vector3(0,3.41,.229),Vector3(0,3.77,.229),.029,CLOTH)
	for j in 3:
		for i in [-1,1]:_line(Vector3(0,3.52+.07*j,.229),Vector3(.086*i,3.569+.07*j,.229),.027,CLOTH)

func _ration_notice() -> void:
	var ink:=Color("43372a")
	var paper:=Vector3(.18,1.81,.258)
	_box(paper,Vector3(.95,1.114,.027),CLOTH)
	for s in [-1,1]:
		for t in [-1,1]:_box(paper+Vector3(.439*s,.516*t,.028),Vector3(.022,.022,.031),IRON)
	_board(paper+Vector3(0,.431,.023),Vector3(.804,.064,.021),OCHRE)
	for k in 4:
		_board(paper+Vector3(-.07,-.212-.074*k,.021),Vector3(_r(.557,.742),.021,.021),ink)
	# Typeset the date directly with strokes so there are no font dependencies.
	for y in [.295,.116,-.063]:
		_board(paper+Vector3(-.147,y,.027),Vector3(.24,.036,.018),ink)
	_board(paper+Vector3(-.247,.024,.027),Vector3(.041,.18,.02),ink)
	_board(paper+Vector3(-.047,.203,.027),Vector3(.041,.18,.02),ink)
	for y in [.295,-.063]:
		_board(paper+Vector3(.167,y,.027),Vector3(.24,.036,.018),ink)
	for x in [.067,.267]:
		_board(paper+Vector3(x,.116,.027),Vector3(.041,.36,.02),ink)
	if _day>=4:
		_line(paper+Vector3(-.362,-.157,.045),paper+Vector3(.378,.335,.045),.067,OCHRE)
		_box(paper+Vector3(.196,-.35,.044),Vector3(.431,.161,.024),OCHRE,false,Z*.087)

func _water_can(p:Vector3,full:bool) -> void:
	_tube(p,p+Y*.363,.145,.158,Color("66868a"),12)
	_tube(p+Y*.363,p+Y*.426,.158,.099,Color("6f8d8a"),12,0,false)
	_tube(p+Y*.426,p+Y*.472,.101,.103,IRON,12,0,false)
	_tube(p+Y*.027,p+Y*.048,.154,.154,IRON,12,0,false)
	for k in [-1,1]:
		_line(p+X*k*.14+Y*.29,p+X*k*.106+Y*.548,.018,TAR)
	_line(p+Vector3(-.113,.548,0),p+Vector3(.113,.548,0),.029,WOOD)
	if full:_tube(p+Y*.47,p+Y*.493,.117,.105,PINE,12)
	else:_tube(p+Y*.35,p+Y*.365,.12,.12,TAR,12)

func _joint_pump() -> void:
	_solid(Y*.366,Vector3(1.81,.73,.97))
	_box(Y*.253,Vector3(1.83,.476,1.021),ROCK)
	_box(Y*.486,Vector3(1.966,.079,1.073),DUST)
	var pipe:=Vector3(-.44,.517,-.064)
	_tube(pipe,pipe+Y*1.192,.112,.094,IRON,12)
	_tube(pipe+Y*1.192,pipe+Y*1.317,.134,.074,OLIVE,12)
	_tube(pipe+Y*.86,pipe+Y*.86+X*.471,.045,.052,IRON)
	_tube(pipe+Y*.86+X*.471,pipe+Y*.748+X*.471,.053,.053,IRON)
	_line(pipe+Y*1.086,pipe+Y*1.25-X*.36,.044,IRON)
	_line(pipe+Y*1.25-X*.36,pipe+Y*.75-X*.65,.059,IRON)
	_line(pipe+Y*.75-X*.65,pipe+Y*.59-X*.731,.056,TAR)
	_box(pipe+Y*.68+Z*.107,Vector3(.195,.175,.014),CLOTH)
	for j in [-1,1]:_line(pipe+Vector3(-.068,.68+j*.066,.122),pipe+Vector3(.068,.68-j*.066,.122),.025,OCHRE)
	_start_layer("spare")
	_water_can(Vector3(.284,.527,.125),false)
	_end_layer()
	_start_layer("returned")
	_water_can(Vector3(.284,.527,.125),true)
	for j in 3:
		var base:=Vector3(.412,.535,-.178)
		var tip:=base+Vector3(.23+j*.12,.104-.031*j,.024*j)
		_line(base,tip,.014,OLIVE)
		for k in 5:
			var v:=tip+Basis(Y,k*TAU*.2).x*.048
			_tube(v,v+Y*.035,.043,.038,CLOTH,5)
		_tube(tip,tip+Y*.048,.031,.023,OCHRE,6)
	_end_layer()
	_lamp(Vector3(.787,.71,-.23),1.31)
	_contact(V,1.53,1.086,.79)

