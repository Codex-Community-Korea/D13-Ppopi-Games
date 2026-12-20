extends Control

# A transparent child of the blank reading card. The paper itself stays cached.
const LAND=[1.03,2.56,4.61]
const MARKS=[Vector2(.461,.412),Vector2(.585,.578),Vector2(.497,.475)]
const RADII=[21.,16.,19.]
var age=0.
var hits=0
var edges=[]
var fills=[]

func _ready():
	name="Day04Tears"
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	for n in 3:
		var rim=PackedVector2Array()
		for i in 48:
			var a=TAU*i/48.
			var r=1.+.043*sin(a*5.+n*2.)+.036*cos(a*9.-n)+.024*sin(a*17.+n)
			rim.append(Vector2(cos(a),sin(a)*.92)*r)
		fills.append(rim.duplicate())
		rim.append(rim[0])
		edges.append(rim)
	resized.connect(queue_redraw)

func _process(dt):
	age+=dt
	while hits<LAND.size() and age>=LAND[hits]:hits+=1
	if age>=LAND[-1]+2.6:set_process(false)
	if age>LAND[0]-.31:queue_redraw()

func _draw():
	# Same bounds as the existing ruled sheet in HUD._reading.
	var sheet=Vector2(minf(710.,size.x-166.),minf(554.,size.y-146.))
	var top=((size-sheet)*.5).round()-Vector2(0,8)
	for i in LAND.size():
		var t=age-LAND[i]
		if t<-.31:continue
		var point=top+sheet*MARKS[i]
		if t<0.:
			var k=1.+t/.31
			var drop=point-Vector2(6.,87.)*(1.-k*k)
			draw_circle(point+Vector2(2,4),4.+3.*k,Color(.24,.17,.11,.18*k),true,-1,true)
			draw_set_transform(drop,0,Vector2(1.,1.33))
			draw_circle(Vector2.ZERO,5.8,Color(.29,.30,.28,.46*k),true,-1,true)
			draw_circle(Vector2(-1.,-1.3),4.4,Color(.83,.88,.88,.57*k),true,-1,true)
			draw_circle(Vector2(-2,-3),1.6,Color(1.,1.,1.,.92*k),true,-1,true)
			draw_set_transform(Vector2.ZERO)
			continue
		var soak=1.-exp(-1.65*t)
		var gloss=1.-smoothstep(.16,1.57,t)
		var radius=lerpf(6.,RADII[i],soak)+sin(minf(1.,t/.23)*PI)*3.
		# A feathered capillary edge darkens the paper under the specular bead.
		for k in 5:
			draw_set_transform(point,0,Vector2.ONE*radius*(1.09-k*.066))
			draw_colored_polygon(fills[i],Color(.29,.18,.09,.037+.035*gloss))
		draw_set_transform(point,0,Vector2.ONE*radius)
		draw_polyline(edges[i],Color(.32,.22,.13,.12*soak),.063,true)
		draw_set_transform(Vector2.ZERO)
		if gloss>.001:
			draw_circle(point,6.8*gloss,Color(.37,.32,.25,.31*gloss),true,-1,true)
			draw_arc(point,5.1*gloss,3.4,4.82,10,Color(1.,.99,.94,.93*gloss),1.8,true)
			draw_arc(point,radius*.83,.36,1.59,12,Color(1.,.94,.79,.55*gloss),1.,true)

