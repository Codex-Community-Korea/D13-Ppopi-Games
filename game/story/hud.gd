extends CanvasLayer

## The only input accepted here is the currently open choice list.
## The chapter director owns the mouse, E/Esc, and closing dialogue.
signal chosen(index: int)

enum PanelKind { NONE, LINE, PAGE, OPTIONS }

const IVORY := Color("#fff8e8")
const AMBER := Color("#edc98c")
const DUSK := Color("#081118")
const INK := Color("#362d24")
const RUST := Color("#a94a32")
const DAYS := ["", "첫날", "둘째 날", "셋째 날", "넷째 날", "다섯째 날",
	"여섯째 날", "일곱째 날", "여덟째 날", "아홉째 날"]
const NUMBERS := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6]
const NUMPAD := [KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4, KEY_KP_5, KEY_KP_6]
var sans := SystemFont.new()
var bold := SystemFont.new()
var serif := SystemFont.new()
var digits := SystemFont.new()
var info: Control
var card: Control
var flash: Control
var status: Array = []
var kind := PanelKind.NONE
var headline := ""
var prose := ""
var options: Array = []
var rows: Array[Rect2] = []
var cursor := 0
var notice := ""
var flash_tween: Tween
var card_tween: Tween
var manual_line := true
var page_action := "덮기"
var short_cut := ""
var deadline := -1

func _ready() -> void:
	layer = 2
	sans.font_names = PackedStringArray(["Malgun Gothic", "맑은 고딕", "Apple SD Gothic Neo", "Noto Sans CJK KR", "Noto Sans KR"])
	bold.font_names = sans.font_names
	bold.font_weight = 700
	serif.font_names = PackedStringArray(["Batang", "바탕", "AppleMyungjo", "Noto Serif CJK KR", "Noto Serif KR", "Malgun Gothic"])
	digits.font_names = PackedStringArray(["Georgia", "Cambria", "Times New Roman"])
	info = _canvas("Trail", _paint_hud)
	card = _canvas("Reading", _paint_panel)
	flash = _canvas("Notice", _paint_flash)
	flash.hide()
	card.hide()
	set_process_input(false)

func _canvas(node_name: String, draw_fn: Callable) -> Control:
	var c := Control.new()
	c.name = node_name
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.draw.connect(draw_fn)
	c.resized.connect(c.queue_redraw)
	return c

func hud(day: int, objective: String, prompt: String, threat: float, seconds: int, items: String) -> void:
	var snapshot := [day, objective, prompt, roundi(clampf(threat, 0, 1)*80), seconds, items]
	if status != snapshot:
		status = snapshot
		info.visible = day > 0 and kind == PanelKind.NONE
		info.queue_redraw()

func show_line(speaker: String, body: String, manual: bool = true) -> void:
	manual_line = manual
	_present(PanelKind.LINE, speaker, body)

func show_page(title: String, body: String) -> void:
	_present(PanelKind.PAGE, title, body)

func show_choices(title: String, choices: Array) -> void:
	if choices.is_empty():
		clear_panel()
		return
	options = choices.slice(0, 6)
	cursor = 0
	deadline = -1
	rows.clear()
	_present(PanelKind.OPTIONS, title, "")
	set_process_input(true)

func decision_time(remaining: float) -> void:
	var ticks := maxi(0, ceili(remaining*10.0))
	if kind == PanelKind.OPTIONS and ticks != deadline:
		deadline = ticks
		card.queue_redraw()

func _present(next: PanelKind, title: String, text: String) -> void:
	set_process_input(false)
	var same := next == kind
	kind = next
	headline = title
	prose = text
	info.hide()
	if next == PanelKind.PAGE:
		flash.hide()
	card.show()
	card.queue_redraw()
	if card_tween:
		card_tween.kill()
	card.modulate.a = 1 if same else 0
	if not same:
		card_tween = create_tween()
		card_tween.tween_property(card, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_SINE)

func clear_panel() -> void:
	set_process_input(false)
	kind = PanelKind.NONE
	card.hide()
	info.visible = not status.is_empty() and status[0] > 0
	rows.clear()
	options.clear()

