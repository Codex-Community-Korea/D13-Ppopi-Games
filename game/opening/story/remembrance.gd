extends Control

## Keepsakes painted entirely in canvas space. The director manages their lifetime.
const COAL := Color("#26221d")
const FIBER := Color("#ead7b1")
const CHALK := Color("#fff3cf")
const VERMILION := Color("#9d392d")
var item := ""
var serif := SystemFont.new()
var sans := SystemFont.new()
var serial := SystemFont.new()
var grain: ImageTexture
var random := RandomNumberGenerator.new()
var base: Transform2D
var reveal: Tween
var motion: ColorRect

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	serif.font_names = PackedStringArray(["Batang", "바탕", "Noto Serif CJK KR", "AppleMyungjo", "Malgun Gothic"])
	sans.font_names = PackedStringArray(["Malgun Gothic", "Apple SD Gothic Neo", "Noto Sans CJK KR"])
	sans.font_weight = 700
	serial.font_names = PackedStringArray(["Courier New", "Courier", "Consolas"])
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var pic := Image.create(173,137,false,Image.FORMAT_RGBA8)
	random.seed = 1173
	for y in pic.get_height():
		for x in pic.get_width():
			var g := random.randf()
			pic.set_pixel(x,y, Color(1,0.98,0.92,(g-0.5)*0.47) if g > 0.5 else Color(0.08,0.04,0.01,(0.5-g)*0.46))
	grain = ImageTexture.create_from_image(pic)
	resized.connect(queue_redraw)
	resized.connect(_adjust_exposure)

func show_item(kind: String) -> void:
	item = kind
	if kind=="photo" and not is_instance_valid(motion):
		_setup_exposure()
	if is_instance_valid(motion):
		motion.visible = kind=="photo"
	_adjust_exposure()
	show()
	queue_redraw()
	if reveal:
		reveal.kill()
	modulate.a = 0.0
	reveal = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	reveal.tween_property(self,"modulate:a",1.0,0.22)

func _draw() -> void:
	if not item in ["photo","letter","ring","scarf","ticket","bread","notice_bridge"]:
		return
	random.seed = 130014
	var k := minf(size.x/1280.0,size.y/720.0)
	var cy := (size.y-184*k)*0.5
	_tone(Rect2(0,0,size.x,size.y),Color("#070b10a6"),Color("#050a0e78"))
	base = Transform2D(0,Vector2(k,k),0,Vector2(size.x*0.5,cy))
	match item:
		"photo": _photo()
		"bread": _bread()
		"notice_bridge": _notice_bridge()
		"letter": _letter()
		"ring": _ring()
		"scarf": _scarf()
		"ticket": _ticket()

func _frame(x := 0.0, y := 0.0, angle := 0.0, zoom := 1.0) -> Transform2D:
	return base * Transform2D(angle,Vector2(zoom,zoom),0,Vector2(x,y))

func _tone(r: Rect2, a: Color, b: Color, vertical := true) -> void:
	draw_polygon(PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]),
		PackedColorArray([a,a if vertical else b,b,b if vertical else a]))

func _v(path: Array) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(0,path.size(),2):
		pts.append(Vector2(path[i],path[i+1]))
	return pts

func _shade(v: float, a := 1.0) -> Color:
	return Color(v/255.0,v/262.0,v/275.0,a)

func _fill(path: Array,c: Color) -> void:
	draw_colored_polygon(_v(path),c)

func _ink(path: Array,c: Color,weight := 1.0) -> void:
	draw_polyline(_v(path),c,weight,true)

func _curve(path: Array,c: Color,weight := 1.0) -> void:
	var points := _v(path)
	var out := PackedVector2Array([points[0]])
	for i in range(1,points.size(),3):
		for j in range(1,13):
			out.append(points[i-1].bezier_interpolate(points[i],points[i+1],points[i+2],float(j)/12.0))
	draw_polyline(out,c,weight,true)

func _oval(x: float, y: float, rx: float, ry: float, c: Color) -> void:
	var ring := PackedVector2Array()
	for i in 40:
		var t := i*TAU/40.0
		ring.append(Vector2(x+cos(t)*rx,y+sin(t)*ry))
	draw_colored_polygon(ring,c)

func _print(font: Font, words: String, x: float, y: float, px: int, ink: Color, center := false) -> void:
	if center:
		x -= font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*0.5
	draw_string(font,Vector2(x,y),words,HORIZONTAL_ALIGNMENT_LEFT,-1,px,ink)

func _weather(r: Rect2, rough := 0.4) -> void:
	draw_texture_rect(grain,r,true,Color(1,1,1,rough))
	for i in 70:
		var x := random.randf_range(r.position.x+5,r.end.x-5)
		var y := random.randf_range(r.position.y+4,r.end.y-4)
		var c := Color(CHALK,rough*0.61) if i%2 == 0 else Color(COAL,rough*0.25)
		draw_line(Vector2(x,y),Vector2(x+random.randf_range(-3,3),y+random.randf_range(-1,2)),c,1,true)

func _sheet(width: float,height: float,tint: Color) -> void:
	var r := Rect2(-width/2,-height/2,width,height)
	for i in 12:
		draw_rect(Rect2(r.position+Vector2(1,3+i),r.size).grow(i*0.68),Color(0.015,0.008,0,0.062))
	_tone(r,tint.lightened(0.08),tint.darkened(0.10))
	draw_rect(r.grow(-0.5),Color(CHALK,0.6),false)
	for side in [-1,1]:
		for i in 32:
			var x := random.randf_range(-width/2,width/2-7)
			var y: float = height*0.5*side
			draw_line(Vector2(x,y),Vector2(x+random.randf_range(1,6),y-random.randf_range(0.0,1.5)*side),Color(COAL,0.30),1.1,true)

func _photo() -> void:
	base = _frame(0,-3,-0.049)
	draw_set_transform_matrix(base)
	_sheet(630,418,Color("#ecdfc3"))
	var field := Rect2(-296,-191,592,373)
	draw_texture_rect(preload("res://continuity/family.png"),field,false)
	# Imperfect edges, emulsion, and the white margins of a small silver print.
	for side in [-1,1]:
		var r := Rect2(-296 if side==-1 else 229,-191,67,373)
		var dark := _shade(13,0.56)
		var clear := _shade(13,0)
		_tone(r,dark if side==-1 else clear,clear if side==-1 else dark,false)
	_tone(Rect2(-296,-191,592,49),_shade(17,0.44),_shade(17,0))
	_tone(Rect2(-296,124,592,58),_shade(17,0),_shade(17,0.47))
	_weather(field,0.77)
	draw_rect(Rect2(-315,182,630,27),Color("#dfd1b5"))
	draw_rect(Rect2(-315,-209,19,418),Color("#e7dabf"))
	draw_rect(Rect2(296,-209,19,418),Color("#e2d6bc"))
	draw_rect(field,Color("#736c5f"),false,1.2)
	for i in 32:
		var x := random.randf_range(-291,291)
		var y := random.randf_range(-185,145)
		_ink([x,y,x+1,y+random.randf_range(3,36)],_shade(243,0.27),0.7)
	_ink([-315,142,-295,166,-288,171,-252,209],_shade(238,0.8),1.4)
	_ink([-315,145,-295,168,-288,173,-255,209],_shade(52,0.45),0.7)
	_ink([225,-209,253,-178,315,-133],_shade(240,0.66),1.5)
	_weather(Rect2(-315,-209,630,418),0.49)
	for spot in [Vector3(297,145,0.38),Vector3(-298,88,0.31),Vector3(-241,-167,0.13)]:
		draw_set_transform_matrix(_frame(spot.x,spot.y,-0.27*signf(spot.x)))
		_print_ridge(spot.z)
	draw_set_transform_matrix(base)

