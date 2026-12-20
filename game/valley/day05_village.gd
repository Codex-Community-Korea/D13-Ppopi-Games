extends "res://valley/region.gd"

# November 21, adapted from the November 18 village built during the contest. Municipal shutters are down. Avoid the motor road by following
# the dry-stone walls of the millrace. Coordinates are in metres, north is -Z.
const SHOP_BLOCK := Vector3(0,0,-40)
const BLUE := Color("234f71")
const SLATE := Color("485258")
const CHALK := Color("ded1ae")
const BRICK := Color("915b43")
const RUST := Color("a4422d")
const NIGHT := Color("1d2024")
const KHAKI := Color("596047")
const WARM := Color("ffb566")
const COLD := Color("98c3e4")
var _v_font: SystemFont

func build(place:String,day:int,flags:Dictionary) -> void:
	if place!="market" or day!=5:
		super.build(place,day,flags)
		return
	points={
		"spawn":Vector3(0,0,34),"watch":Vector3(0,0,17),
		"fork":Vector3(0,0,12),"alley_in":Vector3(-18,0,12),
		"alley":Vector3(-18,0,3),"alley_out":Vector3(-18,0,-5),
		"road":Vector3(0,0,3),"join":Vector3(0,0,-5),
		"mill":Vector3(8.65,0,-5.68),"turn":Vector3(8.65,0,-28.71),
		"square":Vector3(0,0,-28.71),"row":Vector3(0,0,-43.81),
		"bread":(SHOP_BLOCK+Vector3(0,0,-10)),"corner":(SHOP_BLOCK+Vector3(9,0,-10)),
		"door":(SHOP_BLOCK+Vector3(9,0,-15)),"inside":(SHOP_BLOCK+Vector3(9,0,-18)),
		"baker":(SHOP_BLOCK+Vector3(9,0,-21)),"baker_start":(SHOP_BLOCK+Vector3(5,0,-22)),
		"mountain":Vector3(0,0,12.4),"patrol_a":Vector3(-2.9,0,2),
		"patrol_b":Vector3(5,0,2),"post":Vector3(8,0,4),
		"truck":Vector3(-6.8,1.12,5.64)
	}
	_flags=flags
	_day=day
	_rng.seed=18111944
	_body=StaticBody3D.new()
	_body.name="Village"
	add_child(_body)
	_materials_init()
	_v_font=SystemFont.new()
	_v_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	_v_font.font_weight=700
	_soil()
	_hillside()
	_street()
	_blockade()
	_transit()
	_truck()
	_bread_shop()
	_yard()
	_mill_lane()
	_school_lane()
	_flush(self)
	_refresh_layers()

func _refresh_layers() -> void:
	super._refresh_layers()
	if _layers.has("BakeryShut"):
		var out:=false
		_layers.BakeryShut.visible=not out
		_layers.BakeryAjar.visible=out

func _label(p:Vector3,words:String,height:float,ink:=CHALK,turn:=0.0) -> void:
	var l:=Label3D.new()
	l.font=_v_font
	l.text=words
	l.pixel_size=height/90.0
	l.font_size=90
	l.outline_size=0
	l.modulate=ink
	l.shaded=true
	l.double_sided=false
	l.transform=_origin*Transform3D(Basis(Y,turn),p)
	add_child(l)

func _soil() -> void:
	# Damp earth. The runnels are polished where the lorries' wheels pass.
	# Reuse the region's seamless noise at three scales, no external textures.
	var mud:=Shader.new()
	mud.code="""
shader_type spatial;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
varying vec2 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
	float coarse=texture(grain,p*0.065).r;
	float clod=texture(grain,p*0.41+p.yx*0.017).r;
	float grit=texture(grain,p*1.79).r;
	float ripple=texture(grain,p*vec2(0.14,0.88)).r;
	float road=1.0-smoothstep(3.68,4.05,abs(p.y-3.0+coarse*1.18-.92));
	float rut=abs(abs(abs(p.y-3.0)-1.82)-.91);
	float tire=(1.-smoothstep(.08,.23,rut+0.38*(ripple-.79)))*road;
	float worn=1.0-smoothstep(1.2,2.18,abs(p.x+sin(p.y*.38)*.42+(coarse-.8)*2.));
	float wet=smoothstep(.821,.861,coarse*.61+ripple*.29+clod*.1+tire*.046);
	float k=clamp(1.+(coarse-.785)*1.26+(clod-.785)*1.06+(grit-.785)*1.98,.52,1.45);
	vec3 earth=mix(vec3(.31,.286,.251),vec3(.43,.376,.299),worn*.77);
	earth=mix(earth,vec3(.385,.366,.331),road);
	earth*=k*(1.-.24*tire);
	earth=mix(earth,vec3(.212,.241,.26)*k,wet*.89);
	float grazing=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
	earth+=vec3(.29,.38,.47)*wet*grazing*.72;
	ALBEDO=OUTPUT_IS_SRGB?earth:pow(earth,vec3(2.2));
	ROUGHNESS=mix(.96,.22,wet);
	SPECULAR=.16+.58*wet;
}
"""
	var surface:=ShaderMaterial.new()
	surface.shader=mud
	surface.set_shader_parameter("grain",_materials[0].albedo_texture)
	var plane:=PlaneMesh.new()
	plane.size=Vector2(168,168)
	plane.material=surface
	var ground:=MeshInstance3D.new()
	ground.mesh=plane
	add_child(ground)
	_solid(-Y*.75,Vector3(168,1.5,168))
	_bounds(-20.36,16.81,-74.6,39.4)
	# Ruts, leaves, aggregate, and the irregular edges of the cobbled lanes.
	for n in 1490:
		var a:=Vector3(_r(-20,14),.009,_r(-24,21))
		var stone:=_rng.randf()<.65
		var k:=Basis(Y,_r(-PI,PI))
		var edge:=k.x*_r(.02,.142)
		var tint:Color=[TAR,SLATE,ASH][_rng.randi_range(0,2)] if stone else [OCHRE,WOOD,OLIVE][_rng.randi_range(0,2)]
		_poly(a-edge,a+Y*_r(.009,.042)+k.z*.041,a+edge,a-k.z*.043,_tone(tint,_r(.62,1.15)),2)
	for j in [-1,1]:
		for x in range(-22,17):
			if abs(x)<3 or x<-16: continue
			var p:=Vector3(x+.5,.017,3.01+j*4.021)
			_box(p,Vector3(.976,.087,.23),_tone(ROCK,_r(.81,1.19)))
			if x%3==0:_fringe(p+Z*j*.17,8,.46)
	for pos in [(SHOP_BLOCK+Vector3(-1,0,-10.79)),(SHOP_BLOCK+Vector3(9,0,-14.09)),(SHOP_BLOCK+Vector3(8.2,0,-22.76)),Vector3(-18,0,10.7)]:
		for j in 6:
			for i in range(-7,8):
				var q:Vector3=pos+Vector3(i*.44+(j%2)*.192,.008,j*.261-.68)
				if pos.x<0 and pos.x>-3:q.x+=.98
				if _rng.randf()<.074:continue
				_box(q,Vector3(.416,_r(.021,.048),.243),_tone(ASH,_r(.58,1.12)),false,Y*_r(-.07,.07),false,2)

