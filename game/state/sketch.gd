extends CanvasLayer

## The six marks of Emil's map. No score or failed stroke.
signal finished

const DAY06 := preload("res://core/day06.gd")
const SCALE := 18.45
const ORIGIN := Vector2(834,351)
const START := Vector2(476,48)
const PAPER := Vector2(716,624)
const SKIP := Rect2(35,618,295,82)
const INK := Color("433c36")
const GUIDE := Color("77552b91")
const RED := Color("893e31")
const CHALK := Color("e9cb9a")
const IVORY := Color("f6eee0")
const TITLES := ["학교", "뒷문", "큰 나무", "나무에서부터", "엄마의 팻말", "열일곱 걸음", "형에게"]
const THOUGHTS := [
	"형, 학교를 찾으면\n운동장 쪽으로 돌아와.",
	"뒤에 철문이 하나 있어.\n거긴 늘 열어 둔대.",
	"문을 지나면 왼쪽에\n커다란 나무가 보여.",
	"나무 옆에서 열한 걸음.\n거기서 왼쪽으로 돌아.",
	"여섯 걸음 더 가면\n엄마 이름이 적혀 있어.",
	"열여섯, 열일곱.\n내 걸음으로 열일곱 걸음.",
	"형은 나보다 보폭이 크니까\n좀 덜 가야 돼."
]

const STOCK := """
shader_type canvas_item;
render_mode unshaded;
uniform vec2 dims;
float h(vec2 p){
	vec3 r=fract(p.xyx*vec3(.1031,.103,.0973));
	r+=dot(r,r.yzx+33.33);
	return fract((r.x+r.y)*r.z);
}
float n(vec2 p){
	vec2 b=floor(p);vec2 a=fract(p);
	a=a*a*(3.-2.*a);
	return mix(mix(h(b),h(b+vec2(1,0)),a.x),mix(h(b+vec2(0,1)),h(b+1.),a.x),a.y);
}
void fragment(){
	vec2 p=(UV-.5)*dims+vec2(640.,360.);
	float texture_grain=h(floor(p*1.3))-.5;
	float light=exp(-length((p-vec2(776.,351.))/vec2(680.,540.)));
	vec2 grain=vec2(p.x*.003,p.y*.09+p.x*.021+n(p*.008)*1.09);
	float wood=.55+n(grain)*.24+.061*sin(36.*n(grain*.28))+.19*texture_grain;
	float joins=mod(p.y+p.x*.233,164.);
	wood*=1.-.66*exp(-joins/1.77);
	vec3 bg=mix(vec3(.024,.045,.061),vec3(.23,.167,.13)*wood,smoothstep(69.,570.,p.x));
	vec2 a=p-vec2(834.,360.);
	vec2 r=vec2(358.,312.);
	float deckle=(h(floor(p*.62))-.5)*2.1+n(p*.06)*1.9;
	float edge=max(abs(a.x)-r.x,abs(a.y)-r.y)+deckle;
	float ds=max(abs(a.x-8.)-r.x,abs(a.y-12.)-r.y);
	bg*=.56+.57*smoothstep(-8.,12.,ds);
	float fiber=n(p*.116)*.07+n(p*.021)*.03+n(p*.008)*.09;
	vec3 paper=vec3(.821,.768,.665)*(.88+fiber+.14*texture_grain);
	paper*=.92+.19*light-.11*exp(-abs(edge)/17.);
	float v=a.x+2.*n(p*.024);
	float u=a.y-38.+2.*n(p*.029);
	paper*=1.-.106*exp(-abs(v)/5.)+.071*exp(-abs(v-4.)/3.);
	paper*=1.-.09*exp(-abs(u)/7.)+.072*exp(-abs(u-4.)/2.);
	float d=length(a-vec2(276.,-216.))+n(p*.021)*2.;
	paper*=1.-.09*exp(-abs(d-102.)/2.6)*n(p*.035);
	COLOR=vec4(mix(paper,bg,smoothstep(-1.,.4,edge)),1.);
}
"""