func toast(text: String) -> void:
	if flash_tween:
		flash_tween.kill()
	if text.is_empty():
		flash.hide()
		return
	notice = text
	flash.modulate.a = 0
	flash.show()
	flash.queue_redraw()
	flash_tween = create_tween()
	flash_tween.tween_property(flash, "modulate:a", 1.0, 0.16)
	flash_tween.tween_interval(clampf(1.1 + text.length()*0.065, 2.0, 5.0))
	flash_tween.tween_property(flash, "modulate:a", 0.0, 0.55)
	flash_tween.tween_callback(flash.hide)

func _input(event: InputEvent) -> void:
	if kind != PanelKind.OPTIONS or not visible:
		return
	var answer := -1
	if event is InputEventKey:
		if not event.pressed or event.echo or event.alt_pressed or event.ctrl_pressed or event.meta_pressed:
			return
		var code: int = event.keycode if event.keycode else event.physical_keycode
		match code:
			KEY_UP, KEY_LEFT, KEY_W, KEY_A:
				cursor = wrapi(cursor - 1, 0, options.size())
			KEY_DOWN, KEY_RIGHT, KEY_S, KEY_D:
				cursor = (cursor + 1) % options.size()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				answer = cursor
			_:
				answer = maxi(NUMBERS.find(code), NUMPAD.find(code))
				if answer < 0 or answer >= options.size():
					return
	elif event is InputEventMouseMotion or event is InputEventMouseButton:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			return
		if event is InputEventMouseButton and (not event.pressed or event.button_index != MOUSE_BUTTON_LEFT):
			return
		var index := -1
		for i in rows.size():
			if rows[i].has_point(event.position):
				index = i
				break
		if index == -1:
			return
		cursor = index
		if event is InputEventMouseButton:
			answer = cursor
	else:
		return
	get_viewport().set_input_as_handled()
	if answer >= 0:
		clear_panel()
		chosen.emit(answer)
	else:
		card.queue_redraw()

func _width(font: Font, text: String, px: int) -> float:
	return ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)

func _type(c: Control, font: Font, text: String, x: float, y: float, px: int,
		color: Color, align := 0.0, shadow := true) -> void:
	if text == "":
		return
	var offset := 0.0 if is_zero_approx(align) else align * _width(font, text, px)
	var origin := Vector2(roundf(x - offset), roundf(y))
	if shadow:
		c.draw_string_outline(font, origin + Vector2(0,1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 4, Color(0,0,0,0.48))
	c.draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)

func _fit(font: Font, text: String, width: float, px: int) -> int:
	while px > 14 and _width(font, text, px) > width:
		px -= 1
	return px

func _wrap(font: Font, text: String, width: float, px: int) -> PackedStringArray:
	var lines := PackedStringArray()
	for paragraph in text.split("\n"):
		if _width(font, paragraph, px) <= width:
			lines.append(paragraph)
			continue
		var line := ""
		for word in paragraph.split(" ", false):
			var joined := word if line.is_empty() else line + " " + word
			if _width(font, joined, px) <= width:
				line = joined
			else:
				if not line.is_empty():
					lines.append(line)
				line = word
				if _width(font, word, px) > width:
					line = ""
					for ch in word:
						if _width(font, line + ch, px) > width:
							lines.append(line)
							line = ""
						line += ch
		lines.append(line)
	return lines

func _fade(c: Control, r: Rect2, a: Color, b: Color, vertical := true) -> void:
	c.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x,r.position.y), r.end, Vector2(r.position.x,r.end.y)]),
		PackedColorArray([a, a if vertical else b, b, b if vertical else a]))

func _key(c: Control, center: Vector2, text: String) -> void:
	var w := maxf(29, _width(bold, text, 15) + 12)
	var r := Rect2(center.x-w/2.0,center.y-13,w,26)
	c.draw_rect(r, Color(DUSK, 0.7))
	c.draw_rect(r, Color(IVORY, 0.82), false, 1)
	c.draw_line(Vector2(r.position.x,r.end.y+2), r.end+Vector2(0,2), Color(IVORY,0.45))
	_type(c, bold, text, center.x, center.y+5, 15, IVORY, 0.5, false)

func _ribbon(c: Control, x: float, y: float, w: float, h: float) -> void:
	var dark := Color(DUSK, 0.78)
	c.draw_rect(Rect2(x-w*0.5, y-h*0.5, w, h), dark)
	_fade(c, Rect2(x-w*0.5-60, y-h*0.5, 60, h), Color(DUSK, 0), dark, false)
	_fade(c, Rect2(x+w*0.5, y-h*0.5, 60, h), dark, Color(DUSK, 0), false)