func _hillside() -> void:
	_backdrop(Vector3(0,0,-13),79.0)
	for side in [-1,1]:
		_solid(Vector3(12.59*side,2.06,27.1),Vector3(16.4,5.3,24.6))
		for i in 16:
			var z:=15.2+i*1.74
			var p:=Vector3(side*_r(5.92,7.36),-.35,z)
			var h:=.72+(z-14)*.132
			_stone(p,_r(1.74,2.8),h,_tone(ROCK,.78))
			_pine(p+X*side*_r(.0,3.9),_r(8.8,15.),true)
			_pine(p+X*side*_r(6.2,12.8),_r(8.,18.),true)
			var foot:=Vector3(side*_r(3.12,4.23),0,z)
			_stone(foot,_r(.34,.72),_r(.22,.53))
			_fringe(foot-X*side*.38,15,1.27)
		_tree(Vector3(3.46*side,0,19.+side*1.13),8.79,true)
		for n in 27:
			_fringe(Vector3(side*_r(2.49,3.77),0,_r(14.6,37.)),8,_r(.41,1.16))
	for i in 10:
		_stone(Vector3(i*1.3-5.,0,41.),2.24,_r(1.48,2.32))
		_pine(Vector3(i*1.6-8.,0,42.1),_r(9.6,16.3),true)
	_fence(Vector3(2.84,0,16.),Vector3(3.32,0,26.2),.92)
	_fence(Vector3(-3.52,0,19.),Vector3(-3.41,0,24.3),.79)
	_cart(Vector3(2.76,0,29.6),-.24)
	_barrel(Vector3(3.01,0,27.9),1.03)
	# The split tree and the fallen branch mark the mountain entrance on the return trip.
	_tree(Vector3(-3.32,0,31.76),9.05,true)
	_tube(Vector3(-3.17,.1,30.3),Vector3(-3.18,1.1,31.75),.26,.31,TAR)
	_tube(Vector3(-3.18,1.1,31.75),Vector3(-3.18,1.15,31.8),.31,.23,PINE)
	_board(Vector3(-3.32,1.72,31.55),Vector3(.44,.12,.078),CLOTH)
	_house(Vector3(-8.91,0,15.22),PI,8.,6.,4.47,Color("847668"),false)
	_fence(Vector3(-20.44,0,15.23),Vector3(-12.83,0,15.23),1.76,true)
	_house(Vector3(-15.3,0,17.52),PI,6.44,5.74,6.1,ASH,false)
	_house(Vector3(8.87,0,15.1),PI,8.81,6.2,5.83,DUST,false)
	_fence(Vector3(3.65,0,14.12),Vector3(15.13,0,14.12),1.98,true)

func _stone_wall(a:Vector3,b:Vector3,height:float,damage:=false) -> void:
	# Continuous collider even where the parapet has crumbled.
	var axis:=a.direction_to(b)
	var across:=axis.cross(Y)
	var length:=a.distance_to(b)
	var angle:=atan2(-axis.z,axis.x)
	var n:=ceili(length/.75)
	var width:=length/n
	var rows:=ceili(height/.288)
	var thick:=height/rows
	for i in n:
		var count:=rows
		if damage:
			var hole:=.53-absf((i+.5)/n-.58)*1.46
			count-=maxi(0,roundi(hole*rows+_r(-1.,1.)))
		var base:=a+axis*(i+.5)*width
		var h:=count*thick
		_solid(base+Y*h*.5,Vector3(width+.015,h,.61),Basis(Y,angle))
		_box(base+Y*h*.49,Vector3(width+.001,h*.98,.417),_tone(ROCK,.64),false,Y*angle)
		for j in count:
			var p:=base+Y*(j+.48)*thick
			var c:=_tone(ASH if j!=count-1 else DUST,_r(.71,1.17))
			_box(p,Vector3(width-.012,thick-.014,_r(.46,.56)),c,false,Y*angle+Z*_r(-.018,.018))
			for side in [-1,1]:
				if j%2==0:
					_box(p+across*side*.262+axis*width*.18,Vector3(.033,thick,.035),_tone(ROCK,.58),false,Y*angle)
		if count==rows:
			_box(base+Y*(h+.042),Vector3(width-.008,.113,.634),_tone(ROCK,_r(.82,1.07)),false,Y*angle)
		else:
			var q:=base+across*_r(.27,.89)
			_box(q+Y*.13,Vector3(.395,.216,.261),_tone(ASH,_r(.78,1.07)),false,Vector3(_r(-.23,.23),_r(0,3),.12))
			_fringe(q-X*.12,6,.41)
		_contact(base,.85,.79,.61)
		if i%3==2:_fringe(base+across*.37,8,.58)

func _shutter(p:Vector3,w:float,h:float,leak:=false,tint:=OLIVE) -> void:
	_box(p,Vector3(w+.13,h+.14,.114),TAR)
	if leak:
		_box(p+Z*.061,Vector3(w-.05,h-.045,.022),Color("d57e41"),false,V,false,1)
		_light(p+Z*.44,.95,2.73,WARM,true)
	else:
		_box(p+Z*.061,Vector3(w-.051,h-.046,.023),NIGHT)
	for i in 8:
		_board(p+X*w*(i-3.5)/8.+Z*.116,Vector3(w*.125-.013,h,.064),_tone(tint,_r(.83,1.12)))
	for s in [-1,1]:
		for k in [-1,1]:
			_board(p+Vector3(w*.249*s,h*.37*k,.156),Vector3(w*.486,.084,.048),IRON)
			_box(p+Vector3(w*.49*s,h*.37*k,.163),Vector3(.071,.132,.074),TAR)
	_board(p-Y*(h*.5+.076)+Z*.11,Vector3(w+.35,.15,.37),ASH)