var surface := Control.new()
var fixed := Control.new()
var moving := Control.new()
var sky := ColorRect.new()
var stock := ShaderMaterial.new()
var pencil := AudioStreamPlayer.new()
var book := SystemFont.new()
var sans := SystemFont.new()
var rng := RandomNumberGenerator.new()
var paths: Array[PackedVector2Array]=[]
var groups: Array[int]=[]
var trail: Array[PackedVector2Array]=[]
var pen := Vector2.ZERO
var mouse := Vector2.ZERO
var stroke := 0
var distance := 0.0
var arc := 0.0
var target := 0.0
var speed := 0.0
var wobble := 0.0
var automatic := false
var active := false
var held := false
var dragging := false
var age := 0.0
var interlude := 0.0
var ending := 0.0


func _ready() -> void:
	layer=12
	hide()
	set_process(false)
	set_process_input(false)
	book.font_names=PackedStringArray(["Batang","바탕","Noto Serif KR","Malgun Gothic"])
	sans.font_names=PackedStringArray(["Malgun Gothic","맑은 고딕","Noto Sans KR"])
	add_child(surface)
	surface.mouse_filter=Control.MOUSE_FILTER_IGNORE
	surface.add_child(sky)
	var shader:=Shader.new()
	shader.code=STOCK
	stock.shader=shader
	sky.material=stock
	for c in [sky,fixed,moving]:
		c.mouse_filter=Control.MOUSE_FILTER_IGNORE
		if c!=sky:
			surface.add_child(c)
			c.size=Vector2(1280,720)
	fixed.draw.connect(_backdrop)
	moving.draw.connect(_desk)
	add_child(pencil)
	pencil.stream=_graphite()
	pencil.volume_db=-68
	get_viewport().size_changed.connect(_resize)
	_resize()
	_plan()


func _resize() -> void:
	var dim:=get_viewport().get_visible_rect().size
	var k:=maxf(.001,minf(dim.x/1280.,dim.y/720.))
	surface.scale=Vector2.ONE*k
	surface.position=(dim-Vector2(1280,720)*k)*.5
	sky.size=dim/k
	sky.position=(Vector2(1280,720)-sky.size)*.5
	stock.set_shader_parameter("dims",sky.size)


func begin(auto_draw := false) -> void:
	automatic = auto_draw
	if active or stroke>0:
		return
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	active=true
	pencil.play()
	surface.modulate.a=0
	_prepare()
	set_process(true)
	set_process_input(true)
	show()
	fixed.queue_redraw()
	moving.queue_redraw()


func _finish() -> void:
	if not active:return
	active=false
	pencil.stop()
	set_process_input(false)
	set_process(false)
	hide()
	finished.emit()


func _input(event:InputEvent) -> void:
	if not active:return
	if event is InputEventKey and not event.echo:
		var key:int=event.keycode if event.keycode else event.physical_keycode
		if key==KEY_ESCAPE and event.pressed:
			get_viewport().set_input_as_handled()
			_finish()
		elif key in [KEY_SPACE,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_ENTER,KEY_KP_ENTER]:
			get_viewport().set_input_as_handled()
			held=event.pressed
			if event.pressed and stroke<paths.size():
				target=minf(arc,target+11)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		mouse=(event.position-surface.position)/surface.scale.x
		if event.pressed and SKIP.has_point(mouse):
			_finish()
			return
		dragging=event.pressed
		if dragging and stroke<paths.size():
			target=minf(arc,target+5)
	elif event is InputEventMouseMotion:
		mouse=(event.position-surface.position)/surface.scale.x
		if dragging and stroke<paths.size() and interlude<=0:
			var delta:Vector2=event.relative/surface.scale.x
			var march:=(_along(minf(distance+15,arc))-pen).normalized()
			# An uneven hand changes the line. It never erases the child's progress.
			var feel:=clampf(1.-mouse.distance_to(pen)/155.,0.,1.)
			wobble=lerpf(wobble,clampf(march.cross(mouse-pen)*.105,-2.7,2.7),.24)
			var contribution:=delta.length()*(.28+.39*feel)+maxf(0,delta.dot(march))*.59
			target=minf(arc,target+contribution)