func _letter() -> void:
	draw_set_transform_matrix(_frame(13,16,0.085))
	_sheet(492,303,Color("#c6ad89"))
	_weather(Rect2(-246,-151,492,303))
	draw_set_transform_matrix(_frame(48,13,-0.135))
	_sheet(515,344,Color("#e5c49d"))
	_weather(Rect2(-257,-172,514,344))
	_ink([-256,-171,-4,19,255,-171],Color("#7653338f"),2)
	draw_set_transform_matrix(_frame(-43,-63,-0.050))
	_sheet(465,331,Color("#efdebb"))
	_print(serif,"엄마,",-180,-100,26,COAL)
	_print(serif,"저희 숙소는 로젠항 건너편 언덕에 있어요.",-178,-53,19,COAL)
	_print(serif,"아침마다 갈매기 때문에 시끄러워요.",-178,-18,19,COAL)
	_print(serif,"창문만 열면 바다가 보여요.",-178,17,19,COAL)
	_tone(Rect2(-232,-55,464,9),Color(COAL,0),Color(COAL,0.07))
	_tone(Rect2(-232,-46,464,13),Color(CHALK,0.48),Color(CHALK,0.0))
	_curve([85,-121,98,-129,102,-121,108,-113,109,-124,119,-133,132,-130],Color(COAL,0.63),1.5)
	_curve([126,-106,134,-110,143,-108,146,-103,149,-112,157,-118,167,-115],Color(COAL,0.7),1.3)
	_weather(Rect2(-232,-165,464,330),0.37)
	# A scuffed mailing envelope beneath two lengths of twine.
	base = _frame(32,83,0.071)
	draw_set_transform_matrix(base)
	_sheet(520,249,Color("#ddc399"))
	for i in 4:
		_ink([-257+i,123,-128-i,-5],Color(COAL,0.045))
		_ink([259-i,122,129+i,-4],Color(COAL,0.045))
	_tone(Rect2(-259,110,518,14),Color(COAL,0),Color(COAL,0.15))
	_print(serif,"안나 바우어 님께",-104,34,28,Color("#3a342b"))
	_ink([-120,53,186,53],Color(COAL,0.39))
	_ink([-120,83,186,83],Color(COAL,0.24))
	_print(serif,"카를 바우어",-227,-81,15,Color("#6c4f3e"))
	_print(serial,"N°  4217",-221,102,16,VERMILION)
	# Adhesive stamp with coastal light and cancellation.
	draw_set_transform_matrix(_frame(196,-72,0.06))
	draw_rect(Rect2(-32,-35,64,70),CHALK)
	for i in range(-30,31,6):
		for s in [-1,1]:
			draw_circle(Vector2(s*32,i),2,CHALK)
			draw_circle(Vector2(i,35*s),2,CHALK)
	var post := Color("#486567")
	draw_rect(Rect2(-28,-31,56,62),post)
	draw_rect(Rect2(-24,-27,48,54),FIBER,false,1)
	draw_arc(Vector2(-6,-1),19,0,TAU,48,Color(FIBER,0.73),1)
	_fill([-16,15,-11,-10,-6,-10,-2,14,10,14,12,18,-21,18],FIBER)
	_fill([-16,-12,-9,-20,-2,-12],FIBER)
	_ink([-21,7,-10,8,9,7,21,8],FIBER)
	_print(serial,"15",1,-7,17,CHALK)
	draw_set_transform_matrix(_frame(146,-67,-0.27))
	for rr in [25,30]:
		draw_arc(Vector2.ZERO,rr,0.03,5.96,48,Color(COAL,0.68),1.45,true)
	_print(serif,"로젠항",0,4,13,Color(COAL,0.75),true)
	for j in range(-2,3):
		var y := j*5
		_curve([26,y,47,y+11,69,y-3,99,y+7],Color(COAL,0.71),1.1)
	draw_set_transform_matrix(base)
	_weather(Rect2(-260,-124,520,248),0.50)
	# A knot still presses a mark where the family kept the stack together.
	for i in range(3):
		var dx := 4*i
		_curve([-162+dx,-125,-166+dx,-44,-156+dx,23,-169+dx,124],Color("#674922"),3.1)
		_curve([-162+dx,-125,-166+dx,-44,-156+dx,23,-169+dx,124],Color("#d5b079"),1.5)
	_curve([-164,14,-212,-60,-244,-14,-164,14],Color("#614122"),4.6)
	_curve([-164,14,-212,-60,-244,-14,-164,14],Color("#d7ad74"),2.3)
	_curve([-164,14,-78,-22,-117,-66,-164,14],Color("#674922"),5)
	_curve([-164,14,-78,-22,-117,-66,-164,14],Color("#d9b77d"),2.5)
	_curve([-167,10,-130,56,-153,63,-116,91],Color("#694a2a"),3.6)
	_curve([-167,10,-130,56,-153,63,-116,91],Color("#daba86"),1.9)
	_curve([-167,10,-192,27,-222,25,-209,47],Color("#68482c"),3.4)
	_oval(-158,11,11,7,Color("#604220"))
	for i in 4:
		_ink([-166+i*4,5,-162+i*4,16],Color("#d1b17e"),2.2)

func _gold_at(t: float, inside: bool) -> Color:
	var a := fposmod(t/TAU + (0.43 if inside else 0.0),1)
	var steps := [0.0,0.09,0.135,0.18,0.28,0.43,0.51,0.62,0.72,0.83,0.93,1.0]
	var swatches := ["f3bd63","825018","ffe49b","fff9de","df9a40","6a390f","b57329","f8cf77","804818","f6b44e","fff4bc","f3bd63"]
	for i in range(1,steps.size()):
		if a <= steps[i]:
			var amount := inverse_lerp(float(steps[i-1]),float(steps[i]),a)
			return Color(swatches[i-1]).lerp(Color(swatches[i]),amount)
	return FIBER

func _band(start: float, end: float, radius: Vector2, y: float, depth: float, interior: bool) -> void:
	for i in 90:
		var a := lerpf(start,end,i/90.0)
		var b := lerpf(start,end,(i+1)/90.0)
		var first := Vector2.from_angle(a)*radius + Vector2(0,y)
		var last := Vector2.from_angle(b)*radius + Vector2(0,y)
		var c := _gold_at(a,interior)
		var d := _gold_at(b,interior)
		var e := Vector2(0,depth)
		draw_polygon(PackedVector2Array([first,last,last+e,first+e]),
			PackedColorArray([c,d,d.darkened(0.36),c.darkened(0.36)]))
		draw_line(first,last,c.lightened(0.46),2.2,true)
		draw_line(first+e,last+e,c.darkened(0.69),2,true)