func _street() -> void:
	# South lane. The broken parapet at the fork leaves a clear sightline
	# to the military road. The mill wall blocks the patrol's western view.
	_stone_wall(Vector3(-3.36,0,9.46),Vector3(-1.44,0,9.46),1.09)
	_stone_wall(Vector3(-15.45,0,9.08),Vector3(-3.35,0,9.08),2.32,true)
	_stone_wall(Vector3(-15.48,0,-2.27),Vector3(-15.48,0,9.1),2.38,true)
	_stone_wall(Vector3(-15.5,0,-2.26),Vector3(-3.41,0,-2.26),2.09,true)
	_stone_wall(Vector3(3.38,0,8.05),Vector3(13.9,0,8.05),2.05,true)
	_stone_wall(Vector3(3.32,0,-1.49),Vector3(14.67,0,-1.49),2.52,true)
	_stone_wall(Vector3(-20.26,0,-8.42),Vector3(-20.26,0,15.45),2.48,true)
	_house(Vector3(-21.16,0,10.95),PI*.5,7.8,7.,6.72,ASH,false)
	_house(Vector3(-21.33,0,-.12),PI*.5,9.,6.82,4.35,DUST,false)
	_house(Vector3(-20.82,0,-7.28),PI*.5,5.88,8.6,6.73,WOOD,false)
	_house(Vector3(-13.24,0,-8.36),0,8.62,6.8,5.84,ASH,false)
	_house(Vector3(-6.33,0,-8.39),0,5.86,6.84,3.32,DUST,false)
	_house(Vector3(14.22,0,-7.82),-PI*.5,9.7,8.,6.67,ASH,false)
	_house((SHOP_BLOCK+Vector3(16.98,0,-18.62)),-PI*.5,8.3,6.23,5.94,Color("817765"),false,false)
	# Keep the west exit clear behind the mill.
	_local(Vector3(-13.24,0,-8.36))
	_shutter(Vector3(-2.69,1.55,.16),1.28,1.43,true,TAR)
	_shutter(Vector3(2.69,1.55,.16),1.28,1.43)
	_local()
	_stone_wall(Vector3(-20.34,0,-8.51),Vector3(-17.5,0,-8.51),2.79)
	_crate(Vector3(-16.12,0,8.84),1.15)
	_crate(Vector3(-16.16,.94,8.82),.9)
	_barrel(Vector3(-16.05,0,7.71))
	_cart(Vector3(-16.44,0,.52),.03)
	_barrel(Vector3(-19.52,0,-1.56))
	_tree(Vector3(-19.37,0,4.33),9.42,true)
	_pole(Vector3(-19.38,0,13.52),Vector3(-19.58,0,2.39))
	_pole(Vector3(-19.58,0,2.39),Vector3(-19.51,0,-7.32))
	_pole(Vector3(-19.51,0,-7.32),Vector3(-7.83,0,-7.5))
	_pole(Vector3(-7.83,0,-7.5),Vector3(2.64,0,-7.68))
	_pole(Vector3(2.64,0,-7.68),Vector3(13.43,0,-6.33))
	_pole(Vector3(13.43,0,-6.33),Vector3(13.21,0,7.38))
	_pole(Vector3(13.21,0,7.38),Vector3(3.96,0,10.83))
	_pole(Vector3(3.96,0,10.83),Vector3(-6.38,0,10.1))
	_pole(Vector3(-6.38,0,10.1),Vector3(-19.38,0,13.52))
	# Bombed-out block. Doorway and one charred timber protrude above the shell.
	_local(Vector3(-8.3,0,-1.94))
	for i in 10:
		var tall:=maxf(.2,absf(i-4)*_r(.71,1.14))
		_box(Vector3(i-4.5,tall*.5,0),Vector3(1.,tall,.4),_tone(ASH,_r(.78,1.04)))
		for k in 3:
			_box(Vector3(i-4.5+k*.28,tall+.1,.06),Vector3(.26,.24,.33),_tone(BRICK,_r(.81,1.12)),false,Z*_r(-.19,.19))
			_stone(Vector3(i-4.5,0,_r(.41,.94)),_r(.23,.48),_r(.174,.43))
	_solid(Vector3(0,.76,.43),Vector3(10.,1.51,.97))
	_line(Vector3(-4.6,4.65,.17),Vector3(-1.73,.87,.8),.27,TAR)
	_line(Vector3(4.42,4.86,.16),Vector3(2.21,1.,.92),.29,NIGHT)
	_local()
	_cart(Vector3(-8.86,0,13.94),-1.5)
	_crate(Vector3(-11.26,0,14.),1.19)
	_crate(Vector3(-12.55,0,14.),1.13)
	_crate(Vector3(-11.85,.97,14.),.93)
	_barrel(Vector3(-5.43,0,-7.17))
	_barrel(Vector3(-6.42,0,-7.29),1.14)
	_crate(Vector3(4.36,0,-2.52))
	_crate(Vector3(5.07,0,-2.52))
	_crate(Vector3(4.64,.82,-2.52),.77)
	_stone_wall(Vector3(14.42,0,-48.55),Vector3(14.42,0,10.39),2.81)
	_stone_wall(Vector3(14.42,0,-55.02),Vector3(14.42,0,-51.4),2.81)
	_house(Vector3(17.72,0,3.4),-PI*.5,9.31,6.1,5.81,DUST,false)
	_tree(Vector3(-4.04,0,-3.12),7.48,true)
	_tree((SHOP_BLOCK+Vector3(12.79,0,-12.64)),7.14,true)
	_crate((SHOP_BLOCK+Vector3(12.87,0,-11.41)),.91)
	_barrel((SHOP_BLOCK+Vector3(12.27,0,-12.31)))

# Two corners break the sightline between the roadblock and the private yard.
func _mill_lane() -> void:
	_house(Vector3(1.04,0,-8.54),0,8.95,16.92,6.7,Color("786858"),false,false)
	_local(Vector3(1.09,0,-8.54))
	_board(Vector3(0,3.51,.23),Vector3(4.86,.89,.155),TAR)
	_label(Vector3(0,3.52,.321),"제   분   소",.481,_tone(CHALK,.83))
	_box(Vector3(0,1.21,.11),Vector3(3.13,2.42,.12),TAR)
	for i in 16:
		_board(Vector3(-1.39+i*.185,1.21,.186),Vector3(.176,2.39,.07),_tone(WOOD,_r(.65,.91)))
	for side in [-1,1]:
		_board(Vector3(side*.736,1.18,.246),Vector3(1.45,.14,.068),TAR)
		_line(Vector3(side*.16,.19,.26),Vector3(side*1.31,2.22,.26),.114,TAR)
	_box(Vector3(0,2.68,.46),Vector3(3.58,.13,1.25),SLATE,false,X*.12)
	_light(Vector3(.54,3.74,2.19),.49,5.06,COLD)
	_local()
	_tube(Vector3(1.,0,-21.4),Vector3(1.,12.94,-21.4),.97,.57,BRICK,10)
	for h in [11.96,12.75]:_tube(Vector3(1.,h,-21.4),Vector3(1.,h+.16,-21.4),.67,.67,TAR,10)
	# Flour loading bays and a cart with a broken shaft.
	_local(Vector3(5.52,0,-16.96),PI*.5)
	for i in [-1,0,1]:
		var x:float=i*5.31
		_shutter(Vector3(x,4.37,.07),1.6,1.76,false,TAR)
		_shutter(Vector3(x,1.77,.08),1.57,1.67,i<0,KHAKI)
		_box(Vector3(x,2.87,.35),Vector3(2.37,.14,.93),SLATE,false,X*.13)
		if i<0:_light(Vector3(x,1.92,.84),.71,4.3,WARM)
	_local()
	_house(Vector3(12.62,0,-17.48),-PI*.5,9.66,6.8,3.96,SLATE,false)
	_house(Vector3(12.64,0,-27.25),-PI*.5,9.94,6.32,5.79,ASH,false)
	_cart(Vector3(11.29,0,-18.66),.1)
	for i in 7:
		_sack(Vector3(6.12,0,-23.48+i*.72),_r(.81,1.1))
	for i in 45:
		var a:=Vector3(_r(6.32,7.71),.018+i*.00014,_r(-22.01,-20.48))
		_disc(a,_r(.051,.22),_r(.035,.147),_tone(CHALK,_r(.42,.71)),_r(-1.,1.))
	_house(Vector3(-3.42,0,-22.45),PI*.5,14.63,8.92,4.67,Color("706866"),false)
	_house(Vector3(-3.56,0,-34.31),PI*.5,9.07,6.81,5.75,ASH,false)
	_house(Vector3(-3.57,0,-43.89),PI*.5,10.1,7.31,4.26,Color("796b59"),false)
	_house(Vector3(8.45,0,-32.04),0,10.51,6.21,4.21,SLATE,false)
	_house(Vector3(3.29,0,-42.14),-PI*.5,8.04,9.25,5.63,Color("887864"),false)
	_house(Vector3(-9.54,0,-49.23),0,10.6,7.6,6.77,DUST,false)
	_stone_wall(Vector3(-3.91,0,-48.78),Vector3(-3.91,0,-51.98),2.25)
	_stone_wall(Vector3(12.57,0,-32.17),Vector3(12.57,0,-48.51),2.51)
	_stone_wall(Vector3(12.57,0,-51.33),Vector3(12.57,0,-54.85),2.51)
	_stone_wall(Vector3(3.23,0,-32.1),Vector3(3.23,0,-38.16),1.9)
	_tree(Vector3(10.74,0,-30.63),8.2,true)
	_tree(Vector3(-2.84,0,-37.36),7.25,true)
	_barrel(Vector3(11.64,0,-31.07))
	_crate(Vector3(3.99,0,-31.38),1.14)
	_crate(Vector3(4.98,0,-31.37),.85)
	_crate(Vector3(4.28,.94,-31.38),.81)
	_cart(Vector3(-2.41,0,-42.35),.13)
	_barrel(Vector3(2.53,0,-39.24))
	_local(Vector3(-3.4,0,-29.1),PI*.5)
	_shutter(Vector3(0,1.57,.11),1.37,1.63,true,TAR)
	_light(Vector3(.04,1.63,.92),.67,4.62,WARM)
	_local()
	_light(Vector3(8.38,4.9,-26.45),.51,7.6,COLD)
	_light(Vector3(.06,4.7,-41.23),.38,7.5,COLD)
	# Rolled stone gutters lead round the mill and into the shop row.
	var corners=[Vector3(-1.76,0,-5.74),points.mill,points.turn,points.square,points.bread]
	for j in range(1,corners.size()):
		var a:Vector3=corners[j-1]
		var b:Vector3=corners[j]
		var axis:=a.direction_to(b)
		var edge:=axis.cross(Y)
		var n:=ceili(a.distance_to(b)/.51)
		for i in n:
			var p:=a.lerp(b,float(i)/n)
			for side in [-1,1]:
				var kerb:Vector3=p+edge*side*2.09
				_box(kerb,Vector3(.184,.078,.491),_tone(ASH,_r(.57,.92)),false,Y*atan2(axis.x,axis.z))
				if i%5==1:_fringe(kerb+edge*.19*side,5,.23)
			for k in 3:
				var chip:Vector3=p+edge*_r(-1.87,1.87)+Y*.014
				_poly(chip-edge*.12,chip+axis*.081,chip+edge*.085,chip-axis*.051,_tone(ROCK,_r(.5,1.)),2)
	_pole(Vector3(6.2,0,-8.01),Vector3(6.29,0,-24.78))
	_pole(Vector3(6.29,0,-24.78),Vector3(-2.82,0,-30.81))
	_pole(Vector3(-2.82,0,-30.81),Vector3(-2.76,0,-45.93))
	_pole(Vector3(-2.76,0,-45.93),Vector3(11.65,0,-47.71))

