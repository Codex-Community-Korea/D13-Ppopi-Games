extends Node3D
# D13. Characters use a small articulated rig, made at runtime from vertex-painted contours.
const Carver = preload("carve.gd")

var g := Carver.new()
var kind := ""
var feminine := false
var child := false
var skin := Color("dfab89")
var hair := Color("472f27")
var coat := Color("4d6271")
var trouser := Color("494345")
const DARK := Color("251d1e")
const BRASS := Color("cca464")
const SADDLE := Color("663e29")
const BOOT := Color("452e26")
const WINE := Color("9a3731")
const PIPING := Color("d19768")
var rig: Node3D
var pelvis: Node3D
var torso: MeshInstance3D
var head: MeshInstance3D
var eyes: MeshInstance3D
var hip: Array[MeshInstance3D] = []
var leg: Array[MeshInstance3D] = []
var boot: Array[MeshInstance3D] = []
var upper: Array[MeshInstance3D] = []
var lower: Array[MeshInstance3D] = []
var hands: Array[MeshInstance3D] = []
var packs: Dictionary = {}
var scarf_node: MeshInstance3D
var strap: MeshInstance3D
var clock: float = 0.0
var step: float = 0.0
var blend: float = 0.0
var duck: float = 0.0
var fast: float = 0.0
var arm_weight: float = 0.0
var actor_scale: float = 1.0
var blink_offset: float = 0.0
var previous := ""

func piece(parent: Node3D, label: String, p: Vector3=Vector3.ZERO) -> MeshInstance3D:
	var q := MeshInstance3D.new()
	q.name = label
	if label in ["Hair","Eyes","Lash","Brow","MouthInterior"]:
		q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(q)
	q.position = p
	return q

func setup(who: String) -> void:
	if rig != null:
		if who==kind: return
		rig.free()
		for a in [hip,leg,boot,upper,lower,hands]: a.clear()
		packs.clear()
	kind = who
	feminine = kind in ["anna","woman"]
	child = kind in ["emil","boy"]
	var colors: Array = {
		"emil":["485e68","48474b","3a2b27","dfac8d",1.0],
		"anna":["775241","413c3a","513226","e2ad91",1.018],
		"woman":["527165","30363a","797064","c89474",0.96],
		"man":["735f41","3a3432","726253","c28b6e",1.064],
		"baker":["c9bba1","575457","6c4834","c9876a",1.042],
		"soldier":["5e6450","393e35","413a30","b18768",1.089],
		"boy":["98723f","504238","916844","d6a588",0.78],
		"clerk":["414954","3d3c42","65605e","bf9178",1.019]
	}.get(kind,["614739","424341","483828","dca485",1.0])
	coat=Color(colors[0])
	trouser=Color(colors[1])
	hair=Color(colors[2])
	skin=Color(colors[3])
	actor_scale=colors[4]
	blink_offset = float(get_instance_id()%117)*0.079
	rig=Node3D.new()
	rig.name="Rig"
	add_child(rig)
	rig.scale=Vector3.ONE*actor_scale
	pelvis=Node3D.new()
	pelvis.name="Center"
	rig.add_child(pelvis)
	torso=piece(pelvis,"Spine")
	if g.begin(torso,kind+"/spine"):
		jacket()
		g.finish()
	head=piece(torso,"Head",Vector3(0,0.55,-0.027))
	if g.begin(head,kind+"/face"):
		face()
		haircut()
		g.finish()
	eyes=piece(head,"Eyes",Vector3(0,0.116,0))
	if g.begin(eyes,kind+"/eyes"):
		eye_pair()
		g.finish()
	if kind=="boy": head.scale=Vector3.ONE*1.13
	for s in [-1,1]:
		var h = piece(pelvis,"Thigh"+str(s),Vector3(0.087*s,0,0))
		hip.append(h)
		if g.begin(h,kind+"/hip"+str(s)):
			thigh(s)
			g.finish()
		var k = piece(h,"Shin",Vector3(0,-0.39,0))
		leg.append(k)
		if g.begin(k,kind+"/shin"):
			shin()
			g.finish()
		var f = piece(k,"Shoe",Vector3(0,-0.37,0))
		boot.append(f)
		if g.begin(f,kind+"/shoe"+str(s)):
			shoe(s)
			g.finish()
		var a = piece(torso,"Shoulder"+str(s),Vector3(s*0.172,0.466,0))
		upper.append(a)
		if g.begin(a,kind+"/arm"+str(s)):
			sleeve(s)
			g.finish()
		var b = piece(a,"Elbow",Vector3(0,-0.281,0))
		lower.append(b)
		if g.begin(b,kind+"/forearm"+str(s)):
			cuff(s)
			g.finish()
		var c = piece(b,"Hand",Vector3(0,-0.243,0))
		hands.append(c)
		if g.begin(c,kind+"/hand"+str(s)):
			hand(s)
			g.finish()
	scarf_node=piece(torso,"Muffler")
	if g.begin(scarf_node,"wool"):
		muffler()
		g.finish()
	strap=piece(torso,"Straps")
	if g.begin(strap,"strap"):
		harness()
		g.finish()
	for type in ["anna","emil"]:
		var bag = make_bag(type)
		torso.add_child(bag)
		bag.position=Vector3(0,0.103,0.183)
		packs[type]=bag
	gear(who if who in ["anna","emil"] else "none",who=="anna")
	previous=""
	animate(0,0,"idle")

func gear(pack: String, scarf: bool, repaired: bool=false) -> void:
	if not rig: return
	scarf_node.visible=scarf
	strap.visible=packs.has(pack)
	for key in packs:
		packs[key].visible=key==pack
		packs[key].get_node("Patch").visible=repaired