func _ring() -> void:
	# A small, unmarked butcher-paper envelope.
	base = _frame(-3,29,-0.11)
	draw_set_transform_matrix(base)
	_fill([-189,-78,-35,-192,-17,-199,6,-199,25,-191,190,-78,23,75],Color("#b89c73"))
	_fill([-185,-76,-17,-184,16,-182,183,-77,9,90],Color("#8f7758"))
	_sheet(383,224,Color("#c0a57e"))
	_fill([-191,-112,1,49,191,-112],Color("#71563a"))
	_fill([-184,-112,1,42,182,-112],Color("#84694e"))
	_fill([-192,-112,-130,-73,-38,32,-189,98],Color("#d9c299"))
	_fill([191,-112,35,10,187,102],Color("#bba17b"))
	_fill([-192,111,-20,-38,15,-38,190,111],Color("#dbc398"))
	_ink([-191,108,-19,-39,16,-39,190,107],Color("#775734"),1.5)
	_ink([-189,111,-16,-34,13,-34,185,110],Color(CHALK,0.68),1.0)
	_weather(Rect2(-191,-112,382,224),0.66)
	# Linen tissue, a gold wedding band, and its shadow on the paper.
	draw_set_transform_matrix(_frame(-10,-12,0.26))
	_sheet(275,174,Color("#e7d8bb"))
	_fill([-137,-87,18,-87,-16,37,-137,86],Color("#fff7dd73"))
	_ink([-15,-87,-5,5,77,87],Color("#866c4b58"),1)
	_weather(Rect2(-137,-87,274,174),0.50)
	draw_set_transform_matrix(_frame(0,-5,-0.52))
	for i in 10:
		_oval(10,16,69+i*1.3,46+i,Color(COAL,0.056))
	_oval(-7,0,58,33,Color("#d7b998"))
	_weather(Rect2(-38,-18,69,38),0.16)
	_band(PI,TAU,Vector2(68,46),-12,24,false)
	_band(PI,TAU,Vector2(59,39),-10,20,true)
	for i in 134:
		var a := i*TAU/134.0
		var b := (i+1)*TAU/134.0
		var p := Vector2(68,46)*Vector2.from_angle(a)+Vector2(0,-12)
		var q := Vector2(68,46)*Vector2.from_angle(b)+Vector2(0,-12)
		var j := Vector2(59,39)*Vector2.from_angle(a)+Vector2(0,-10)
		var k := Vector2(59,39)*Vector2.from_angle(b)+Vector2(0,-10)
		var c := _gold_at(a+1.05,false).lightened(0.22)
		draw_colored_polygon(PackedVector2Array([p,q,k,j]),c)
		draw_line(j,k,c.darkened(0.26),1.3,true)
		draw_line(p,q,c.lightened(0.6),1.4,true)
	_band(0,PI,Vector2(68,46),-12,24,false)
	for i in [3.0,20.0]:
		for n in 65:
			var p := Vector2(68,46)*Vector2.from_angle(n*PI/65)+Vector2(0,i-12)
			var q := Vector2(68,46)*Vector2.from_angle((n+1)*PI/65)+Vector2(0,i-12)
			draw_line(p,q,Color("#5a2f1377"),1.0,true)
	for i in 30:
		var t := random.randf_range(0.15,2.96)
		var p := Vector2(68,46)*Vector2.from_angle(t)+Vector2(0,random.randf_range(-7,5))
		draw_line(p,p+Vector2(-4,1.5),Color("#fffbd842"),1,true)
	for i in 8:
		draw_circle(Vector2(31,32),2.0+1.8*i,Color("#fffbda22"),true,-1,true)

func _button(x: float,y: float) -> void:
	var center := Vector2(x,y)
	draw_circle(center+Vector2(3,4),13,Color("#21120bbb"),true,-1,true)
	draw_circle(center,13,Color("#57351c"),true,-1,true)
	draw_circle(center,11,Color("#af7b41"),true,-1,true)
	draw_circle(center,8,Color("#624025"),true,-1,true)
	draw_arc(center,11,3.2,5.4,24,Color("#f6cd91"),1.6,true)
	for i in 4:
		var hole := center+Vector2.from_angle(i*PI/2+0.8)*5
		draw_circle(hole,2.3,Color("#1f1810"),true,-1,true)
	_ink([x-4,y-4,x+3,y+4],Color("#c19768"),2.2)
	_ink([x+4,y-4,x-4,y+4],Color("#c19768"),1.8)

func _scarf() -> void:
	base = _frame(0,-2,0.04,0.94)
	draw_set_transform_matrix(base)
	# Laid out as it was folded, still buttoned.
	var outline := [-207,185,-216,-98,-182,-146,-118,-171,-81,-191,74,-191,126,-161,189,-140,214,-83,205,186,173,202,-160,201]
	draw_set_transform_matrix(base.translated_local(Vector2(5,12)))
	_fill(outline,Color("#0303037e"))
	draw_set_transform_matrix(base)
	_fill(outline,Color("#6e4734"))
	_fill([-200,165,-190,-129,-174,-142,-110,-167,-60,-130,8,60,-19,199,-165,198],Color("#815b45"))
	_fill([190,-131,213,-83,205,180,194,188,148,192,157,93],Color("#513523"))
	_fill([-107,-15,-148,111,-126,196,-155,201,-177,128],Color("#473328"))
	_fill([139,24,125,126,157,194,151,115],Color("#7d523a"))
	_fill([-24,18,34,74,38,201,23,201],Color("#4e2f1f"))
	_ink([-28,97,-22,130,-21,200],Color("#3d251d"),2)
	_fill([-78,-189,-40,-201,62,-194,102,-178,38,-25,-13,18],Color("#362319"))
	_fill([112,-171,163,-99,110,-97,161,-69,17,54,45,-105],Color("#9c7557"))
	_fill([81,-190,126,-136,113,-105,56,-61,9,43,38,-80],Color("#62402c"))
	_fill([-107,-172,-144,-102,-85,-107,-142,-75,-6,67,-65,-130],Color("#aa805c"))
	_ink([114,-171,164,-98,126,-95,160,-69,32,49],Color("#492b1b"),2.3)
	for i in 20:
		_ink([154-6*i,-68+5.3*i,150-6*i,-64+5.3*i],Color("#dfbe877f"),1)
	_ink([56,94,147,85,151,109,116,120,61,120,56,94],Color("#371e17"),2)
	_fill([56,94,146,85,149,108,116,118,61,118],Color("#976b4a"))
	for i in 13:
		_ink([67+6*i,97-0.6*i,70+6*i,97-0.6*i],Color("#cba677"))
	var uv := PackedVector2Array()
	for position_on_coat in _v(outline):
		uv.append(position_on_coat/Vector2(grain.get_size()))
	draw_colored_polygon(_v(outline),Color(1,1,1,0.51),uv,grain)
	_button(4,82)
	_button(4,164)
	_button(102,103)
	# Separate woven bands tuck under the loops at the nape.
	_knit(Vector2(-56,-88),Vector2(-138,-55),Vector2(-82,52),Vector2(-130,159),51,51,true)
	_knit(Vector2(-56,-100),Vector2(-68,-6),Vector2(3,-26),Vector2(-50,90),51,47,true)
	_knit(Vector2(-113,-111),Vector2(-135,-209),Vector2(92,-234),Vector2(114,-128),27,40,false)
	_knit(Vector2(-98,-135),Vector2(-99,-32),Vector2(109,-38),Vector2(115,-140),51,41,false)
	_knit(Vector2(-93,-155),Vector2(-90,-95),Vector2(0,-87),Vector2(91,-158),36,34,false)
	_knit(Vector2(-42,-31),Vector2(-52,-68),Vector2(-93,-99),Vector2(-59,-147),43,31,false)

