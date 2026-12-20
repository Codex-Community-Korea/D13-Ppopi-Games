extends RefCounted

# November 21 ends at the open bakery. The school is a separate interior.
var g
var r:
	get:return g.r
var f:
	get:return r.flags
var p:
	get:return g.pts
var q:
	get:return g.player.position
var notes
# Read by the common character animator. No alarm is raised on this visit.
var alarm=false
var stop_time=0.
var invited=false
var stops=[]
var tail=[]

func setup(game,panel,from_gate):
	g=game
	notes=panel
	invited=false
	var post=g.spawn("post","soldier",p.post,PI/2)
	g.field.set_post(post)
	g.field.welcome()
	g.spawn("lookout","baker",Vector3(9.79,0,-53.9),2.87)
	if from_gate:
		g.player.place_at(Vector3(9,0,-50.15),0.)
	elif f.get("d5_front",false):
		g.player.place_at(Vector3(1.12,0,-49.51),-PI/2)
	elif f.get("d5_mill",false):
		g.player.place_at(Vector3(-.4,0,-5.66),-PI/2)
	elif f.get("d5_fork",false):
		g.player.place_at(Vector3(0,0,12.42),0)
	stops=[p.fork,p.alley_in,p.alley,p.alley_out,Vector3(0,0,-5.68),p.mill,p.turn,p.square,p.row,p.bread,p.corner]
	tail.resize(stops.size())
	tail[-1]=0.
	for i in range(stops.size()-2,-1,-1):
		tail[i]=tail[i+1]+stops[i].distance_to(stops[i+1])

func task():
	if q.z>14.1:return "마을 어귀로 내려가기"
	if q.z> -3.4 and not f.get("d5_mill",false):
		return "큰길 건너기" if g.field.investigating or (q.z<9 and q.x> -5) else "왼쪽 돌담을 따라 검문소 지나기"
	if q.z> -25.9:return "제분소 옆 골목으로 가기"
	if q.z> -46.9:return "파란 간판이 달린 빵집 찾기"
	return "빵집 앞에서 제빵사 만나기"

func checkpoint(key):
	if not f.get(key,false):
		f[key]=true
		g.fifth.save()
		notes.saved=1.75

func walk(dt):
	if invited:return false
	if q.z<14.5 and q.z>10:checkpoint("d5_fork")
	if q.z< -4.46 and q.x> -2.9:checkpoint("d5_mill")
	if q.z< -47.6:checkpoint("d5_front")
	var baker=g.npcs.lookout
	var delta=q-baker.position
	if delta.length_squared()<84.:
		baker.rotation.y=rotate_toward(baker.rotation.y,atan2(-delta.x,-delta.z),dt*2.4)
	if q.distance_to(p.corner)<1.05 or (q.x>7.8 and q.z< -50.5) or (q.x>9.85 and q.z< -48.):
		invite()
		return true
	return false

func invite():
	if invited:return
	invited=true
	g.seconds=-1
	g.fail_request=false
	g.plot.tell([["fifth","welcome"],g.plot.go(5,"school")])

func beyond(point):
	var index=stops.find(point)
	if index>=0:return tail[index]
	return point.distance_to(stops[4])+tail[4]

func destination():
	# The same switchbacks and sightlines as November 18.
	if q.z>14.05:return p.fork
	if q.z>9.54 and (q.x< -4 or not g.field.investigating):
		if q.x> -17.67:return p.alley_in
		return p.alley
	if q.x< -15 and q.z> -4.72:return p.alley if q.z>4.74 else p.alley_out
	if q.z> -4.45 and q.x> -15:return p.road if q.z>4.8 else Vector3(0,0,-5.68)
	if q.z> -8.5:
		if q.x< -1.26:return Vector3(0,0,-5.68)
		if q.x<7.65:return p.mill
		return p.turn
	if q.z> -27.56:return p.turn
	if q.x>1.28 and q.z> -32.05:return p.square
	if q.z> -43.2:return p.row
	if q.z> -49.02 and q.x<3.5:return p.bread
	return p.corner