func make_bag(type: String, repaired: bool=false) -> Node3D:
	var bag=MeshInstance3D.new()
	bag.name="Bag_"+type
	if g.begin(bag,"bag/"+type):
		rucksack(type=="anna")
		g.finish()
	var patch=piece(bag,"Patch",Vector3(0.05 if type=="anna" else 0,0.08,0.109 if type=="anna" else 0.157))
	if g.begin(patch,"Pocket"):
		g.loft([[-0.063,0.056,0.018],[-0.053,0.061,0.031],[0.015,0.063,0.027],[0.037,0.055,0.023]],WINE.darkened(0.14),12,0.39)
		g.loft([[0.007,0.062,0.031],[0.013,0.067,0.032],[0.044,0.063,0.025]],WINE,12,0.39)
		g.block(Vector3(0,0.017,0.032),Vector3(0.107,0.004,0.003),PIPING)
		g.oval(Vector3(0,0.018,0.034),Vector3(0.009,0.009,0.004),BRASS)
		for i in 10:
			var x=0.009*i-0.043
			g.line(Vector3(x,-0.049,0.031),Vector3(x+0.004,-0.045,0.032),0.0015,PIPING)
		g.finish()
	patch.visible=repaired
	return bag

func make_scarf() -> Node3D:
	var sc=MeshInstance3D.new()
	sc.name="HangingMuffler"
	if g.begin(sc,"hanging"):
		g.oval(Vector3(0,-0.024,0),Vector3(0.061,0.037,0.037),WINE)
		scarf_end(-0.025,0,0,0.44)
		scarf_end(0.025,0,0.009,0.33)
		g.finish()
	return sc

# Facial contour: small jaw, eye socket recess, high cheekbone, temples, occiput.
func face() -> void:
	g.loft([[0.012,0.021,0.03,-0.055],[0.018,0.034,0.051,-0.038],[0.024,0.046,0.065,-0.026],[0.04,0.056,0.074,-0.018],[0.065,0.065,0.09,-0.002],[0.093,0.073,0.097,0.004],[0.107,0.074,0.096,0.007],[0.119,0.073,0.094,0.007],[0.131,0.074,0.098,0.005],[0.16,0.077,0.095,0.007],[0.19,0.072,0.086,0.01],[0.214,0.053,0.061,0.009],[0.225,0.027,0.034,0.01]],skin,28,0.80,0.94)
	var lip = skin.lerp(Color("9c4140"),0.57 if feminine else 0.34)
	g.loft([[0.079,0.007,0.013,-0.092],[0.084,0.011,0.015,-0.095],[0.09,0.009,0.014,-0.096],[0.1,0.008,0.014,-0.091],[0.122,0.01,0.01,-0.084],[0.133,0.013,0.006,-0.084]],skin,13,1.0,0.94)
	g.oval(Vector3(0,0.055,-0.092),Vector3(0.018,0.0039,0.0034),lip,12)
	var brow = hair.lerp(Color("693d2d"),0.23)
	for s in [-1,1]:
		g.oval(Vector3(0.073*s,0.097,0),Vector3(0.012,0.026,0.015),skin.darkened(0.05))
		g.oval(Vector3(0.084*s,0.098,-0.003),Vector3(0.002,0.014,0.009),lip)
		g.oval(Vector3(0.011*s,0.083,-0.097),Vector3(0.006,0.004,0.006),skin.darkened(0.06),7,4)
		g.oval(Vector3(0.009*s,0.08,-0.102),Vector3(0.004,0.0013,0.002),Color("854637"),7,3)
		var smile = 0.059 if feminine else 0.056
		g.lock([Vector3(0,0.06,-0.093),Vector3(s*0.006,0.061,-0.094),Vector3(s*0.013,0.059,-0.093),Vector3(s*0.023,smile,-0.09)],0.0021,0.0022,lip)
		g.lock([Vector3(0,0.058,-0.095),Vector3(s*0.011,0.057,-0.095),Vector3(s*0.016,0.057,-0.093),Vector3(s*0.023,smile-0.001,-0.091)],0.0011,0.001,Color("6c3730"))
		g.lock([Vector3(0.014*s,0.136 if feminine else 0.134,-0.093),Vector3(0.029*s,0.137,-0.09),Vector3(0.042*s,0.135,-0.083),Vector3(0.055*s,0.129,-0.072)],0.0025 if feminine else 0.0037,0.0018,brow)
		g.lock([Vector3(0.018*s,0.111,-0.088),Vector3(0.031*s,0.108,-0.087),Vector3(0.045*s,0.111,-0.08)],0.0013,0.0011,skin.darkened(0.13))
		g.lock([Vector3(0.018*s,0.121,-0.088),Vector3(0.031*s,0.124,-0.087),Vector3(0.044*s,0.12,-0.081)],0.0013,0.0012,skin.darkened(0.18))
		if child:
			for j in range(4):
				g.oval(Vector3((0.019+0.007*j)*s,0.098+0.002*cos(j*1.8+s),-0.091+j*0.00195),Vector3(0.001,0.001,0.001),Color("aa7457"),5,3)
		if kind in ["baker","man","clerk"]:
			g.stroke([Vector3(0,0.069,-0.096),Vector3(0.016*s,0.068,-0.094),Vector3(0.031*s,0.052,-0.084)],0.007,brow,0.0025)
		if kind=="clerk":
			var rim = []
			for i in 13:
				var a = i*TAU/12.0
				rim.append(Vector3(s*(0.031+0.022*cos(a)),0.114+0.02*sin(a),-0.10+0.006*cos(a)))
			g.stroke(rim,0.0016,DARK)
			g.line(rim[0],Vector3(s*0.077,0.12,0.005),0.0019,DARK)
			g.line(rim[6],Vector3(0,0.114,-0.107),0.0014,DARK)

func eye_pair() -> void:
	for s in [-1,1]:
		var a = Vector3(0.016*s,-0.0007,-0.0885)
		var b = Vector3(0.029*s,0.005,-0.089)
		var c = Vector3(0.045*s,-0.0006,-0.08)
		var d = Vector3(0.029*s,-0.004,-0.0885)
		var white = Color("dcc5ad")
		if s==1: g.quad(a,d,c,b,white)
		else: g.quad(a,b,c,d,white)
		g.oval(Vector3(0.03*s,0.0004,-0.0899),Vector3(0.0052,0.0045,0.0018),Color("434a40"),10,5)
		g.oval(Vector3(0.03*s,0.0004,-0.0914),Vector3(0.003,0.0029,0.0009),DARK,8,4)
		g.oval(Vector3(0.03*s+0.0015,0.002,-0.0922),Vector3(0.0011,0.0011,0.0005),Color("fff0da"),6,3)
		g.lock([a,Vector3(0.023*s,0.0036,-0.09),b+Vector3(0,0,-0.002),Vector3(0.036*s,0.003,-0.087),c],0.0016,0.0016,DARK)
		g.lock([a,d,Vector3(0.038*s,-0.003,-0.085),c],0.0012,0.001,skin.darkened(0.21))

