extends "kit.gd"

# Lives under the plaza, not under Emil, so a transition retires the props with the area.
var boy: Node3D
var pencil: Node3D
var clock=0.
var paper: Node3D

func attach(actor):
	boy=actor
	process_priority=25
	paper=preload("kit.gd").new()
	pencil=preload("kit.gd").new()
	add_child(paper)
	add_child(pencil)
	# Unfolded papers, a worn red stamp, two rules, print and space for a grave number.
	paper.b(.004,-.004,.017,.288,.003,.15,"a89368",.021)
	paper.b(0.,0.,0.,.281,.002,.209,"eadcae")
	paper.b(.0,.00135,.0,.0024,.00043,.209,"baad87")
	for y in [-.037,.038]:
		paper.b(.0,.00143,y,.28,.0004,.0013,"cfbc8f")
	for x in [-.122,.122]:
		paper.b(x,.0018,0.,.0009,.0004,.168,"907b58")
	for z in [-.085,.085]:
		paper.b(0.,.0018,z,.243,.0004,.0009,"907b58")
	paper.text(0.,.00245,-.068,"전 사 통 지 서",.0167,"413022")
	for row in 8:
		var z=-.04+.011*row
		for col in 5:
			var x=-.092+col*.039
			if col>1 and row in [0,2,7]:continue
			paper.b(x,.00186,z,randf2(.022,.036),.00051,.0028,"5d5442")
	paper.text(-.077,.0026,.064,"1944. 11. 12",.009,"493a2d")
	for tag in paper.get_children():
		if tag is Label3D:
			tag.rotation.x=-PI*.5
	paper.b(-.022,.0025,.059,.032,.001,.031,"973d2b",.072)
	paper.b(-.022,.0032,.059,.026,.001,.026,"dbc190",.072)
	for dx in [-.008,0.,.008]:
		paper.b(-.022+dx,.004,.059,.004,.001,.021,"963f2d",.072)
	paper.flush()
	# The origin sits at the graphite. The hexagonal lacquer has worn down at the tip.
	pencil.cyl(0.,.054,0.,.013,.081,.013,"be8126")
	pencil.shape("cone",0.,.009,0.,.013,.018,.013,"d5af6e",0.,PI)
	pencil.shape("cone",0.,.0025,0.,.0057,.005,.0057,"27272c",0.,PI)
	pencil.b(.004,.054,.003,.003,.075,.006,"dba53c")
	pencil.cyl(0.,.095,0.,.013,.003,.013,"b9a573")
	pencil.cyl(0.,.096,0.,.004,.004,.004,"323234")
	pencil.flush()
	visible=false

func _process(delta):
	if not is_instance_valid(boy) or boy.previous!="sit":
		visible=false
		return
	visible=true
	clock+=delta
	global_transform=boy.global_transform
	var calm=smoothstep(.08,1.31,clock)
	var called=smoothstep(4.28,5.14,clock)
	var pause=smoothstep(6.7,7.9,clock)
	var tremor=sin(clock*16.1)*.00113+sin(clock*26.2)*.00037
	paper.position=V(-.003,.657+.046*(1.-calm)+.0032*sin(clock*2.11),-.312+.018*calm)
	paper.rotation=V(-.31+.16*calm,.079,.029+sin(clock*2.63)*.015)
	pencil.position=paper.transform*V(.052+.012*calm+tremor,.011+.023*called-.012*pause+.0017*sin(clock*1.71),.062+.012*pause)
	pencil.rotation=V(.195-.094*pause,.0,-.71+.06*called+.006*cos(clock*11.4))
	# Set a world-space wrist target under the pencil and a second one at the folded corner.
	var left=paper.transform*V(-.132,.009,.003)
	var right=pencil.transform*V(.002,.048,.002)
	_hold(0,left,V(.37,-.126,-.892).normalized(),V(.028,-.005,-.048))
	_hold(1,right,V(-.495,-.287,-.886).normalized(),V(-.027,-.004,-.036))
	boy.head.rotation.y=.055+.71*called-.12*pause+.027*sin(clock*1.48)
	boy.head.rotation.x=-.437+.391*called-.043*pause+.012*sin(clock*2.1)

func _hold(i,grip,fingers,offset):
	var side=2*i-1
	var arm=boy.upper[i]
	var fore=boy.lower[i]
	var hand=boy.hands[i]
	var shoulder=boy.to_local(arm.global_position)
	var hand_basis=Basis(Quaternion(Vector3.DOWN,fingers))
	var wrist=grip-hand_basis*(V(0.,-.085,0.)+offset)
	var direction=(wrist-shoulder).normalized()
	var reach=clampf(wrist.distance_to(shoulder),.04,.523)
	var along=(.281*.281-.243*.243+reach*reach)/(2.*reach)
	var height=sqrt(maxf(.0,.281*.281-along*along))
	var outward=V(.512*side,-.83,.39)
	var elbow=shoulder+direction*along+outward.slide(direction).normalized()*height
	arm.global_basis=boy.global_basis*Basis(Quaternion(Vector3.DOWN,(elbow-shoulder).normalized()))
	fore.global_basis=boy.global_basis*Basis(Quaternion(Vector3.DOWN,(wrist-elbow).normalized()))
	hand.global_basis=boy.global_basis*hand_basis