func _paint_hud() -> void:
	if status.is_empty() or status[0] <= 0:
		return
	var day: int = status[0]
	var goal: String = status[1]
	var prompt: String = status[2]
	var threat: float = float(status[3])/80.0
	var seconds: int = status[4]
	var items: String = status[5]
	var w := info.size.x
	var h := info.size.y
	var edge := maxf(44, w*0.0375)
	var middle := w*0.5
	_fade(info, Rect2(0,0,w,152), Color(DUSK,0.67), Color(DUSK,0))
	var date := "11월 %d일" % (16 + day)
	_type(info, bold, date, edge, 50, 16, AMBER)
	var line_start := edge + _width(bold, date, 16) + 12
	info.draw_line(Vector2(line_start,44),Vector2(line_start+30,44),Color(AMBER,0.7),1)
	_type(info, sans, DAYS[day] if day < DAYS.size() else "", line_start + 42, 50, 16, IVORY)
	if goal != "":
		var goal_lines := _wrap(bold,goal,middle-edge-140,21)
		for i in goal_lines.size():
			_type(info, bold, goal_lines[i], edge, 84+29*i, 21, IVORY)
	var items_height := 0
	if items != "":
		var bits := _wrap(sans,items,middle-edge-155,17)
		for i in bits.size():
			_type(info, sans, bits[i], w-edge, 50+25*i, 17, IVORY, 1)
		items_height = (bits.size()-1)*25
		if "/" in items and items.length() < 15:
			_backpack(Vector2(w-edge-_width(sans, bits[0], 17)-23,43))
	if seconds >= 0:
		var time := "%02d:%02d" % [floori(seconds/60.0), seconds % 60]
		var urgency := Color("#ffa17d") if seconds < 30 else IVORY
		_type(info, digits, time, w-edge, 85 + items_height, 25, urgency, 1)
	if threat > 0:
		_awareness(middle, 49, threat)
	if day==1 and goal=="다리 앞 수레까지 가기" and prompt.is_empty():
		var keys := "W A S D   걷기       마우스   둘러보기       E   조사       H   조작법"
		_ribbon(info,middle,h-71,_width(sans,keys,17)+42,44)
		_type(info,sans,keys,middle,h-65,17,IVORY,0.5)
	if prompt != "":
		var label := prompt.trim_prefix("[E] ").trim_prefix("E  ")
		var px := _fit(bold, label, w-192, 20)
		var width := _width(bold, label, px)+45
		var y := h - 94
		_ribbon(info, middle, y, width + 18, 48)
		_key(info, Vector2(middle-width/2+15,y), "E")
		_type(info, bold, label, middle-width/2+43, y+7, px, IVORY)

func _backpack(pos: Vector2) -> void:
	var outline := PackedVector2Array([Vector2(-9,-4), Vector2(-6,-8), Vector2(6,-8),
		Vector2(9,-4), Vector2(9,8), Vector2(-9,8), Vector2(-9,-4)])
	var flap := PackedVector2Array([Vector2(-9,-4), Vector2(-6,0), Vector2(6,0), Vector2(9,-4)])
	for i in outline.size():
		outline[i] += pos
	for i in flap.size():
		flap[i] += pos
	info.draw_colored_polygon(outline,Color(DUSK,0.65))
	info.draw_arc(pos-Vector2(0,8),3,PI,TAU,12,AMBER,1.4,true)
	info.draw_polyline(outline,AMBER,1.4,true)
	info.draw_polyline(flap,AMBER,1.2,true)
	for i in [-5,5]:
		var center := pos+Vector2(i,0)
		info.draw_line(center-Vector2(0,2),center+Vector2(0,4),AMBER,2,true)