func haircut() -> void:
	var edge = hair.lightened(0.085)
	var low = hair.darkened(0.28)
	g.loft([[0.039,0.039,0.031,0.063],[0.083,0.065,0.056,0.049],[0.125,0.079,0.079,0.033],[0.153,0.085,0.093,0.017],[0.176,0.084,0.104,0.008],[0.203,0.073,0.093,0.008],[0.224,0.055,0.072,0.01],[0.239,0.025,0.036,0.015],[0.242,0.005,0.007,0.009]],hair,17,1.0,0.55)
	for s in [-1,1]:
		var temple = [Vector3(0.068*s,0.174,-0.048),Vector3(0.074*s,0.14,-0.037),Vector3(0.068*s,0.096,-0.032)]
		g.lock(temple,0.014,0.011,hair)
		for j in range(5):
			var t = j*0.20
			g.lock([Vector3(0.04*s,0.209-j*0.005,0.059),Vector3((0.063-t*0.045)*s,0.145,0.081+t*0.028),Vector3((0.052-t*0.054)*s,0.084,0.085+t*0.017),Vector3((0.043-t*0.047)*s,0.037+0.009*sin(j*4+s),0.087)],0.012,0.008,hair.lerp(edge,0.33+0.12*cos(j)))
	if feminine:
		# side parting flows over both temples, gathering at the nape
		for s in [-1,1]:
			for j in range(6):
				var y=0.164+j*0.011
				var row = [Vector3(-0.019,0.188+j*0.009,-0.077+j*0.011),Vector3(0.019*s,y+0.006,-0.093+j*0.007),Vector3(0.059*s,y-0.012,-0.066+j*0.006),Vector3(0.078*s,y-0.028,-0.012+j*0.006),Vector3(0.07*s,y-0.042,0.051),Vector3(0.042*s,0.071,0.101)]
				g.lock(row,0.014,0.011,hair.lerp(edge,0.17*j),8)
				if j%2==1:
					g.lock([row[1]+Vector3(0,0,-0.011),row[2]+Vector3(0.007*s,0,-0.009),row[3]+Vector3(0.011*s,0,0),row[4]+Vector3(0.01*s,0,0)],0.0011,0.0008,edge)
			g.lock([Vector3(0.067*s,0.152,-0.053),Vector3(0.072*s,0.108,-0.047),Vector3(0.067*s,0.081,-0.045),Vector3(0.071*s,0.061,-0.042)],0.0043,0.0035,hair)
		g.oval(Vector3(0,0.066,0.113),Vector3(0.069,0.056,0.055),low,14,7)
		for j in range(9):
			var a = j*TAU/9.0
			g.lock([Vector3(0.063*sin(a),0.069+0.049*cos(a),0.11),Vector3(0.057*sin(a+0.37),0.068+0.044*cos(a+0.37),0.14),Vector3(0.029*sin(a+0.84),0.067+0.023*cos(a+0.84),0.157),Vector3(0.005,0.066,0.161)],0.015,0.013,hair.lerp(edge,0.3*cos(a*4)+0.3),7)
		g.line(Vector3(-0.048,0.091,0.163),Vector3(0.041,0.116,0.134),0.003,BRASS)
		return
	if kind in ["baker","soldier","man"]:
		var hat = {"soldier":Color("525644"),"baker":Color("e2d9c1"),"man":Color("5a4438")}[kind]
		g.loft([[0.142,0.096,0.118,0.005],[0.154,0.10,0.123,0.005],[0.177,0.092,0.111,0.006],[0.228,0.085,0.096,0],[0.25,0.056,0.065,0],[0.259,0.023,0.026,0]],hat,15)
		if kind=="soldier":
			g.loft([[0.149,0.118,0.14],[0.158,0.116,0.137],[0.182,0.09,0.11]],hat,18)
			g.stroke([Vector3(-0.077,0.148,-0.024),Vector3(-0.062,0.03,-0.029),Vector3(0,0.012,-0.045),Vector3(0.063,0.031,-0.027),Vector3(0.076,0.148,-0.024)],0.007,BOOT)
		return
	for j in range(11):
		var t=float(j)/10.0
		var x = lerpf(-0.072,0.073,t)
		var z = -0.097+0.05*pow(absf(t*2-1),2.1)
		var tip=0.136+0.017*t+0.012*sin(j*4.2)
		var row=[Vector3(x*0.62+0.012,0.228+0.009*sin(j*3.8),-0.042),Vector3(x+0.004,0.202,z+0.016),Vector3(x-0.005,0.174+0.008*sin(j),z),Vector3(x-0.017+0.008*sin(j*3),tip,z+0.005)]
		g.lock(row,0.015,0.013,hair.lerp(edge,0.39+0.34*sin(3.78*j)))
		g.lock([row[0]+Vector3(0,0.009,-0.012),row[1]+Vector3(0,0,-0.014),row[2]+Vector3(0,0,-0.007),row[3]],0.0016,0.0011,edge)