func _process(dt:float) -> void:
	age+=dt
	interlude=maxf(0,interlude-dt)
	surface.modulate.a=minf(age/.34,1.-smoothstep(3.1,3.75,ending))
	speed=lerpf(speed,0.,minf(dt*11.,1.))
	if stroke>=paths.size():
		ending+=dt
		if ending>3.75:
			_finish()
			return
	elif interlude<=0:
		if automatic or held:
			target=minf(arc,target+dt*(380. if automatic else 54.))
			wobble=.54*sin(age*5.4)
		if target>distance:
			var old:=distance
			distance=move_toward(distance,target,dt*(390. if automatic else 84.))
			speed=maxf(speed,(distance-old)/maxf(dt,.001))
			var path:=trail[stroke]
			var ink:=old
			while ink<distance:
				ink=minf(distance,ink+3.9)
				var a:=_along(ink)
				var normal:=(_along(minf(ink+1.,arc))-a).normalized().orthogonal()
				var jitter:=sin(ink*.183+stroke)*.45+cos(ink*.77)*.27
				pen=a+normal*(jitter+wobble)
				if pen.distance_to(path[-1])>1.54 or ink>=arc:
					path.append(pen)
			trail[stroke]=path
			if distance>=arc:
				var group:=groups[stroke]
				stroke+=1
				fixed.queue_redraw()
				if stroke<paths.size():
					interlude=(.48 if automatic else .65) if group!=groups[stroke] else (.09 if automatic else .18)
					_prepare()
	pencil.volume_db=lerpf(pencil.volume_db,-15.0 if speed>9 else -63.0,minf(1,dt*18))
	moving.queue_redraw()


func _prepare() -> void:
	distance=0
	target=0
	arc=0
	wobble=0
	var path:=paths[stroke]
	pen=path[0]
	trail.append(PackedVector2Array([pen]))
	for i in range(1,path.size()):
		arc+=path[i].distance_to(path[i-1])


func _along(amount: float) -> Vector2:
	var path:=paths[stroke]
	for i in range(1,path.size()):
		var size:=path[i].distance_to(path[i-1])
		if size>0 and amount<=size:return path[i-1].lerp(path[i],amount/size)
		amount-=size
	return path[-1]


func _path(group:int,coords:Array) -> void:
	var points:=PackedVector2Array()
	for k in range(0,coords.size(),2):
		points.append(Vector2(coords[k],coords[k+1]))
	paths.append(points)
	groups.append(group)


func _plan() -> void:
	# Coordinates use the same dimensions as the graveyard. North is up the path.
	# The school silhouette occupies its own footprint below the back gate.
	_path(0,[618,531,659,489,702,499,742,531,618,531,632,533,633,596,731,594,731,532])
	_path(0,[670,593,670,556,695,556,695,593])
	_path(1,[698,593,777,563,834,503,834,462])
	_path(1,[788,468,788,426,804,425,803,468,787,468])
	_path(1,[863,468,862,425,878,425,878,468,863,468])
	_path(2,[774,419,781,400,779,373,757,345,750,319,760,338,785,359,781,330,789,308])
	_path(2,[788,310,789,351,799,331,805,313,805,338,795,370,793,399,804,419])
	_path(2,[833,461,831,432,816,419])
	_path(3,[816,419,817,373,814,337,816,277,776,278,739,277])
	_path(4,[736,264,736,249,726,249,726,242,751,242,751,249,742,249,742,264,736,264])
	_path(4,[753,263,742,269,726,265,720,254,723,238,739,231,754,239,757,252,753,263])
	_path(5,[1083,293,1100,275,1099,334,1084,336,1115,334])
	_path(5,[1128,278,1163,276,1149,301,1141,335])
	_path(5,[747,271,739,277,748,283])