func _awareness(x: float, y: float, amount: float) -> void:
	var tint := AMBER.lerp(Color("#ff704e"), clampf(1.8*amount-0.55,0,1))
	var eye := Vector2(x,y)
	for dir in [-1.0,1.0]:
		var start := eye + Vector2(25*dir,0)
		info.draw_line(start,start + Vector2(75*dir,0),Color(DUSK,0.85),5)
		info.draw_line(start,start + Vector2(75*dir,0),Color(IVORY,0.5),1)
		info.draw_line(start,start + Vector2(75*amount*dir,0),tint,3)
		var lid := PackedVector2Array()
		for step in range(-16,17,2):
			lid.append(eye+Vector2(step,(1.0-pow(float(step)/16,2))*(5.0+amount*5.5)*dir))
		info.draw_polyline(lid,Color(DUSK,0.7),4,true)
		info.draw_polyline(lid,tint,1.7,true)
	info.draw_circle(eye, 3.0+amount*2, tint, true, -1, true)

func _paint_flash() -> void:
	var x := flash.size.x*0.5
	var y := 36.0 if kind == PanelKind.PAGE else 145.0
	var lines := _wrap(sans, notice, minf(840,flash.size.x-180), 19)
	var width := 0.0
	for line in lines:
		width = maxf(width, _width(sans, line, 19))
	_ribbon(flash,x,y+(lines.size()-1)*14,width+26,44+28*(lines.size()-1))
	for i in lines.size():
		_type(flash,sans,lines[i],x,y+7+i*28,19,IVORY,0.5)

func _paint_panel() -> void:
	var w := card.size.x
	var h := card.size.y
	match kind:
		PanelKind.LINE:
			_dialogue(w,h)
		PanelKind.OPTIONS:
			_decision(w,h)
		PanelKind.PAGE:
			_reading(w,h)

func _dialogue(w: float, h: float) -> void:
	var size := 25
	var width := minf(w-256, 900)
	var lines := _wrap(bold,prose,width,size)
	if lines.size() > 2:
		size = 22
		lines = _wrap(bold,prose,width,size)
	var first := h-73.0-(lines.size()-1)*(size+11)
	var cx := w*0.5
	_fade(card,Rect2(0,first-139,w,h-first+139),Color(DUSK,0),Color(DUSK,0.90))
	if headline != "":
		_type(card,bold,headline,cx,first-43,18,AMBER,0.5)
		var dx := _width(bold,headline,18)*0.5+14
		_fade(card,Rect2(cx-dx-44,first-50,44,1), Color(AMBER,0),AMBER,false)
		_fade(card,Rect2(cx+dx,first-50,44,1),AMBER,Color(AMBER,0),false)
	for i in lines.size():
		_type(card,bold,lines[i],cx,first+i*(size+11),size,IVORY,0.5)
	if not manual_line:
		return
	_key(card,Vector2(w-75,h-81),"E")
	card.draw_colored_polygon(PackedVector2Array([Vector2(w-49,h-87),Vector2(w-42,h-81),Vector2(w-49,h-75)]),AMBER)

func _decision(w: float, h: float) -> void:
	rows.clear()
	var width := minf(590,w-160)
	var x := w-width-75
	var row_h := 56.0
	var y := h-106-options.size()*row_h
	var titles := _wrap(serif, headline, width-24, 27)
	var first := y - 34 - 36*(titles.size()-1)
	_fade(card,Rect2(0,0,w,h),Color(DUSK,0.04),Color(DUSK,0.90),false)
	_fade(card,Rect2(0,first-115,w,h-first+115),Color(DUSK,0),Color(DUSK,0.48))
	for i in titles.size():
		_type(card,serif,titles[i],x+9,first+i*36,27,IVORY)
	for i in options.size():
		var bounds := Rect2(x,y+row_h*i,width,row_h)
		rows.append(bounds)
		var selected := i == cursor
		var center := bounds.get_center().y
		_fade(card,Rect2(x,bounds.position.y,width,1),Color(IVORY,0.35),Color(IVORY,0.03),false)
		if selected:
			_fade(card,bounds,Color("#e9d7b4"),Color("#e9d7b4cd"),false)
			card.draw_colored_polygon(PackedVector2Array([Vector2(x-16,center-6),Vector2(x-9,center),Vector2(x-16,center+6)]),AMBER)
		_type(card,digits,str(i+1),x+25,center+7,20,INK if selected else AMBER,0.5,false)
		card.draw_line(Vector2(x+50,center-9),Vector2(x+50,center+9),Color(INK if selected else AMBER,0.52),1)
		var text := str(options[i])
		var px := _fit(bold,text,width-88,20)
		_type(card,bold,text,x+70,center+7,px,INK if selected else IVORY,0,false)
	_fade(card,Rect2(x,h-106,width,1),Color(IVORY,0.44),Color(IVORY,0.03),false)
	_type(card,sans,"방향키로 이동     Enter 선택",x+6,h-61,16,Color(IVORY,0.83))

	if deadline >= 0:
		_type(card,bold,"%.1f초" % (deadline/10.0),x+width,h-61,19,AMBER,1.0)