func _yard() -> void:
	# Annex wall. The swinging leaf, jambs, bell and collision on the aperture
	# come from res://encounter/threshold.gd in the encounter system.
	for side in [-1,1]:
		var width:=3.55 if side==-1 else 4.5
		var p:=SHOP_BLOCK+Vector3(9.+side*(1.015+width*.5),1.392,-15.)
		_box(p,Vector3(width,2.79,.393),_tone(ASH,.95),true)
		_box(p+Y*1.414,Vector3(width+.04,.159,.562),ROCK)
		_board(p+Z*.207-Y*.94,Vector3(width,.09,.086),TAR)
	_box((SHOP_BLOCK+Vector3(9,2.71,-15)),Vector3(2.16,.216,.43),WOOD,true)
	_box((SHOP_BLOCK+Vector3(9,2.86,-14.84)),Vector3(3.1,.153,1.04),SLATE,false,X*.14)
	_stone_wall(Vector3(4.38,0,-64.93),Vector3(5.44,0,-64.93),2.88)
	_stone_wall(Vector3(7.97,0,-64.93),Vector3(14.39,0,-64.93),2.88)
	_bakery_side()

func _bread_shop() -> void:
	_bakery_front()
	_emporium()

func _blockade() -> void:
	_checkpoint()

func _truck() -> void:
	_local(Vector3(-9.12,0,5.64),PI*.5)
	_solid(Vector3(0,1.29,0),Vector3(2.31,2.58,6.25))
	_lorry()
	_local()


func _bakery_front() -> void:
	_house((SHOP_BLOCK+Vector3(0,0,-11.8)),0,8.88,13.7,5.91,DUST,false,false)
	_solid((SHOP_BLOCK+Vector3(0,1.46,-11.525)),Vector3(7.98,2.89,.55))


func _weight_wall(p:Vector3,ang:float,n:int,height:int) -> void:
	_local(p,ang)
	_solid(Y*height*.115,Vector3(n*.721+.18,height*.228,.55))
	for k in height:
		for j in n:
			var b:=Vector3((j-(n-1)*.5)*.721+.151*((k%2)-.5),.127+.226*k,_r(-.04,.04))
			var c:=_tone(Color("887856"),_r(.78,1.13))
			_box(b,Vector3(.674,.234,.49),c,false,Vector3(_r(-.05,.05),_r(-.055,.055),_r(-.049,.049)))
			_tube(b-X*.396,b-X*.26,.072,.142,c,6)
			_tube(b+X*.266,b+X*.391,.144,.074,c,6)
			_board(b-Z*.25,Vector3(.61,.016,.019),_tone(c,.75))
			_board(b+Z*.25,Vector3(.61,.016,.019),_tone(c,.75))
			if j%2==0 and k==0:_contact(b-Y*.127,1.12,.71,.84)
	_local()

func _stripe(p:Vector3,w:float) -> void:
	_box(p,Vector3(w,.229,.146),_tone(CHALK,.83))
	for j in ceili(w/.641):
		_box(p+X*(w*.5-.24-j*.641),Vector3(.29,.236,.156),RUST)
	for side in [-1,1]:
		var foot:Vector3=p+X*side*(w*.5-.18)
		_board(Vector3(foot.x,p.y*.47,foot.z),Vector3(.135,p.y+.21,.144),TAR)
		_board(Vector3(foot.x,.086,foot.z),Vector3(.146,.139,.78),TAR)
	_solid(Vector3(p.x,p.y*.53,p.z),Vector3(w,p.y+.23,.36))

