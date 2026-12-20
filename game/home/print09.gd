extends RefCounted

# A transfer stamp based on the two piers and roof of the west arcade.
static func seal(h,pos):
	var ink=Color("943f32d9")
	for width in [20.,24.]:
		h.card.draw_rect(Rect2(pos-Vector2.ONE*width,Vector2.ONE*width*2.),ink,false,1.8,true)
	for y in [12,15]:
		h.card.draw_line(pos+Vector2(-15,y),pos+Vector2(15,y),ink,2.,true)
	h.card.draw_polyline(PackedVector2Array([pos+Vector2(-15,-6),pos+Vector2(0,-15),pos+Vector2(15,-6),pos+Vector2(-15,-6)]),ink,2.,true)
	for x in [-11,-4,4,11]:
		h.card.draw_line(pos+Vector2(x,-4),pos+Vector2(x,10),ink,2.5,true)

static func sketch(h,o):
	var ink=Color("494136")
	# Same heading as the day-six drawing. The gate is below and right of the tree.
	h._pencil(o,[[289,36],[291,-12],[344,-39],[399,-10],[398,38],[288,36]])
	h._pencil(o,[[281,-9],[345,-43],[406,-8],[283,-10]])
	for x in [302,325,350,376]:
		h._pencil(o+Vector2(x,2),[[0,0],[10,0],[10,13],[0,13],[0,0]])
	h._pencil(o,[[316,35],[265,37],[264,24],[258,24],[259,46],[264,46],[264,37]])
	h._pencil(o,[[204,35],[203,23],[210,24],[209,48],[202,47],[203,34],[164,35]])
	h._type(h.card,h.serif,"뒷문",o.x+235,o.y+63,17,ink,.5,false)
	h._pencil(o,[[144,37],[150,22],[150,3],[129,-7],[142,-6],[135,-19],[155,-6],[154,-32],[161,-8],[178,-22],[174,-8],[190,-14],[166,6],[164,25],[173,37],[144,37]])
	h._pencil(o,[[158,29],[159,11],[166,0]],.5)
	h._pencil(o,[[230,41],[211,10],[194,3],[182,1],[190,-3],[182,1],[189,6]],.46)
	for i in 11:
		var p=o+Vector2(117+2*(i%2),44-i*10)
		h._pencil(p,[[0,0],[0,-5]],.87)
	for i in 6:
		var p=o+Vector2(106-i*17,-63+1.5*(i%2))
		h._pencil(p,[[0,0],[-8,0]],.87)
	h._type(h.card,h.serif,"11",o.x+89,o.y+1,21,ink,.5,false)
	h._type(h.card,h.serif,"6",o.x+65,o.y-30,21,ink,.5,false)
	for row in 3:
		for col in 3:
			var p=o+Vector2(-53+col*39,-99+row*35)
			h._pencil(p,[[-10,6],[1,0],[10,4],[9,9],[-9,10],[-10,6]],.51)
			h._pencil(p,[[-2,6],[-2,-11],[2,-10],[3,6]],.68)
	h._pencil(o+Vector2(-15,-65),[[-17,6],[-16,-10],[-5,-18],[11,-16],[17,-8],[18,8],[7,16],[-11,16],[-17,6]],.93)