func _reading(w: float, h: float) -> void:
	card.draw_rect(Rect2(0,0,w,h),Color("#080e13bc"))
	var official := "통지" in headline or "전사" in headline or "유가족께서는" in prose
	var plain := official or "편지" in headline or "안내" in headline or "약도" in headline
	var words := prose
	var slip := ""
	if headline.begins_with("11월 17일") and "\n\n전사 일자" in prose:
		var split_at := prose.find("\n\n전사 일자")
		words = prose.substr(0,split_at)
		slip = prose.substr(split_at+2)
	var size := 21 if "약도" in headline else 23
	var width := minf(710, w-166)
	var usable := width-142
	var lines := _wrap(serif,words,usable,size)
	var spacing := 36
	var height := minf(554,h-146)
	while lines.size()*spacing > height-156 and size > 16:
		size -= 1
		spacing -= 2
		lines = _wrap(serif,words,usable,size)
	var rect := Rect2(roundf((w-width)*0.5),roundf((h-height)*0.5)-8,width,height)
	var p := rect.position
	var end := rect.end
	var left := p.x+79
	_paper(rect, plain)
	if not plain:
		for i in floori((height-115)/spacing):
			var row := p.y+155+i*spacing
			card.draw_line(Vector2(p.x+42,row),Vector2(end.x-27,row),Color("#59695c4e"),1)
	if headline != "":
		_type(card,serif,headline,left,p.y+78,_fit(serif,headline,usable-68,31),INK,0,false)
		card.draw_line(Vector2(left,p.y+99),Vector2(end.x-56,p.y+99),Color(INK,0.63),1)
		if official:
			_stamp(Vector2(end.x-92,p.y+63))
		elif "편지" in headline and _width(serif,headline,31)<usable-116:
			_postmark(Vector2(end.x-92,p.y+63))
	for i in lines.size():
		var line := lines[i]
		_type(card,serif,line,left,p.y+145+i*spacing,size,INK,0,false)
	if "약도" in headline and lines.size() <= 6:
		_map_sketch(p+Vector2(188,height-98))
	elif end.y - (p.y+145+(lines.size()-1)*spacing)>178 and not prose.strip_edges().is_empty():
		_notebook(end-Vector2(176,109))
	if not slip.is_empty():
		_date_slip(p+Vector2(30,height-165),slip)
	var span := _width(sans,page_action,17)
	_key(card,Vector2(end.x-31-span,end.y+45),"E")
	_type(card,sans,page_action,end.x,end.y+51,17,IVORY,1)
	if not short_cut.is_empty():
		_type(card,sans,short_cut,p.x,end.y+51,17,IVORY)