func _graphite() -> AudioStreamWAV:
	var snd:=AudioStreamWAV.new()
	snd.mix_rate=22050
	snd.format=AudioStreamWAV.FORMAT_16_BITS
	snd.loop_mode=AudioStreamWAV.LOOP_FORWARD
	snd.loop_end=33075
	var data:=PackedByteArray()
	data.resize(2*snd.loop_end)
	rng.seed=221144
	var high:=0.0
	var low:=0.0
	for j in snd.loop_end:
		var n:=rng.randf_range(-1,1)
		var t:=float(j)/22050
		low=lerpf(low,n,.23)
		high=lerpf(high,n,.89)
		var level:float=.46+.17*sin(TAU*t*5.33)+.14*sin(TAU*t*12)+.08*sin(TAU*t*42.66)
		var sample:float=(.64*(high-low)+.17*low)*level
		data.encode_s16(2*j,roundi(sample*32766))
	snd.data=data
	return snd


func _segment(c:Control,a:Vector2,b:Vector2,tint:Color,width:=1.) -> void:
	c.draw_line(a,b,tint,width,true)


func _sketch(at:Vector2,p:Array,opacity:=.75,w:=1.18,tint:=INK) -> void:
	var strokes:=PackedVector2Array()
	var previous:=at+Vector2(p[0],p[1])
	strokes.append(previous)
	for i in range(2,p.size(),2):
		var end:=at+Vector2(p[i],p[i+1])
		var count:=maxi(1,ceili(previous.distance_to(end)/5))
		for j in range(1,count+1):
			strokes.append(previous.lerp(end,float(j)/count)+Vector2(rng.randf_range(-.73,.73),rng.randf_range(-.64,.64)))
		previous=end
	fixed.draw_polyline(strokes,Color(tint,opacity),w,true)


func _point(x:float,z:float) -> Vector2:
	return ORIGIN+Vector2(x,z)*SCALE