func _knit(p: Vector2,q: Vector2,r: Vector2,s: Vector2,start_w: float,end_w: float,fringe: bool) -> void:
	var lanes := 13
	var rows := 37 if fringe else 22
	var last_row := PackedVector2Array()
	var f := 0.0
	var prev_light := 0.0
	for j in rows+1:
		var t := j/float(rows)
		var center := p.bezier_interpolate(q,r,s,t)
		var tangent := p.bezier_derivative(q,r,s,t).normalized()
		var across := tangent.orthogonal()
		var half := lerpf(start_w,end_w,t)*(1+0.046*sin(t*PI*4))
		var row := PackedVector2Array()
		for i in lanes+1:
			var u := (i-lanes/2.0)/(lanes/2.0)
			row.append(center+across*half*u+tangent*cos(PI*u)*3.1)
		f = 0.50 + 0.24*sin(t*PI-0.5)+0.10*sin(9*t+0.7)
		if j>0:
			var stripe := fringe and j in [28,29,31,33]
			var dark := Color("#77402d") if stripe else Color("#49141a")
			var lit := Color("#eac891") if stripe else Color("#da4a39")
			for i in lanes:
				var a := last_row[i]
				var b := last_row[i+1]
				var c := row[i+1]
				var d := row[i]
				var light := 0.86+0.18*sin(i*0.9)-0.16*i/lanes
				if i==0 or i==lanes-1: light=0.58
				var cur := dark.lerp(lit,f*light)
				var prev := dark.lerp(lit,prev_light*light)
				draw_polygon(PackedVector2Array([a,b,c]),PackedColorArray([prev,prev,cur]))
				draw_polygon(PackedVector2Array([a,c,d]),PackedColorArray([prev,cur,cur]))
				var peak := (c+d)*0.5
				draw_line(a.lerp(b,0.20),peak,Color("#ffdeab40"),1.65,true)
				draw_line(peak,a.lerp(b,0.80),Color("#27090d6c"),1.8,true)
			draw_line(last_row[0],row[0],Color("#41181bd4"),2.6,true)
			draw_line(last_row[-1],row[-1],Color("#47141ac9"),2.1,true)
		if j==rows and fringe:
			for i in lanes:
				var at := row[i].lerp(row[i+1],0.5)
				var end := at + tangent*(31+6*sin(i*5.4))+across*6*sin(i*2.3)
				for n in 3:
					var offset := across*(n-1)*1.9
					draw_line(at+offset,end+offset*1.5,Color("#48171a") if n==0 else Color("#9b362f"),2.0,true)
				draw_circle(at+tangent*6,3.6,Color("#7e2523"),true,-1,true)
				draw_circle(at+tangent*5,1.9,Color("#cf6b46"),true,-1,true)
		prev_light = f
		last_row = row

func _ticket() -> void:
	base = _frame(0,-12,-0.089,1.06)
	draw_set_transform_matrix(base)
	_sheet(590,247,Color("#e3c08b"))
	var blue := Color("#34444a")
	var red := Color("#9b3722")
	var light := Color("#e8cc9a")
	var edge := Rect2(-275,-105,548,210)
	draw_rect(edge,blue,false,1.6)
	draw_rect(edge.grow(-4),blue,false,0.8)
	# Repeating hairline scrolls printed in the uncut portion of the ticket.
	for j in range(-8,9):
		var line := PackedVector2Array()
		for i in 250:
			var x := -267+i*1.68
			var y := j*10.7+4*sin(x*0.089+0.2*j)
			line.append(Vector2(x,y))
		draw_polyline(line,Color("#88512b27"),0.55,true)
	for i in range(29):
		var y := -117+i*8.4
		draw_circle(Vector2(165,y),2.0,Color("#503825"),true,-1,true)
		draw_arc(Vector2(165,y),2.0,0,2.9,9,Color("#fff1c6"),1.3,true)
	draw_rect(Rect2(160,-103,10,206),Color("#ad835140"))
	for j in [-1,1]:
		_fill([153,123*j,165,111*j,177,123*j],Color("#171817"))
		_ink([-267,88*j,154,88*j],blue,1.3)
		for i in 46:
			_ink([-267+i*9,97*j,-263+i*9,92*j,-258+i*9,97*j],Color(blue,0.7),1.0)
	# Locomotive engraved over a radial sunburst.
	var wheel := Vector2(-180,-5)
	draw_circle(wheel,70,blue,true,-1,true)
	draw_circle(wheel,67,light,true,-1,true)
	draw_circle(wheel,64,blue,true,-1,true)
	for n in 48:
		var turn := n*TAU/48
		draw_line(wheel+Vector2.from_angle(turn)*15,wheel+Vector2.from_angle(turn)*62,Color(light,0.62),1.1,true)
	for i in range(13):
		_oval(-163-i*3.3,-36-2*i+sin(i*3.2)*2,5+i*0.35,4.3,light)
	draw_rect(Rect2(-222,-5,91,22),light)
	draw_rect(Rect2(-218,-30,30,33),light)
	draw_rect(Rect2(-223,-35,38,6),light)
	draw_rect(Rect2(-213,-25,17,15),blue)
	draw_rect(Rect2(-187,-15,52,21),light)
	_fill([-165,-14,-170,-33,-148,-33,-152,-14],light)
	_ink([-220,4,-137,4],blue,2)
	_fill([-139,2,-123,25,-144,25],light)
	for x in [-203,-173,-147]:
		var hub := Vector2(x,13)
		draw_circle(hub,14,blue,true,-1,true)
		draw_circle(hub,11,light,false,2.4,true)
		draw_circle(hub,3.6,light,true,-1,true)
		for j in 8:
			draw_line(hub,hub+Vector2.from_angle(j*PI/4.0)*10,light,1,true)
	_ink([-224,30,-134,30,-210,33],light,1.5)
	_print(serif,"철   도",-180,47,13,light,true)
	_print(serif,"임 시    승 차 권",20,-45,28,blue,true)
	_ink([-91,-32,131,-32],blue,1.6)
	_ink([-91,-29,131,-29],blue,0.7)
	_print(serif,"에밀 바우어",20,9,23,blue,true)
	_print(serial,"1944. 11. 24",20,40,19,blue,true)
	_print(serif,"편도      ·      1인",20,73,15,blue,true)
	_print(serif,"승차권",218,-61,19,blue,true)
	_print(serif,"확인",218,-37,16,blue,true)
	_print(serial,"N° 17413",218,87,16,red,true)
	draw_set_transform_matrix(_frame(217,10,-0.16))
	for radius in [35,31]:
		draw_arc(Vector2.ZERO,radius,0.16,TAU,60,Color(red,0.80),1.7,true)
	_print(serial,"11.24",0,6,16,red,true)
	_ink([-29,-12,28,-12],red,1)
	_ink([-29,12,28,12],red,1)
	draw_set_transform_matrix(base)
	_tone(Rect2(-57,-123,15,246),Color("#804c2900"),Color("#804c291f"),false)
	_tone(Rect2(-42,-123,10,246),Color("#fff2ce44"),Color("#fff2ce00"),false)
	_weather(Rect2(-295,-123,590,246),0.58)

# Interpolated outlines for the hand-drawn faces, the jacket folds and the bread.
func _outline(path: Array) -> PackedVector2Array:
	var points := _v(path)
	var line := PackedVector2Array([points[0]])
	for i in range(1,points.size(),3):
		for j in range(1,10):
			line.append(points[i-1].bezier_interpolate(points[i],points[i+1],points[i+2],float(j)/9.0))
	return line

func _wash(path: Array, a: Color, b: Color, along := Vector2(0.78,0.4)) -> void:
	var shape := _outline(path)
	var near := INF
	var far := -INF
	for point in shape:
		near = minf(near, point.dot(along))
		far = maxf(far, point.dot(along))
	var colors := PackedColorArray()
	for point in shape:
		colors.append(a.lerp(b, inverse_lerp(near,far,point.dot(along))))
	draw_polygon(shape,colors)

func _soft(x: float,y: float,rx: float,ry: float,ink: Color) -> void:
	for i in range(7,0,-1):
		var f := float(i)/7.0
		_oval(x,y,rx*f,ry*f, Color(ink,ink.a*0.20))