func _paper(r: Rect2, plain: bool) -> void:
	var base := Color("#ebdfc4") if plain else Color("#e6d3ad")
	var start := r.position
	var finish := r.end
	var fold := 29.0
	var edge := PackedVector2Array([start,Vector2(finish.x,start.y),finish-Vector2(0,fold),finish-Vector2(fold,0),Vector2(start.x,finish.y)])
	for i in range(10):
		card.draw_colored_polygon(Transform2D(0,Vector2(2,3+i))*edge,Color(0.02,0.01,0,0.09))
	card.draw_colored_polygon(edge,base)
	_fade(card,Rect2(start.x,start.y,72,r.size.y),Color("#774f2b39"),Color("#774f2b00"),false)
	_fade(card,Rect2(start.x,start.y,r.size.x,90),Color("#fff6cd63"),Color("#fff6cd00"))
	var noise := RandomNumberGenerator.new()
	noise.seed = 171119
	for i in 1250:
		var pos := start + Vector2(noise.randf_range(0,r.size.x-12),noise.randf_range(0,r.size.y))
		if finish.x-pos.x + finish.y-pos.y < fold+9:
			continue
		var grain := Color("#79553e17") if i%2 else Color("#ffface30")
		card.draw_line(pos,pos + Vector2(noise.randf_range(0.5,7),noise.randf_range(-0.5,0.5)),grain,1)
	for i in 45:
		var pos := start + Vector2(noise.randf_range(0,r.size.x-12),noise.randf_range(0,r.size.y-12))
		card.draw_circle(pos,noise.randf_range(0.5,2),Color("#80583723"))
	if plain:
		for t in [0.33,0.66]:
			var pos: float = start.y+r.size.y*t
			_fade(card,Rect2(start.x,pos-16,r.size.x,16),Color(INK,0),Color(INK,0.066))
			_fade(card,Rect2(start.x,pos,r.size.x,18),Color("#ffffff38"),Color("#ffffff00"))
	else:
		card.draw_line(start+Vector2(60,0),Vector2(start.x+60,finish.y),Color(RUST,0.42))
		for i in range(5):
			var pos := start+Vector2(18,44+i*(r.size.y-88)*0.25)
			card.draw_circle(pos,4.3,Color("#ad8f60"),true,-1,true)
			card.draw_circle(pos,3.5,Color("#30261e"),true,-1,true)
			card.draw_line(pos-Vector2(7,6),pos,Color("#927259"),1,true)
	card.draw_colored_polygon(PackedVector2Array([finish-Vector2(fold,0),finish-Vector2(fold+6,fold+3),finish-Vector2(0,fold)]),Color("#72582c66"))
	card.draw_colored_polygon(PackedVector2Array([finish-Vector2(fold,0),finish-Vector2(fold,fold),finish-Vector2(0,fold)]),Color("#f4e9d1"))

func _stamp(pos: Vector2) -> void:
	if has_meta("day09_print"):
		preload("res://home/print09.gd").seal(self,pos)
		return
	var tint := Color(RUST,0.73)
	card.draw_arc(pos,25,0.20,TAU,80,tint,2.4,true)
	card.draw_arc(pos,21,0.05,TAU-0.09,70,tint,1,true)
	for i in range(8):
		var dir := Vector2.from_angle(float(i)*TAU/8-0.12)
		card.draw_line(pos+dir*8,pos+dir*15,tint,2,true)
	card.draw_circle(pos,5,tint,false,2,true)


# Fine, uneven strokes in the margins. Pages are dated by the director.
func _pencil(origin: Vector2, points: Array, alpha := 0.71) -> void:
	var trace := PackedVector2Array()
	var sketch := PackedVector2Array()
	for i in points.size():
		var p: Vector2 = origin+Vector2(points[i][0],points[i][1])
		trace.append(p)
		sketch.append(p+Vector2(sin(p.y*0.9),cos(p.x*0.2))*1.65)
	var lead := Color("#474338")
	card.draw_polyline(sketch,Color(lead,alpha*0.35),1.25,true)
	card.draw_polyline(trace,Color(lead,alpha),1.25,true)

func _postmark(origin: Vector2) -> void:
	var color := Color("#51493984")
	card.draw_arc(origin,26,-0.39,TAU-0.59,54,color,1.5,true)
	card.draw_arc(origin,22,0.46,TAU+0.40,54,color,0.85,true)
	for n in range(3):
		var wave := PackedVector2Array()
		for i in range(-88,12,2):
			wave.append(origin+Vector2(i,3.0*sin(i*0.14)+i*0.21+n*5-6))
		card.draw_polyline(wave,color,1.45,true)

