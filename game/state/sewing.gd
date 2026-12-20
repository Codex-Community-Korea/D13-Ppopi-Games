extends CanvasLayer

## A side activity outside the story clock. The director owns the reward.
signal finished

const PIVOT := Vector2(640, 339)
const ANGLE := -0.086
const GOLD := Color("e8c18a")
const LIGHT := Color("f9efd8")
const WAX := Color("f8cd8c")
const SKIP := Rect2(1042, 27, 198, 67)
const EYE := Vector2(561, 346)
const FABRIC := """
shader_type canvas_item;
render_mode unshaded;
uniform bool alone;
uniform vec2 touch;
uniform float pressure;
uniform vec2 dims;
float grain(vec2 v) {
	vec3 p = fract(v.xyx * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}
float worn(vec2 p) {
	vec2 a=floor(p), b=fract(p);
	b=b*b*(3.0-2.0*b);
	return mix(mix(grain(a),grain(a+vec2(1,0)),b.x),mix(grain(a+vec2(0,1)),grain(a+vec2(1,1)),b.x),b.y);
}
float edge(vec2 p) {
	vec2 q=abs(p)-vec2(244.,141.);
	return min(max(q.x,q.y),0.)+length(max(q,vec2(0.)))-32.;
}
void fragment() {
	vec2 uv=(UV-0.5)*dims+vec2(640.,360.);
	vec2 p=uv-vec2(640.,339.);
	p=mat2(vec2(.99630,.08589),vec2(-.08589,.99630))*p;
	float q=grain(floor(p*.93));
	float small=worn(p*.056)-.5;
	float large=worn(p*.012)-.5;
	vec2 d=uv-touch;
	float press=pressure*exp(-dot(d,d)/480.);
	p+=d*press*.15;
	float e=edge(p)+small*3.+q*.6;
	float cloth=alone ? 0.0 : 1.-smoothstep(-.5,.5,e);
	float angle=p.y*.035+p.x*.007;
	float wavy=p.x*.033+sin(angle)*.85+large*.5;
	float a=.55*sin(wavy)+.33*sin(wavy*2.1)+.14*sin(wavy*3.8);
	vec3 base=alone?vec3(.216,.254,.253):vec3(.263,.288,.251);
	vec3 col=base*(.86+.15*a+large*.24+small*.09);
	if(!alone) {
		float shadow=exp(-max(0.,edge(p-vec2(10.,15.)))/11.);
		col*=1.-.62*shadow;
		float fold=smoothstep(-18.,-5.,e);
		vec3 pocket=vec3(.556,.366,.235);
		pocket*=1.0+.092*a+.14*large+.09*small+.18*fold;
		pocket*=1.-.21*smoothstep(-3.,0.,e);
		float opening=abs(p.y+133.+2.*sin(p.x*.018));
		pocket*=1.-.54*exp(-opening/4.);
		pocket*=1.+.18*exp(-abs(opening-7.)/3.);
		pocket*=1.-.21*exp(-abs(e+19.)/2.);
		pocket*=1.+.18*exp(-abs(e+23.)/2.);
		col=mix(col,pocket,cloth);
	}
	vec2 st=p+vec2(worn(p*.1),large)*.88;
	float weave=.036*sin(st.x*2.22+sin(st.y*.81))+.052*cos(st.y*2.02+sin(st.x*1.14));
	weave+=.06*sin((st.x-st.y)*1.21);
	col*=1.+weave+.29*(q-.5)+.065*small;
	col*=1.-.64*press+press*.7*clamp((d.y+d.x)/14.,-.52,.82);
	vec2 lamp=(uv-vec2(478.,312.))/vec2(522.,424.);
	float light=exp(-dot(lamp,lamp));
	vec3 hue=alone?vec3(.81,.92,1.06):vec3(1.09,.988,.87);
	col=col*hue*(.32+.95*light)+vec3(.029,.033,.044);
	COLOR=vec4(col,1.);
}
"""