func _family() -> void:
	# Single exposure, mother / Karl / Emil. Emil turns his head just enough to watch Karl.
	draw_set_transform_matrix(_frame(-1,-86,0.04,1.03))
	_coat("karl",260)
	draw_set_transform_matrix(_frame(-10,-93,-0.16,1.01))
	_face("karl")
	draw_set_transform_matrix(_frame(-144,-41,-0.029,1.0))
	_coat("anna",225)
	draw_set_transform_matrix(_frame(-141,-44,0.095,0.95))
	_face("anna")
	draw_set_transform_matrix(_frame(146,-2,0.04,0.91))
	_coat("emil",200)
	draw_set_transform_matrix(_frame(143,-6,-0.115,0.927))
	_face("emil")
	draw_set_transform_matrix(base)
	# A brother's arm over his shoulder. A reply at the ribs, caught as the shutter closes.
	_sibling_hands()

func _coat(role: String, hem: float) -> void:
	var anna := role=="anna"
	var boy := role=="emil"
	var v := 96 if boy else (60 if anna else 42)
	var width := 126 if boy else 134
	_wash([-width-6,hem, -width,135,-width-6,106,-98,92,
		-75,76,-53,82,-32,54, -12,48,15,50,34,55,
		78,82,117,83,width-4,108, width+1,134,width,143,width+6,hem],
		_shade(v+33),_shade(v-19))
	_wash([-29,37,-29,70,-36,60,-37,73, -24,93,-5,97,2,103,
		31,84,40,78,29,65, 23,50,26,44,26,38],_shade(173),_shade(89))
	_wash([-29,37,-17,69,4,81,28,71, 25,61,27,45,25,38],_shade(39,0.59),_shade(55,0.78))
	_fill([-33,69,1,97,34,66,16,128,4,162,-17,121],_shade(204))
	for s in [-1,1]:
		var t := float(s)
		var top := 55 if boy else 59
		_fill([0,97,33*s,top-3,46*s,70,23*s,125],_shade(222 if s<0 else 184))
		_ink([0,98,23*s,125,35*s,85],_shade(46,0.55),1.6)
		_fill([42*s,top,64*s,81,46*s,89,65*s,102,5,174,27*s,112],_shade(v+(27 if s<0 else 11)))
		_curve([44*t,top,28*t,114,20*t,116,5,174],_shade(16,0.72),2.1)
		_ink([45*t,top+2,64*t,80,44*t,89,65*t,102,5,174],_shade(v+53,0.62),1.8)
		_ink([63*t,84,53*t,89,68*t,101],_shade(10,0.65),2.0)
		_wash([115*t,99,89*t,122,105*t,143,76*t,hem,
			94*t,hem,106*t,hem,108*t,hem, 118*t,173,89*t,134,122*t,106],
			_shade(25,0.65),_shade(11,0.18))
		_curve([120*t,105,96*t,126,112*t,152,102*t,hem],_shade(v+77,0.36),1.6)
		_curve([65*t,79,84*t,85,102*t,91,115*t,101],_shade(182,0.42),1.8)
		for i in 13:
			_ink([t*(72+2*i),126-i*1.9,t*(55+2*i),159-i*1.9],_shade(26,0.20),0.65)
	_ink([5,174,6,hem],_shade(21,0.72),2)
	for y in range(171,int(hem),34):
		_oval(-2,y,5,5,_shade(25))
		_oval(-3,y-1,4,4,_shade(v+22))
		_oval(-4,y-3,1.5,1,_shade(219))
	if anna:
		_wash([-62,58,-25,88,28,83,57,50, 61,62,70,80,56,94,
			38,118,-31,112,-64,98, -76,82,-72,67,-62,58],_shade(86),_shade(35))
		for i in 8:
			_curve([-65,65+i*4,-34,94+i*4,25,101+i*3,58,56+i*5],_shade(136,0.32),2.2)
		_wash([-61,93,-68,123,-64,174,-71,hem, -43,hem,-28,hem,-20,hem,
			-26,171,-12,138,-16,106], _shade(76), _shade(43))
		for i in 11:
			_curve([-59+i*4,105,-70+i*4,144,-51+i*3,172,-65+i*4,hem],_shade(118 if i%2 else 25,0.43),2.1)
		_oval(-39,100,29,22,_shade(47))
		_soft(-42,94,24,15,_shade(130,0.60))
		for i in 5:
			_curve([-63+3*i,98-i*3,-48,88-i*2,-33+i*4,106-i*4,-40+i*5,118-i],_shade(144,0.32),1.8)
		_oval(-25,99,5.5,5.5,_shade(38))
		_oval(-26,98,5,5,_shade(185))
		_oval(-27,96,2,1.4,_shade(253))
	elif boy:
		_fill([-16,90,2,115,24,96,14,136,4,153,-13,122],_shade(74))
		for i in 5:
			_ink([-12+i*6,104,-7+i*5,132],_shade(158,0.69),1.4)
	else:
		_fill([-13,98,0,93,13,101,6,112,13,155,2,172,-7,148,-5,112],_shade(37))
		for i in 5:
			_ink([-7,111+i*9,6,104+i*9],_shade(95,0.80),1.8)

func _face(role: String) -> void:
	var anna := role=="anna"
	var boy := role=="emil"
	var karl := role=="karl"
	var chin := 61 if boy else (66 if anna else 70)
	if anna:
		_oval(-49,18,28,31,_shade(30))
		_soft(-63,19,14,28,_shade(128,0.75))
		for i in 12:
			_curve([-57-i,-4,-87-i,15,-57-i,43,-42,43],_shade(128,0.35),1.32)
	for s in [-1,1]:
		_wash([47*s,3,50*s,-8,64*s,-10,56*s,15, 53*s,25,47*s,29,44*s,26],
			_shade(204),_shade(117))
		_curve([50*s,13,50*s,-5,59*s,-4,53*s,12],_shade(83,0.71),2.5)
		_curve([49*s,13,50*s,18,52*s,14,48*s,23],_shade(84,0.6),2)
	# Smooth planes of a face in window light. The two brothers have different jaws.
	var jaw := 36 if karl else (30 if boy else 27)
	_wash([-46,-39, -28,-75,24,-76,45,-46, 49,-29,49,2,45,18,
		43,38,jaw,chin-17,14,chin-3, 7,chin+2,-7,chin+2,-15,chin-3,
		-jaw,chin-16,-42,37,-45,19, -48,6,-49,-12,-46,-39],_shade(234),_shade(132))
	_soft(-12,-21,35,32,_shade(255,0.51))
	_soft(-26,14,19,22,_shade(255,0.76))
	_soft(24,13,19,20,_shade(243,0.48))
	_soft(0,chin-12,17,11,_shade(251,0.43))
	_wash([33,-38,49,-6,43,38,6,chin-4, 34,51,51,24,45,-30],
		_shade(61,0.48),_shade(77,0.71))
	_curve([-46,-28,-47,-9,-48,19,-36,36],_shade(248,0.52),1.5)
	if karl:
		_soft(10,48,20,13,_shade(51,0.15))
		for i in 50:
			var x:=random.randf_range(-24,24)
			_oval(x,61-absf(x)*0.7+random.randf_range(-4,3),0.5,0.8,_shade(53,0.25))
	for s in [-1,1]:
		var fl := float(s)
		var brow := -13 if anna else -15
		var edge := 0.2 if anna else -2.4
		_soft(22*fl,-4,23,15,_shade(56,0.70))
		_soft(18*fl,-17,16,7,_shade(255,0.52))
		_curve([10*fl,brow,21*fl,brow-4,30*fl,brow-6,37*fl,brow+1],_shade(62),2.5 if anna else 4.0)
		_curve([9*fl,brow+1,19*fl,brow-3,29*fl,brow-5,39*fl,brow+2],_shade(40,0.7),1.1)
		_curve([9*fl,-3,20*fl,-11,30*fl,-9,36*fl,edge-3],_shade(68,0.78),1.2)
		if karl:
			_curve([10*fl,0,17*fl,-5,27*fl,-6,34*fl,-3],_shade(39),2.3)
			_curve([15*fl,2,22*fl,1,26*fl,-1,32*fl,0],_shade(88,0.64),1.7)
		else:
			_wash([10*fl,1,17*fl,-5,26*fl,-7,34*fl,edge, 28*fl,4,20*fl,6,10*fl,1],
				_shade(241),_shade(190))
			var iris := 22*fl+(-3.8 if boy else 1.0)
			_oval(iris,-0.4,4.3,4.5,_shade(44))
			_oval(iris,0.8,3,3,_shade(89))
			_oval(iris,-0.7,2.8,3.2,_shade(13))
			_oval(iris-1.75,-1.5,1.32,1.32,_shade(253))
			_curve([10*fl,1,17*fl,-5,26*fl,-7,35*fl,edge],_shade(31),2.1)
			_curve([14*fl,3,20*fl,5,28*fl,4,33*fl,edge+1],_shade(73,0.84),0.95)
		_curve([13*fl,6,19*fl,10,28*fl,8,32*fl,5],_shade(127,0.58),1.1)
		_curve([15*fl,7,20*fl,10,25*fl,10,28*fl,9],_shade(251,0.60),1.1)
		if boy:
			for i in 12:
				_oval(fl*random.randf_range(13,37),random.randf_range(9,18),0.83,0.91,_shade(70,0.54))
		else:
			_curve([14*fl,20,20*fl,23,24*fl,28,24*fl,36],_shade(104,0.44),1.15)
			_curve([33*fl,4,40*fl,3,35*fl,2,40*fl,5],_shade(98,0.48),0.77)
	_soft(7,7,6,16,_shade(69,0.67))
	_soft(-2,9,6,18,_shade(254,0.73))
	_soft(0,21,14,6,_shade(70,0.86))
	_soft(-3,17,7,5,_shade(255,0.91))
	_curve([-11,21,-9,18,-6,22,-3,22],_shade(67),1.9)
	_curve([3,22,7,19,9,19,11,21],_shade(53),1.75)
	_curve([-2,23,-2,25,-5,28,-4,30],_shade(248,0.58),1.3)
	_soft(1,46,13,5,_shade(71,0.57))
	var w := 22 if karl else 18
	var y := 30 if karl else (32 if anna else 31)
	_wash([-w,33,-13,35,-5,31,0,33, 6,31,10,35,w,y,
		13,42,8,44,1,44, -8,44,-12,42,-w,33],_shade(148),_shade(107))
	_curve([-w,33,-9,38,7,40,w,y],_shade(40),2.3 if karl else 1.5)
	if karl:
		_wash([-19,34,-4,36,10,36,19,32, 11,41,-8,42,-19,34],_shade(220),_shade(185))
	_curve([-7,41,-3,42,2,42,7,41],_shade(255,0.60),1.65)
	for s in [-1,1]:
		_soft(w*s,y+1,4,4,_shade(48,0.66))
	_hair(role)