func _notebook(o: Vector2) -> void:
	if "배낭" in headline or "엄마 가방" in headline:
		# Thread, eye of a needle and stitched seam.
		_pencil(o, [[-116,17],[-102,24],[-87,26],[-74,24],[-63,14],[-58,4],[-58,-4],[-63,-8],[-68,-6],[-73,3],[-72,12],[-66,21],[-49,27],[-35,25],[-16,13],[3,-12],[21,-23],[38,-25],[53,-20],[63,-11],[65,-5],[63,0],[58,1],[53,-3],[53,-9],[58,-15]])
		_pencil(o, [[-64,40],[-37,22],[59,-9],[63,-8],[62,-5],[-64,40]],0.92)
		_pencil(o, [[-66,36],[51,-7]],0.68)
		for i in 12:
			_pencil(o+Vector2(14*i,0),[[-104,48],[-98,47]],0.45)
		return
	if not headline.begins_with("11월"):
		return
	if "17일" in headline:
		_pencil(o,[[-162,4],[-122,6],[-98,4],[-44,7],[9,6],[51,8],[111,8]],0.58)
		_pencil(o,[[-70,8],[-76,2],[-91,1],[-88,-2],[-61,-3],[-58,2],[-64,8]])
		_pencil(o,[[-78,-4],[-78,-31],[-77,-4]],0.90)
		_pencil(o,[[-76,-29],[-68,-22],[-62,-14],[-61,-7],[-76,-7]])
		_pencil(o,[[-80,-23],[-90,-6],[-80,-7]])
		for n in range(4):
			_pencil(o+Vector2(3*n,0),[[-74,-13+n*2],[-72,-11+n*2]],0.64)
		for shift in [Vector2(0,0),Vector2(-24,-16),Vector2(34,3)]:
			_pencil(o+shift,[[7,-34],[11,-35],[17,-33],[23,-28],[24,-32],[28,-36],[35,-37]],0.87)
		for i in 22:
			var p := o+Vector2(-120+sin(i*2.7)*90+100,13+fmod(19*i,41))
			_pencil(p, [[-7,1],[5,-1],[13,0]],0.41)
	elif "18일" in headline:
		for path in range(2):
			for n in 4:
				var scale := 1.0 if path == 0 else 0.79
				var shoe := o+Vector2(-129+n*49+path*13,32+path*33-n*24)
				var side := 1 if n%2==1 else -1
				_pencil(shoe,[[-8*scale,0],[-7,-6],[2,-12],[9,-12],[10,-7],[6,-3],[0,0],[-8*scale,0]],0.53)
				_pencil(shoe, [[-15,5+side],[-9,2],[-6,5],[-10,9+side],[-15,5+side]],0.63)
	elif "19일" in headline:
		_pencil(o,[[-153,0],[-138,-8],[-130,-9],[-91,-27],[-66,-17],[-55,-18],[-19,3],[12,11]],0.6)
		_pencil(o,[[-108,7],[-93,10],[-39,-13],[-25,-11],[4,-24],[27,-11],[43,-6],[81,-16],[115,1]],0.53)
		_pencil(o,[[-105,25],[-78,31],[-44,24],[-37,31],[-25,28],[-5,33],[20,23],[38,29],[92,22]])
		_pencil(o,[[-35,23],[-35,1],[-19,-14],[-4,2],[-4,30]])
		_pencil(o,[[-39,1],[-18,-52],[1,4],[-39,1]])
		_pencil(o,[[-35,-5],[-21,-42],[-28,-5],[-18,-7],[-24,-5],[-18,-19]],0.5)
		_pencil(o,[[-18,-53],[-18,-65]])
		card.draw_arc(o+Vector2(-20,13),8,0,TAU,24,Color("#575246b2"),1.4,true)
		_pencil(o,[[-19,7],[-20,13],[-14,16]])
		for i in 4:
			var x := 14+19*i
			_pencil(o,[[x-10,19],[x,11+i%2*3],[x+9,18],[x+7,18],[x+7,26],[x-9,28],[x-9,18],[x+6,18]])
	elif "22일" in headline:
		_burial_route(o)
	elif "23일" in headline and "골" in prose:
		_pencil(o,[[-87,37],[6,33],[53,37],[11,42],[-60,42],[-71,36]],0.47)
		card.draw_arc(o,34,0,TAU,52,Color("#575143c2"),1.7,true)
		_pencil(o,[[-30,-12],[-17,-4],[-2,-16],[14,-6],[12,13],[0,20],[-17,11],[-17,-4]])
		_pencil(o,[[-1,-17],[0,-33]])
		_pencil(o,[[14,-6],[30,-15]])
		_pencil(o,[[12,13],[28,18]])
		_pencil(o,[[-17,11],[-24,24]])
		_pencil(o,[[0,20],[6,32]])
	elif "24일" in headline:
		_pencil(o,[[-75,57],[3,-18],[85,49]])
		_pencil(o,[[-39,53],[4,-20],[48,54]])
		for i in 8:
			var span := 4+i*i
			_pencil(o, [[-span,-16+i*i*1.25],[span,-17+i*i*1.27]],0.5)
		_pencil(o,[[-117,-15],[-50,-28],[-29,-25],[5,-27],[19,-37],[87,-10]],0.62)
		for i in 4:
			var x := -84+29*i
			var y := -57+9*i
			_pencil(o,[[x,20-13*i],[x+4,y],[x+10,y+3],[x-6,y+1]])