func _backdrop() -> void:
	var c:=fixed
	rng.seed=114401
	# Folded corner and compressed grain along the edge of the sheet.
	var fold:=PackedVector2Array([Vector2(1118,671),Vector2(1190,606),Vector2(1190,671)])
	c.draw_colored_polygon(fold,Color("211b17"))
	var corner:=PackedVector2Array([Vector2(1119,670),Vector2(1117,601),Vector2(1190,606)])
	c.draw_polygon(corner,PackedColorArray([Color("86775e"),Color("eadcba"),Color("d8c9aa")]))
	_segment(c,Vector2(1116,670),Vector2(1114,602),Color("493b3581"),1.81)
	for i in 2100:
		var p:=START+Vector2(rng.randf_range(9,635),rng.randf_range(9,610))
		_segment(c,p,p+Vector2(rng.randf_range(.2,8),rng.randf_range(-1,1)),Color("76564012"),.75)
	for i in 350:
		var a:=_point(rng.randf_range(-12.2,12.2),rng.randf_range(-13.,13.))
		_segment(c,a,a+Vector2(1.85,.38),Color("391d1535"),.8)
	# The long perimeter, open wrought-iron gate, and twin paths.
	_sketch(_point(-12.5,-13.7),[0,0,465,1,461,514,-1,513,0,0],.39)
	_sketch(_point(-12.5,-13.7),[-3,-4,468,-1,465,512,-5,515,-5,-2],.31)
	for side in [-1,1]:
		var sd:=float(side)
		var p:=_point(sd*2,6)
		_sketch(p,[0,5,sd*197,6,sd*195,-4,0,-4,0,5],.72)
		for i in 30:
			var k:=sd*(4+6*i)
			_sketch(p,[k,-3,k+sd*3,5],.39,.88)
		_sketch(p,[0,0,0,-36],.43)
	for j in range(-10,12):
		var a:=_point(j,-13.2)
		_sketch(a,[-4,3,-2,-4,-2,2,3,-2],.44,.81)
	for i in 4:
		for j in range(-5,6):
			if (j==0 and i>1) or (j==-2 and i==1):continue
			var place:=_point(-.95+2.04*j+rng.randf_range(-.1,.14),-8.41+3.71*i+rng.randf_range(-.13,.13))
			_grave(place,.29 if place.distance_to(Vector2(788,367))<79 else 1.)
	for x in [-10.83,11.6]:
		for j in 18:
			_scrub(_point(x+rng.randf_range(-.36,.36),j*1.27-12.8),.36)
	_grass(_point(8.5,-2.92),.39,.28)
	# A light pencil construction line is left under the new drawing.
	_sketch(Vector2.ZERO,[632,595,632,531,683,488,734,531,733,595,632,595],.21,.8)
	_sketch(Vector2.ZERO,[809,407,807,270,738,270,738,284,824,284,823,407],.3,.84)
	var reached:=groups[stroke] if stroke<groups.size() else 6
	for i in stroke:
		_draw_path(c,trail[i],i)
	if reached>0:
		for i in range(5):
			var x:=640+i*18
			if i==2:continue
			_sketch(Vector2(x,543),[0,0,9,-1,10,12,0,12,0,0,5,0,6,11],.77)
			_sketch(Vector2(x,574),[0,0,10,0,10,10,0,10,0,0,4,0,5,9],.76)
		for i in 13:
			_sketch(Vector2(663+3*i,493+i*.32),[0,1,26,33],.55,.83)
		_sketch(Vector2(689,502),[0,0,0,-16,9,-18,9,2],.76)
		_write("학교",Vector2(527,541),1.06)
		_sketch(Vector2(591,566),[0,0,26,4,18,-1,26,4,18,9])
	if reached>1:
		for x in [790,866]:
			for i in 4:_sketch(Vector2(x+3*i,429),[0,-2,3,37],.58)
		_write("뒷문",Vector2(878,487),.81)
		_sketch(Vector2(874,506),[0,0,-26,-16,-16,-16,-26,-16,-17,-8])
	if reached>2:
		_grass(Vector2(786,417),1.,.9)
		_write("큰나무",Vector2(609,405),.76)
		_sketch(Vector2(690,426),[0,0,73,-25,63,-28,73,-25,65,-16])
	if reached>3:
		_tracks(DAY06.STRIDES)
	if reached>4:
		_write("엄마",Vector2(519,227),.92,RED)
		_sketch(Vector2(582,245),[0,0,136,4,127,-2,136,4,126,9],.93,2,RED)
	if reached>=5:
		_label(c,"11",Vector2(829,347),19,RED)
		_label(c,"6",Vector2(770,302),19,RED)
	if reached>5:
		_write("걸음",Vector2(1089,348),.87,RED)
		_sketch(Vector2(1084,385),[0,0,63,-3,1,2],.68,1.7,RED)
		_write("형에게",Vector2(496,84),1.02)
		_sketch(Vector2(497,124),[0,0,81,-2,82,-5],.61,1.3)
	_label(c,"11. 22.",Vector2(1000,644),20,Color("4d392fbc"),true)


func footprint(index:int) -> Vector2:
	var pos := DAY06.on_path(index+1)
	pos += (Vector3.RIGHT if index<DAY06.TURN else Vector3.FORWARD)*(.16 if index%2 else -.16)
	return _point(pos.x,pos.z)


func _tracks(count:int) -> void:
	for i in count:
		var p:=footprint(i)
		_sketch(p,[0,4,-1,-2,1,-5,2,-1,1,4],.61,1.)


func _grave(pos:Vector2,opacity:float) -> void:
	var alpha:=rng.randf_range(.37,.67)*opacity
	_sketch(pos,[-9,2,-10,-17,-6,-27,5,-29,10,-19,9,1,-9,2],alpha*.5,.94)
	for i in 5:
		_sketch(pos,[-7,-3-i*3,-3,-10-i*3],alpha*.71,.97)
	_sketch(pos,[0,0,.34,-17],alpha,1.73)
	_sketch(pos,[-7,-15,7,-14,6,-9,-7,-10,-7,-15],alpha,1.23)
	_sketch(pos,[-7,0,7,0],alpha*.84)