func _checkpoint() -> void:
	# Dull paint and hooded lamps. No exposed street lights during blackout.
	_weight_wall(Vector3(-3.47,0,7.86),0.,4,4)
	_weight_wall(Vector3(3.52,0,7.85),0.,4,4)
	_weight_wall(Vector3(6.92,0,5.83),.11,4,3)
	_weight_wall(Vector3(6.96,0,.77),-.14,4,4)
	_weight_wall(Vector3(12.64,0,3.6),PI*.5,8,5)
	_weight_wall(Vector3(-4.54,0,-.28),0.,4,3)
	_local(Vector3(3.28,0,9.02),-.165)
	_stripe(Vector3(0,.76,0),3.24)
	_board(Vector3(0,1.38,0),Vector3(2.41,1.05,.11),TAR)
	_box(Vector3(0,1.38,.064),Vector3(2.34,.979,.033),_tone(CHALK,.78))
	_box(Vector3(0,1.607,.088),Vector3(2.232,.434,.03),RUST)
	_label(Vector3(0,1.611,.112),"통 행 금 지",.341)
	_label(Vector3(0,1.124,.109),"20 시    —    04 시",.211,NIGHT)
	for side in [-1,1]:
		_board(Vector3(side*.98,1.,-.087),Vector3(.1,2.,.12),TAR)
		_box(Vector3(side*1.078,1.051,.098),Vector3(.043,.043,.032),IRON)
	_solid(Vector3(0,1.42,0),Vector3(2.43,1.071,.226))
	_board(Vector3(-1.23,1.976,.188),Vector3(.38,.154,.65),IRON)
	_tube(Vector3(-1.23,1.854,.361),Vector3(-1.23,1.929,.361),.082,.082,WARM,8,1)
	_light(Vector3(-.84,1.929,.661),0.56,3.82,WARM,true)
	_local()
	# Red and white portable rail, with a hooded trench lantern.
	_local(Vector3(-3.47,0,8.827),.174)
	_stripe(Y*.87,3.79)
	_board(Vector3(-.4,1.016,.01),Vector3(.137,2.021,.114),TAR)
	_tube(Vector3(-.4,1.66,.057),Vector3(-.4,1.66,.116),.452,.452,_tone(CHALK,.84),24)
	_tube(Vector3(-.4,1.66,.116),Vector3(-.4,1.66,.126),.387,.387,RUST,24)
	_box(Vector3(-.4,1.66,.14),Vector3(.584,.149,.022),CHALK)
	_solid(Vector3(-.4,1.51,0),Vector3(.829,1.12,.234))
	_local()
	_local(Vector3(9.26,0,3.41),-PI*.5)
	# Timber sentry shelter with a map board, field telephone and fuel cans.
	_box(Vector3(0,.09,-1.27),Vector3(2.29,.18,2.56),WOOD,true)
	_box(Vector3(0,2.87,-1.25),Vector3(2.81,.19,3.24),SLATE,false,X*.078)
	_box(Vector3(0,1.37,-2.45),Vector3(2.43,2.76,.192),KHAKI,true)
	for side in [-1,1]:
		_box(Vector3(1.09*side,.61,-1.16),Vector3(.162,1.25,2.49),KHAKI,true)
		for j in range(0,3):
			_board(Vector3(1.091*side,1.46,-2.36+j*1.18),Vector3(.143,2.87,.143),WOOD)
		_line(Vector3(1.09*side,1.22,-1.26),Vector3(1.09*side,2.56,-2.36),.135,TAR)
		_solid(Vector3(1.09*side,1.57,-1.16),Vector3(.141,2.24,2.52))
	_box(Vector3(.21,.584,-.11),Vector3(1.76,1.16,.214),KHAKI,true)
	_board(Vector3(.21,1.18,-.142),Vector3(1.85,.097,.697),WOOD)
	_board(Vector3(0,2.596,.038),Vector3(2.45,.451,.119),KHAKI)
	_label(Vector3(0,2.599,.117),"제 7 검문소",.265)
	_box(Vector3(.44,1.731,-2.331),Vector3(.838,.974,.033),DUST)
	_line(Vector3(.18,1.43,-2.292),Vector3(.51,1.87,-2.292),.024,RUST)
	_line(Vector3(.51,1.87,-2.292),Vector3(.76,2.11,-2.292),.024,RUST)
	_box(Vector3(.49,1.35,-.147),Vector3(.51,.26,.41),IRON)
	_line(Vector3(.30,1.55,-.087),Vector3(.69,1.55,-.087),.076,NIGHT)
	for j in [0.30,.69]:
		_tube(Vector3(j,1.454,-.087),Vector3(j,1.554,-.087),.075,.05,NIGHT)
	_lamp(Vector3(-.318,1.426,-.156),1.46)
	_local()
	_local(Vector3(9.83,0,6.19),-.218)
	_crate(V,1.08)
	_crate(X*1.25,1.07)
	_crate(Vector3(0,.89,0),.84)
	_barrel(X*2.46,.95)
	_local()
	_local(Vector3(9.91,0,.26),-.23)
	_stripe(Y*.93,4.82)
	_local()
	_crate(Vector3(-13.73,0,6.43),1.42)
	_crate(Vector3(-13.39,1.16,6.43),1.13)
	_barrel(Vector3(-13.39,0,5.26),1.18)
	_crate(Vector3(-12.66,0,-.14),1.19)
	_sack(Vector3(-12.56,.956,-.14),1.17)

func _lorry() -> void:
	var body:=Color("525844")
	var rubber:=Color("222320")
	var hood:=Color("686d51")
	_contact(V,1.81,4.66,.92)
	_box(Y*.721,Vector3(1.71,.288,5.996),NIGHT)
	_box(Vector3(0,1.18,2.18),Vector3(1.38,.887,1.66),body)
	_box(Vector3(0,1.666,2.18),Vector3(1.43,.11,1.669),hood)
	_box(Vector3(0,.619,3.033),Vector3(2.153,.198,.21),IRON)
	_box(Vector3(0,1.146,3.021),Vector3(1.196,.739,.06),NIGHT)
	for j in 15:
		_box(Vector3((j-7)*.078,1.146,3.064),Vector3(.035,.735,.055),body)
	_box(Vector3(0,1.297,.74),Vector3(2.041,.853,1.441),body)
	_box(Vector3(0,2.27,.74),Vector3(2.119,.129,1.558),hood)
	_box(Vector3(0,1.942,1.352),Vector3(1.986,.543,.072),Color("2d3e40"),false,-X*.151)
	_box(Vector3(0,1.942,1.42),Vector3(.076,.589,.055),body,false,-X*.151)
	_box(Vector3(0,1.91,.066),Vector3(2.051,.84,.116),KHAKI)
	for side in [-1,1]:
		for z in [-1.698,2.134]:
			var p:=Vector3(.91*side,.521,z)
			_tube(p-X*.4*side,p+X*.236*side,.511,.511,rubber,20)
			_tube(p+X*.226*side,p+X*.249*side,.312,.306,body,16)
			_tube(p+X*.245*side,p+X*.289*side,.162,.125,IRON,12)
			for i in 10:
				var u:=p+Basis(X,i*TAU/10.).y*.227
				_tube(u+X*.245*side,u+X*.275*side,.025,.025,ASH,5)
			for i in 11:
				_box(p+Basis(X,i*PI/10.-PI*.5).y*.598,Vector3(.451,.054,.201),body,false,X*(i*PI/10.-PI*.5))
			_contact(Vector3(p.x,0,p.z),.51,.71,.95)
		_box(Vector3(.988*side,1.955,.734),Vector3(.083,.581,1.196),Color("253339"))
		_box(Vector3(1.019*side,1.391,.748),Vector3(.044,.598,1.131),_tone(body,1.07))
		for z in [.121,1.342]:
			_box(Vector3(.995*side,1.955,z),Vector3(.115,.644,.116),body)
		_box(Vector3(1.053*side,1.596,.338),Vector3(.045,.049,.177),NIGHT)
		_line(Vector3(1.032*side,2.104,1.321),Vector3(1.308*side,1.902,1.411),.038,IRON)
		_box(Vector3(1.303*side,1.947,1.434),Vector3(.149,.218,.061),IRON)
		_box(Vector3(1.002*side,.715,.681),Vector3(.36,.102,1.071),body)
		for n in 6:
			_box(Vector3(.697*side,1.384,2.61-.117*n),Vector3(.025,.281,.043),NIGHT,false,X*.17)
		var lamp:=Vector3(.838*side,1.139,2.914)
		_tube(lamp-Z*.194,lamp+Z*.12,.125,.158,body,12)
		_tube(lamp+Z*.12,lamp+Z*.14,.129,.131,NIGHT,12)
		_box(lamp+Z*.149,Vector3(.154,.021,.031),Color("d6b888"),false,V,false,1)
		# Blackout headlamp shrouds leave only thin strips visible.
		_light(lamp+Z*.412,.57,2.678,Color("d4ac72"))
		_box(Vector3(.99*side,1.536,-1.57),Vector3(.087,.919,3.141),body)
		for k in 5:
			_board(Vector3(1.053*side,1.196+.166*k,-1.573),Vector3(.055,.144,3.147),body)
			_board(Vector3(1.092*side,1.519,-3.045+k*.737),Vector3(.086,1.069,.072),IRON)
		_box(Vector3(.954*side,.81,-3.121),Vector3(.098,.121,.036),RUST)
	_box(Vector3(0,1.06,-1.58),Vector3(2.17,.141,3.262),TAR)
	_box(Vector3(0,1.54,-3.119),Vector3(2.067,.914,.102),body)
	# Hoops make a scalloped canvas roof with a tied, partly drawn rear flap.
	var sections:=[Vector2(-1.079,1.891),Vector2(-1.068,2.526),Vector2(-.844,2.834),Vector2(0,2.987),Vector2(.844,2.834),Vector2(1.068,2.526),Vector2(1.079,1.891)]
	for j in 8:
		for i in sections.size()-1:
			var a:Vector2=sections[i]
			var b:Vector2=sections[i+1]
			var p:=Vector3(a.x,a.y,-3.16+j*.396)
			var q:=Vector3(b.x,b.y,p.z)
			var n:=Y*(.067 if j%2==0 else -.067)
			if j%2==1:
				p+=n
				q+=n
			_poly(p,q,q+Z*.396-n,p+Z*.396-n,_tone(KHAKI,.89+.072*(j%2)))
			if j%2==0:_line(p,q,.052,OLIVE)
			if j==0 or j==7:
				var z0:=-3.16 if j==0 else .008
				_poly(Vector3(a.x,a.y,z0),Vector3(b.x,b.y,z0),Vector3(b.x,1.968,z0),Vector3(a.x,1.968,z0),_tone(KHAKI,.81))
	_box(Vector3(0,2.016,-3.151),Vector3(2.135,.141,.146),KHAKI)

