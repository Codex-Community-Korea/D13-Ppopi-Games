extends Control

const IVORY=Color("fff6e3")
const INK=Color(.018,.029,.034,.94)
const HONEY=Color("ebc789")
const MIST=Color("a8c2bd")
var sans=SystemFont.new()
var strong=SystemFont.new()
var serif=SystemFont.new()
var mono=SystemFont.new()
var slot=""
var chapter=""
var place=""
var time_stamp=""
var intro=0.0
var job=""
var detail=""
var age=0.0
var pin_left=0.0
var saved=0.0
var hint=""
var hint_time=0.0
var speak=""
var words=""
var prompt=""
var danger=0.0
var bearing=Vector2.ZERO
var metres=0.0
var hauling=false
var pin_foot=Vector2.INF
var film=0.0
var is_cut=false
var in_play=false
var failure=""
var phase=0.0
var fades={}
var arrow=Vector2.ZERO

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sans.font_names=PackedStringArray(["Malgun Gothic","Noto Sans KR","Apple SD Gothic Neo"])
	strong.font_names=sans.font_names
	strong.font_weight=700
	serif.font_names=PackedStringArray(["Noto Serif KR","Batang","바탕","Malgun Gothic"])
	mono.font_names=PackedStringArray(["Consolas","Courier New"])
	for x in [false,true]:
		var m=GradientTexture2D.new()
		var ramp=Gradient.new()
		ramp.offsets=PackedFloat32Array([0,.4,1])
		ramp.colors=PackedColorArray([INK,Color(.016,.028,.028,.58),Color(.016,.028,.028,0)])
		m.gradient=ramp
		m.fill_to=Vector2.DOWN if x else Vector2.RIGHT
		fades[x]=m

func clean():
	intro=0
	hint_time=0
	saved=0
	age=100
	job=""
	hauling=false
	pin_foot=Vector2.INF
	pin_left=0
	prompt=""
	words=""
	danger=0
	failure=""
	is_cut=false
	film=0
	in_play=false
	metres=0

func caption(number,title,where,clock):
	slot=number
	chapter=title
	place=where
	time_stamp=clock
	intro=5.45
func task(title,sub=""):
	hauling=false
	pin_foot=Vector2.INF
	if job==title and detail==sub:return
	job=title
	detail=sub
	age=0
	pin_left=3.9+intro
func recall():
	age=.22
	pin_left=6
func reminder(t,seconds=4.1):
	hint=t
	hint_time=seconds
func aim(cam,location,person,height=.97):
	var p=location+Vector3.UP*height
	var half=size*.5
	var diff=p-cam.global_position
	metres=person.distance_to(location)
	if diff.dot(-cam.global_basis.z)<.18:
		bearing=Vector2(signf(diff.dot(cam.global_basis.x)+.0001),.065)*half.x
	else:bearing=cam.unproject_position(p)-half
	var safe=half-Vector2(78,144)
	var ratio=maxf(absf(bearing.x/maxf(1,safe.x)),absf(bearing.y/maxf(1,safe.y)))
	arrow=bearing.normalized() if ratio>1 else Vector2.ZERO
	if ratio>1:bearing/=ratio

func place_guide(cam,point,person,height,base):
	aim(cam,point,person,height)
	var foot=point+Vector3.UP*base
	if arrow==Vector2.ZERO and cam.is_position_in_frustum(foot):
		pin_foot=cam.unproject_position(foot)

func _process(dt):
	phase+=dt
	if in_play:
		saved=maxf(0,saved-dt)
		hint_time=maxf(0,hint_time-dt)
		pin_left=maxf(0,pin_left-dt)
		age+=dt
	if intro>0:intro-=dt
	film=move_toward(film,1 if is_cut else 0,dt*2.9)
	queue_redraw()

func txt(font,text,x,y,pt,c,align=0.0):
	var p=Vector2(roundf(x-font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x*align),roundf(y))
	draw_string_outline(font,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,5,Color(.012,.023,.026,.58*c.a))
	draw_string(font,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,c)

func band(x,y,w,h,opacity,vertical=false):
	draw_texture_rect(fades[vertical],Rect2(x,y,w,h),false,Color(1,1,1,opacity))

func mark(p,r,c):
	draw_polyline(PackedVector2Array([p+Vector2(0,-r),p+Vector2(r,0),p+Vector2(0,r),p-Vector2(r,0),p+Vector2(0,-r)]),c,1.6,true)
	draw_circle(p,1.85,c)
