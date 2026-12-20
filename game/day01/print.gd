extends Control
## The two papers are printed once onto the curved sheets on Anna's work table.
## Their type stays native to the game and needs no external font or illustration.

const INK = Color("332d2b")
const RED = Color("893e31")
const DIM = Color("605440")
const EXTENT = Vector2i(1200, 1536)
var serif: Font
var sans: Font
var heavy: Font
var notice := false
var rng := RandomNumberGenerator.new()

static func make_texture(parent: Node, notes, is_order: bool) -> Texture2D:
	var press := SubViewport.new()
	press.name = "EvacuationOrder" if is_order else "OldNewspaper"
	press.size = EXTENT
	press.disable_3d = true
	press.gui_disable_input = true
	press.render_target_update_mode = SubViewport.UPDATE_ONCE
	parent.add_child(press)
	var page = new()
	page.notice = is_order
	page.serif = notes.serif
	page.sans = notes.sans
	page.heavy = notes.strong
	page.size = EXTENT
	press.add_child(page)
	return press.get_texture()

func _type(face: Font, words: String, y: float, pt: int, color := INK, x := 600.0, bold := false):
	var start := Vector2(roundf(x-face.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x*.5), y)
	if bold:
		draw_string_outline(face, start, words, HORIZONTAL_ALIGNMENT_LEFT, -1, pt, 2, color)
	draw_string(face, start, words, HORIZONTAL_ALIGNMENT_LEFT, -1, pt, color)

func _rule(y, w := 3.0, color := INK, a := 58.0, b := 1142.0):
	draw_line(Vector2(a,y), Vector2(b,y), color, w, true)

func _draw():
	rng.seed = 194411
	draw_rect(Rect2(Vector2.ZERO,EXTENT), Color("ecdfbb") if notice else Color("c4b695"))
	if notice:
		_order()
	else:
		_daily()
	# Creased fibres and small gaps in the ink.
	for i in 2300:
		var p := Vector2(rng.randf()*1200, rng.randf()*1536)
		draw_line(p, p+Vector2(rng.randf_range(1,11),rng.randf_range(-2,2)),Color(.22,.15,.08,rng.randf()*.10),rng.randf_range(.7,2.2))
	for x in [592, 602, 609]:
		draw_line(Vector2(x,0),Vector2(x+3,1536),Color(INK,.045) if x!=602 else Color(1,.94,.84,.19),8.0)
	for y in [773,781,788]:
		_rule(y,8.,Color(INK,.044) if y!=781 else Color(1,.94,.84,.19),0.,1200.)

func _order():
	draw_rect(Rect2(46,49,1108,1435), INK, false, 3.0)
	draw_rect(Rect2(58,60,1084,1412), DIM, false, 1.0)
	_type(sans,"시  청     ·     민 간 방 위 과",158,41)
	_rule(197,3,INK,110,1090)
	_type(serif,"주민 대피령",385,158,RED,600,true)
	_rule(449,6,INK,110,1090)
	_rule(463,2,INK,110,1090)
	_type(heavy,"공장 지대 및 인근 주택가",600,70)
	_type(serif,"해당 구역의 주민은 즉시",739,58)
	_type(serif,"가까운 역으로 모이십시오.",843,58)
	_rule(951,2,DIM,142,1058)
	_type(heavy,"피란 열차 운행",1064,64)
	_type(sans,"역 광장에서 안내를 받으십시오.",1174,45)
	_type(serif,"시  장",1364,58)
	draw_set_transform(Vector2(940,1303),-.16)
	for r in [114,103]:
		draw_arc(Vector2.ZERO,r,0,TAU,80,Color(RED,.84),6,true)
	_type(heavy,"시  청",-18,46,RED,0.)
	_rule(1,4,RED,-89.,89.)
	_type(heavy,"직  인",65,46,RED,0.)
	draw_set_transform(Vector2.ZERO)

func _daily():
	_rule(48,3)
	_type(serif,"아 침 신 문",162,103,INK,600,true)
	_type(heavy,"호    외",130,52,INK,165)
	_type(serif,"전 선 소 식",124,32,INK,995)
	_rule(204,9)
	_rule(220,2)
	_type(serif,"우리 군, 국경을 넘다",369,113,INK,600,true)
	_type(heavy,"지도자, 로젠항 탈환 명령",480,68)
	_rule(536,5)
	_port()
	for column in 5:
		var x := 61+column*220
		if column>0:
			draw_line(Vector2(x-13,985),Vector2(x-13,1478),INK,2.)
		for row in 24:
			var y := 998+row*20
			var end := rng.randi_range(12,18) if row%8==7 else 19
			for k in range(1 if row%8==0 else 0,end):
				draw_rect(Rect2(x+k*10,y, rng.randf_range(5.,9.),rng.randf_range(9.,15.)),Color(INK,rng.randf_range(.55,.92)))
	_rule(1491,3)

# Woodcut of the harbour in the paper, echoing the water on the title screen.
func _port():
	draw_rect(Rect2(63,565,1073,340), Color(INK,.15))
	for i in 90:
		var x := rng.randf_range(84,1004)
		var y := rng.randf_range(579,748)
		_rule(y, rng.randf_range(1,4), Color(INK,.22), x, x+rng.randf_range(20,119))
	for i in 32:
		var x := 65+i*33
		var h := rng.randf_range(12,54)
		draw_rect(Rect2(x,789-h,36,h), Color(INK,.7))
	for spec in [[139.,.68],[315.,.9],[857.,.9],[1012.,.66]]:
		var x: float = spec[0]
		var h: float = spec[1]
		for k in [-1.,1.]:
			draw_line(Vector2(x+34*k,791),Vector2(x,790-142*h),INK,9,true)
			draw_line(Vector2(x-40*k,790-60*h),Vector2(x+23*k,790-114*h),INK,6,true)
		draw_rect(Rect2(x-32,790-152*h,64,37),INK)
		var reach := Vector2(x+(-153 if x>600 else 153),790-204*h)
		draw_line(Vector2(x,790-127*h),reach,INK,10,true)
		draw_line(Vector2(x,790-180*h),reach,INK,3,true)
		draw_line(reach,reach+Vector2.DOWN*81,INK,3,true)
	_rule(791,8,INK,64,1134)
	for i in 270:
		var x := rng.randf_range(67,1039)
		_rule(rng.randf_range(803,903),rng.randf_range(1.4,6),Color(INK,.52),x,x+rng.randf_range(9,90))
	draw_colored_polygon(PackedVector2Array([Vector2(302,748),Vector2(420,765),Vector2(837,760),Vector2(760,841),Vector2(370,841)]),INK)
	draw_rect(Rect2(468,715,240,66),INK)
	for i in 9:draw_rect(Rect2(479+26*i,724,15,16),Color("c4b695"))
	for x in [547,621]:draw_rect(Rect2(x,660,41,59),INK)
	for i in 81:
		_rule(565+i*4.25,1.55,Color("c5b693",.48),64,1136)
	_type(serif,"로  젠  항     전  경",955,31)
