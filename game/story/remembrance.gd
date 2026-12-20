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

func show_item(kind: String) -> void:
	item = kind
	show()
	queue_redraw()
	if reveal:
		reveal.kill()
	modulate.a = 0.0
	reveal = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	reveal.tween_property(self,"modulate:a",1.0,0.22)

func _draw() -> void:
	if not item in ["photo","letter","ring","scarf","ticket"]:
		return
	random.seed = 130014
	var k := minf(size.x/1280.0,size.y/720.0)
	var cy := (size.y-184*k)*0.5
	_tone(Rect2(0,0,size.x,size.y),Color("#070b10a6"),Color("#050a0e78"))
	base = Transform2D(0,Vector2(k,k),0,Vector2(size.x*0.5,cy))
	match item:
		"photo": _photo()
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
	_weather(field,0.96)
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
	_weather(Rect2(-315,-209,630,418),0.59)

func _portrait(role: String, a: float) -> void:
	var anna := role=="anna"
	var boy := role=="emil"
	var dark := _shade(33,a)
	var shade := _shade(92,a)
	var skin := _shade(199,a)
	var light := _shade(229,a)
	var wool := _shade(94 if boy else (66 if anna else 47),a)
	var hem := 230 if role=="karl" else 180
	if anna:
		_oval(-48,9,26,42,_shade(45))
		_oval(-57,21,27,31,_shade(37))
		for i in 9:
			_curve([-62-i,-1,-81-i,18,-67-i,37,-38,46],_shade(110,0.47))
	_fill([-141,hem,-133,119,-117,96,-64,77,-35,57,29,56,81,80,121,96,133,112,148,hem],wool)
	_fill([-134,hem,-123,129,-88,111,-101,119,-110,hem],_shade(23,0.55*a))
	_fill([123,hem,105,126,85,102,122,125,139,hem],_shade(34,0.45*a))
	_fill([-36,61,-26,33,22,34,38,67,4,111],_shade(130,a))
	_fill([-25,48,20,42,31,66,6,100],_shade(172,a))
	_fill([-35,68,1,98,33,66,19,111,4,155,-15,115],_shade(209,a))
	for side in [-1,1]:
		var s: int = side
		_fill([0,98,34*s,62,53*s,76,31*s,122],_shade(224,a))
		_fill([52*s,62,74*s,88,54*s,91,71*s,105,5,174,29*s,110],_shade(138 if boy else 99,a))
		_ink([52*s,63,28*s,115,6,171],_shade(35,0.75*a),2.4)
		for i in 13:
			_ink([s*(79+2*i),127-i*1.9,s*(62+2*i),160-i*1.9],_shade(27,0.24*a),1.0)
	if anna:
		_fill([-61,62,-30,71,8,81,43,70,61,54,65,82,46,99,-9,110,-68,91],_shade(43))
		_curve([-66,75,-32,92,19,107,58,75],_shade(101),5)
		_curve([-62,86,-15,106,26,106,53,87],_shade(72),3)
		_fill([-9,93,-47,104,-54,180,-15,180],_shade(65))
		for i in 6:
			_curve([-40+i*5,103,-54+i*6,148,-45+i*4,145,-52+i*5,177],_shade(48),2)
		_oval(-35,96,29,22,_shade(57))
		_curve([-57,86,-42,82,-20,96,-31,114],_shade(82),4)
	elif boy:
		_fill([-16,92,2,109,24,97,15,136,4,152,-13,123],shade)
		for i in 5:
			_ink([-12+i*6,103,-7+i*5,133],_shade(165,0.69),1.4)
	else:
		_fill([-13,98,0,93,13,101,6,112,13,155,2,172,-7,148,-5,112],dark)
	# Faces are modelled in broad charcoal planes, with a window light to the left.
	for side in [-1,1]:
		_oval(side*49,8,10,18,_shade(146,a))
		_oval(side*51,9,5,10,_shade(99,a))
	_fill([-49,-34,-34,-67,10,-73,43,-51,51,-15,47,17,39,39,23,57,10,67,-11,66,-35,47,-48,15],skin)
	_fill([-44,-33,-28,-58,5,-56,19,-26,5,-9,-18,3,-11,21,-33,37,-44,12],light)
	_fill([31,-51,47,-24,47,16,35,42,10,63,1,61,27,45,35,16,23,6,33,-2],_shade(129,0.70*a))
	_fill([-42,6,-33,17,-10,20,-15,29,-29,31,-41,23],_shade(170,0.69*a))
	_fill([-35,42,-10,53,13,51,29,43,11,62,-7,61,-20,56],_shade(184,0.53*a))
	_ink([-49,-24,-46,18,-36,43,-12,65,-1,66],_shade(37,0.74*a),1.2)
	for s in [-1,1]:
		var brow: float = -14 if anna else -17
		_curve([10*s,brow,23*s,brow-5,29*s,brow-5,38*s,brow+1],_shade(65,a),2.2 if anna else 4.5)
		_curve([10*s,brow+6,21*s,brow,34*s,brow,40*s,brow+10],_shade(130,0.60*a),5.0)
		_fill([10*s,-1,22*s,-5,34*s,-2,24*s,4,15*s,3],_shade(239,a))
		_oval(22*s-1,0,4,4.5,dark)
		_oval(22*s-2.3,-1.6,1.3,1.3,_shade(255,a))
		_curve([9*s,0,15*s,-4,27*s,-7,35*s,-2],dark,2.35 if anna else 1.9)
		_curve([12*s,2,19*s,5,27*s,6,32*s,2],_shade(90,0.70*a),1.15)
		_curve([17*s,6,20*s,8,28*s,8,32*s,6],_shade(131,0.61*a))
		if boy:
			for i in 5:
				_oval((18+i*4)*s,11+sin(12.2*i+s)*4,1.2,1,_shade(75,0.75))
		else:
			_curve([30*s,25,32*s,29,31*s,34,28*s,37],_shade(123,a*0.46))
	_fill([4,-6,6,10,12,21,0,24,-10,19,-3,18],_shade(149,a*0.77))
	_fill([-1,-6,-5,15,-7,17,0,19,3,14],_shade(236,0.87*a))
	_curve([-10,20,-8,24,-5,20,-1,23],_shade(84,a),1.5)
	_curve([1,23,3,19,8,24,11,20],_shade(84,a),1.5)
	var corner := 33 if not boy else 36
	_fill([-18,corner,-6,35,-1,34,4,35,18,corner,9,41,0,43,-8,41],_shade(124,a))
	_curve([-18,corner,-10,39,6,40,18,corner],dark,1.7)
	_curve([-8,42,0,43,6,42,9,40],light,1.5)
	_curve([-7,46,-4,48,3,47,7,46],_shade(109,0.63*a))
	if anna:
		_fill([-54,3,-60,-34,-49,-67,-22,-78,9,-83,36,-77,54,-51,58,-12,49,13,45,-24,16,-52,-5,-36,-37,-25,-45,11,-49,23],_shade(42))
		for i in 10:
			_curve([14+i*1.2,-52-i*2,3,-38-i*4,-62,-41-i,-54,-12+i*1.9],_shade(71+i*2,0.77),1.7)
			_curve([18+i,-53-i*2.3,17+i,-43-i*2.8,49+i,-47-i*2.1,50+i*0.4,-6-i],_shade(81,0.78),1.35)
		_curve([-52,-19,-48,-2,-45,10,-47,28],_shade(57),1.4)
		_curve([41,-29,52,-4,37,9,49,27],_shade(57),1.4)
	else:
		_fill([-50,7,-57,-44,-41,-73,-14,-80,20,-82,39,-71,54,-54,59,-24,49,9,38,-36,15,-42,-13,-49,-39,-31],dark)
		if boy:
			for i in range(6):
				var xx := -42+i*15
				var yy := -30+10*sin(i*3.3)
				_fill([xx,-57,xx+18,-61,xx+15,yy-12,xx+6,yy,xx-3,-43],_shade(41+i*3))
				_curve([xx,-57,xx+3,-39,xx,-31,xx+7,yy],_shade(72),1.4)
		for i in 11:
			_curve([-49-i*0.5,-24-i*2,-46,-85,-22+i*3,-56-i,25+i*1.4,-73+i],_shade(81,0.54*a),1.4)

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
	_print(serial,"1944. 11. 23",20,40,19,blue,true)
	_print(serif,"편도      ·      1인",20,73,15,blue,true)
	_print(serif,"승차권",218,-61,19,blue,true)
	_print(serif,"확인",218,-37,16,blue,true)
	_print(serial,"N° 17413",218,87,16,red,true)
	draw_set_transform_matrix(_frame(217,10,-0.16))
	for radius in [35,31]:
		draw_arc(Vector2.ZERO,radius,0.16,TAU,60,Color(red,0.80),1.7,true)
	_print(serial,"11.23",0,6,16,red,true)
	_ink([-29,-12,28,-12],red,1)
	_ink([-29,12,28,12],red,1)
	draw_set_transform_matrix(base)
	_tone(Rect2(-57,-123,15,246),Color("#804c2900"),Color("#804c291f"),false)
	_tone(Rect2(-42,-123,10,246),Color("#fff2ce44"),Color("#fff2ce00"),false)
	_weather(Rect2(-295,-123,590,246),0.58)
