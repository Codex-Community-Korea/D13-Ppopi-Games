extends "post09.gd"

# The last playable checkpoint is just before sitting. Nothing about the
# contents of this envelope is present in the inventory or on the map.
signal page_confirmed
var waiting_for_page=false
var sitting=false
var sit_progress=0.
var reach_coat=0.
var retrieve_seal=0.
var steady=0.
var peel=0.
var draw_fold=0.
var unfold=0.
var sink=0.
var gaze_lap=0.
var pull_back=0.
var sleeve
var flap
var sheet
var roar
var distance_filter

func _unhandled_input(event):
	if not waiting_for_page or not (event is InputEventKey):return
	if not event.pressed or event.echo:return
	if event.physical_keycode!=KEY_E and event.keycode not in [KEY_E,KEY_ENTER,KEY_SPACE]:return
	get_viewport().set_input_as_handled()
	waiting_for_page=false
	page_confirmed.emit()

func _wait_page(delay):
	await _pause(delay)
	waiting_for_page=true
	await page_confirmed

func _make_sleeve():
	sleeve=preload("kit.gd").new()
	add_child(sleeve)
	sleeve.b(0,0,0,.296,.005,.164,"d7c9aa")
	sleeve.b(-.109,.0036,.045,.039,.001,.05,"59645e")
	sleeve.text(.016,.004,.028,"안나 바우어 님께",.0164,"514839")
	sleeve.get_child(0).rotation.x=-PI*.5
	# Separate hinged lip. The right hand catches its edge before it opens.
	flap=preload("kit.gd").new()
	sleeve.add_child(flap)
	flap.position=V(0,.004,-.081)
	var triangle=MeshInstance3D.new()
	triangle.mesh=ImmediateMesh.new()
	var paper_stock=StandardMaterial3D.new()
	paper_stock.albedo_color=Color("c3b492")
	paper_stock.cull_mode=BaseMaterial3D.CULL_DISABLED
	triangle.mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,paper_stock)
	triangle.mesh.surface_set_normal(Vector3.UP)
	for point in [V(-.148,.001,0),V(.148,.001,0),V(0,.001,.062)]:
		triangle.mesh.surface_add_vertex(point)
	triangle.mesh.surface_end()
	flap.add_child(triangle)
	for side in [-1,1]:flap.beam(V(.148*side,.002,0),V(0,.002,.062),.0017,.0016,"897454")
	flap.flush()
	sleeve.flush()
	sleeve.hide()

func _unfolded_page():
	sheet=preload("kit.gd").new()
	add_child(sheet)
	sheet.b(0,0,0,.278,.003,.219,"efdfbe")
	sheet.b(0,.00165,0,.277,.0004,.002,"b4a07c")
	for edge in [-1,1]:
		sheet.b(.124*edge,.0018,0,.001,.0004,.186,"aa9979")
		sheet.b(0,.0018,.093*edge,.248,.0004,.001,"aa9979")
	sheet.text(0,.0025,-.073,"전 사 통 지 서",.0165,"433422")
	sheet.text(-.035,.0025,-.038,"카를 바우어",.013,"443528")
	sheet.text(.0,.0025,.021,"1944. 11. 12",.016,"453a2c")
	for child in sheet.get_children():
		if child is Label3D:child.rotation.x=-PI*.5
	for i in 3:sheet.b(-.024,.002,.044+i*.013,.168-.022*i,.0006,.0034,"69604d")
	sheet.b(.084,.0022,.059,.036,.001,.036,"94483b")
	sheet.b(.084,.0029,.059,.029,.0006,.029,"dbc190")
	for i in 3:sheet.b(.075+i*.009,.0034,.059,.003,.0006,.021,"94483b")
	sheet.flush()

func _lap_pose(g):
	var a=g.hero
	if not is_instance_valid(sleeve):
		_aim(a,g.pts.stage+V(0,2.61,0),sit_progress*.62)
		return
	var pocket=V(-.037,.868,-.188)
	var open=V(.001,.769,-.354)
	var center=pocket.lerp(open,retrieve_seal)
	center.y+=.035*sin(retrieve_seal*PI)
	center=center.lerp(V(-.018,.646,-.319),draw_fold)
	sleeve.position=a.to_global(center)
	sleeve.rotation=V(1.32-.86*retrieve_seal-.42*draw_fold,.037,-.15*(1.-retrieve_seal))
	sleeve.visible=retrieve_seal>.045
	flap.rotation.x=-2.75*peel
	var l=sleeve.to_global(V(-.134,.003,.041))
	var r=sleeve.to_global(V(.13,.004,.038))
	r=r.lerp(flap.to_global(V(.039,.002,.04)),smoothstep(.0,.26,steady))
	var at=center
	if is_instance_valid(sheet):
		at=V(.013,.768,-.36).lerp(V(.003,.891,-.397),draw_fold)
		at+=V(0,-.179,.079)*sink
		sheet.position=a.to_global(at)
		sheet.rotation=V(.48+.42*unfold-.71*sink,.031,.022-.071*sink)
		sheet.scale.z=.56+.44*unfold
		r=r.lerp(sheet.to_global(V(.13,.004,.056)),smoothstep(0.,.43,draw_fold))
		l=l.lerp(sheet.to_global(V(-.13,.003,.066)),smoothstep(.36,.98,draw_fold))
	_grasp(a,0,l,smoothstep(.16,.95,retrieve_seal),"seal_left")
	_grasp(a,1,r,reach_coat,"seal_right")
	_aim(a,g.pts.family+V(0,1.52,0),.53*(1.-gaze_lap))
	_aim(a,a.to_global(at),gaze_lap)
	a.head.rotation.x-=.065*sink