var _alone := false
var _done := false
var _active := false
var _sewn := 0
var _progress := -1.0
var _time := 0.0
var _hint := 0.0
var _out := 0.0
var _held := false
var _mouse := Vector2(-100, -100)
var _route := PackedVector2Array()
var _board := Control.new()
var _base := Control.new()
var _live := Control.new()
var _fabric := ColorRect.new()
var _material := ShaderMaterial.new()
var _serif := SystemFont.new()
var _sans := SystemFont.new()
var _sound := AudioStreamPlayer.new()
var _rng := RandomNumberGenerator.new()
var _stroke := Color("f5d29b")


func _ready() -> void:
	layer = 12
	set_process_input(false)
	set_process(false)
	hide()
	_sans.font_names = PackedStringArray(["Malgun Gothic", "맑은 고딕", "Apple SD Gothic Neo", "Noto Sans KR"])
	_serif.font_names = PackedStringArray(["Batang", "바탕", "Noto Serif KR", "Malgun Gothic"])
	add_child(_board)
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(_fabric)
	_fabric.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = FABRIC
	_material.shader = shader
	_fabric.material = _material
	for layer_control in [_base,_live]:
		_board.add_child(layer_control)
		layer_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer_control.size = Vector2(1280,720)
	_base.draw.connect(_props)
	_live.draw.connect(_motion)
	add_child(_sound)
	_sound.stream = _thread_sound()
	_sound.volume_db = -15.0
	get_viewport().size_changed.connect(_resize)
	_resize()


func _resize() -> void:
	var dims := get_viewport().get_visible_rect().size
	var k := minf(dims.x/1280.0,dims.y/720.0)
	_board.position = (dims-Vector2(1280,720)*k)*.5
	_board.scale = Vector2.ONE*k
	_fabric.size = dims/maxf(.001,k)
	_fabric.position = (Vector2(1280,720)-_fabric.size)*.5
	_material.set_shader_parameter("dims",_fabric.size)
	_base.queue_redraw()
	_live.queue_redraw()