func jacket() -> void:
	var waist = 0.132 if feminine else 0.15
	var hem = -0.133 if feminine else -0.077
	var lapel = coat.lightened(0.126)
	var seam = coat.darkened(0.29)
	g.loft([[0.47,0.078,0.077,-0.012],[0.536,0.055,0.061,-0.013],[0.62,0.046,0.054,-0.021]],skin.darkened(0.15))
	g.loft([[hem,0.21,0.152,0.011,0,0.78],[hem+0.013,0.209,0.151,0.011,0,0.84],[0.026,0.184,0.13,-0.001],[0.082,0.161,0.117,0.006],[0.127,waist,0.106],[0.169,waist+0.003,0.107,0,0,0.85],[0.18,waist+0.012,0.113],[0.2,waist+0.006,0.108,0,0,0.87],[0.265,0.158,0.114,-0.004],[0.345,0.177,0.123,-0.008],[0.426,0.185,0.122,-0.002],[0.472,0.203,0.111],[0.512,0.183,0.095],[0.54,0.097,0.078],[0.545,0.071,0.071]],coat,18,0.8)
	g.loft([[0.475,0.103,0.107,-0.008],[0.555,0.088,0.091,-0.008],[0.58,0.075,0.076,-0.015]],Color("c5b390"))
	g.loft([[0.491,0.126,0.107,-0.008],[0.542,0.101,0.094,-0.006],[0.565,0.106,0.098,-0.005]],lapel,14)
	for s in [-1,1]:
		var a=Vector3(0.062*s,0.548,-0.083)
		var b=Vector3(0.13*s,0.465,-0.096)
		var c=Vector3(0.087*s,0.449,-0.12)
		var t=Vector3(0,0.347,-0.144)
		var u=Vector3(0.127*s,0.425,-0.11)
		if s==1:
			g.triangle(a,c,b,lapel)
			g.triangle(a,t,c,lapel)
			g.triangle(c,t,u,coat.lightened(0.074))
		else:
			g.triangle(a,b,c,lapel)
			g.triangle(a,c,t,lapel)
			g.triangle(c,u,t,coat.lightened(0.074))
		g.stroke([a,b,c,u,t],0.0026,seam)
		g.line(a,t,0.0038,coat.lightened(0.22))
		# welt pockets and reinforcement stitches
		var p = Vector3(0.097*s,0.093,-0.098)
		g.block(p,Vector3(0.093,0.019,0.014),seam,Vector3(0,-0.42*s,0.37*s))
		g.block(p+Vector3(0,0.012,0),Vector3(0.095,0.021,0.016),lapel,Vector3(0,-0.42*s,0.37*s))
		# pressed shoulder seam, with the stitch line running into the sleeve
		g.lock([Vector3(0.067*s,0.545,-0.019),Vector3(0.127*s,0.536,-0.009),Vector3(0.179*s,0.512,0.018),Vector3(0.207*s,0.488,0.029)],0.005,0.006,seam)
		g.lock([Vector3(0.166*s,0.451,0.069),Vector3(0.172*s,0.36,0.048),Vector3(0.141*s,0.29,0.057)],0.009,0.008,coat.lightened(0.07))
		g.stroke([Vector3(0.172*s,0.5,0.057),Vector3(0.104*s,0.362,0.109),Vector3(0.082*s,0.194,0.099),Vector3(0.123*s,hem+0.007,0.119)],0.003,coat.lightened(0.065))
		g.stroke([Vector3(0.128*s,0.254,-0.072),Vector3(0.105*s,0.244,-0.092),Vector3(0.051*s,0.211,-0.111)],0.007,coat.lightened(0.058),0.0008)
	g.stroke([Vector3(0,0.529,0.088),Vector3(0,0.436,0.122),Vector3(0,0.362,0.115),Vector3(0,0.273,0.111),Vector3(0,0.18,0.111),Vector3(0,0.108,0.114),Vector3(0,0.027,0.136),Vector3(0,hem,0.162)],0.003,seam)
	g.line(Vector3(-0.009,0.012,0.14),Vector3(-0.028,hem+0.003,0.163),0.0035,lapel)
	g.stroke([Vector3(0.019,hem+0.003,-0.143),Vector3(0.019,0.03,-0.127),Vector3(0.019,0.125,-0.107),Vector3(0.019,0.2,-0.112),Vector3(0.019,0.35,-0.139)],0.0043,seam)
	for y in [0.005,0.087,0.167,0.25,0.33]:
		var z=-0.141+0.03*sin(y*9.5)
		g.oval(Vector3(0.007,y,z),Vector3(0.012,0.012,0.006),DARK,8,4)
		g.oval(Vector3(0.007,y,z-0.004),Vector3(0.009,0.009,0.004),BRASS if feminine or kind=="soldier" else Color("796755"),8,4)
	if feminine or kind=="soldier":
		g.loft([[0.127,waist+0.015,0.117],[0.166,waist+0.013,0.115]],SADDLE,16,0.78)
		g.block(Vector3(0,0.146,-0.118),Vector3(0.056,0.044,0.01),BRASS)
		g.block(Vector3(0,0.146,-0.124),Vector3(0.045,0.031,0.01),SADDLE)
		g.line(Vector3(-0.019,0.151,-0.132),Vector3(0.009,0.151,-0.132),0.003,BRASS)
		g.block(Vector3(-0.066,0.008,-0.133),Vector3(0.034,0.251,0.014),SADDLE,Vector3(0.10,-0.12,-0.145))
	if kind=="baker":
		g.block(Vector3(0,0.171,-0.15),Vector3(0.22,0.514,0.024),Color("a08c71"))
		g.block(Vector3(0,0.056,-0.167),Vector3(0.164,0.098,0.017),Color("a99778"))
		for s in [-1,1]:
			g.line(Vector3(0.106*s,0.412,-0.138),Vector3(0.118*s,0.536,0),0.015,Color("a08c71"))
		g.loft([[0.11,0.17,0.15],[0.14,0.16,0.149]],Color("b6a789"),12,0.72)