func _draw():
	if size.x<420:return
	var h=size.y
	var w=size.x
	var mid=w*.5
	var inset=maxf(53,w*.05)
	var bar=roundf(h*.063*film)
	if bar>0:
		draw_rect(Rect2(0,0,w,bar),Color.BLACK)
		draw_rect(Rect2(0,h-bar,w,bar),Color.BLACK)
	if failure!="":
		draw_rect(Rect2(0,0,w,h),Color(.025,.024,.022,.64))
		txt(serif,failure,mid,h*.485,31,IVORY,.5)
		txt(sans,"마지막 저장 지점에서 다시 시작합니다.",mid,h*.485+47,17,HONEY,.5)
		return
	if intro>0.0 and in_play:
		var a=smoothstep(0,.7,5.45-intro)*smoothstep(0,.85,intro)
		var y=h*.55
		var x=inset-17*(1-a)
		band(0,y-103,696,288,.64*a)
		draw_line(Vector2(x,y-52),Vector2(x+31,y-52),Color(HONEY,a),1.5)
		txt(mono,slot,x+43,y-47,18,Color(HONEY,a))
		txt(serif,chapter,x-2,y+13,41,Color(IVORY,a))
		txt(sans,place,x,y+58,19,Color(IVORY,a))
		txt(mono,time_stamp,x,y+91,17,Color(HONEY,a))
	if in_play:
		if (age<6.55 or hauling) and job!="":
			var a=1. if hauling else smoothstep(0,.22,age)*smoothstep(0,.67,6.55-age)
			var offset=inset-11*(1-a)
			band(0,0,620,131,a*.61)
			mark(Vector2(offset+7,53),7,Color(HONEY,a))
			txt(strong,job,offset+29,61,22,Color(IVORY,a))
			if detail!="":txt(sans,detail,offset+30,92,16,Color(HONEY,a))
		if (hauling or metres>.95) and prompt=="" and not is_cut:
			var at=size*.5+bearing
			if at.x<490. and at.y<141.:at.y=147.
			var amber=Color("ffd27a")
			var rim=Color("24180f")
			var radius=13.+1.35*sin(phase*4.)*smoothstep(0.,1.,pin_left)
			if pin_foot.is_finite() and pin_foot.y>at.y+radius+4.:
				var start=at+Vector2.DOWN*radius
				draw_line(start,pin_foot,rim,4.,true)
				draw_line(start,pin_foot,amber,1.7,true)
				draw_circle(pin_foot,4.5,rim,true,-1,true)
				draw_circle(pin_foot,3.,amber,true,-1,true)
			var corners=PackedVector2Array([at+Vector2.UP*radius,at+Vector2.RIGHT*radius,at+Vector2.DOWN*radius,at+Vector2.LEFT*radius,at+Vector2.UP*radius])
			draw_colored_polygon(corners.slice(0,4),Color(.055,.041,.024,.86))
			draw_polyline(corners,rim,6.,true)
			draw_polyline(corners,amber,3.,true)
			draw_circle(at,3.4,IVORY,true,-1,true)
			if arrow!=Vector2.ZERO:
				var right=Vector2(-arrow.y,arrow.x)
				for outer in [true,false]:
					var pad=2.7 if outer else 0.
					var a=at+arrow*(18.-pad)
					var tip=at+arrow*(30.+pad)
					var delta=right*(7.+pad)
					draw_colored_polygon(PackedVector2Array([tip,a+delta,a-delta]),rim if outer else amber)
			if metres>3.:
				var y=at.y+29. if arrow.y<.45 and not pin_foot.is_finite() else at.y-30.
				var label="%.1f m"%metres if metres<10. else "%d m"%roundi(metres)
				var half=mono.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x*.5
				draw_rect(Rect2(at.x-half-6,y-11,half*2+12,22),Color(.025,.022,.018,.76))
				txt(mono,label,at.x,y+6,16,IVORY,.5)
		if saved>0 and intro<=0:
			var a=minf(1,saved*1.8)
			var x=w-inset
			txt(sans,"저장됨",x,57,16,Color(IVORY,.93*a),1)
			draw_arc(Vector2(x-67,51),6,phase*2.7,phase*2.7+4.2,18,Color(HONEY,a),2,true)
		if danger>.055:
			var tint=HONEY.lerp(Color("fa6650"),smoothstep(.4,1,danger))
			draw_arc(Vector2(mid,141),93,-2.08,-1.06,42,Color(.032,.02,.016,.7),6,true)
			draw_arc(Vector2(mid,141),93,-1.57-.51*danger,-1.57+.51*danger,42,tint,3.0,true)
		if hint_time>0 and prompt=="" and words=="":
			var a=smoothstep(0,.5,hint_time)
			var span=sans.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
			draw_rect(Rect2(mid-span*.5-18,h-91,span+36,39),Color(.015,.027,.033,.6*a))
			txt(sans,hint,mid,h-65,17,Color(IVORY,a),.5)
		if prompt!="":
			var y=h*(.673 if words!="" else .775)
			var span=strong.get_string_size(prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x
			var x=mid-(span+43)*.5
			draw_rect(Rect2(x-12,y-23,span+68,45),Color(.013,.025,.034,.79))
			draw_rect(Rect2(x,y-14,28,28),IVORY)
			draw_string(mono,Vector2(x+8,y+7),"E",HORIZONTAL_ALIGNMENT_LEFT,-1,19,INK)
			txt(strong,prompt,x+42,y+7,19,IVORY)
	if words!="":
		var y=h-maxf(76,bar+45)
		band(0,h-bar,w,-160,.75,true)
		if speak!="":txt(strong,speak,mid,y-34,17,HONEY,.5)
		var pt=23
		while pt>16 and strong.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>w-125:pt-=1
		txt(strong,words,mid,y,pt,IVORY,.5)