func _hair(role: String) -> void:
	if role=="anna":
		_wash([-49,9,-66,-16,-65,-64,-23,-76, -1,-86,14,-74,24,-79,
			48,-73,69,-42,48,9, 42,-5,51,-29,16,-51,
			-4,-29,-32,-32,-41,-19, -46,-11,-42,-3,-49,9],_shade(71),_shade(26))
		for i in 19:
			_curve([17+i*0.23,-52-i*1.13,3-i*2,-28-i*3,-57-i*0.75,-40-i*1.2,-52,-8+i*0.62],_shade(95+i%3*13,0.43),1.02)
			_curve([19+i*0.35,-54-i*1.18,23+i,-43-i*1.98,58+i*0.27,-39-i,48,-4-i*0.47],_shade(88+i%4*13,0.43),1.1)
		_curve([35,-45,67,-19,30,1,45,27],_shade(55),1.6)
		_curve([-38,-27,-53,-10,-33,5,-44,21],_shade(47,0.69),0.96)
	else:
		var boy := role=="emil"
		var lift := -19 if boy else -37
		_wash([-48,10,-57,-26,-60,-58,-27,-69,
			-15,-86,42,-96,52,-47, 56,-27,51,-9,47,9,
			42,0,44,-22,35,-34, 11,-16,0,-39,-25,-45,
			-47,-32,-40,4,-48,10],_shade(61),_shade(16))
		_wash([-29,-51,-1,-100,68,-74,40,lift-12,
			15,lift+3,1,lift-4,-29,-51],_shade(46),_shade(29))
		for i in 21:
			_curve([-27+i*0.37,-50-i*0.57,-8,-30-i*2,21+i*1.53,lift-i*1.71,44+i*0.22,lift-12-i*1.35],_shade(112 if i%4 else 13,0.41),1.13)
			_curve([-25,-49-i*0.87,-56,-31-i*1.8,-43-i*0.43,-23-i,-48,-7-i*0.4],_shade(112 if i%4 else 20,0.37),1.0)
		if boy:
			_curve([-23,-53,-6,-18,9,-29,26,-16],_shade(38),1.8)
			_curve([-20,-54,2,-38,-4,-15,18,-17],_shade(63),1.4)
			_curve([41,-67,61,-51,50,-24,57,-19],_shade(52),1.4)

func _sibling_hands() -> void:
	# Karl's sleeve disappears behind Emil. The thumb is behind the shoulder.
	_wash([200,75,221,53,250,62,260,87, 262,95,253,105,247,100,
		241,87,218,83,200,75],_shade(212),_shade(104))
	for j in 4:
		var x := 208+j*10
		var y := 70+j*3
		var tip := 28 if j<2 else (23 if j==2 else 14)
		_wash([x,y,x+8,y-3,x+14,y+7,x+10,y+tip,
			x+9,y+tip+7,x+2,y+tip+8,x+1,y+tip-2,
			x+3,y+11,x-7,y+4,x,y],_shade(229),_shade(109))
		_curve([x+1,y+6,x+5,y+5,x+10,y+6,x+11,y+9],_shade(138,0.77),1.1)
		_oval(x+6,y+tip-1,2.4,4,_shade(212,0.82))
	draw_set_transform_matrix(_frame(12,45,-0.038,0.815))
	# The younger boy pokes at the side of Karl's jacket.
	_wash([120,173,93,147,71,133,52,122,
		26,121,12,134,13,151, 14,157,20,164,22,171],_shade(138),_shade(58))
	_wash([25,151,25,128,55,124,62,132, 60,116,47,105,35,109,
		14,113,8,140,25,151],_shade(226),_shade(140))
	_wash([30,132,26,116,23,121,13,105, 6,96,2,89,-6,85,
		-11,81,-21,76,-16,71, -13,67,-1,73,8,79,
		20,86,33,82,40,87, 51,95,46,107,60,120,
		54,121,38,121,30,132],_shade(232),_shade(135))
	for j in 3:
		var y := 84+j*8
		var x := 4+j*5
		_wash([x,y,x-8,y+2,x+1,y+10,x+9,y+11, x+15,y+12,x+19,y+7,x+27,y+6,
			x+22,y,x+10,y-3,x,y],_shade(211),_shade(141))
		_curve([x,y+2,x+1,y+9,x+8,y+11,x+14,y+10],_shade(79,0.60),1.2)
		_oval(x+5,y+4,4,2,_shade(237,0.72))
	_curve([44,106,31,105,23,110,25,119],_shade(91,0.50),1.25)
	_curve([-14,72,-10,73,-8,76,-6,77],_shade(240),1.8)
	_curve([22,156,26,140,47,126,64,134],_shade(48),2.3)
	_oval(51,143,4,4,_shade(46))
	_oval(50,141,2,1.3,_shade(194))