func _scrub(p:Vector2,alpha:float) -> void:
	_sketch(p,[-8,1,-1,1,-4,-4,-1,-2,0,-7,2,-1,4,-4,3,1,8,2],alpha,.9)


func _grass(pos:Vector2,k:float,a:float) -> void:
	fixed.draw_set_transform(pos,0,Vector2(k,k))
	_sketch(Vector2.ZERO,[-15,6,-8,2,-4,-32,-13,-48,-39,-59,-46,-74,-42,-61,-55,-65],a)
	_sketch(Vector2.ZERO,[2,-17,4,-49,11,-81,17,-102,14,-121,16,-105,22,-117],a)
	_sketch(Vector2.ZERO,[7,-21,9,-35,14,-48,20,-56,22,-63,20,-56,15,-55],a)
	_sketch(Vector2.ZERO,[-5,-12,-6,-47,-22,-84,-22,-94,-20,-83,-31,-90],a)
	_sketch(Vector2.ZERO,[0,-89,12,-126,16,-131,12,-127,13,-139],a*.9)
	for i in 17:
		var p:=Vector2(-5+i*.5,-3)
		_sketch(p,[0,0,rng.randf_range(-3,2),rng.randf_range(-9,-39)],a*.52,.85)
	for j in 8:
		_scrub(Vector2(rng.randf_range(-36,32),6+rng.randf_range(-4,5)),a*.75)
	fixed.draw_set_transform(Vector2.ZERO)


func _write(words:String,origin:Vector2,k:float,tint:=INK) -> void:
	# Irregular Hangul drawn with pencil strokes, including the small corrections.
	var letters:={
		"학":[[2,4,14,2],[1,8,16,7],[8,10,3,13,4,18,11,19,14,13,11,10,7,10],[21,0,21,20],[22,8,27,8],[5,23,22,21,21,31]],
		"교":[[3,5,25,4,24,21],[8,14,8,26],[17,12,16,25],[1,27,29,25]],
		"뒷":[[14,2,2,3,2,10,14,9],[0,14,16,12],[9,14,8,22],[21,0,21,22],[14,20,10,27,5,31],[13,24,24,30]],
		"문":[[4,3,5,13,23,12,23,2,5,3],[1,17,27,16],[15,17,15,24],[6,21,6,29,24,28]],
		"큰":[[4,3,22,2,19,15],[5,9,20,8],[1,18,26,17],[6,21,5,29,24,28]],
		"나":[[3,5,3,23,16,20],[20,1,19,31],[19,13,26,12]],
		"무":[[5,3,5,15,23,13,22,2,4,3],[1,20,27,19],[14,20,14,31]],
		"엄":[[7,5,2,7,2,13,5,17,12,15,13,8,10,5,6,5],[15,10,22,9],[22,0,22,17],[6,21,6,30,21,29,21,20,6,21]],
		"마":[[2,6,2,23,14,22,14,6,3,6],[21,0,20,31],[20,12,27,11]],
		"걸":[[2,3,14,2,10,9,3,13],[15,9,22,8],[22,0,22,15],[6,18,23,17,22,22,6,24,6,30,24,29]],
		"음":[[14,1,6,4,5,9,10,13,18,12,22,8,20,3,14,2],[2,17,26,15],[6,21,6,29,22,29,22,20,7,20]],
		"형":[[5,3,13,2],[1,7,15,6],[8,9,3,12,5,17,12,16,13,11,9,9],[17,7,22,7],[16,13,22,13],[22,0,22,18],[14,20,7,22,6,26,11,30,20,29,22,24,18,21,14,21]],
		"에":[[7,7,2,11,2,19,6,23,10,20,11,11,8,7,5,8],[13,15,17,15],[17,2,17,28],[23,1,23,31]],
		"게":[[2,6,10,5,8,16,1,22],[12,14,17,13],[17,3,17,28],[22,0,22,31]]}
	for i in words.length():
		fixed.draw_set_transform(origin+Vector2(i*31*k,sin(2.41*i)*1.2-i),rng.randf_range(-.083,.054),Vector2(k,k))
		for shape in letters[words[i]]:
			_sketch(Vector2.ZERO,shape,.92,2.13,tint)
			_sketch(Vector2(-.63,.22),shape,.42,.91,tint)
	fixed.draw_set_transform(Vector2.ZERO)