func _bakery_side() -> void:
	_local((SHOP_BLOCK+Vector3(4.46,0,-22.)),PI*.5)
	_board(Vector3(0,1.19,.081),Vector3(1.89,2.464,.19),TAR)
	_box(Vector3(0,1.15,.212),Vector3(1.544,2.308,.079),NIGHT)
	_board(Vector3(0,2.61,.53),Vector3(2.736,.146,1.29),SLATE,X*.18)
	for side in [-1,1]:
		_board(Vector3(.872*side,1.19,.183),Vector3(.164,2.413,.238),PINE)
		_line(Vector3(1.03*side,1.925,.048),Vector3(1.03*side,2.446,.968),.11,WOOD)
	_shutter(Vector3(-2.994,1.586,.121),1.83,1.47,false,TAR)
	_solid(Vector3(-2.948,1.23,.211),Vector3(2.231,2.616,.54))
	_start_layer("BakeryShut")
	_v_leaf(0.)
	_end_layer()
	_start_layer("BakeryAjar")
	_box(Vector3(-.136,1.104,.262),Vector3(.776,2.207,.018),Color("653f23"),false,V,false,1)
	_v_leaf(1.35)
	_light(Vector3(.594,1.63,.683),1.81,4.72,WARM,true)
	_light(Vector3(.602,.214,1.081),.986,2.79,WARM,true)
	_end_layer()
	_local()
	# The oven's work bench has already been cleared. Flour on the boards,
	# a scorched peel, scales, ash pail and tied sacks are still outside.
	_local((SHOP_BLOCK+Vector3(9.76,0,-24.01)))
	var pale:=Color("baa176")
	_board(Y*.92,Vector3(3.891,.137,1.18),WOOD)
	_solid(Y*.481,Vector3(3.891,.978,1.18))
	for k in 5:
		_board(Vector3(0,.999,.214*(k-2)),Vector3(3.878,.035,.205),_tone(PINE,_r(.71,1.09)))
	for j in [-1,1]:
		for i in [-1,1]:
			_board(Vector3(j*1.76,.475,i*.413),Vector3(.133,.942,.124),WOOD)
		_board(Vector3(j*1.76,.288,0),Vector3(.155,.146,1.021),TAR)
	for i in 27:
		_disc(Vector3(_r(-1.45,.75),1.019+i*.00014,_r(-.38,.38)),_r(.036,.216),_r(.029,.114),_tone(pale,_r(.98,1.25)),_r(0.,PI))
	_tube(Vector3(-.88,1.079,-.34),Vector3(.42,1.079,-.12),.066,.066,WOOD,12)
	_tube(Vector3(-.66,1.079,-.303),Vector3(.26,1.079,-.148),.093,.093,PINE,12)
	_tube(Vector3(1.23,1.028,.064),Vector3(1.23,1.279,.064),.175,.29,IRON,12)
	_tube(Vector3(1.23,1.279,.064),Vector3(1.23,1.286,.064),.265,.265,NIGHT,12)
	_line(Vector3(-2.47,.082,.822),Vector3(-2.03,2.314,-.51),.079,PINE)
	_board(Vector3(-2.39,.411,.63),Vector3(.45,.69,.082),WOOD,Vector3(-.54,.11,-.176))
	for s in [-1,1]:
		_board(Vector3(2.132*s,1.517,-.578),Vector3(.147,3.064,.139),TAR)
		_line(Vector3(2.132*s,1.95,-.578),Vector3(2.132*s,2.64,1.021),.129,WOOD)
		_solid(Vector3(2.131*s,1.38,-.558),Vector3(.25,2.79,.268))
	_box(Vector3(0,2.804,.367),Vector3(4.96,.149,2.43),SLATE,false,X*.181)
	for n in 14:
		_board(Vector3(n*.362-2.34,2.881,.31),Vector3(.055,.092,2.462),TAR,X*.181)
	_sack(Vector3(-1.33,0,.094),1.09)
	_sack(Vector3(-.66,0,.071),1.16)
	_sack(Vector3(1.375,0,.074),1.19)
	_contact(V,3.135,1.382,.82)
	_local()
	_barrel((SHOP_BLOCK+Vector3(12.84,0,-23.79)),1.213)
	_barrel((SHOP_BLOCK+Vector3(13.57,0,-22.95)),.876)
	_crate((SHOP_BLOCK+Vector3(5.48,0,-19.08)),1.22)
	_crate((SHOP_BLOCK+Vector3(5.54,.989,-19.04)),.984)
	_sack((SHOP_BLOCK+Vector3(5.64,1.79,-18.98)),.74)
	_barrel((SHOP_BLOCK+Vector3(5.61,0,-17.62)),1.08)
	_tree((SHOP_BLOCK+Vector3(13.28,0,-17.97)),7.82,true)
	_crate((SHOP_BLOCK+Vector3(13.29,0,-16.31)),1.148)
	_local((SHOP_BLOCK+Vector3(13.66,0,-19.911)),-PI*.5)
	for i in 5:
		for j in range(7-i):
			var p:=Vector3(.298*(j+i*.5-3.),.145+.261*i,_r(-.061,.01))
			_tube(p-Z*.344,p+Z*.398,.151,.151,_tone(TAR,_r(.85,1.31)))
			_tube(p+Z*.398,p+Z*.409,.122,.125,_tone(PINE,_r(.75,1.16)))
	_solid(Y*.576,Vector3(2.27,1.21,.782))
	_local()
	# Back-gate wall. Battered bricks below flaking limewash.
	_local((SHOP_BLOCK+Vector3(9,0,-15.)))
	for s in [-1,1]:
		_board(Vector3(s*1.168,1.321,.198),Vector3(.162,2.658,.156),WOOD)
		for j in 6:
			for i in 6:
				if j>0 and _rng.randf()>.84-j*.075:continue
				var p:=Vector3(s*(1.38+.488*i+.12*(j%2)),.113+.213*j,.215)
				_box(p,Vector3(.475,.197,.093),_tone(BRICK,_r(.57,1.17)))
	_board(Vector3(.005,2.671,.242),Vector3(2.567,.129,.117),TAR)
	_box(Vector3(1.82,1.74,.24),Vector3(.83,.747,.097),BLUE)
	_wheat(Vector3(1.82,1.718,.302),.86)
	_fringe(Vector3(1.45,0,.417),16,.74)
	_fringe(Vector3(-1.54,0,.419),11,.74)
	_local()
	_barrel((SHOP_BLOCK+Vector3(5.48,0,-14.19)),1.214)
	_crate((SHOP_BLOCK+Vector3(6.658,0,-14.113)),1.086)
	_crate((SHOP_BLOCK+Vector3(5.64,0,-13.08)),.891)
	_sack((SHOP_BLOCK+Vector3(6.568,.878,-14.16)),.742)
	_local((SHOP_BLOCK+Vector3(4.46,0,-13.5)),PI*.5)
	_shutter(Vector3(0,1.84,.121),1.76,1.28,true,TAR)
	_local()