func _notice_bridge() -> void:
	base = _frame(0,0,-0.027)
	draw_set_transform_matrix(base)
	_sheet(608,428,Color("#decda5"))
	var paper := Rect2(-304,-214,608,428)
	for i in 92:
		var x := random.randf_range(-295,295)
		var y := random.randf_range(-204,204)
		_oval(x,y,random.randf_range(0.5,2),1.2,Color("#78481032"))
	for side in [-1,1]:
		draw_rect(Rect2(-279,-190,558,378).grow(1.9*side),Color(COAL,0.65),false,1.0 if side==-1 else 2.7)
		_ink([-265,161*side,265,161*side],Color(COAL,0.65),1.2)
		_rect_fasten(266*side,-200)
	_print(serif,"로 젠 항    ·    피 란 민    공 고",-254,-168,15,COAL)
	_print(serial,"17. XI. 1944",128,-168,17,COAL)
	_print(sans,"교량 통행 일시 중지",0,-89,44,COAL,true)
	_print(serif,"군 수송 차량 우선",0,-39,26,Color("#852f24"),true)
	_ink([-202,-15,202,-15],Color(COAL,0.55),1.1)
	_print(serif,"민간인은 통행이 재개될 때까지",0,30,24,COAL,true)
	_print(serif,"다리 앞에서 대기하십시오.",0,67,24,COAL,true)
	_print(sans,"임시 숙소  ·  강 건너 국민학교",0,135,23,COAL,true)
	draw_set_transform_matrix(_frame(225,132,-0.17))
	var ink := Color(VERMILION,0.71)
	draw_arc(Vector2.ZERO,39,0,TAU,64,ink,2.5,true)
	draw_arc(Vector2.ZERO,34,0,TAU,64,ink,0.8,true)
	_print(serif,"로젠항",0,-4,15,ink,true)
	_ink([-23,0,23,0],ink)
	_print(serif,"시 청",0,19,16,ink,true)
	draw_set_transform_matrix(base)
	_tone(Rect2(-304,-28,608,13),Color(COAL,0),Color(COAL,0.1))
	_tone(Rect2(-304,-15,608,10),Color(CHALK,0.5),Color(CHALK,0))
	_tone(Rect2(-14,-214,14,428),Color(COAL,0),Color(COAL,0.1),false)
	_tone(Rect2(0,-214,12,428),Color(CHALK,0.45),Color(CHALK,0),false)
	_ink([-304,170,-287,183,-273,187,-249,214],Color(CHALK,0.74),2)
	_weather(paper,0.54)

func _rect_fasten(x: float,y: float) -> void:
	_oval(x,y+2,5.5,4.5,Color("#3e302495"))
	_oval(x,y,4,4,Color("#392d20"))
	_oval(x-1,y-1,2.7,2.7,Color("#7f6e5b"))
	_oval(x-2,y-2,1,1,Color("#e9d9c0"))


# A thumbprint in the emulsion. The ridges thin and break where the thumb rolled off.
func _print_ridge(alpha: float) -> void:
	_soft(0,2,21,33,Color(Color("#935534"),alpha*0.40))
	for i in range(3,23):
		var last := Vector2.ZERO
		for j in 39:
			var t := TAU*j/38.0
			var here := Vector2(i*cos(t),1.38*i*sin(t)+0.9*cos(4.0*t)+2.5*cos(2*t))
			if j>0 and random.randf()>0.26:
				var shade := Color(Color("#efd9a6") if i%3 else Color("#593623"),alpha*0.54*(1.0-absf(i-12)*0.075))
				draw_line(last,here,shade,0.72,true)
			last = here

# Only the face of the brother moving as the shutter closed is blurred.
# The pass lives entirely inside the artwork and disappears with the keepsake.
func _setup_exposure() -> void:
	motion = ColorRect.new()
	motion.mouse_filter = MOUSE_FILTER_IGNORE
	var effect := Shader.new()
	effect.code = """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D exposure : hint_screen_texture, filter_linear, repeat_disable;
void fragment() {
	vec2 rel = (UV-vec2(0.5))*2.0;
	float region = (1.0-smoothstep(0.67,0.99,length(rel))) * (1.0-smoothstep(0.48,0.88,rel.y));
	vec2 dx = vec2(dFdx(SCREEN_UV.x) / dFdx(UV.x),dFdy(SCREEN_UV.y) / dFdy(UV.y));
	vec2 sweep = dx * vec2(0.0046,-0.0017);
	vec3 color = vec3(0.0);
	for(int i = -4; i <= 4; i++) {
		color += texture(exposure, SCREEN_UV + float(i)*sweep).rgb;
	}
	float noise = fract(sin(dot(floor(FRAGCOORD.xy),vec2(91.7,31.3)))*4827.368);
	COLOR=vec4(color/9.0+(noise-0.5)*0.093,region*COLOR.a*0.86);
}"""
	var mat := ShaderMaterial.new()
	mat.shader=effect
	motion.material=mat
	add_child(motion)

func _adjust_exposure() -> void:
	if not is_instance_valid(motion) or item!="photo":
		return
	var k := minf(size.x/1280.0,size.y/720.0)
	motion.size=Vector2(157,195)*k
	motion.position=Vector2(size.x*0.5,(size.y-184*k)*0.5) + Vector2(-15,-101)*k - motion.size*0.5

func _fibres(path: Array, strength: float) -> void:
	_surface(_v(path), strength)

func _surface(shape: PackedVector2Array, strength: float) -> void:
	var uv := PackedVector2Array()
	for point in shape:
		uv.append(point/Vector2(173,137))
	draw_colored_polygon(shape,Color(1,1,1,strength),uv,grain)

func _bread() -> void:
	# Brown wrapping paper unfolded into a makeshift plate.
	base = _frame(0,-6,0.052)
	draw_set_transform_matrix(base)
	_soft(2,51,348,199,Color("#070402f7"))
	_soft(1,71,352,166,Color("#080501c9"))
	var wrap := [-315,11,-291,-27,-303,-74,-281,-108,-270,-106,-238,-136,
		-212,-143,-137,-182,-130,-180,-85,-193,-43,-173,30,-189,41,-184,
		91,-191,116,-175,174,-182,220,-153,236,-154,252,-125,290,-98,
		279,-68,307,-23,294,20,314,87,291,107,254,148,245,169,
		226,167,192,180,104,179,53,202,-39,187,-94,205,-168,188,
		-195,192,-221,165,-256,161,-292,140,-290,117,-320,78,-306,57]
	_fill(wrap,Color("#a2825b"))
	_ink(wrap,Color("#e3c18d"),2.8)
	_fill([-301,-73,-238,-133,-137,-180,-55,-39,-272,-20],Color("#cdad7b"))
	_fill([-281,-105,-212,-141,-252,-39,-237,42],Color("#ba9162"))
	_fill([-310,4,-288,-28,-302,-72,-222,43,-287,111],Color("#d5b885"))
	_fill([-300,-69,-268,-25,-259,58,-308,5,-290,-25],Color("#b19168"))
	_fill([-122,-181,-86,-192,-48,-173,-19,-114,-120,-108],Color("#e0c497"))
	_fill([31,-186,91,-189,116,-172,171,-180,227,-135,93,-31],Color("#cca675"))
	_fill([167,-179,216,-150,238,-152,249,-123,195,-74],Color("#947049"))
	_fill([207,-116,253,-121,286,-97,269,-56,254,-24],Color("#dbbc88"))
	_fill([-317,79,-254,24,93,47,140,153,-87,204,-190,182,-288,134],Color("#c3a276"))
	_fill([-294,120,-264,52,-249,79,-284,130,-178,162,-232,159,-286,139],Color("#a7855f"))
	_fill([-87,204,-117,143,50,162,-35,184],Color("#cfb386"))
	_ink([-308,4,-291,-25,-300,-71,-272,-25,-262,9],Color("#f3d4a2"),2.1)
	_ink([-281,-105,-209,-136,-189,-119],Color("#e7c892"),2)
	_ink([90,-188,115,-172,160,-158,238,-151],Color("#876a44"),1.8)
	_ink([-288,130,-179,162,-122,158,-92,194],Color("#f2d09a"),1.8)
	_fibres(wrap,0.83)
	_soft(-40,56,253,108,Color("#301706"))
	_soft(-70,64,192,93,Color("#261304"))
	# A long rye loaf, sawn once, with scored crust.
	draw_set_transform_matrix(_frame(3,4,-0.19))
	_rye()
	draw_set_transform_matrix(base)
	_front_fold()
	for i in 86:
		var x := random.randf_range(-235,28)
		var y := random.randf_range(116,163) - absf(x+105)*0.10
		if i%5==0:
			x = random.randf_range(-280,-240)
			y = random.randf_range(-15,113)
		var sz := random.randf_range(0.4,3.6)
		_oval(x+2,y+2,sz*1.3,sz*0.8,Color("#3017038a"))
		_fill([x-sz,y,x-sz*0.4,y-sz,x+sz,y-sz*0.4,x+sz*0.6,y+sz*0.8,x,y+sz],Color("#684019"))
		_oval(x-0.5*sz,y-0.56*sz,sz*0.66,sz*0.39,Color("#e8bf86b9"))