func sleeve(s: int) -> void:
	g.loft([[-0.31,0.057,0.059],[-0.289,0.071,0.075],[-0.257,0.064,0.066,0.003,0,0.79],[-0.243,0.072,0.069],[-0.197,0.061,0.065],[-0.159,0.066,0.072],[-0.079,0.072,0.076],[-0.014,0.076,0.084],[0.027,0.058,0.064],[0.049,0.041,0.054],[0.054,0.016,0.032]],coat,12)
	g.stroke([Vector3(0.053*s,0.019,0.049),Vector3(0.063*s,-0.147,0.023),Vector3(0.061*s,-0.244,0.033)],0.0021,coat.lightened(0.098))
	g.lock([Vector3(0.034*s,-0.16,-0.052),Vector3(0.052*s,-0.177,-0.033),Vector3(0.06*s,-0.182,0.001),Vector3(0.044*s,-0.216,0.046)],0.006,0.006,coat.lightened(0.045))
	g.lock([Vector3(-0.029*s,-0.078,-0.069),Vector3(0.014*s,-0.094,-0.074),Vector3(0.059*s,-0.12,-0.04)],0.005,0.006,coat.lightened(0.048))
	g.line(Vector3(0.053*s,-0.208,0.031),Vector3(0.049*s,-0.233,-0.041),0.008,coat.lightened(0.062),0.002)
	if kind=="emil":
		var patch=coat.lerp(SADDLE,0.79)
		g.oval(Vector3(0.019*s,-0.237,0.06),Vector3(0.043,0.067,0.014),patch,9)
		for j in 9:
			var t=j*TAU/9.0
			var p=Vector3(0.019*s+0.039*cos(t),-0.237+0.058*sin(t),0.071)
			g.line(p,p+Vector3(0.004*sin(t),-0.005*cos(t),0.001),0.0016,PIPING)
	elif kind=="soldier" and s==-1:
		g.loft([[-0.19,0.069,0.071],[-0.13,0.074,0.079]],Color("b3a682"))

func cuff(s: int) -> void:
	g.loft([[-0.249,0.044,0.047],[-0.215,0.046,0.05],[-0.194,0.049,0.058],[-0.182,0.057,0.062],[-0.159,0.049,0.051,0,0,0.84],[-0.095,0.063,0.066],[-0.053,0.062,0.066],[-0.036,0.065,0.065],[0.013,0.061,0.064],[0.037,0.044,0.044]],coat)
	g.lock([Vector3(-0.039*s,-0.08,-0.05),Vector3(0.001*s,-0.09,-0.066),Vector3(0.051*s,-0.123,-0.03)],0.005,0.007,coat.lightened(0.054))
	g.lock([Vector3(0.051*s,-0.153,0.014),Vector3(0.052*s,-0.133,0.029),Vector3(0.019*s,-0.11,0.061)],0.009,0.009,coat.lightened(0.081))
	g.loft([[-0.241,0.053,0.056],[-0.202,0.055,0.061]],coat.lightened(0.064))
	g.loft([[-0.247,0.052,0.056],[-0.24,0.052,0.057]],coat.darkened(0.24))
	g.oval(Vector3(0.054*s,-0.22,0),Vector3(0.005,0.009,0.009),BRASS,7,4)
	if kind=="emil" and s==1:
		for j in 5:
			var x=sin(j*0.31+0.2)
			var z=cos(j*0.31+0.2)
			g.line(Vector3(x*0.053,-0.246,z*0.058),Vector3(x*0.055,-0.23,z*0.057),0.0019,PIPING)

func hand(s: int) -> void:
	var tone=skin.darkened(0.07)
	if kind=="soldier": tone=BOOT
	g.loft([[-0.087,0.019,0.034],[-0.067,0.022,0.039],[-0.034,0.024,0.035],[-0.012,0.025,0.028],[0.023,0.027,0.032]],tone,10)
	for i in 4:
		var z=-0.026+i*0.017
		var tip=[0.14,0.151,0.145,0.132][i]
		g.stroke([Vector3(0.004*s,-0.073,z),Vector3(0.002*s,-0.113,z-0.001),Vector3(-0.009*s,-tip,z-0.003),Vector3(-0.021*s,-tip-0.004,z-0.004)],0.011,tone,0.007,7)
		g.oval(Vector3(-0.022*s,-tip-0.003,z-0.004),Vector3(0.007,0.007,0.007),tone,6,3)
	g.stroke([Vector3(-0.012*s,-0.037,-0.012),Vector3(-0.026*s,-0.062,-0.036),Vector3(-0.028*s,-0.09,-0.048)],0.016,tone,0.01,7)
	g.oval(Vector3(-0.028*s,-0.09,-0.048),Vector3(0.011,0.013,0.011),tone,7,4)
	if kind=="anna" and s==-1:
		g.line(Vector3(0,-0.088,0.008),Vector3(0,-0.095,0.008),0.012,BRASS)

func thigh(s: int) -> void:
	g.loft([[-0.429,0.05,0.058],[-0.399,0.07,0.078],[-0.357,0.068,0.084,-0.009],[-0.33,0.075,0.082],[-0.299,0.071,0.079,0.002,0,0.84],[-0.26,0.08,0.091],[-0.14,0.084,0.092],[-0.04,0.087,0.094],[0.038,0.081,0.092]],trouser)
	g.lock([Vector3(-0.026*s,-0.28,0.077),Vector3(0.019*s,-0.251,0.092),Vector3(0.067*s,-0.214,0.059)],0.008,0.01,trouser.lightened(0.045))
	g.lock([Vector3(-0.057*s,-0.344,0.047),Vector3(0.014*s,-0.334,0.079),Vector3(0.062*s,-0.349,0.038)],0.007,0.009,trouser.darkened(0.126))
	g.line(Vector3(0.094*s,-0.04,0.009),Vector3(0.071*s,-0.35,0),0.0025,trouser.lightened(0.104))
	g.stroke([Vector3(0.066*s,-0.289,-0.033),Vector3(0.024*s,-0.319,-0.084),Vector3(-0.037*s,-0.334,-0.069)],0.005,trouser.lightened(0.06),0.001)

func shin() -> void:
	g.loft([[-0.326,0.054,0.059],[-0.27,0.055,0.059],[-0.259,0.066,0.074,0.003],[-0.243,0.06,0.063,0.007,0,0.74],[-0.227,0.069,0.072,0.009],[-0.193,0.06,0.067,0.01],[-0.095,0.069,0.071,0.012],[-0.081,0.061,0.071],[-0.056,0.075,0.074],[-0.039,0.064,0.069,0,0,0.88],[0,0.068,0.078,-0.003],[0.036,0.057,0.063]],trouser)
	g.loft([[-0.389,0.059,0.068],[-0.327,0.061,0.07],[-0.306,0.056,0.064],[-0.281,0.064,0.07],[-0.225 if feminine else -0.266,0.064,0.071]],BOOT)
	g.loft([[-0.285,0.067,0.073],[-0.262,0.067,0.073]],SADDLE)