func _wait_for_karl(g):
	g.set_mode("waiting")
	g.ui.toast("")
	g.ambient_lines.clear()
	cue_name="sit"
	var seat=g.pts.chair
	_shot(g,seat+V(1.68,1.37,-2.27),seat+V(-.1,.88,-.16),45)
	await _walk_to(g,seat-Vector3.BACK*SEAT_STEP,0.)
	await _pause(.21)
	sitting=true
	await _ease("sit_progress",1.,1.04)
	g.forced_pose="sit"
	await _pause(.36)
	cue_name="search"
	# One last search among the returning families, with the band still playing.
	_shot(g,seat+V(-.54,1.39,.72),V(-6.35,1.34,.74),45)
	await _pause(1.39)
	_shot(g,seat+V(1.16,1.27,-1.12),seat+V(.0,.88,-.21),39)
	_make_sleeve()
	await _ease("reach_coat",1.,.42)
	await _ease("gaze_lap",1.,.39)
	g.ambience.fx("paper",-10)
	await _ease("retrieve_seal",1.,.81)
	_shot(g,seat+V(.344,1.491,-.066),seat+V(0,.737,-.357),31)
	cue_name="sealed"
	g.ui.show_line("","봉투 뜯기")
	await _wait_page(.51)
	g.ui.clear_panel()
	cue_name="open"
	await _ease("steady",1.,.41)
	g.ambience.fx("paper",-6,.94)
	await _ease("peel",1.,.55)
	await _pause(.12)
	_unfolded_page()
	await _ease("draw_fold",1.,.62)
	g.ambience.fx("paper",-8,1.1)
	await _ease("unfold",1.,.47)
	cue_name="notice"
	g.ui.page_action="내리기"
	g.ui.short_cut=""
	g.ui.show_page("안나 바우어 님께    ·    11월 24일 배달",g.plot.NOTICE)
	g.r.flags.notice=true
	g.ambience.quiet_music()
	if distance_filter:create_tween().tween_property(distance_filter,"cutoff_hz",1100.,1.87)
	if is_instance_valid(roar):create_tween().tween_property(roar,"volume_db",-21.,1.92)
	await _wait_page(2.05)
	g.ui.clear_panel()
	g.set_mode("end")
	cue_name="memory"
	_shot(g,seat+V(.99,1.249,-.944),seat+V(0,.95,-.217),39)
	await _pause(.89)
	await _ease("sink",.27,.36)
	await _pause(.74)
	_shot(g,seat+V(.291,1.48,-.069),seat+V(0,.785,-.34),33)
	var diary=str(g.r.entries[0]) if g.r.entries.size()>0 else ""
	var promise=g.plot.PROMISE
	var at=diary.find("바다")
	if at>=0:
		var start=diary.rfind("\n",at)
		var entry=diary.substr(start+1).strip_edges()
		if entry.length()<=91:promise=entry
	g.ui.show_line("11월 17일   ·   첫 일기",promise,false)
	await _pause(clampf(1.2+promise.length()*.052,3.7,6.3))
	g.ui.clear_panel()
	await _ease("sink",1.,1.32)
	await _pause(.73)
	# Keep the words and the synchronized beginning of the ovation close.
	cue_name="leader"
	g.stage.crowd.speech_start()
	_shot(g,V(-1.94,2.6,-9.336),V(0,2.79,-13.66),37)
	g.ui.show_line("확성기","국민 여러분.",false)
	await _pause(1.88)
	g.ui.show_line("확성기","우리는 승리했습니다.",false)
	await _pause(.54)
	g.stage.crowd.speech_end()
	g.stage.rise()
	if distance_filter:create_tween().tween_property(distance_filter,"cutoff_hz",17800.,.33)
	if is_instance_valid(roar):create_tween().tween_property(roar,"volume_db",-5.,.47)
	g.ambience.fx("applause",-6)
	cue_name="ovation"
	_shot(g,V(-1.48,2.877,2.69),V(0,2.385,-13.7),43)
	await _pause(2.16)
	g.ui.clear_panel()
	await _pause(.56)
	cue_name="alone"
	_widen(0.)
	var dolly=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	dolly.tween_method(_widen,0.,1.,6.67)
	await dolly.finished
	await _pause(.57)
	cue_name="black"
	if is_instance_valid(roar):create_tween().tween_property(roar,"volume_db",-55.,2.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if is_instance_valid(g.ambience.air):create_tween().tween_property(g.ambience.air,"volume_db",-60.,2.4)
	await g.scene_ui.dim(1.,2.4)
	g.ambience.stop_all()
	await _pause(1.27)
	g.forced_pose=""
	g.forced_view=false
	g.title.call_deferred()

func _widen(u):
	pull_back=u
	var seat=host.pts.chair
	var eye=seat+V(-1.225,1.255,-.65).lerp(V(-3.49,1.97,-1.57),u)
	var aim=seat+V(1.33,.79,-.158).lerp(V(2.83,.933,-2.02),u)
	host.cut_cam.position=eye
	host.cut_cam.look_at(aim)
	host.cut_cam.fov=41.+10.*u