func _v_leaf(angle:float) -> void:
	var start:=Vector3(.79,0,.292)
	var frame:=Basis(Y,angle)
	for i in 8:
		_board(start+frame*Vector3(-(i+.5)*.192,1.152,0),Vector3(.181,2.29,.088),_tone(OLIVE,_r(.67,1.11)),Y*angle)
	for y in [.26,1.984]:
		_board(start+frame*Vector3(-.769,y,.066),Vector3(1.536,.158,.07),TAR,Y*angle)
	var p:=start+frame*Vector3(-1.309,1.056,.072)
	_tube(p,p+frame.z*.118,.059,.062,IRON)
	_line(p+frame.z*.118,p+frame.z*.118+frame.x*.256,.042,CHALK)

func _wheat(p:Vector3,size:float) -> void:
	_line(p-Y*.324*size,p+Y*.333*size,.031*size,CHALK)
	for s in [-1,1]:
		for j in 4:
			var a:=p+Y*(-.174+.113*j)*size
			_line(a,a+Vector3(.146*s,.112,.001)*size,.059*size,CHALK)
		_line(p-Y*.247*size,p+Vector3(.29*s,-.03,0)*size,.038*size,CHALK)
		_line(p+Vector3(.29*s,-.03,0)*size,p+Vector3(.242*s,.276,0)*size,.035*size,CHALK)

func _emporium() -> void:
	_local((SHOP_BLOCK+Vector3(0,0,-11.8)))
	var enamel:=Color("234f78")
	# A painted fascia with a wheat sheaf repeated at the service entrance.
	_box(Vector3(0,2.878,.268),Vector3(7.626,1.007,.211),TAR)
	_box(Vector3(0,2.881,.388),Vector3(7.529,.918,.072),enamel)
	for side in [-1,1]:
		_board(Vector3(0,2.879+.417*side,.434),Vector3(7.451,.031,.021),CHALK)
		_board(Vector3(side*3.713,2.88,.434),Vector3(.032,.84,.021),CHALK)
		_wheat(Vector3(side*2.89,2.887,.445),.96)
		_line(Vector3(side*2.35,2.89,.447),Vector3(side*1.81,2.89,.447),.033,CHALK)
	_label(Vector3(0,2.892,.462),"제   빵   소",.643)
	_box(Vector3(0,3.504,.431),Vector3(8.114,.143,1.132),SLATE,false,X*.142)
	_box(Vector3(0,1.176,.111),Vector3(2.61,2.341,.221),TAR)
	for k in 18:
		var q:=Vector3(0,.096+k*.128,.299)
		_box(q,Vector3(2.465,.116,.097),_tone(SLATE,_r(.81,1.11)))
		_box(q+Z*.047+Y*.041,Vector3(2.452,.024,.028),_tone(ASH,.86))
	for s in [-1,1]:
		_board(Vector3(1.375*s,1.194,.286),Vector3(.201,2.381,.262),BLUE)
		_board(Vector3(3.964*s,1.219,.284),Vector3(.25,2.486,.19),BLUE)
		_shutter(Vector3(2.728*s,1.439,.191),1.864,1.519,false,_tone(BLUE,.68))
		_board(Vector3(2.71*s,.47,.234),Vector3(1.914,.976,.19),_tone(BLUE,.82))
		for j in 6:
			_board(Vector3(2.707*s+.309*(j-2.5),.435,.34),Vector3(.287,.768,.032),_tone(BLUE,_r(.71,.9)))
		_shutter(Vector3(2.767*s,4.31,.18),1.303,1.373,false,TAR)
		_tube(Vector3(4.262*s,.135,.156),Vector3(4.262*s,5.854,.156),.083,.083,IRON)
		_tube(Vector3(4.262*s,.141,.156),Vector3(4.262*s,.094,.446),.091,.092,IRON)
		_fringe(Vector3(4.245*s,0,.514),11,.55)
	_shutter(Vector3(0,4.31,.17),1.335,1.365,false,TAR)
	# Keyed shutter bar and an old paper notice with a folded corner.
	_box(Vector3(0,1.091,.384),Vector3(2.851,.123,.136),IRON)
	for x in [-.152,.152]:
		_box(Vector3(x,1.12,.468),Vector3(.137,.19,.123),NIGHT)
		_tube(Vector3(x,1.115,.532),Vector3(x,1.115,.575),.048,.047,ASH)
	_line(Vector3(-.151,1.114,.572),Vector3(.153,1.114,.572),.042,DUST)
	for x in [-.059,.059]:
		_line(Vector3(x,1.158,.591),Vector3(x,.986,.591),.022,ASH)
	_line(Vector3(-.06,1.158,.591),Vector3(.06,1.158,.591),.023,ASH)
	_box(Vector3(0,.953,.591),Vector3(.217,.181,.127),Color("966c39"))
	_box(Vector3(0,.928,.658),Vector3(.032,.066,.016),NIGHT)
	_box(Vector3(.723,1.734,.373),Vector3(.611,.751,.024),CLOTH,false,Z*.035)
	_label(Vector3(.725,1.916,.395),"배급 종료",.121,RUST)
	for k in 5:
		_board(Vector3(.704,1.765-.059*k,.396),Vector3(_r(.348,.505),.014,.012),TAR)
	# Blue enamel is readable in moonlight, but the sign is not powered.
	_light(Vector3(.39,3.101,2.097),.39,5.18,COLD)
	_light(Vector3(-2.62,1.56,1.74),.21,3.92,COLD)
	_contact(V,4.637,1.471,.69)
	_local()