func _draw_path(c:Control,points:PackedVector2Array,num:int) -> void:
	if points.size()<2:return
	var pigment:=RED if groups[num] in [3,5] or num==10 else INK
	c.draw_polyline(points,Color(pigment,.29),4.5,true)
	c.draw_polyline(points,Color(pigment,.92),2.15,true)
	for i in range(1,points.size(),2):
		var v:=Vector2(sin(i)*1.68,cos(i*.88)*1.49)
		_segment(c,points[i-1]+v,points[i]+v,Color(pigment,.32),.85)


func _label(c:Control,words:String,at:Vector2,px:int,tint:Color,literary:=false) -> void:
	var font:=book if literary else sans
	c.draw_string(font,at,words,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)


func _desk() -> void:
	var c:=moving
	var phase:=groups[stroke] if stroke<groups.size() else 6
	_label(c,"1 9 4 4     /     1 1     /     2 2",Vector2(57,91),15,CHALK)
	_segment(c,Vector2(58,111),Vector2(120,111),CHALK,1.4)
	_label(c,"형에게 보낼 약도",Vector2(53,181),38,IVORY,true)
	_label(c,TITLES[phase],Vector2(58,274),19,CHALK)
	for i in THOUGHTS[phase].split("\n").size():
		_label(c,THOUGHTS[phase].split("\n")[i],Vector2(56,326+38*i),23,IVORY,true)
	if stroke<paths.size():
		if not automatic:
			_label(c,"희미한 선을 따라 연필 끌기",Vector2(58,521),19,IVORY)
			_label(c,"방향키 또는 Space를 누르면",Vector2(58,560),17,CHALK)
			_label(c,"연필이 선을 따라 움직입니다.",Vector2(58,589),17,CHALK)
		_label(c,"Esc     건너뛰기",Vector2(58,667),17,IVORY if SKIP.has_point(mouse) else Color("baa98e"))
		var guide:=paths[stroke]
		for i in range(1,guide.size()):
			c.draw_dashed_line(guide[i-1],guide[i],GUIDE,1.8,5.0)
		_draw_path(c,trail[stroke],stroke)
		var cursor:=_along(minf(arc,distance+fmod(age*24,15)+7))
		c.draw_circle(cursor,3.1,Color("9a572e"),true,-1,true)
		if speed<.1:
			c.draw_arc(pen,10.0+2*sin(age*3.1),0,TAU,40,Color("7e442fa1"),1.44,true)
		_draw_pencil(pen+Vector2(17,-21)*interlude)


func _draw_pencil(at:Vector2) -> void:
	var c:=moving
	c.draw_set_transform(at,.72+sin(age*6)*.018)
	for i in 5:
		_segment(c,Vector2(19,6),Vector2(152,31),Color("49382b22"),(30-i*5))
	var body:=PackedVector2Array([Vector2(0,0),Vector2(34,-10),Vector2(151,-10),Vector2(151,10),Vector2(34,10)])
	c.draw_colored_polygon(body,Color("bd8e59"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(0,0),Vector2(9,-2.7),Vector2(7,2.2)]),Color("211e1b"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(23,-7),Vector2(35,-1),Vector2(31,9),Vector2(9,1)]),Color("916445"))
	var ink:=Color("87392b") if groups[stroke] in [3,5] or stroke==10 else Color("345251")
	c.draw_rect(Rect2(34,-10,119,20),ink)
	c.draw_rect(Rect2(37,4,116,6),ink.darkened(.45))
	c.draw_rect(Rect2(34,-10,119,4),ink.lightened(.35))
	for i in 3:
		_segment(c,Vector2(129+3*i,-9),Vector2(129+3*i,7),Color("d6b888"),1.5)
	_label(c,"2 B",Vector2(96,3),10,Color("e5bc7f"))
	c.draw_set_transform(Vector2.ZERO)