func shoe(s: int) -> void:
	g.loft([[-0.071,0.062,0.132,-0.058],[-0.034,0.061,0.13,-0.056],[-0.014,0.058,0.108,-0.039],[0.018,0.054,0.082,-0.016],[0.043,0.056,0.067]],BOOT,13,0.75)
	g.loft([[-0.084,0.064,0.087,-0.107],[-0.065,0.065,0.087,-0.107]],DARK,12,0.69)
	g.loft([[-0.075 if s==1 and kind=="anna" else -0.084,0.06,0.047,0.025],[-0.06,0.06,0.047,0.025]],DARK,10,0.58)
	# wet soil at the welts, with a missing heel on Anna's right shoe
	for i in 14:
		var t = i*TAU/14.0
		var mud = Color("594236").lerp(Color("926f4a"),0.25+0.18*sin(t*16))
		var center = Vector3(0.061*signf(cos(t))*pow(absf(cos(t)),0.75),-0.061+0.005*sin(t*7.4+s),-0.058+0.131*signf(sin(t))*pow(absf(sin(t)),0.75))
		g.oval(center,Vector3(0.007,0.005+0.005*absf(cos(t*7.86)),0.01),mud,5,3)
	g.loft([[-0.069,0.065,0.134,-0.058],[-0.06,0.065,0.134,-0.058]],Color("76543a"),13,0.74)
	for j in range(3):
		for k in [-1,1]:
			g.line(Vector3(0.025*k,j*0.014,-0.109+j*0.014),Vector3(-0.025*k,j*0.014+0.012,-0.095+j*0.014),0.0032,Color("937961"))

func harness() -> void:
	for s in [-1,1]:
		var band = [Vector3(0.099*s,0.424,0.143),Vector3(0.102*s,0.517,0.086),Vector3(0.121*s,0.549,0),Vector3(0.129*s,0.491,-0.092),Vector3(0.143*s,0.371,-0.109),Vector3(0.161*s,0.265,-0.077),Vector3(0.182*s,0.228,-0.007),Vector3(0.165*s,0.196,0.102),Vector3(0.13*s,0.188,0.158)]
		g.stroke(band,0.018,SADDLE,0.014,6)
		g.stroke([band[2]+Vector3(0,0.017,0),band[3]+Vector3(0,0,-0.016),band[4]+Vector3(0,0,-0.015),band[5]+Vector3(0,0,-0.012)],0.002,BRASS)
		g.block(Vector3(0.14*s,0.364,-0.116),Vector3(0.045,0.036,0.018),BRASS,Vector3(0,-0.33*s,0.11*s))
		g.block(Vector3(0.14*s,0.365,-0.124),Vector3(0.033,0.022,0.012),BOOT,Vector3(0,-0.33*s,0.11*s))