func _transit() -> void:
	# Depot doors at the west end; a screened motor pool at the far checkpoint.
	# The guard lane runs between them. The way around passes behind the wall.
	for side in [-1,1]:
		_local(Vector3(-15.03 if side==-1 else 14.,0,2.977),-PI*.5*side)
		_box(Y*1.927,Vector3(6.48,3.87,.243),TAR)
		_solid(Y*1.93,Vector3(6.831,3.941,.544))
		for k in 24:
			_board(Vector3((k-11.5)*.263,1.916,.148),Vector3(.254,3.77,.101),_tone(KHAKI,_r(.73,1.06)))
		for k in [-1,1]:
			_board(Vector3(k*3.249,2.0,.173),Vector3(.233,4.018,.227),WOOD)
			_board(Vector3(k*.082,1.923,.161),Vector3(.134,3.824,.168),TAR)
			for h in [.269,1.935,3.584]:
				_board(Vector3(k*1.624,h,.232),Vector3(3.056,.152,.082),WOOD)
				_board(Vector3(k*2.824,h,.286),Vector3(.936,.112,.052),IRON)
			_line(Vector3(.216*k,3.533,.236),Vector3(3.099*k,.29,.236),.183,WOOD,.072)
		_box(Vector3(0,4.081,-.55),Vector3(7.91,.319,2.491),SLATE,false,X*.07)
		_box(Vector3(0,3.929,.281),Vector3(6.942,.379,.098),TAR)
		for i in [-1,1]:
			_board(Vector3(1.127*i,1.382,.266),Vector3(1.988,.11,.068),_tone(CHALK,.68))
		_label(Vector3(0,3.93,.34),"군 수 창 고" if side==-1 else "차   고",.243,_tone(CHALK,.72))
		_local()
	for p in [Vector3(-13.519,0,1.929),Vector3(-12.62,0,.986)]:
		_crate(p,1.028)
		_board(p+Vector3(0,.491,.487),Vector3(.821,.222,.04),KHAKI)
		_label(p+Vector3(0,.491,.522),"N°  47",.134,CLOTH)
	# Boot-scuffed slush and a few drifts of old leaves against curbs and door posts.
	for p in [Vector3(-3.,0,8.74),Vector3(3.86,0,10.),Vector3(-18.,0,13.95),Vector3(-19.52,0,3.58),Vector3(-16.43,0,-3.24),Vector3(-4.87,0,-7.54),(SHOP_BLOCK+Vector3(1.61,0,-10.64)),(SHOP_BLOCK+Vector3(11.53,0,-14.23)),(SHOP_BLOCK+Vector3(12.67,0,-22.6)),Vector3(-2.928,0,21.)]:
		for j in 28:
			var q:Vector3=p+Vector3(_r(-1.01,1.056),_r(.025,.043),_r(-.571,.54))
			var a:=Basis(Y,_r(-PI,PI)).x*_r(.056,.124)
			var b:=a.cross(Y)*_r(.326,.63)
			var c:Color=_tone([TAR,DUST,WOOD,OCHRE][_rng.randi_range(0,3)],_r(.64,.95))
			_poly(q-a,q+b+Y*.023,q+a,q-b+Y*.021,c,2)
	# A few strips of blackout paper; the bay nearest the baker is taped shut.
	_local(Vector3(-6.33,0,-8.39))
	for k in [-1,1]:_shutter(Vector3(1.83*k,1.55,.163),1.218,1.44,false,TAR)
	_local()
	_local(Vector3(14.22,0,-7.82),-PI*.5)
	for k in [-1,1]:_shutter(Vector3(3.031*k,1.55,.165),1.283,1.46,false,OLIVE)
	_local()


# The mill, checkpoint and corner still lead to the same back gate. The
# delivery passage now connects both the yard and the outside wall to school.
func _school_lane():
	points.school=Vector3(6.65,0,-71.47)
	points.detour=Vector3(14.94,0,-49.93)
	points.pack=points.door+Vector3(-.58,0,-1.87)
	points.passage=Vector3(9,0,-60.65)
	points.inner=Vector3(6.65,0,-62.06)
	points.outer=Vector3(15.49,0,-67.21)
	points.merge=Vector3(6.65,0,-67.21)
	# The third night's handcart and loading doors are still here.
	_cart(Vector3(11.81,0,-58.52),PI)
	for span in [[4.45,7.94],[10.06,14.45]]:
		var c=Vector3((span[0]+span[1])*.5,1.24,-60.65)
		_box(c,Vector3(span[1]-span[0],2.48,.19),ASH,true)
		for i in 10:_board(c+Vector3(0,i*.246-1.11,.107),Vector3(span[1]-span[0],.232,.034),_tone(WOOD,_r(.73,1.05)))
	_board(Vector3(9,2.48,-60.65),Vector3(10,.22,.27),TAR)
	for i in 11:_board(Vector3(10.22+i*.19,1.2,-60.85),Vector3(.184,2.4,.08),_tone(OLIVE,_r(.76,1.03)))
	for h in [.26,2.1]:_board(Vector3(11.17,h,-60.93),Vector3(2.06,.13,.06),WOOD)
	_solid(Vector3(11.17,1.2,-60.85),Vector3(2.12,2.4,.09))
	_light(Vector3(9.7,2.12,-59.54),.78,5.6,WARM)
	_lamp(Vector3(6.08,1.61,-60.39))
	_lamp(Vector3(6.22,1.57,-64.88),.76)
	_board(Vector3(12.22,1.32,-51.22),Vector3(.16,2.64,.13),TAR)
	_box(Vector3(12.21,1.77,-51.1),Vector3(1.74,.46,.13),WOOD)
	_label(Vector3(12.21,1.77,-51.02),"학교   →",.24,CHALK)
	# No access behind the district wall south of the narrow opening.
	_stone_wall(Vector3(12.62,0,-48.5),Vector3(16.8,0,-48.5),2.26)
	_stone_wall(Vector3(14.4,0,-55.04),Vector3(14.4,0,-64.93),2.37)
	_stone_wall(Vector3(16.79,0,-48.54),Vector3(16.79,0,-54.73),2.75)
	_stone_wall(Vector3(16.79,0,-62.5),Vector3(16.79,0,-73.84),2.56)
	_house(Vector3(6.65,0,-74.44),0,23.4,9.2,7.2,Color("817c71"),true)
	for side in [-1,1]:
		var post=Vector3(6.65+side*1.73,0,-70.76)
		_box(post+Y*1.14,Vector3(.67,2.28,.67),ASH,true)
		_box(post+Y*2.32,Vector3(.81,.14,.81),SLATE)
		_stone_wall(post,post+X*side*11,1.57)
		_lamp(post+Y*2.62,.87)
	_box(Vector3(8.38,1.68,-70.39),Vector3(.57,.8,.084),SLATE)
	_label(Vector3(8.38,1.72,-70.34),"학\n교",.198,CHALK)
	_box(Vector3(6.65,3.41,-74.11),Vector3(4.6,.81,.16),TAR)
	_label(Vector3(6.65,3.41,-74.01),"시 립 학 교",.41)
	_light(Vector3(6.65,2.83,-71.16),1.72,6.9,WARM)
	_light(Vector3(15.24,3.4,-56.3),.75,7.6,COLD)
	_light(Vector3(13.4,2.1,-66.45),.75,6.3,WARM)
	_stone_wall(Vector3(4.23,0,-65.03),Vector3(4.23,0,-70.8),2.1)
	for i in 21:
		for j in [-1,1]:
			var p=Vector3(15.57+j*.68,.012,-51-i*.77)
			_box(p,Vector3(.15,.057,.75),_tone(ROCK,_r(.64,.9)))
	_stone_wall(Vector3(12.57,0,-32.17),Vector3(16.82,0,-32.17),2.52)
	# A screened lamp lets the baker see the bell without lighting the street.
	var lamp=Vector3(5.84,1.396,-56.34)
	_tube(lamp-Y*.19,lamp-Y*.10,.108,.088,IRON)
	_tube(lamp+Y*.11,lamp+Y*.20,.116,.04,IRON)
	_tube(lamp-Y*.11,lamp+Y*.11,.068,.06,IRON,8)
	for i in [-1,1]:_line(lamp+X*.085*i-Y*.13,lamp+X*.085*i+Y*.15,.017,IRON)
	_start_layer("YardLight")
	_tube(lamp-Y*.11,lamp+Y*.11,.072,.063,Color("ffdb8f"),8,1)
	_light(lamp+Z*.22,1.26,4.7,FIRE,true)
	_end_layer()
	_crate(Vector3(5.26,0,-56.13),1.47)
	_local()
