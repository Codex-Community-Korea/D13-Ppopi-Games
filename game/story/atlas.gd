extends Control

## Pencil map of Emil's routes. North is -Z. The director owns pause and input.
const LEAD := Color("#493d32")
const DUST := Color("#856b4b")
const OAK := Color("#8e7355")
const RUSSET := Color("#993b26")
const GREEN := Color("#546042")
const PAPER := Color("#dfc699")
const MILK := Color("#f6e8c4")
const BLUE := Color("#4c6970")
const TITLES := {"market":"시장 가는 길", "trail":"산길", "station":"제분소와 역", "square":"중앙광장", "flat":"우리 집"}

var here := ""
var date := 0
var pins: Dictionary = {}
var where := Vector2.ZERO
var yaw := 0.0
var seen_notice := false
var last_stop := 0
var travel_note := ""
var origin := Vector2.ZERO
var unit := 1.0
var rng := RandomNumberGenerator.new()
var ink := SystemFont.new()
var note := SystemFont.new()
var print_face := SystemFont.new()
var sheet: Transform2D
var fibers: ImageTexture
var close_tween: Tween

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ink.font_names = PackedStringArray(["Batang","바탕","Noto Serif CJK KR","AppleMyungjo","Malgun Gothic"])
	note.font_names = PackedStringArray(["Malgun Gothic","Apple SD Gothic Neo","Noto Sans KR"])
	print_face.font_names = note.font_names
	print_face.font_weight = 700
	rng.seed = 1723
	var img := Image.create(139,111,false,Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var v := rng.randf()-0.5
			img.set_pixel(x,y,Color(LEAD,absf(v)*0.22) if v<0 else Color(MILK,v*0.3))
	fibers = ImageTexture.create_from_image(img)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	resized.connect(queue_redraw)

func chart(place:String,day:int,points:Dictionary,pos:Vector3,facing:float,flags:Dictionary) -> void:
	here = place
	date = day
	pins.clear()
	for key in points:
		if points[key] is Vector3:
			pins[key] = Vector2(points[key].x,points[key].z)
	where = Vector2(pos.x,pos.z)
	yaw = facing
	if place == "route":
		_route_state(flags)
	seen_notice = day >= 9 and bool(flags.get("notice",false)) and bool(flags.get("returning",false))
	show()
	queue_redraw()
	if close_tween:
		close_tween.kill()
	modulate.a = 0.0
	close_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	close_tween.tween_property(self,"modulate:a",1.0,0.18)

func _draw() -> void:
	if here.is_empty():
		return
	rng.seed = 35296
	draw_rect(Rect2(Vector2.ZERO,size),Color("#080d13bb"))
	var k := minf(size.x/1280.0,size.y/720.0)
	sheet = Transform2D(0,Vector2(k,k),0,size*0.5-Vector2(0,18*k))
	draw_set_transform_matrix(sheet)
	_paper()
	if here=="route":
		_journey()
		_text(Vector2(490,342),"E     다음 장",note,17,MILK,1.0)
		return
	match here:
		"market": _market()
		"trail": _trail()
		"station": _station()
		"square": _square()
		"flat": _flat()
		_: _unknown()
	_header()
	_arrow(origin+where*unit,yaw)
	_text(Vector2(490,342),"Tab   /   Esc     접기",note,17,MILK,1.0)

func _text(pos: Vector2, words: String, font: Font, px: int, col: Color, align := 0.0, edge := false) -> void:
	var offset := font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*align
	var p := (pos-Vector2(offset,0)).round()
	if edge:
		draw_string_outline(font,p,words,HORIZONTAL_ALIGNMENT_LEFT,-1,px,5,Color("#e9d6b3e0"))
	draw_string(font,p,words,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func _line(a: Vector2,b: Vector2,c := LEAD,weight := 1.0,roughness := 0.78) -> void:
	var n := maxi(1,ceili(a.distance_to(b)/10.0))
	var path := PackedVector2Array([a])
	for i in range(1,n):
		path.append(a.lerp(b,float(i)/n)+Vector2(rng.randf_range(-roughness,roughness),rng.randf_range(-roughness,roughness)))
	path.append(b)
	draw_polyline(path,c,weight,true)

func _coords(numbers: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in range(0,numbers.size(),2):
		result.append(Vector2(numbers[i],numbers[i+1]))
	return result

func _pen(at:Vector2, points:Array, color := LEAD, weight := 1.0) -> void:
	var prev := at+Vector2(points[0],points[1])
	for i in range(2,points.size(),2):
		var next := at+Vector2(points[i],points[i+1])
		_line(prev,next,color,weight,0.42)
		prev = next

func _paper() -> void:
	var frame := Rect2(-495,-300,990,600)
	for i in range(14):
		draw_rect(Rect2(frame.position+Vector2(4,5+i),frame.size).grow(i*0.7),Color("#0f0a0617"))
	draw_polygon(_coords([-495,-300,495,-300,495,300,-495,300]),
		PackedColorArray([Color("#dfc292"),Color("#f0e4c6"),Color("#ceb285"),Color("#e6d4ae")]))
	for x in [-165,165]:
		draw_polygon(_coords([x-15,-300,x,-300,x,300,x-15,300]),
			PackedColorArray([Color(LEAD,0),Color(LEAD,0.11),Color(LEAD,0.11),Color(LEAD,0)]))
		draw_polygon(_coords([x,-300,x+22,-300,x+22,300,x,300]),
			PackedColorArray([Color(MILK,0.44),Color(MILK,0),Color(MILK,0),Color(MILK,0.44)]))
	for y in [-300,0,300]:
		for i in range(12):
			draw_line(Vector2(-495,y-i),Vector2(495,y-i),Color(DUST,0.008*(12-i)))
	draw_texture_rect(fibers,frame,true)
	for i in 300:
		var x := rng.randf_range(-488,486)
		var y := rng.randf_range(-291,292)
		_line(Vector2(x,y),Vector2(x+rng.randf_range(1,7),y+rng.randf_range(-2,2)),Color(LEAD,0.15),0.7)
	for i in 128:
		var x := rng.randf_range(-465,465)
		var side := -1 if i%2==0 else 1
		var y := side*299
		var offset := rng.randf_range(0.25,3)
		_line(Vector2(x,y),Vector2(x+7,y-side*offset),Color("#5339244f"),1)
	for n in [0.9,1.01,1.08]:
		draw_arc(Vector2(383,203),45*n,0.45,4.84,58,Color("#80532523"),2,true)
	for i in 22:
		draw_circle(Vector2(rng.randf_range(337,447),rng.randf_range(162,256)),rng.randf_range(0.8,2.7),Color("#7c543534"),true,-1,true)
	_pen(Vector2.ZERO,[-490,-295,-440,-297,492,-296,491,288,-491,294,-490,-295],Color(DUST,0.42),1.0)
	draw_colored_polygon(_coords([-495,247,-442,300,-439,240]),Color("#46301966"))
	draw_colored_polygon(_coords([-495,247,-442,300,-443,248]),MILK)
	_line(Vector2(-495,247),Vector2(-442,300),Color(LEAD,0.42),1.4)

func _header() -> void:
	_text(Vector2(-450,-235),"11월 %d일" % (16+date),note,17,DUST)
	_text(Vector2(-450,-187),TITLES.get(here,"지나온 길"),ink,32,LEAD)
	_pen(Vector2(-449,-172),[-3,3,46,1,125,2,189,-1],Color(LEAD,0.88),1.8)
	_pen(Vector2(-449,-172),[-1,4,83,3,143,0],Color(LEAD,0.51))
	var p := Vector2(414,-209)
	draw_arc(p,28,-2.1,3.64,52,Color(LEAD,0.52),1.2,true)
	_pen(p,[-37,-1,36,1],Color(LEAD,0.6))
	_pen(p,[0,-37,-8,15,0,7,7,15,0,-37],LEAD,1.8)
	draw_colored_polygon(PackedVector2Array([p-Vector2(0,37),p+Vector2(0,7),p+Vector2(7,15)]),RUSSET)
	_line(p+Vector2(0,5),p+Vector2(-1,39),LEAD)
	_text(p-Vector2(0,45),"북",ink,18,LEAD,0.5)
	_arrow(Vector2(-427,213),-0.56)
	_text(Vector2(-395,220),"지금 있는 곳",note,17,LEAD)
	_line(Vector2(-441,244),Vector2(-415,244),Color(DUST,0.4),11)
	_line(Vector2(-441,244),Vector2(-415,244),DUST)
	_text(Vector2(-395,250),"길",note,17,LEAD)

func _arrow(point: Vector2, facing: float) -> void:
	var f := Vector2(-sin(facing),-cos(facing))
	var side := f.orthogonal()
	draw_circle(point,13,Color(MILK,0.90),true,-1,true)
	draw_arc(point,14,0.14,TAU-0.04,46,RUSSET,1.8,true)
	var body := PackedVector2Array([point+18*f,point-9*f+8*side,point-5*f,point-9*f-8*side])
	draw_colored_polygon(body,Color("#a12e1a"))
	body.append(body[0])
	draw_polyline(body,Color("#682b1c"),1.45,true)

func _xy(x: float,z: float) -> Vector2:
	return origin+Vector2(x,z)*unit

func _lead(key: String, words: String, x: float,y: float, special := false) -> void:
	if not pins.has(key):
		return
	var pin: Vector2 = origin+pins[key]*unit
	var end := Vector2(x,y)
	var left := end.x < pin.x
	var along := -1 if left else 1
	var elbow := pin.lerp(end,0.42)
	elbow.y = end.y
	var col := RUSSET if special else LEAD
	_line(pin,elbow,Color(col,0.8),1.1)
	_line(elbow,end,Color(col,0.82),1.2)
	draw_circle(pin,5,MILK,true,-1,true)
	draw_circle(pin,3.5,col,true,-1,true)
	var tx := end+Vector2(10*along,7)
	_text(tx,words,ink,21,col,1 if left else 0,true)
	if special:
		var span := ink.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x
		_line(tx+Vector2(0,6),tx+Vector2(span*along,5),Color(RUSSET,0.6),1.2)

func _route(coords:Array,width:float, hue := DUST) -> void:
	var path := _coords(coords)
	for i in path.size():
		path[i] = origin+path[i]*unit
	draw_polyline(path,Color(hue,0.66),unit*width+2.4,true)
	draw_polyline(path,Color("#e5d2ae"),unit*width,true)
	for j in range(1,path.size()):
		var a := path[j-1]
		var b := path[j]
		var across := (b-a).normalized().orthogonal()
		for i in range(ceili(a.distance_to(b)/7.0)):
			var point := a.lerp(b,rng.randf())+across*rng.randf_range(-unit*width/2,unit*width/2)
			_line(point,point+(b-a).normalized()*rng.randf_range(1.3,5),Color(hue,0.35),1)

func _boundary(points:Array) -> void:
	var pts := _coords(points)
	for i in range(1,pts.size()):
		var a := origin+pts[i-1]*unit
		var b := origin+pts[i]*unit
		_line(a,b,Color(LEAD,0.84),2.1)
		_line(a+Vector2(2,2),b+Vector2(2,2),Color(OAK,0.64),1.1)

func _hedge(x:float,z:float,end_x:float,end_z:float) -> void:
	var p := _xy(x,z)
	var q := _xy(end_x,end_z)
	var d := (q-p).normalized().orthogonal()*3
	_line(p,q,LEAD,1.8)
	var count := maxi(1,roundi(p.distance_to(q)/6.8))
	for i in count+1:
		var center := p.lerp(q,i/float(count))
		_line(center-d,center+d,LEAD,1.4)

func _roof(x: float,z: float,width: float,depth: float, accent := false) -> void:
	var p := _xy(x,z)
	var r := Rect2(p,Vector2(width,depth)*unit)
	var q := r.end
	var b := Vector2(q.x,p.y)
	var d := Vector2(p.x,q.y)
	var color := RUSSET if accent else OAK
	draw_rect(Rect2(p+Vector2(3,4),r.size),Color(LEAD,0.28))
	draw_rect(r,Color(color,0.22))
	var right := width>depth
	var ridge_a := r.get_center()
	var ridge_b := ridge_a
	if right:
		ridge_a.x = p.x+r.size.y*0.25
		ridge_b.x = q.x-r.size.y*0.25
	else:
		ridge_a.y = p.y+r.size.x*0.25
		ridge_b.y = q.y-r.size.x*0.25
	draw_colored_polygon(PackedVector2Array([ridge_a,ridge_b,q,d if right else b]),Color(color,0.40))
	for i in floori((r.size.x if right else r.size.y)/4):
		var offset := 2+i*4
		if right:
			_line(Vector2(p.x+offset,q.y-1),Vector2(p.x+offset-1,ridge_a.y),Color(LEAD,0.45),0.8)
		else:
			_line(Vector2(q.x-1,p.y+offset),Vector2(ridge_a.x,p.y+offset-1),Color(LEAD,0.45),0.8)
	_line(p,b,LEAD,1.4)
	_line(b,q,LEAD,1.4)
	_line(q,d,LEAD,1.4)
	_line(d,p,LEAD,1.4)
	_line(p,ridge_a,LEAD,1)
	_line(b,ridge_b if right else ridge_a,LEAD,1)
	_line(d,ridge_a if right else ridge_b,LEAD,1)
	_line(q,ridge_b,LEAD,1)
	_line(ridge_a,ridge_b,LEAD,1.45)

func _pine(x: float,z: float,height:float) -> void:
	var p := _xy(x,z)
	var c := Color(GREEN,0.82)
	_line(p,p-Vector2(0,height),c,1.1)
	for i in range(6):
		var a := (i+1)*height/8
		var tip := p-Vector2(0,height-a)
		for side in [-1,1]:
			var foot := tip+Vector2(side*a*0.36,height*0.19)
			_line(tip,foot,c,1.1)
			_line(tip+Vector2(0,1),foot+Vector2(1,-1),Color(GREEN,0.48))

func _forest(x:float,z:float,width:float,depth:float,count:int,tree_h := 23.0) -> void:
	for i in count:
		_pine(x+rng.randf_range(0,width),z+rng.randf_range(0,depth),tree_h*rng.randf_range(0.67,1.04))

func _water(x:float,z:float,width:float,depth:float) -> void:
	var r := Rect2(_xy(x,z),Vector2(width,depth)*unit)
	draw_rect(r,Color(BLUE,0.25))
	for i in ceili(r.get_area()/320):
		var p := r.position+Vector2(rng.randf_range(4,r.size.x-17),rng.randf_range(4,r.size.y-3))
		_pen(p,[0,0,4,-1,8,0,14,-1],Color(BLUE,0.60),0.9)

func _market() -> void:
	unit = 7.66
	var west := pins.has("ration")
	origin = Vector2(49 if west else 0,-59)
	_forest(-16,28,10,13,30)
	_forest(6,28,11,13,29)
	_forest(-23,-16,5,8 if west else 33,15 if west else 23,19)
	_forest(19,-15,5,30,20,17)
	_route([0,41,0,33,1.7,23,0,20,0,6,0,-4,3,-14,3,-22],3.63)
	_route([-10,11,-6,9,6,5,14,4,14,-6,2,-14],2.66)
	if west:
		_west_ward()
	# Bakery, two residences, two storage bays and the school, north to south.
	_roof(-3.05,-27.87,12.1,5, date>=5)
	_roof(-13.17,-25,9.34,4)
	_roof(9.83,-25,9.34,4)
	_hedge(-12.8,-19.42,0.92,-19.42)
	_hedge(5.08,-19.42,18.6,-19.42)
	_roof(-16.03,-17.35,6.4,9.8)
	_hedge(-7,-11,-3,-11)
	_roof(3.25,-9.28,5.5,1.76)
	_roof(-11.90,-4.17,7.8,5.67)
	_roof(3.8,-6,7.25,7)
	_boundary([-15.6,0,-11.9,0])
	_hedge(-4.1,0,-1,0)
	_hedge(1,0,3.8,0)
	_roof(-15.3,7.78,5,8.45,true)
	_hedge(-13,17,-8.71,17)
	_roof(-15.5,18,7,7.2)
	_roof(11.8,8.4,6.8,9.2)
	_roof(13.2,17.7,6,8.6)
	_hedge(7,21,12.5,21)
	_hedge(7,21,7,22.5)
	_hedge(-6,41,6,41)
	_roof(-5.7,-7,3.1,1.58)
	draw_circle(_xy(6,16),8,BLUE,false,1.6,true)
	draw_circle(_xy(6,16),6,Color(BLUE,0.51),true,-1,true)
	_pen(_xy(-2.6,38.25),[-7,5,-11,1,-6,-7,3,-6,8,1,5,5,-7,5],LEAD,1.5)
	if pins.has("wood"):
		for i in 3:
			_ink_log(origin+pins.wood*unit+Vector2(i*4-4,-4))
	_lead("store","시장 선반",-216,-125)
	_lead("door","시장 문",-224,-60,true)
	if west:
		_lead("bread","빵집",-251,-21)
		_lead("ration","배급소",-277,28,true)
		_lead("can","빈 물통",-257,79)
		_lead("wood","장작 수레",-225,126)
		_lead("mountain","산길 입구",-278,163,date!=5)
	else:
		_lead("bread","빵집",-209,28)
		_lead("wood","장작 수레",-217,103)
		_lead("mountain","산길 입구",-216,161,date!=5)
	if date >= 5:
		_lead("school","학교",233,-213,true)
	_lead("alley","옆골목",251,-88)
	_lead("house","민가",249,16)
	_lead("well","우물",241,76)
	if date == 3:
		_lead("rock","바위",190,228,true)
	_pen(_xy(0,41),[-5,-7,0,1,6,-8],RUSSET,1.8)
	_text(Vector2(origin.x+16,275),"오두막 쪽",ink,19,RUSSET)
	_bread(Vector2(-389,-32 if west else 22))
	_bucket(Vector2(357,74))

func _ink_log(p:Vector2) -> void:
	_pen(p,[0,-7,2,3,2,10,0,10,-3,-6,0,-7],DUST,1.2)

func _bread(p:Vector2) -> void:
	_pen(p,[-32,9,-32,2,-26,-7,-17,-13,-8,-16,8,-16,20,-12,30,-4,33,5,31,10,12,13,-12,14,-32,9],LEAD,1.3)
	_pen(p,[-31,6,-12,9,14,8,31,5],OAK,1.2)
	for i in 3:
		var pt := p+Vector2(-14+14*i,-15)
		_pen(pt,[0,1,-3,7,-2,13,0,7,2,3],OAK)
	for i in 15:
		var pt := p+Vector2(i*4-26,10)
		_line(pt,pt+Vector2(3,-5),DUST,0.9)

func _bucket(p: Vector2) -> void:
	_pen(p,[-20,-13,-13,18,-6,20,11,19,17,-12,8,-9,-8,-9,-20,-13,-12,-17,12,-17,17,-12],LEAD,1.2)
	_pen(p,[-17,-5,-14,-24,-6,-32,5,-32,13,-23,15,-6],LEAD,1.3)
	_pen(p,[-17,0,0,3,15,1],DUST,2.1)
	_pen(p,[-15,11,0,14,13,12],LEAD,1.6)
	for i in 5:
		_pen(p,[-13+i*6,-7,-10+i*5,17],DUST,0.8)

func _trail() -> void:
	unit = 11.0
	origin = Vector2(-140,-85)
	_water(-7,-9.74,23.55,14.25)
	_route([0.5,29,0,22,0,8,0,4.67],4.65)
	_route([0.5,7.6,9,8,16,7.6,21,4.5,24,-2,27,-2.7,30,-6],2.54)
	_roof(-10.52,-17.6,8.5,4)
	_hedge(-5.5,4.9,-2.5,4.9)
	_hedge(2.62,4.9,16.56,4.9)
	_boundary([-7,4.56,16.56,4.56,16.56,-15])
	_boundary([-7,-9.74,16.56,-9.74])
	_forest(4,-14,12,4,18)
	_forest(16.75,-14,4.5,5.4,9)
	if pins.has("lookout"):
		_route([21,4.4,21,1.2,19.41,-3.4,19,-6.4],1.49)
		_hedge(16.81,-1.65,16.81,-9.84)
	_forest(-7,11,1.95,17,17)
	_forest(5.07,11,3.65,17,17)
	_forest(10,12,21,8,37)
	_forest(34.6,-13,2.1,16,13,32)
	_roof(25.8,-13.62,8.4,7.02,true)
	_pine(26.5,1.34,31)
	_pine(21.5,-2.5,37)
	for z in [-9.7,1.95]:
		for i in 5:
			_line(_xy(-2.1,z+0.55*i),_xy(2.1,z+0.55*i),LEAD,4)
		for sx in [-1.91,1.91]:
			_line(_xy(sx,z),_xy(sx,z+2.3),DUST,1.5)
	for i in 3:
		_line(_xy(-1.7+1.38*i,-2),_xy(-0.75+1.38*i,-4.25),RUSSET,1.5)
	_text(_xy(8,-2),"강",ink,21,BLUE,0.5)
	_lead("bridge","다리",-276,-29)
	_lead("poster","안내문",-285,96)
	_lead("lookout","강 건너편",4,-202)
	_lead("cabin","오두막",309,-137,true)
	_lead("cloth","처마 밑",282,-54)
	_lead("spawn","피란길",15,185)
	_pen(Vector2(277,71),[-44,34,-35,25,-21,2,-6,12,22,-25,42,3,49,-2,80,34],OAK,1.8)
	_pen(Vector2(277,71),[-9,15,-2,5,1,7,20,-18,16,1,36,29],OAK)
	_pen(Vector2(277,71),[-61,39,-12,35,6,39,18,35,76,39],GREEN)
	for i in 5:
		_pine(33+i*0.81,17.5,18+sin(i*2.4)*8)

func _station() -> void:
	unit = 7.6
	origin = Vector2(-8,-118)
	_boundary([-14.4,-14.67,-14.4,46.1,14.4,46.1,14.4,-14.67])
	_route([0,38,0,33],3.6)
	_route([-2.35,33,6,33],2.6)
	_route([6,33,6,-2.5],4.2)
	_route([-2.35,33,-2.35,-2.5],3.1)
	_route([-2.35,-2.5,6,-2.5],3)
	draw_rect(Rect2(_xy(-14.4,-14.6),Vector2(28.8,10.64)*unit),Color(DUST,0.26))
	_line(_xy(-14.4,-4),_xy(14.4,-4),LEAD,2.2)
	for i in 47:
		var x := i*0.62-14.3
		_line(_xy(x,-17.55),_xy(x,-15.6),OAK,2.7)
	for zz in [-17.2,-15.95]:
		_line(_xy(-15,zz),_xy(15,zz),LEAD,1.9)
	for xx in [-12.63,-3,5,12]:
		for zz in [-13.58,-6.34]:
			if xx==-3 and zz> -7: continue
			draw_circle(_xy(xx,zz),2.3,LEAD)
	_roof(-0.66,-10.24,3.31,1.4)
	_roof(-14.25,30.32,6.8,9.8,true)
	_water(-7.31,-.9,2.83,35.76)
	_pine(9.77,32.15,31)
	for n in 24:
		var p := _xy(1.45+.42*sin(n*.67),1.72+n*1.18)
		_pen(p,[-9,4,-8,-4,8,-4,8,4,-9,4],DUST,1.5)
		draw_circle(p,6,Color(GREEN,0.51))
	_forest(11.5,1,2,20,19)
	_forest(-13.55,0,2,6,9)
	_wheel(_xy(-5.9,31.57),10)
	_wheel(Vector2(-381,69),28)
	_lead("wheel","물레방아",-234,53)
	_lead("mill","제분소 앞",-214,174)
	_lead("pump","펌프",238,-54)
	_bucket(Vector2(355,39))
	_lead("platform","매표소",212,-148)
	_lead("train","대합실",234,-215,true)
	_lead("ball","공터",-234,-133)
	_lead("board","게시판",212,-102)
	_text(Vector2(182,141),"11월 23일   종착역행",ink,19,LEAD)
	_text(Vector2(182,171),"20:20 개찰     20:30 출발",note,17,RUSSET)
	_text(_xy(-2.5,15),"둑길",ink,17,GREEN,0.5,true)
	_text(_xy(6,22),"큰길",ink,17,GREEN,0.5,true)

func _wheel(p:Vector2,r:float) -> void:
	draw_arc(p,r,0.1,TAU,41,LEAD,1.6,true)
	draw_arc(p,r*0.77,0,TAU,41,LEAD,1.1,true)
	for n in 10:
		var v := Vector2.from_angle(n*TAU/10)
		_line(p,p+v*r,LEAD,1.15)
		_line(p+v*(r+3),p+v*(r*0.82),LEAD,3.7)
	draw_circle(p,3,LEAD,true,-1,true)
	_pen(p,[-25,r+3,-19,r+1,-1,r+4,16,r+1,29,r+3],BLUE,1.1)

func _square() -> void:
	unit = 8
	origin = Vector2(92,-67)
	_route([-5,39,-5,27,-6,17,-7,8,-7,-11,-19,-12,-33,-12,-33,-17],3.6)
	# Every block is outside the playable street. West opens into the home quarter.
	_boundary([-40.8,-6.2,-40.8,-18.2,15.3,-18.2,15.3,18.37,0.3,18.37,.3,40.3,-10.3,40.3,-10.3,18.37,-15.3,18.37,-15.3,-6.2,-40.8,-6.2])
	for i in 3:
		var x := -40.67+i*6.23
		_roof(x,-5.99,6.06,5.7)
		var z := 18.5+i*7.27
		_roof(-15.93,z,5.59,7.2)
		_roof(0.36,z,6.1,7.2)
		_roof(-21.76,-5.94+i*8.1,6.35,7.98)
	for i in 4:
		_roof(15.38,-18+i*9.0,6.64,8.9)
	_roof(-37.27,-24.15,8.58,5.86,true)
	_roof(-28.73,-24.15,6.19,5.86)
	_roof(-22.42,-24.15,7.22,5.86)
	_roof(-41.39,-24.15,4.01,5.86)
	_roof(-8.8,-25.1,17.6,6.7)
	_roof(0.5,18.6,8.4,6.5)
	_roof(9.14,18.6,6.1,6.5)
	draw_rect(Rect2(_xy(-7.11,-17.67),Vector2(14.21,5.32)*unit),Color(DUST,0.65))
	_boundary([-7.11,-17.67,-7.11,-12.35,7.11,-12.35,7.11,-17.67])
	for b in [-1,1,2]:
		var center: float = b*3.124 if b!=2 else 8.41
		var hw := 2.03 if b!=2 else 1.69
		for i in 14:
			if i in [5,10]:
				continue
			var z := -8.36+1.34*i+(1.854 if b==2 else 0.0)
			_line(_xy(center-hw,z),_xy(center+hw,z),DUST,3.0)
	_hedge(-2.8,19,-2.8,23.5)
	_hedge(-9.1,28.9,-9.1,32.6)
	_camera_sketch(Vector2(-391,-53))
	_lead("house","우리 집",-308,-141,true)
	_lead("studio","사진관",-259,-47)
	_lead("stage","연단",296,-206)
	_lead("street","중앙광장",268,60)
	_lead("spawn","큰길",224,211)
	_text(_xy(-24,-11),"집 앞 골목",ink,16,GREEN,0.5,true)
	if seen_notice:
		_lead("window3","제3창구",-239,23,true)
		_lead("chair","긴 의자",-179,93)

func _flat() -> void:
	unit = 34.9
	origin = Vector2(0,0)
	_boundary([-7.45,-6.85,7.45,-6.85,7.45,6.85,0.9,6.85])
	_boundary([-0.9,6.85,-7.45,6.85,-7.45,-6.85])
	for side in [-2.69,2.69]:
		_boundary([side,-6.85,side,-4.13])
	_hedge(-1.05,6.85,1.05,6.85)
	for f in [[0,-2,2.64,1.38],[-5,-4.57,2.46,0.94],[5,-4.58,2.6,1.1],[5,0.94,2.45,1.12],[-6.46,.01,1.506,2.451]]:
		var dim := Vector2(f[2],f[3])*unit
		var r := Rect2(_xy(f[0],f[1])-dim*0.5,dim)
		draw_rect(r,Color(OAK,0.4))
		draw_rect(r,LEAD,false,1.5)
	for x in [-4.8,0,4.8]:
		_line(_xy(x-1,-6.85),_xy(x+1,-6.85),BLUE,5)
	_lead("desk","책상",-314,-102)
	_lead("photo","사진기",325,-113)
	_lead("sewing","재봉틀",325,72)
	_camera_sketch(Vector2(379,-53))
	_lead("bed","침대",-305,48)
	_lead("letter","식탁",-71,28)
	_lead("exit","현관",310,182)

func _unknown() -> void:
	unit = 7
	origin = Vector2.ZERO
	for key in pins:
		if key != "spawn":
			draw_circle(origin+pins[key]*unit,3.0,DUST)

func _camera_sketch(p:Vector2) -> void:
	_pen(p,[-31,-13,-14,-15,-10,-22,9,-22,14,-15,31,-13,30,17,-31,17,-31,-13],LEAD,1.5)
	_pen(p,[-29,-13,-27,-19,-20,-19,-19,-15],LEAD)
	_pen(p,[31,-10,40,-4,47,13,43,20,31,14],OAK)
	for x in [-19,21]:
		for i in 5:
			_line(p+Vector2(x-9,i*4-4),p+Vector2(x-1,i*4-4),OAK)
	draw_arc(p,14,0.1,TAU,32,LEAD,1.35,true)
	draw_arc(p+Vector2(0,1),10,0,TAU,32,OAK,1.5,true)
	draw_arc(p,8,1.2,3.8,19,LEAD,1.3,true)
	draw_circle(p+Vector2(4,-3),2.0,MILK)

func _west_ward() -> void:
	_boundary([-15.47,0.26,-15.47,1.78,-32.11,1.78,-32.11,28.38,-9.03,28.38])
	var north:Vector2 = pins.get("west",Vector2(-13,4))
	var south:Vector2 = pins.get("southwest",Vector2(-10,26.65))
	var ration:Vector2 = pins.ration
	_route([-10,4,north.x,north.y,-16,4.13,-21,6,-24,8,ration.x,ration.y],2.05)
	_route([-3.3,25.94,south.x,south.y,-16,26.3,-19.62,23,-19.8,14,-19.85,6],1.73)
	draw_dashed_line(_xy(-10,4),_xy(0,4),DUST,1,4,true)
	draw_dashed_line(_xy(-3.3,25.94),_xy(0,26.7),DUST,1,4,true)
	_hedge(-26.25,16.82,-32.11,16.82)
	_hedge(-26.25,5.14,-32.11,5.14)
	_roof(-34.49,17.22,5.35,9.07)
	_roof(-27.44,-6.72,9.88,6.41)
	_roof(-27.22,30.72,8.44,5.17)
	_roof(-32,5.5,4.4,11,true)
	if pins.has("can"):
		var p:Vector2 = origin+pins.can*unit
		draw_rect(Rect2(p-Vector2(4,6),Vector2(8,12)),BLUE,false,1.2)
		_pen(p,[-3,-6,-3,-9,3,-9,3,-6],BLUE)
	_forest(-34,32,6,6,8,17)

func _route_state(flags:Dictionary) -> void:
	last_stop = 0
	if date>1 or pins.has("stove"):
		last_stop = 1
	if date>2 or (date==2 and pins.has("bread")):
		last_stop = 2
	if date>5 or (date==5 and (pins.has("clerk") or flags.get("ring",false))):
		last_stop = 3
	if date==7:
		last_stop = 5 if flags.get("ticket",false) else 4
	if date==8:
		last_stop = 6
	if date>=9:
		last_stop = 7
	travel_note = ""
	if date==6 and flags.get("map",false):
		travel_note = "학교 뒷문. 큰 나무에서 열한 걸음, 왼쪽으로 여섯."
	elif date==7 and flags.get("route",false):
		travel_note = "물레방아 지나서 왼쪽."
	elif date==8:
		match str(flags.get("wish","")):
			"photo": travel_note = "이번엔 내가 형을 찍어 줘야지."
			"sea": travel_note = "형한테 바다까지 몇 시간 걸리는지 물어봐야지."

func _journey() -> void:
	origin = Vector2.ZERO
	unit = 1.0
	_text(Vector2(-450,-235),"11월 %d일" % (16+date),note,17,DUST)
	_text(Vector2(-450,-187),"피란길" if date<6 else "집으로 가는 길",ink,32,LEAD)
	_pen(Vector2(-449,-172),[0,2,92,-1,177,1,209,0],LEAD,1.25)
	_pen(Vector2(-450,-170),[8,3,100,-1,167,1],DUST,1)
	# This spread traces the trip, not a second survey of the walkable areas.
	var river := _coords([-465,184,-405,134,-338,100,-232,111,-155,143,-120,117,-38,80,20,66,89,3,129,-42,180,-102,223,-136,231,-181,288,-218,318,-265])
	draw_polyline(river,Color(BLUE,0.48),26,true)
	draw_polyline(river,Color("#b7b9a1"),23,true)
	for j in range(1,river.size()):
		var a := river[j-1]
		var b := river[j]
		var d := (b-a).normalized()
		for i in 14:
			var p := a.lerp(b,rng.randf())+d.orthogonal()*rng.randf_range(-8,8)
			_line(p,p+d*rng.randf_range(3,13),Color(BLUE,0.54),0.9)
	_ridge(Vector2(-448,-102),1)
	_ridge(Vector2(-326,-94),0.62)
	_ridge(Vector2(-220,-176),0.90)
	_ridge(Vector2(252,-178),0.84)
	_ridge(Vector2(364,-169),0.68)
	_ridge(Vector2(-78,193),0.84)
	_forest(-447,-60,64,90,19)
	_forest(-370,-101,91,48,18,19)
	_forest(-255,-141,58,59,14,20)
	_forest(-250,69,120,35,25,18)
	_forest(-113,200,159,38,32,24)
	_forest(202,-82,96,57,23)
	_forest(340,-150,97,61,26,19)
	_forest(44,103,169,42,23,20)
	# Names stay in pencil. Personal details and dates only appear as the route is travelled.
	var stops := _coords([-405,134,-337,5,-207,-8,-77,-115,60,-155,41,-28,129,-42,335,82])
	var names := ["다리","오두막","시장","학교","제분소","역","상류 철교","고향"]
	var dates := ["11. 17","11. 17","11. 18","11. 21","11. 22","11. 23","11. 24","11. 25"]
	var paths := [
		[-405,134,-375,118,-368,80,-313,49,-337,5],
		[-337,5,-278,-12,-263,6,-236,3,-207,-8],
		[-207,-8,-157,-8,-135,-19,-123,-61,-141,-82,-127,-105,-77,-115],
		[-77,-115,-23,-120,-22,-170,-7,-198,9,-173,24,-155,60,-155],
		[60,-155,115,-155,98,-102,94,-62,76,-35,41,-28],
		[41,-28,83,-14,129,-42],
		[129,-42,171,-49,192,-11,258,61,287,91,335,82]
	]
	for i in paths.size():
		var path := _coords(paths[i])
		for j in range(1,path.size()):
			var a := path[j-1]
			var b := path[j]
			var drawn := last_stop > i
			if i >= 5 and date>=8:
				var across := (b-a).normalized().orthogonal()
				for side in [-1,1]:
					_line(a+across*3*side,b+across*3*side,RUSSET if drawn else OAK,1.6)
				var num := ceili(a.distance_to(b)/6.0)
				for k in num:
					var p := a.lerp(b,float(k)/num)
					_line(p-across*5,p+across*5,Color(LEAD,0.7),1.1)
			elif drawn:
				_line(a,b,Color(DUST,0.34),6)
				_line(a,b,RUSSET,2.4)
			else:
				draw_dashed_line(a,b,Color(LEAD,0.42),1.4,5,true)
	for i in stops.size():
		var p := stops[i]
		var reached := last_stop>=i
		var col := RUSSET if reached else DUST
		if reached:
			_mile(p,i)
		draw_circle(p,7,MILK,true,-1,true)
		draw_circle(p,5,col,reached,-1.0 if reached else 1.5,true)
		if last_stop==i:
			draw_arc(p,12,0.08,TAU,36,RUSSET,1.65,true)
		var offset := Vector2(0,32)
		if i==0: offset=Vector2(-26,45)
		if i==1: offset=Vector2(-34,33)
		if i==6: offset=Vector2(23,81)
		if i==7: offset=Vector2(6,33)
		_text(p+offset,names[i],ink,21,LEAD if reached else DUST,0.5,true)
		if reached:
			_text(p+offset+Vector2(0,21),dates[i],note,14,RUSSET,0.5,true)
	_line(Vector2(-432,237),Vector2(-384,237),RUSSET,2.6)
	_text(Vector2(-369,242),"지나온 길",note,16,LEAD)
	if last_stop<7:
		draw_dashed_line(Vector2(-268,237),Vector2(-220,237),DUST,1.3,5)
		_text(Vector2(-208,242),"남은 길",note,16,LEAD)
	if travel_note!="":
		_text(Vector2(415,237),travel_note,ink,20,LEAD,1,true)

func _ridge(p:Vector2,scale:float) -> void:
	var path := _coords([0,7,21,-24,38,-18,67,-61,89,-32,101,-38,143,3,118,1,88,7,50,3,11,7])
	for i in path.size():
		path[i]=p+path[i]*scale
	var field := PackedVector2Array([path[0],path[1],path[2],path[3],path[4],path[5],path[6]])
	draw_colored_polygon(field,Color(GREEN,0.088))
	draw_polyline(path,Color(GREEN,0.86),1.2,true)
	for i in 11:
		var x := 69+i*2.5
		var y := -58+i*3.9
		_line(p+Vector2(x,y)*scale,p+Vector2(x+7-i*1.3,-6)*scale,Color(GREEN,0.49),0.91)
	_line(path[3],p+Vector2(59,-16)*scale,GREEN,1.1)

func _mile(p:Vector2,i:int) -> void:
	match i:
		0:
			_pen(p,[-18,8,-10,-12,-12,-18,13,-15,18,4],LEAD,1.4)
			_pen(p,[-12,8,-10,16,8,16,11,9],LEAD,1.4)
			for yy in [-12,-8,11,15]:
				_line(p+Vector2(-11,yy),p+Vector2(9,yy),OAK,2.4)
		1:
			_house_icon(p-Vector2(0,14),0.85)
		2:
			_pen(p,[-28,-7,-28,-35,28,-35,28,-7,10,-7,10,-25,-10,-25,-10,-7,-28,-7],LEAD,1.4)
			_pen(p,[-34,-35,0,-56,34,-35,-34,-35],LEAD,1.4)
			for j in 8:
				_line(p+Vector2(-29+j*4,-36),p+Vector2(0,-55),DUST,0.85)
		3:
			_pen(p,[-40,-12,-40,-43,-13,-43,-13,-58,13,-58,13,-43,40,-43,40,-12,-40,-12],LEAD,1.3)
			for j in 7:
				for k in 2:
					var q := p+Vector2(-31+10*j,-34+11*k)
					draw_rect(Rect2(q,Vector2(4,5)),Color(OAK,0.78))
			_pen(p,[-14,-59,0,-75,14,-59,-14,-59],LEAD,1.2)
		4:
			_house_icon(p-Vector2(14,14),1.04)
			_wheel(p+Vector2(23,-31),19)
		5:
			_pen(p,[-37,-20,-37,-39,21,-39,21,-20,-37,-20],LEAD,1.6)
			for dx in [-28,-9,11]:
				draw_rect(Rect2(p+Vector2(dx,-35),Vector2(6,9)),Color(OAK,0.82))
				draw_circle(p+Vector2(dx+2,-16),4,LEAD,false,1.3,true)
			_pen(p,[21,-34,31,-34,31,-23,21,-23],LEAD,1.2)
		6:
			_pen(p,[-35,7,-26,-19,-14,-2,-4,-28,10,-12,21,-35,34,-12],LEAD,1.6)
			_pen(p,[-26,-19,21,-35],LEAD,1.4)
		7:
			_house_icon(p-Vector2(39,15),0.72)
			_house_icon(p+Vector2(31,-15),0.82)
			_pen(p,[-16,-15,-16,-69,0,-91,16,-69,16,-15,-16,-15],LEAD,1.6)
			draw_circle(p+Vector2(0,-52),10,LEAD,false,1.6,true)
			_pen(p,[-1,-61,0,-52,7,-48],LEAD,1.3)

func _house_icon(p:Vector2,scale:float) -> void:
	var path := _coords([-23,0,-23,-29,-30,-29,-2,-54,30,-29,23,-29,23,0,6,0,6,-20,-6,-20,-6,0,-23,0])
	for j in path.size():
		path[j]=p+path[j]*scale
	draw_polyline(path,LEAD,1.6,true)
	_line(path[1],path[5],LEAD,1.4)
	for j in 6:
		_line(p+Vector2(-26+j*4,-30)*scale,path[3],DUST,0.95)