func rucksack(mother: bool) -> void:
	var canvas = Color("8b4731") if mother else Color("777452")
	var shadow = canvas.darkened(0.27)
	var trim = canvas.lightened(0.13)
	var edge = Color("422a20")
	var leather = Color("603723") if mother else Color("814d2b")
	var h = 0.311 if mother else 0.387
	var w = 0.182 if mother else 0.151
	var deep = 0.081 if mother else 0.094
	g.loft([[0.002,w-0.026,deep-0.019],[0.02,w,deep],[0.061,w+0.002,deep+0.004],[h*0.5,w-0.006,deep],[h*0.7,w+0.001,deep],[h-0.071,w,deep+0.005],[h-0.033,w-0.009,deep-0.005],[h-0.014,w-0.023,deep-0.008]],canvas,16,0.49)
	g.loft([[0.001,w-0.022,deep-0.013],[0.011,w+0.001,deep],[0.042,w+0.006,deep+0.004],[0.048,w+0.004,deep+0.006]],edge,16,0.48)
	# stitched side gussets
	for s in [-1,1]:
		g.stroke([Vector3((w-0.007)*s,0.046,deep*0.72),Vector3((w-0.012)*s,h*0.46,deep*0.72),Vector3((w-0.008)*s,h-0.061,deep*0.72)],0.004,trim)
		for k in 6:
			g.line(Vector3((w+0.002)*s,0.066+0.022*k,0.012),Vector3((w+0.002)*s,0.074+0.022*k,0.012),0.0019,PIPING)
		if not mother:
			# bellows pockets at the sides
			g.loft([[0.032,0.025,0.054,0.017,0.157*s],[0.049,0.033,0.068,0.017,0.157*s],[0.191,0.03,0.064,0.017,0.157*s],[0.205,0.022,0.056,0.016,0.157*s]],canvas,10,0.58)
			g.loft([[0.153,0.034,0.069,0.017,0.157*s],[0.197,0.035,0.067,0.017,0.157*s],[0.218,0.022,0.05,0.017,0.157*s]],trim,10,0.64)
			g.oval(Vector3(s*0.192,0.168,0.012),Vector3(0.004,0.009,0.009),BRASS)
	g.loft([[h-0.135,w-0.032,deep-0.016,0.023],[h-0.11,w+0.004,deep+0.013,0.012],[h-0.053,w+0.006,deep+0.009,0.009],[h-0.013,w-0.008,deep+0.003],[h,w-0.024,deep-0.011]],trim,16,0.56)
	# hand-stitched fold on the flap
	g.stroke([Vector3(-w+0.019,h-0.106,deep+0.007),Vector3(-w+0.049,h-0.123,deep+0.018),Vector3(0,h-0.128,deep+0.02),Vector3(w-0.049,h-0.123,deep+0.018),Vector3(w-0.019,h-0.106,deep+0.007)],0.005,shadow)
	for k in range(-8,9):
		g.line(Vector3(0.012*k-0.003,h-0.11,deep+0.025-0.00012*k*k),Vector3(0.012*k+0.003,h-0.11,deep+0.025-0.00012*k*k),0.00145,PIPING)
	if mother:
		var p=Vector3(0,h,0)
		g.stroke([p+Vector3(-0.068,0,0),p+Vector3(-0.053,0.038,0),p+Vector3(-0.033,0.049,0),p+Vector3(0.042,0.049,0),p+Vector3(0.056,0.037,0),p+Vector3(0.072,0,0)],0.011,edge)
		for s in [-1,1]:
			g.block(Vector3(0.135*s,0.131,0.089),Vector3(0.025,0.194,0.009),edge,Vector3(0,-s*0.26,0))
		# brass clasp with raised escutcheon
		g.block(Vector3(0,0.181,0.109),Vector3(0.071,0.063,0.018),edge)
		g.block(Vector3(0,0.18,0.121),Vector3(0.048,0.044,0.012),BRASS)
		g.block(Vector3(0,0.182,0.129),Vector3(0.039,0.032,0.009),Color("987042"))
		g.block(Vector3(0,0.177,0.135),Vector3(0.021,0.008,0.007),BRASS)
		for s in [-1,1]:
			g.stroke([Vector3(0,0.251,0.102),Vector3(0.023*s,0.266,0.102),Vector3(0.041*s,0.269,0.103)],0.004,PIPING,0.001)
	else:
		# frayed front pocket
		g.loft([[0.036,0.096,0.034,0.111],[0.06,0.109,0.042,0.113],[0.172,0.106,0.041,0.111],[0.19,0.092,0.034,0.109]],canvas,12,0.6)
		g.loft([[0.135,0.103,0.044,0.115],[0.146,0.112,0.046,0.114],[0.189,0.111,0.045,0.112],[0.201,0.089,0.033,0.105]],trim,12,0.62)
		g.block(Vector3(0,0.084,0.158),Vector3(0.064,0.038,0.005),shadow,Vector3(0,0,-0.11))
		for j in 5:
			g.line(Vector3(-0.025+j*0.011,0.073,0.163),Vector3(-0.022+j*0.011,0.078,0.163),0.0014,PIPING)
		# rolled bedding with twill stripes and leather webbing 
		var cloth=Color("546968")
		g.line(Vector3(-0.198,h+0.016,0.062),Vector3(0.198,h+0.016,0.062),0.063,cloth,-1,14)
		for s in [-1,1]:
			var center=Vector3(0.197*s,h+0.016,0.062)
			g.oval(center,Vector3(0.005,0.063,0.063),cloth,13,8)
			var spiral=[]
			for j in 30:
				var a=j*0.55
				spiral.append(center+Vector3(0.005*s,sin(a)*j*0.002,cos(a)*j*0.002))
			g.stroke(spiral,0.0029,cloth.darkened(0.31))
			for x in [0.153,0.167]:
				g.line(Vector3(x*s,h+0.016,0.062),Vector3((x+0.007)*s,h+0.016,0.062),0.064,Color("c6af86"),-1,14)
			g.line(Vector3(0.081*s,h+0.016,0.062),Vector3(0.113*s,h+0.016,0.062),0.066,leather,-1,14)
			g.block(Vector3(0.096*s,h-0.059,0.123),Vector3(0.032,0.171,0.014),leather)
			g.block(Vector3(0.096*s,h-0.168,0.11),Vector3(0.032,0.099,0.015),edge)
			g.block(Vector3(0.096*s,h-0.121,0.128),Vector3(0.043,0.04,0.01),BRASS)
			g.block(Vector3(0.096*s,h-0.121,0.135),Vector3(0.031,0.027,0.01),leather)
			g.block(Vector3(0.096*s,h-0.125,0.141),Vector3(0.005,0.021,0.006),BRASS)
			g.oval(Vector3(0.096*s,h-0.171,0.12),Vector3(0.005,0.005,0.003),BRASS)
			g.oval(Vector3(0.068*s,0.154,0.157),Vector3(0.008,0.008,0.006),BRASS)
		g.block(Vector3(0,h-0.062,0.121),Vector3(0.097,0.038,0.007),BOOT,Vector3(0,0,0.047))
		for s in [-1,1]:
			g.stroke([Vector3(0,h-0.069,0.126),Vector3(0.014*s,h-0.058,0.126),Vector3(0.032*s,h-0.055,0.127)],0.003,PIPING,0.0006)

func scarf_end(x: float,y: float,z: float,length: float) -> void:
	g.loft([[y-length,0.036,0.011,z,x-0.006],[y-length+0.092,0.042,0.012,z,x+0.004],[y-length*0.48,0.037,0.014,z,x+0.012],[y,0.043,0.023,z,x]],WINE,9,0.54)
	for i in range(7):
		g.line(Vector3(x-0.038+i*0.011,y-length+0.005,z),Vector3(x-0.043+i*0.011,y-length-0.024-0.008*sin(i*3),z+0.004*cos(i)),0.0039,WINE,0.002)
	for j in [0.027,0.044,0.05]:
		var q=Vector3(x-0.004,y-length+j,z)
		g.block(q,Vector3(0.076,0.006,0.025),Color("d59b6c"))

func muffler() -> void:
	g.loft([[0.486,0.106,0.101,-0.031],[0.506,0.135,0.134,-0.022],[0.529,0.129,0.135,-0.02],[0.538,0.123,0.126,-0.021,0,0.77],[0.55,0.128,0.122,-0.021],[0.568,0.105,0.107,-0.018],[0.581,0.087,0.089,-0.021]],WINE,15)
	g.stroke([Vector3(-0.125,0.533,-0.025),Vector3(-0.091,0.511,-0.125),Vector3(0.025,0.518,-0.149),Vector3(0.084,0.541,-0.117),Vector3(0.108,0.554,-0.062)],0.012,WINE.lightened(0.08))
	g.oval(Vector3(-0.067,0.502,-0.124),Vector3(0.053,0.046,0.047),WINE)
	scarf_end(-0.073,0.49,-0.139,0.319)
	scarf_end(-0.041,0.472,-0.153,0.204)