func _rye() -> void:
	var edge := [-137,-112,-85,-136,60,-143,121,-117, 185,-104,215,-43,202,30,
		196,71,178,84,124,92, 77,98,-59,95,-101,89]
	_wash(edge,Color("#8a4620"),Color("#251005"),Vector2(0.12,1))
	_soft(64,-87,102,41,Color("#c0712fc8"))
	_soft(43,33,153,58,Color("#2b0f04ed"))
	for i in 740:
		var x := random.randf_range(-80,194)
		var y := random.randf_range(-125+maxf(0,x-106)*0.85,86)
		var ink := Color("#f2be7652") if i%2 else Color("#38120294")
		var dx := random.randf_range(0.4,3.7)
		draw_line(Vector2(x,y),Vector2(x+dx,y+0.33*dx),ink,random.randf_range(0.45,2.4),true)
	for i in 3:
		var x := -45+75*i
		var y := -126+8*i
		var edge_y := -29-i*7
		_wash([x,y,x+36,y+14,x+48,y+28,x+52,edge_y, x+42,edge_y-36,x+15,y+21,x,y],
			Color("#4a1f0a"),Color("#251105"))
		_curve([x,y,x+30,y+11,x+56,y+32,x+57,edge_y],Color("#cc8a4ab9"),4.6)
		for j in 32:
			var t := float(j)/31.0
			var p := Vector2(x,y).bezier_interpolate(Vector2(x+29,y+14),Vector2(x+43,y+43),Vector2(x+51,edge_y),t)
			var size1 := random.randf_range(0.5,2.6)
			draw_line(p,p+Vector2(size1*3,-size1),Color("#3f1908bc"),size1,true)
			_oval(p.x+9,p.y,size1*1.52,size1,Color("#e9ac60a5"))
	var slice := [-232,14,-232,-52,-173,-114,-117,-117,
		-36,-128,25,-76,28,9, 34,66,12,86,-26,92,
		-74,104,-160,106,-213,82, -232,71,-236,54,-232,14]
	_wash(slice,Color("#632d0f"),Color("#2c1307"),Vector2(0.38,1))
	draw_polyline(_outline(slice),Color("#b96c35"),2.8,true)
	_surface(_outline(edge),0.59)
	_surface(_outline(slice),0.58)
	var crumb := [-221,13,-216,-51,-169,-101,-112,-104,
		-52,-110,10,-71,16,8, 22,57,1,78,-30,80,
		-83,95,-153,94,-204,71, -222,62,-224,41,-221,13]
	_wash(crumb,Color("#bc8952"),Color("#683618"),Vector2(0.5,0.8))
	draw_polyline(_outline(crumb),Color("#e2aa6d"),2.1,true)
	_soft(-123,-24,92,68,Color("#e6b77985"))
	for i in 950:
		var t := random.randf_range(0,TAU)
		var r := sqrt(random.randf())
		var x := -103+110*r*cos(t)
		var y := -2+90*r*sin(t)+6*r*sin(t*2)
		if y>73:
			continue
		var sz := 0.51+pow(random.randf(),4.7)*3.4
		var h := sz*random.randf_range(0.45,1.28)
		_oval(x,y+0.79,sz*1.31,h*1.03,Color("#efca9b59"))
		_oval(x,y,sz,h,Color("#4827169e") if i%5 else Color("#73402dbb"))
		if sz>3:
			_oval(x-sz*0.18,y-0.21*h,sz*0.69,h*0.69,Color("#36150591"))
	_surface(_outline(crumb),0.83)
	var lines := _outline(crumb)
	for i in lines.size()-1:
		for j in 6:
			var p := lines[i].lerp(lines[i+1],random.randf())
			var mark := random.randf_range(0.4,3.6)
			_oval(p.x+random.randf_range(-3,3),p.y,mark*1.36,mark,Color("#e8ad6995") if j%2 else Color("#71371295"))

func _front_fold() -> void:
	var fold := [-184,183,-121,141,-61,154,-4,101,54,74,94,5,146,12,
		170,-59,218,-41,269,-111,291,-96,264,-21,303,-18,278,59,
		310,89,284,123,248,165,226,157,190,182,98,178,53,203,-41,187,-95,205]
	_fill(fold,Color("#b69265"))
	_fill([-183,183,-124,141,-61,154,21,175,-39,188,-96,204],Color("#ceb186"))
	_fill([-61,154,-3,101,55,74,94,5,145,12,125,72,52,130,40,166,21,176],Color("#d4bb93"))
	_fill([-5,102,54,74,94,6,77,91,35,130,-33,148],Color("#c1a175"))
	_fill([94,6,147,14,170,-59,214,-41,269,-110,287,-94,241,31,166,76,125,72],Color("#dfc298"))
	_fill([268,-109,242,30,191,79,230,-42],Color("#997146"))
	_fill([147,13,171,-58,209,-42,175,-24,188,19,145,49],Color("#b3986b"))
	_fill([304,-20,278,58,246,100,123,89,193,48],Color("#c7a779"))
	_fill([123,88,68,126,-23,171,49,200,103,158,138,137],Color("#d5b78b"))
	_fill([108,174,179,124,282,120,236,161,194,179],Color("#99774e"))
	_fill([100,178,171,126,209,101,190,163],Color("#bd9d6f"))
	_fill([224,158,251,84,276,56,309,89,249,164],Color("#dec395"))
	_ink([-176,180,-122,139,-61,152,-5,99,54,71,94,4,145,10,170,-60,218,-42,269,-112],Color("#694223bd"),3.6)
	_ink([-179,182,-121,141,-61,154,-4,101,54,74,94,5,146,12,170,-59,218,-39,269,-110],Color("#f1d8ac"),3)
	_ink([123,160,186,122,210,102,246,100,273,61],Color("#f3d6a881"),1.9)
	_ink([287,-95,244,33,196,79],Color("#8f6c40b2"),2)
	_ink([305,-20,197,43,125,86,25,137],Color("#f9dfb0b7"),2.5)
	_ink([118,13,143,55,197,66,210,104],Color("#956e44bb"),1.4)
	_ink([85,193,152,137,180,126],Color("#8b643dbc"),1.7)
	_ink([190,162,208,99,235,71],Color("#f6d7a485"),2)
	_fibres(fold,0.97)