func begin(alone: bool) -> void:
	if _active or _done:
		return
	_alone = alone
	_active = true
	_material.set_shader_parameter("alone",alone)
	if alone:
		for i in 15:
			var p := Vector2(-161+i*23, -95 if i%2==0 else 95)
			_route.append(PIVOT + p.rotated(ANGLE))
		_route.append(PIVOT + Vector2(214,-86).rotated(ANGLE))
	else:
		_route.append(EYE)
		for y in [-105,-61,-17,27,71,115]:
			_route.append(_pt(-252,y))
		_route.append(_pt(-228,144))
		for x in [-189,-147,-105,-63,-21,21,63,105,147,189]:
			_route.append(_pt(x,145))
		_route.append(_pt(228,144))
		for y in [115,71,27,-17,-61,-105]:
			_route.append(_pt(252,y))
		_route.append(_pt(251,-113))
	_board.modulate.a = 0
	set_process_input(true)
	set_process(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()
	_base.queue_redraw()
	_live.queue_redraw()


func _pt(x: float, y: float) -> Vector2:
	return PIVOT+Vector2(x,y).rotated(ANGLE)


func _end() -> void:
	if _done:
		return
	_done=true
	_active=false
	set_process_input(false)
	set_process(false)
	hide()
	finished.emit()


func _input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		_mouse = (event.position-_board.position)/_board.scale.x
		if event is InputEventMouseButton and event.pressed:
			get_viewport().set_input_as_handled()
			if event.button_index == MOUSE_BUTTON_LEFT:
				if SKIP.has_point(_mouse):
					_end()
				elif _sewn < _route.size() and _mouse.distance_to(_route[_sewn])<60:
					_sew()
				else:
					_hint = .72
	elif event is InputEventKey and not event.echo:
		if event.pressed and event.keycode==KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_end()
		elif event.physical_keycode==KEY_E or event.keycode in [KEY_E,KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
			get_viewport().set_input_as_handled()
			_held=event.pressed
			if _held:
				_sew()


func _sew() -> void:
	if _progress>=0 or _sewn>=_route.size():
		return
	_progress = 0
	_sound.pitch_scale = 1.1+sin(_sewn*4.77)*.134 if _alone else .93+cos(_sewn*3.19)*.095
	_sound.play()


func _process(dt: float) -> void:
	_time += dt
	_hint = maxf(0,_hint-dt)
	if _sewn>=_route.size():
		_out+=dt
		if _out>2.3:
			_end()
			return
	elif _progress>=0:
		_progress+=dt/(1.36 if _sewn==0 or _sewn==_route.size()-1 else 1.02)
		if _progress>=1:
			_progress=-1
			_sewn+=1
			if _held:
				_sew()
	_board.modulate.a = minf(_time/.32,1.0-smoothstep(1.77,2.3,_out))
	if _sewn<_route.size():
		_material.set_shader_parameter("touch",_route[_sewn])
	_material.set_shader_parameter("pressure",pow(maxf(0,sin(maxf(0,_progress)*PI)),4))
	_live.queue_redraw()


func _thread_sound() -> AudioStreamWAV:
	var clip := AudioStreamWAV.new()
	clip.mix_rate=22050
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	var bytes:=PackedByteArray()
	bytes.resize(2*19845)
	_rng.seed=113704
	var low:=0.0
	var high:=0.0
	for i in 19845:
		var t:=float(i)/22050.0
		var white:=_rng.randf_range(-1,1)
		low=lerpf(low,white,.092)
		high=lerpf(high,white,.74)
		var scrape:=.35*exp(-pow((t-.57)/.16,2))*(.67+.12*sin(t*88)+.07*sin(t*271))
		var pierce:=.58*exp(-absf(t-.289)*157)
		var sample:float=(low-high*.36)*scrape*1.43+high*pierce
		sample+=sin(t*TAU*118)*.14*exp(-absf(t-.324)*69)
		bytes.encode_s16(2*i,roundi(32766*clampf(sample,-1,1)))
	clip.data=bytes
	return clip


func _line(c: Control, a: Vector2, b: Vector2, ink: Color, w: float) -> void:
	c.draw_line(a,b,ink,w,true)


func _curve(c: Control, a: Vector2,b: Vector2,d: Vector2,e: Vector2,col: Color,width: float) -> void:
	var path:=PackedVector2Array()
	for j in 25:
		path.append(a.bezier_interpolate(b,d,e,j/24.0))
	c.draw_polyline(path,col,width,true)


func _ellipse(c: Control, center: Vector2, rx: float, ry: float, col: Color) -> void:
	var path:=PackedVector2Array()
	for j in 40:
		path.append(center+Vector2.from_angle(TAU*j/40.0)*Vector2(rx,ry))
	c.draw_colored_polygon(path,col)


func _thread(c: Control,a: Vector2,b: Vector2,d: Vector2,e: Vector2,w: float=2.6) -> void:
	var shadow:=Vector2(1.6,3.3)
	_curve(c,a+shadow,b+shadow,d+shadow,e+shadow,Color("190c088c"),w+1.7)
	_curve(c,a,b,d,e,Color("63381d"),w+1.6)
	_curve(c,a,b,d,e,_stroke,w)
	_curve(c,a,b,d,e,Color("fff6d6"),.64)


func _spool(c: Control, pos: Vector2, sz: float, rot: float, count: float, ink: Color) -> void:
	c.draw_set_transform(pos,rot,Vector2.ONE*sz)
	for i in 12:
		_ellipse(c,Vector2(17,46),263-i*3,161-i*3,Color(0,0,0,.054))
	for side in [-1,1]:
		var sd:=float(side)
		for j in 32:
			var x:=sd*(190+j)
			var tint:=Color("7a4025").lerp(Color("cc8850"),sin(j*.12)*.23+.21)
			_ellipse(c,Vector2(x,0),30,127,tint)
		_ellipse(c,Vector2(sd*221,0),28,125,Color("d1915f") if side<0 else Color("7f482a"))
		_ellipse(c,Vector2(sd*221,0),24,116,Color("925936") if side<0 else Color("582e1c"))
		_ellipse(c,Vector2(sd*223,0),8,34,Color("221611"))
		_line(c,Vector2(sd*219,-115),Vector2(sd*220,-50),Color("442311"),4.5)
	for j in range(-94,95):
		var ratio:=float(j)/94
		var col:=ink.lerp(Color("2b1c17"),clampf(pow(absf(ratio),2)*.61+.23*ratio,0,1))
		col=col.lightened(.098*maxf(0,1-absf(ratio+.39)*3.7))
		_line(c,Vector2(-198,j),Vector2(198,j),col,2.0)
	for j in 476:
		var x:=_rng.randf_range(-187,187)
		var twist:=_rng.randf_range(-11,11)
		var col:=Color(1,.93,.77,_rng.randf_range(.049,.34)) if j%2 else Color(0,0,0,_rng.randf_range(.054,.29))
		_curve(c,Vector2(x,-94),Vector2(x+13,-69),Vector2(x-16,37),Vector2(x+twist,94),col,1.37)
	# Newly wound thread crosses the older, darker thread.
	for j in int(count):
		var x:=-161+j*23
		_thread(c,Vector2(x,-94),Vector2(x+16,-56),Vector2(x+6,36),Vector2(x+21,94),4.3)
	c.draw_set_transform(Vector2.ZERO)


func _props() -> void:
	var c:=_base
	_rng.seed=170001
	# Long raised binding of the canvas satchel.
	c.draw_set_transform(PIVOT,ANGLE)
	for x in [-411,417]:
		c.draw_rect(Rect2(x-43,-570,107,1075),Color("100c0d46"))
		c.draw_rect(Rect2(x-51,-570,99,1075),Color("635847a1"))
		for j in range(-51,48):
			var v:=.08+.17*pow(absf(j)/51.0,2)
			_line(c,Vector2(x+j,-557),Vector2(x+j,528),Color(.1,.06,.04,v) if j%2 else Color(.8,.71,.53,.09),1.0)
		for side in [-1,1]:
			var dx:int=x+side*42
			_line(c,Vector2(dx,-569),Vector2(dx,500),Color("1d130f88"),4.5)
			for y in range(-420,420,15):
				_line(c,Vector2(dx,y),Vector2(dx,y+9),Color("e2bf8588"),1.8)
	if not _alone:
		for j in range(-249,251,14):
			_line(c,Vector2(j,-154),Vector2(j+10,-154),Color("401f15"),3.9)
			_line(c,Vector2(j,-155),Vector2(j+10,-155),Color("d3a269"),1.8)
		for j in 85:
			var off:=_rng.randf_range(-210,210)
			var p:=Vector2(off,_rng.randf_range(-118,94))
			_line(c,p,p+Vector2(_rng.randf_range(4,44),_rng.randf_range(-4,4)),Color("e7b77f26"),1)
		for i in range(1,_route.size()):
			var a:=Vector2(-252,-105) if i==1 else (_route[i]-PIVOT).rotated(-ANGLE)
			c.draw_circle(a+Vector2(1,1),4,Color("fbb77e61"),true,-1,true)
			c.draw_circle(a,3.1,Color("241713"),true,-1,true)
	c.draw_set_transform(Vector2.ZERO)
	_spool(c,Vector2(112,504),.362,-1.13,0,Color("caab78"))
	_spool(c,Vector2(1139,178),.295,.34,0,Color("95442c"))
	# Brass sewing scissors at the far right.
	c.draw_set_transform(Vector2(1119,422),-.34)
	for side in [-1,1]:
		var sd:=float(side)
		var h:=Vector2(sd*36,106)
		var shape:=PackedVector2Array([Vector2(sd*29,-161),Vector2(sd*14,-9),Vector2(-sd*5,26),Vector2(-sd*15,22)])
		c.draw_colored_polygon(shape,Color("796c52"))
		_line(c,Vector2(sd*29,-161),Vector2(-sd*15,22),Color("decfaa"),1.43)
		_line(c,Vector2.ZERO,Vector2(-sd*30,80),Color("574029"),12)
		_line(c,Vector2.ZERO,Vector2(-sd*30,80),Color("b18c54"),7)
		c.draw_arc(h+Vector2(4,9),30,0,TAU,48,Color("160d0a9a"),10,true)
		c.draw_arc(h,30,0,TAU,48,Color("493622"),10,true)
		c.draw_arc(h,30,0,TAU,48,Color("b99361"),6,true)
		c.draw_arc(h,29,PI,1.82*PI,32,Color("eed5a8"),2,true)
	c.draw_circle(Vector2.ZERO,9,Color("402a1c"),true,-1,true)
	c.draw_circle(Vector2.ZERO,6,Color("eed5a8"),true,-1,true)
	_line(c,Vector2(-3,-2),Vector2(3,2),Color("493622"),1.45)
	c.draw_set_transform(Vector2.ZERO)
	if _alone:
		_spool(c,PIVOT,1,ANGLE,0,Color("66473d"))
	else:
		# Shadow of a pencil mark on the pocket's turned hem.
		_curve(c,_pt(-200,42),_pt(-112,64),_pt(61,38),_pt(213,46),Color("48291837"),1.7)


func _needle(eye:Vector2,tip:Vector2,scale_factor: float) -> void:
	var c:=_live
	var length:=tip.distance_to(eye)/scale_factor
	c.draw_set_transform(eye,(tip-eye).angle(),Vector2.ONE*scale_factor)
	_line(c,Vector2(-13,5),Vector2(length,7),Color("1c0f1191"),6)
	var sh:=PackedVector2Array([Vector2(8,-4),Vector2(length,0),Vector2(8,4)])
	c.draw_colored_polygon(sh,Color("292022"))
	_line(c,Vector2(11,-1.2),Vector2(length,0),Color("e1e1d6"),2.45)
	_line(c,Vector2(14,1.9),Vector2(length,0),Color("918d83"),1.55)
	_ellipse(c,Vector2.ZERO,15,6.6,Color("37282b"))
	_ellipse(c,Vector2(-.4,-1),14.4,5.3,Color("e2dccc"))
	_ellipse(c,Vector2.ZERO,10,2.74,Color("352725"))
	var x:=fmod(_time*93,length)
	_line(c,Vector2(x,-1),Vector2(minf(length,x+15),-1),Color("fff8df"),2.54)
	c.draw_set_transform(Vector2.ZERO)


func _finger(offset:Vector2,angle:float,size:float,thumb:bool) -> void:
	var c:=_live
	c.draw_set_transform(offset,angle,Vector2.ONE*size)
	var width:=26 if thumb else 21
	for i in 7:
		_line(c,Vector2(36,12),Vector2(320,30),Color(0,0,0,.065),width*2+24-i*3)
		_ellipse(c,Vector2(36,12),width+14-i*2,width+11-i,Color(0,0,0,.048))
	var skin:=Color("ac7557") if not _alone else Color("8c6354")
	for i in 15:
		var p:=Vector2(30,-.9*i+6)
		var tone:=Color("3e2622").lerp(skin,smoothstep(0,11,i))
		tone=tone.lightened(maxf(0,(i-9)*.024))
		var radius:=width-1.04*i
		_ellipse(c,p,radius*1.27,radius,tone)
		var shape:=PackedVector2Array([p+Vector2(-3,-radius),Vector2(81,-radius*1.08+p.y),
			Vector2(129,-radius*1.05+p.y),Vector2(251,-radius*2.9+p.y),
			Vector2(268,radius*4+p.y),Vector2(120,radius*1.6+p.y),Vector2(73,radius*1.24+p.y),
			p+Vector2(-3,radius)])
		c.draw_colored_polygon(shape,tone)
	for i in 3:
		var x:=80+i*4
		_curve(c,Vector2(x,-14),Vector2(x+2,-9),Vector2(x+8,-1),Vector2(x,13),Color("5c3a3062"),1.24)
	if thumb:
		_ellipse(c,Vector2(32,-3),26,17,Color("704336"))
		_ellipse(c,Vector2(33,-4),24,15,Color("c9997b"))
		_curve(c,Vector2(15,-11),Vector2(20,-18),Vector2(44,-18),Vector2(50,-11),Color("edc5a78f"),2)
		_curve(c,Vector2(14,-13),Vector2(9,-9),Vector2(9,2),Vector2(14,6),Color("f5d6b8ab"),3)
	c.draw_set_transform(Vector2.ZERO)


func _hand(pos:Vector2,left:bool,press:float) -> void:
	var dir:=PI+.42 if left else .62
	var c:=_live
	var side:=-1 if left else 1
	c.draw_set_transform(pos,dir)
	_ellipse(c,Vector2(228,12),136,87,Color("482e28"))
	_ellipse(c,Vector2(229,-6),135,86,Color("7d513c"))
	c.draw_set_transform(Vector2.ZERO)
	for i in 3:
		var where:=pos+Vector2(64+i*32,23+i*31).rotated(dir)
		_finger(where,dir+.14-i*.094,.89-i*.04,false)
	_finger(pos+Vector2(0,13-press*4).rotated(dir),dir+.14,1,false)
	_finger(pos+Vector2(7,-10+press*3).rotated(dir),dir-.21,1.02,true)
	var cuff:=Color("403832") if left else Color("242b2e")
	c.draw_set_transform(pos,dir)
	c.draw_rect(Rect2(212,-127,943,280),cuff)
	for i in 8:
		_line(c,Vector2(216+i*3,-126),Vector2(216+i*3,152),Color("9b897357") if i%2 else Color("14111089"),2)
	for i in range(-121,153,8):
		_line(c,Vector2(239,i),Vector2(969,i+side*17),Color("0d0f1022"),4)
	c.draw_set_transform(Vector2.ZERO)


func _marker(pos:Vector2) -> void:
	if _progress>=0:
		return
	var over:=pos.distance_to(_mouse)<60
	var pulse:=.5+.5*sin(4.35*_time)
	var r:=(23 if _sewn==0 else 16)+3*pulse+12*_hint
	_live.draw_circle(pos,r+3,Color(1,.82,.45,.18 if over else .078))
	_live.draw_arc(pos,r,0,TAU,54,Color("3e2b20a0"),3.4,true)
	_live.draw_arc(pos,r,0,TAU,54,LIGHT if over else GOLD,1.66,true)
	_live.draw_arc(pos,r+5,0,TAU,54,Color(1,.84,.58,pulse*.36+.13),1,true)


func _drawing_thread(active:Vector2,k:float) -> void:
	var threading:=_sewn==0
	var pulling:=smoothstep(.15,.8,k)
	var hand_from:=Vector2(145,51) if not threading else Vector2(165,-31)
	var short:=Vector2(16,5)
	var eye:=active+hand_from.lerp(short,pulling)
	var bob:=Vector2(sin(_time*2.1)*2,cos(_time*1.63)*2)
	if threading:
		_needle(EYE,EYE+Vector2(236,-51),1.75)
		var end:=EYE+Vector2(-76,42).lerp(Vector2(32,-17),smoothstep(.0,.61,k))+bob
		_thread(_live,Vector2(88,558),Vector2(264,671),Vector2(367,440),end,3.58)
		_hand(EYE+hand_from+bob,false,.42)
		_marker(EYE)
		return
	for j in range(2,_sewn):
		var start:=_route[j-1]
		var end:=_route[j]
		var normal:=(end-start).normalized()
		_thread(_live,start+normal*2,start.lerp(end,.3)+Vector2(0,1.7),start.lerp(end,.7),end-normal*2,3.95)
	var last:=_route[_sewn-1] if _sewn>1 else Vector2(109,547)
	if _sewn==1 and pulling>.95:
		last=active
	var moving:=eye+bob
	var sag:=Vector2(32,clampf(545-active.y,37,123))*(1-pulling)
	if _sewn>1:
		var destination:=moving.lerp(active,pulling)
		_thread(_live,last,last.lerp(destination,.24)+sag*.94,last.lerp(destination,.71)+sag,destination,3.4)
	else:
		_thread(_live,last,last+Vector2(151,7),moving+Vector2(-29,141),moving,2.79)
	var tip:=active+bob+Vector2(7,7)*(1-smoothstep(.0,.31,k))
	if pulling<.94:
		_needle(moving,tip,.84)
	_marker(active)
	_hand(moving+Vector2(-2,-5)+Vector2(128,44)*smoothstep(.65,1,k),false,sin(k*PI))


func _winding(active:Vector2,k:float) -> void:
	var c:=_live
	for j in mini(_sewn,15):
		var x:=-161+j*23
		_thread(c,_pt(x,-94),_pt(x+16,-56),_pt(x+6,36),_pt(x+21,94),4.3)
	var start:=Vector2(110,506)
	var sign_y:=1 if _sewn%2==0 else -1
	var pos:=active+Vector2(132,sign_y*87)*(1.0-smoothstep(0,.72,k))
	var dst:=pos+Vector2(sin(2.1*_time),cos(_time*1.4))*2.5
	_thread(c,start,Vector2(252,525),Vector2(401,628),dst+Vector2(15,4),2.8)
	_hand(dst+Vector2(4,0),false,sin(k*PI))
	_marker(active)


func _motion() -> void:
	var c:=_live
	if not _alone:
		_hand(Vector2(352,328)+Vector2(6*sin(_time*.6),3*cos(_time*1.5)),true,.35+.34*sin(_time))
	if _sewn<_route.size():
		var active:=_route[_sewn]
		var k:=maxf(_progress,0)
		if _alone:
			_winding(active,k)
		else:
			_drawing_thread(active,k)
	elif _alone:
		_winding(_route[-1],1)
	else:
		for j in range(2,_route.size()):
			var a:=_route[j-1]
			var b:=_route[j]
			_thread(c,a,a.lerp(b,.3)+Vector2(0,1.7),a.lerp(b,.7),b,3.95)
	# Soft matte to keep dialogue clear of the fingers.
	for edge in [0,1]:
		var at:=0 if edge==0 else 720
		var to:=185 if edge==0 else 514
		var a:=Color(.025,.043,.057,.90)
		var b:=Color(.025,.043,.057,0)
		c.draw_polygon(PackedVector2Array([Vector2(-1024,at),Vector2(2304,at),Vector2(2304,to),Vector2(-1024,to)]),PackedColorArray([a,a,b,b]))
	var sewing:=not _alone
	var action:="실을 감기" if _alone else "바늘을 넣고 실 당기기"
	if _sewn==0:
		action="실 끝 잡기" if _alone else "바늘귀에 실 꿰기"
	if _sewn==_route.size()-1:
		action="틈에 실 끝 끼우기" if _alone else "두 번 감아 매듭짓기"
	_text("배낭에 주머니 달기" if sewing else "실패에 실 감기",Vector2(58,73),28,LIGHT,false,true)
	_line(c,Vector2(58,92),Vector2(116,92),GOLD,1.5)
	_text("Esc    건너뛰기",Vector2(1146,66),18,LIGHT if SKIP.has_point(_mouse) else GOLD,true)
	var dialogue:=_words()
	if dialogue[0]!="":
		_text(dialogue[0],Vector2(640,584),17,GOLD,true)
	_text(dialogue[1],Vector2(640,623),25,LIGHT,true,true)
	if _sewn<_route.size():
		_text("원을 클릭하거나  E  누르기    ·    "+action,Vector2(640,678),17,GOLD,true)


func _text(value:String,at:Vector2,size:int,tint:Color,center:=false,book:=false) -> void:
	var font:=_serif if book else _sans
	if center:
		at.x-=roundf(font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5)
	_live.draw_string_outline(font,at+Vector2(0,2),value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color("0e1011a5"))
	_live.draw_string(font,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,tint)


func _words() -> Array:
	if _alone:
		if _sewn==0:return ["에밀","어디가 끝이야……."]
		if _sewn>12:return ["에밀","여기다 끼워 두랬지."]
		return ["",""]
	if _sewn==0:return ["안나","에밀, 바늘에 실 좀 꿰어 줄래?"]
	if _sewn<4:return ["에밀","이제 어디부터 꿰매?"]
	if _sewn<8:return ["안나","엄마가 잡아 줄게. 한 땀씩 천천히."]
	if _sewn<12:return ["안나","그렇지. 너무 세게 당기면 천이 울어."]
	if _sewn<17:return ["에밀","엄마, 여기 좀 삐뚤어졌는데."]
	if _sewn<21:return ["안나","잘됐네. 네 가방은 금방 알아보겠다."]
	if _sewn<25:return ["안나","다 했어? 남은 실은 실패에 감아 둬."]
	return ["안나","거기 틈에 끼워 두면 다음에 금방 찾아."]

