extends Control

# Emil's own words carry the transitions. No story records are created here.
const LINES = [
	[.56,3.88, "신문엔 매일 우리가 이기고 있다고 나왔다."],
	[4.03,8.12, "그러다 우리 동네에도 대피령이 내렸다."],
	[8.52,13.96, "엄마랑 역까지 걸어가는 내내 사이렌이 울렸다."],
	[14.94,19.74, "기차에서 며칠 밤을 보냈다."],
	[21.51,25.92, "자다 깨면 엄마가 옆에 있나 먼저 봤다."],
	[26.62,30.44, "오늘 아침, 기차에서 내려 이 줄에 섰다."],
	[30.66,34.72, "다리 건너 학교에서 재워 준다고 했다."]
]
const IVORY = Color("fff4df")
const GOLD = Color("e5bc83")
var notes
var now := 0.
var left := 0.
var progress := 0.
var prompt := 0.
var paused := false
var opacity := 0.
var current := ""
var gradient := GradientTexture2D.new()

func setup(field_notes):
	notes=field_notes
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gradient.gradient=Gradient.new()
	gradient.gradient.colors=PackedColorArray([Color(.023,.038,.044,.0),Color(.022,.027,.032,.72)])
	gradient.fill_to=Vector2.DOWN

func sync(time,remaining,hold,in_pause):
	now=time
	left=remaining
	paused=in_pause
	progress=hold
	if hold>0:prompt=now+2.1
	current=""
	for cue in LINES:
		if cue[0]<time and time<cue[1]:
			current=cue[2]
			opacity=smoothstep(cue[0],cue[0]+.26,time)*(1.-smoothstep(cue[1]-.34,cue[1],time))
			break
	queue_redraw()

func _line(font,words,x,y,pt,col,anchor=.5):
	var width=font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
	var pos=Vector2(roundf(x-anchor*width),roundf(y))
	draw_string_outline(font,pos,words,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,5,Color(.016,.021,.025,.61*col.a))
	draw_string(font,pos,words,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,col)

func _draw():
	if not notes:return
	var h=size.y
	var w=size.x
	var mid=w*.5
	var crop=clampf((h-w/2.13)*.5,45.,h*.43)
	var bars=roundf(crop*smoothstep(0.,.97,left))
	if bars>0.:
		draw_rect(Rect2(0,0,w,bars),Color.BLACK)
		draw_rect(Rect2(0,h-bars,w,bars),Color.BLACK)
	if current!="":
		var y=h-bars+minf(39.,bars*.5+8.)
		draw_texture_rect(gradient,Rect2(0,h-bars-168,w,168),false,Color(1,1,1,.44*opacity))
		_line(notes.strong,current,mid,y,23,Color(IVORY,opacity))
		if now<4.1:_line(notes.strong,"에밀 바우어    ·    열다섯 살",mid,h-bars-22.,17,Color(GOLD,opacity))
	if now>10.15 and now<14.31:
		var f=smoothstep(10.15,10.68,now)*(1.-smoothstep(13.61,14.31,now))
		var x=w*.068-7*(1.-f)
		var y=bars+66.
		draw_line(Vector2(x,y),Vector2(x+33.,y),Color(GOLD,f),1.6)
		_line(notes.serif,"1944년 11월",x+48.,y+8.,23,Color(IVORY,f),0)
		_line(notes.sans,"고향의 공장 지대",x+48.,y+40.,17,Color(IVORY,f),0)
	if paused:
		draw_rect(Rect2(Vector2.ZERO,size),Color(.019,.027,.033,.73))
		_line(notes.serif,"잠시 멈춤",mid,h*.49,32,IVORY)
		_line(notes.sans,"Esc    계속 보기",mid,h*.49+47.,18,GOLD)
	var strength=1. if paused else maxf(1.-smoothstep(4.01,4.79,now),smoothstep(0.,.44,prompt-now))
	if strength>0. and (left>1. or paused):
		var y=h-maxf(22.,bars*.45)
		var edge=w-maxf(44.,w*.046)
		if not paused:_line(notes.sans,"Esc 잠시 멈춤",w-edge,y+4.,15,Color(IVORY,.8*strength),0)
		_line(notes.sans,"Space 길게 눌러 건너뛰기",edge,y+4.,15,Color(IVORY,.8*strength),1)
		if progress>0.:
			draw_line(Vector2(edge-172.,y+15.),Vector2(edge,y+15.),Color(.46,.42,.37,.5),2.)
			draw_line(Vector2(edge-172.,y+15.),Vector2(edge-172.+172.*progress,y+15.),GOLD,2.)