# Two-link planar solver. Angles are measured about X from the hanging limb.
func _joint(height: float,forward: float,a: float,b: float) -> Vector2:
	var d = clampf(sqrt(height*height+forward*forward),absf(a-b)+0.001,a+b-0.00005)
	var pitch = atan2(forward,height)
	return Vector2(pitch+acos(clampf((a*a+d*d-b*b)/(2*a*d),-1,1)),-acos(clampf((d*d-a*a-b*b)/(2*a*b),-1,1)))

func animate(delta: float,speed: float,pose: String) -> void:
	if not rig: return
	if pose=="dead":
		if previous!="dead": _still()
		previous = pose
		return
	var sit = pose=="sit"
	var snap = previous=="" or previous=="dead" or delta<=0.0
	var k = 1.0 if snap else 1.0-exp(-delta*14)
	var vel = 0.0 if sit or pose=="reach" else minf(absf(speed),6.5)/actor_scale
	var walk = minf(vel*1.15,1.0)
	blend=lerpf(blend,walk,k)
	duck=lerpf(duck,1.0 if pose=="crouch" else 0.0,k)
	fast=lerpf(fast,clampf((vel-2.3)*0.62,0.0,1.0) if pose=="run" or vel>2.3 else 0.0,k)
	arm_weight=lerpf(arm_weight,1.0 if pose=="reach" else 0.0,k)
	previous = pose
	clock += delta
	var cadence = minf(1.85,vel/(1.33+fast*1.37-duck*0.38))
	step = fposmod(step+TAU*cadence*delta,TAU)
	var swing = cos(step)*blend
	var breath = sin(clock*2.2+blink_offset)
	var sway = sin(clock*0.92+blink_offset*0.2)
	var bob = -cos(2.0*step)
	var rise = (bob-1.0)*(0.038+fast*0.021)*blend
	var y = 0.842+rise-duck*0.407
	var z = duck*0.147
	var lean = -0.07-0.082*blend-0.183*fast-0.577*duck
	if sit:
		y=0.559
		z=0
		lean=-0.156
	pelvis.position=Vector3(0.004*sway+0.021*sin(step)*blend,y,z)
	pelvis.rotation=Vector3.ZERO
	torso.rotation=Vector3(lean+breath*0.009,-0.125*swing-0.017*sway*(1.0-arm_weight),0.012*sway+0.04*sin(step)*blend)
	head.position.z=-0.027
	head.rotation=Vector3(-lean*0.67-0.069+0.022*sin(0.63*clock+blink_offset),0.11*swing+0.12*sin(clock*0.67+blink_offset),-sway*0.022)
	if sit: head.rotation.x-=0.164
	var blink=fposmod(clock+1.6+0.14*blink_offset,4.56)
	eyes.scale.y=clampf(absf(0.086-blink)*15,0.045,1.0)
	for pack in packs.values():
		pack.rotation.z=swing*0.046
		pack.position.y=0.103+blend*0.012*sin(step*2.0+0.54)
	scarf_node.rotation.z=0.015*sway+0.043*swing
	for i in range(2):
		var s=i*2-1
		var phase=fposmod(step+PI*i,TAU)
		var stride=blend*(0.324+0.218*fast-0.141*duck)
		var fwd=stride*cos(phase)-s*0.03*(1.0-blend)+z
		var lift=maxf(-sin(phase),0.0)*(0.121+0.19*fast-0.038*duck)*blend
		var tip=maxf(sin(phase-2.58),0)*blend*(0.36+fast*0.41)
		if sit:
			fwd=0.392-0.057*s
			lift=0
			tip=0
		var angles=_joint(y-0.084-lift-tip*0.176,fwd,0.39,0.37)
		hip[i].rotation=Vector3(angles.x,0.0,s*(0.025+0.056*duck))
		leg[i].rotation=Vector3(angles.y,0,0)
		boot[i].rotation=Vector3(-angles.x-angles.y-tip,-s*0.063,-hip[i].rotation.z)
		var ahead = -swing*(1-2*i)
		var elbow=0.218+0.52*blend+0.515*fast+0.27*duck
		var shoulder=-0.16+ahead*(0.45+fast*0.39)-lean*0.33-0.12*blend
		var roll=s*(0.161+0.092*duck+0.053*fast)
		var wrist=-0.08+0.07*ahead
		if sit:
			shoulder=0.37
			elbow=0.92
			roll=s*0.104
			wrist=-0.22
		if i==1:
			shoulder=lerpf(shoulder,1.131,arm_weight)
			elbow=lerpf(elbow,0.785,arm_weight)
			roll=lerpf(roll,0.044,arm_weight)
			wrist=lerpf(wrist,-0.273,arm_weight)
		if kind=="soldier" and i==1 and not sit and pose!="reunion":
			shoulder=0.18-lean
			elbow=1.37
			roll=0.09
			wrist=0.02
		if pose=="reunion":
			shoulder=1.10+0.124*s
			elbow=0.43
			roll=s*0.36
			wrist=0.33
		upper[i].rotation=Vector3(shoulder,0.13*s*(1.0-arm_weight),roll)
		lower[i].rotation=Vector3(elbow,s*(0.16+0.074*blend)*(1.0-arm_weight),0)
		hands[i].rotation=Vector3(wrist,s*0.234,0)

func _still() -> void:
	eyes.scale.y=0.048
	pelvis.position=Vector3(0,0.161,0)
	pelvis.rotation=Vector3(PI/2,PI,0.0)
	torso.rotation=Vector3(0.026,0.096,0.042)
	head.position.z=-0.009
	head.rotation=Vector3(0.173,0.81,-0.052)
	scarf_node.rotation.z=0.015
	for i in 2:
		var s=i*2-1
		upper[i].rotation=Vector3(-0.109-i*0.375,-0.026-i*0.072,s*(0.43+i*0.37))
		lower[i].rotation=Vector3(-0.031-i*0.151,-0.102*i,s*(0.14+i*0.77))
		hands[i].rotation=Vector3(-0.14,s*1.29,0.086)
		hip[i].rotation=Vector3(0.06+i*0.274,-0.145*s,0.056*s)
		leg[i].rotation=Vector3(-0.243-i*0.592,0,0)
		boot[i].rotation=Vector3(-0.31,s*-0.274,0)
