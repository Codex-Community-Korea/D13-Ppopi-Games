extends "res://valley/region.gd"

func _crater():
	super._crater()
	# Approach from the cabin past yesterday's rock, looking downhill.
	_point("spawn",-3.73,-21.68)
	yaw=PI
	_tree(Vector3(-2.8,0,-6.3),7,true)
	_solid(Vector3(-2.8,1,-6.3),Vector3(.4,2,.4))
	# The hut is beyond the crest. November 20 cuts away here.
	_tree(Vector3(-5.1,0,-21.1),7.4)
	_tree(Vector3(-1.5,0,-23.3),7.1)
	var tree=Vector3(-.52,0,-16.66)
	_tree(tree,8.)
	for h in [1.24,1.49]:
		_tube(tree+Y*h,tree+Y*(h+.103),.29,.285,Color("ded2b7"))
	_solid(tree+Y,Vector3(.42,2,.42))
	for side in [-1,1]:
		var seat=Vector3(-2+side*.482,.22,-16.38)
		_box(seat,Vector3(.94,.45,.82),_tone(ROCK,1.13+.12*side),false,Y*side*.065)
		_stone(seat-Z*.38,.66,.39,ASH)
	_solid(Vector3(-2,.22,-16.38),Vector3(1.92,.45,.86))
	# The strap is caught on a branch at the same spot as the night before.
	_tube(points.bag+Vector3(.32,0,-.27),points.bag+Vector3(.08,.37,-.04),.026,.014,TAR,5)

func _stone(p:Vector3,w:float,h:float,c:Color=ROCK,block:bool=false) -> void:
	# Keep the November 20 seat silhouette instead of drawing both seats.
	if p==Vector3(-1.8,0,-16.03) or p==Vector3(-.65,0,-16.88): return
	super._stone(p,w,h,c,block)

func _cabin():
	super._cabin()
	_point("spawn",0,2.76)
	yaw=0.
	for z in [.59,1.84]:
		_board(Vector3(-2.32,.415,z),Vector3(.52,.08,.5),PINE)
		_solid(Vector3(-2.32,.21,z),Vector3(.52,.42,.5))
		for x in [-2.52,-2.12]:
			for side in [-.18,.18]:
				_board(Vector3(x,.2,z+side),Vector3(.055,.4,.055),WOOD)
	for i in (6 if _flags.get("extra_wood",false) else 3):
		var a=Vector3(-2.52+(i%3)*.15,.08+floori(i/3.0)*.135,-2.65)
		_tube(a,a+Z*.62,.07 if _flags.get("extra_wood",false) else .026,.058,WOOD)
	_start_layer("keepsake")
	var photo=Vector3(-3.026,.854,.93)
	_board(photo,Vector3(.18,.006,.258),CLOTH)
	_board(photo+Y*.005,Vector3(.161,.005,.236),ASH)
	for i in 3:
		var a=photo+Z*(i-1)*.071+Y*.01
		_board(a+X*.021,Vector3(.063,.004,.049),TAR)
		_disc(a-X*.035,.029,.023,DUST)
	_end_layer()
	_layers.keepsake.visible=false

func _cart(p:Vector3,turn:float,logs:bool=false) -> void:
	if p==Vector3(5.22,0,7.42):p.x=3.38
	super._cart(p,turn,logs)

func _lamp(p:Vector3,power:float=1.1) -> void:
	if p==Vector3(4.36,1.13,7.81):p.x=2.52
	super._lamp(p,power)

func _rescue_site() -> void:
	# Daybreak. One empty stretcher, and a blanket left on the cart.
	_start_layer("stretcher")
	_local(Vector3(3.38,0,7.42),.41)
	for s in [-1,1]:
		_board(Vector3(.51*s,1.195,0),Vector3(.074,.074,2.88),PINE)
		_board(Vector3(.45*s,1.208,0),Vector3(.089,.087,2.061),DUST)
	for i in 11:
		_board(Vector3(.078*(i-5),1.19-.051*sin(i*.31),0),Vector3(.085,.056,1.99),CLOTH)
	for j in 6:
		_board(Vector3(0,1.24+.011*sin(j*.83),-.88+j*.085),Vector3(.88,.167,.092),OLIVE)
	_local()
	_end_layer()
	_layers.stretcher.position.y=.0 if _flags.get("anna_bag",false) else .18
	# Leave the cart lane open. The post closes the narrower footpath.
	for x in [1.1,3.6]:
		_box(Vector3(x,.56,12.3),Vector3(.15,1.12,.16),WOOD,true)
	_box(Vector3(2.35,.92,12.3),Vector3(2.86,.21,.13),PINE,true)
	for i in 6:
		_board(Vector3(1.2+.45*i,.92,12.22),Vector3(.22,.2,.035),TAR)
	for i in 13:
		var foot:=Vector3(.16+i*.30,_r(.014,.018),.25+.41*i)
		_disc(foot,.085,.197,Color("383328"),.52)
		_disc(foot+X*.57,.074,.166,Color("383328"),.41)