func _burial_route(o:Vector2):
	var ink:=Color("#464336c7")
	_pencil(o,[[-35,41],[-27,32],[-28,15],[-47,-3],[-30,6],[-37,-17],[-23,5],[-13,-14],[-16,5],[-4,-3],[-19,17],[-18,34],[-10,41]])
	for i in 11:
		_pencil(o+Vector2(14,35-i*7),[[0,2],[1,-2]])
	for i in 6:
		_pencil(o+Vector2(7-i*7,-35),[[2,1],[-2,0]])
	_pencil(o,[[-39,-34],[-40,-53],[-32,-54],[-32,-35],[-39,-34]])
	_type(card,serif,"11",o.x+24,o.y+8,17,ink,0.5,false)
	_type(card,serif,"6",o.x-12,o.y-43,17,ink,0.5,false)
	_type(card,serif,"17",o.x-81,o.y-28,22,ink,0.5,false)

func _map_sketch(o: Vector2) -> void:
	if "열한 걸음" in prose and "왼쪽" in prose:
		_burial_route(o+Vector2(123,0))
		_type(card,serif,"뒷문",o.x+123,o.y+61,16,Color("#464336c7"),0.5,false)
		return
	if has_meta("day09_print"):
		preload("res://home/print09.gd").sketch(self,o)
		return
	_pencil(o,[[-108,-15],[-104,-65],[-79,-78],[-52,-62],[-53,-16],[-107,-15]])
	_pencil(o,[[-107,-55],[-48,-55],[-82,-80],[-112,-55]])
	_pencil(o,[[-86,-16],[-86,-35],[-74,-35],[-74,-16]])
	for x in [-97,-66]:
		_pencil(o+Vector2(x,-45), [[-3,-3],[4,-3],[4,3],[-3,3],[-3,-3],[-3,3],[4,-3]])
	_pencil(o,[[-107,5],[-47,3],[-47,-4],[-41,-5],[-41,10],[-46,10],[-47,4]])
	_pencil(o,[[-10,2],[-9,-6],[-4,-6],[-3,10],[-10,10],[-10,2],[80,3]])
	_pencil(o,[[-75,-22],[-26,-22],[-26,26],[57,25],[51,20],[57,26],[53,32]],0.46)
	_type(card,serif,"뒷문",o.x-26,o.y+56,18,Color("#494136bc"),0.5,false)
	_pencil(o,[[82,28],[125,22],[153,26],[171,24]])
	_pencil(o,[[96,26],[109,18],[109,-9],[94,-25],[76,-31],[96,-31],[82,-52],[108,-27],[101,-74],[117,-34],[139,-62],[133,-41],[162,-55],[132,-30],[124,-17],[123,12],[136,23]],0.82)
	_pencil(o,[[104,20],[116,7],[112,-40],[118,-24],[113,19]],0.5)
	for i in 17:
		_pencil(o+Vector2(166+i*13,-4+5*cos(i*0.6)),[[1,1],[8,0]],0.8)
	_type(card,serif,"17",o.x+270,o.y-22,24,Color("#494136c8"),0.5,false)
	_pencil(o,[[375,8],[400,0],[421,5],[418,13],[393,20],[375,8]])
	_pencil(o,[[395,-1],[394,-33],[402,-32],[403,10],[395,11],[394,-2]],0.86)

func _date_slip(origin: Vector2, date: String) -> void:
	var height := 102.0
	var width := 360.0
	card.draw_rect(Rect2(origin+Vector2(4,7),Vector2(width,height)), Color("#180d042d"))
	card.draw_rect(Rect2(origin,Vector2(width,height)), Color("#efe5cf"))
	_fade(card,Rect2(origin,Vector2(width,height)), Color(INK,0.13),Color(INK,0))
	for y in range(4,100,8):
		card.draw_circle(origin+Vector2(0,y),1.9,Color("#dec79b"))
	for y in [25,78]:
		card.draw_line(origin+Vector2(22,y),origin+Vector2(338,y), Color(INK,0.35),0.8)
	_stamp(origin+Vector2(311,51))
	_type(card,serif,date,origin.x+25,origin.y+59,_fit(serif,date,247,19),INK,0,false)
