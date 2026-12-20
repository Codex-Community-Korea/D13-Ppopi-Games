extends "acting09.gd"

# A single stack follows Emil from the brass flap to the kitchen table.
# Indices here are the reading order, independent of a saved story step.
const DESK=Vector3(-.53,0,-.941)
const STACK=Vector3(-.774,.855,-1.435)
var mail_origin=Vector3.ZERO
var mail_lid
var mail=[]
var mail_hand=0.
var lid_hand=0.
var retrieve=0.
var exchange=0.
var carry_left=0.
var set_down=0.
var free_left=0.
var page_index=-1
var turn_page=0.
var lay_page=0.
var page_reach=0.
var catch_page=0.
var tuck=0.
var listen=0.

func _pile(count):
	for i in 3:
		var piece=preload("kit.gd").new()
		piece.name="Mail"+str(i)
		add_child(piece)
		piece.b(0,0,0,.296,.006,.164,["c1c7b9","ead3ae","d7c9aa"][i])
		piece.b(-.109,.0036,.045,.039,.001,.05,["526356","79533e","59645e"][i])
		for j in 3:piece.b(.012,.0036,-.026+j*.018,.12-j*.018,.001,.003,"625642")
		if i==2:
			piece.text(.015,.005,.046,"안나 바우어 님께",.014,"514839")
			piece.get_child(0).rotation.x=-PI*.5
		piece.flush()
		mail.append(piece)
		if i<count:
			piece.position=_settled(i)
			piece.rotation.y=.13-.1*i
		else:piece.position=STACK+_layer(i)

func _layer(i):
	return V(-i*.005,.009*(2-i),-i*.003)

func _settled(i):
	return V(-.173,.857+i*.008,-1.369+.031*i)

func _collect(g):
	await _walk_to(g,V(mail_origin.x,0,-16.927),0.)
	_shot(g,mail_origin+V(.886,.408,1.03),mail_origin+V(.0,.117,.149),41)
	await _ease("lid_hand",1.,.48)
	var hinge=create_tween().set_trans(Tween.TRANS_SINE)
	hinge.tween_property(mail_lid,"rotation:x",-1.47,.42)
	await hinge.finished
	await _ease("mail_hand",1.,.4)
	g.sfx("paper")
	await _ease("retrieve",1.,.66)
	await _ease("lid_hand",0.,.23)
	var close=create_tween().set_trans(Tween.TRANS_SINE)
	close.tween_property(mail_lid,"rotation:x",0.,.41)
	await close.finished
	g.ambience.fx("step",-17,1.42)
	_shot(g,g.player.position+V(1.17,1.5,-.44),g.player.position+V(0,1.218,-.233),44)
	await _ease("exchange",1.,.48)
	await _ease("carry_left",1.,.36)
	await _ease("mail_hand",0.,.29)
	await _pause(.38)
	# Match the exact final position of the grip when resuming outside the door.
	await _turn_to(g,-PI*.5)
	g.player.place_at(g.player.position,-PI*.5)
	g.player.camera.make_current()

func _mail_pose(a):
	if mail.is_empty():return
	var in_street=is_instance_valid(mail_lid)
	if in_street and lid_hand>0.:
		_grasp(a,0,mail_lid.to_global(V(-.145,-.174,.029)),lid_hand,"lid")
		_aim(a,mail_origin,lid_hand)
	if in_street or carry_left>0.:
		# Carry at elbow height even when his other hand lowers the bag.
		var drop=maxf(0.,.842-a.pelvis.position.y)
		var left=a.to_global(V(-.205,1.001-drop,-.279))
		var center=left
		var tilt=.69
		if in_street and exchange<1.:
			var drawn=mail_origin+V(.038,-.016,.286)
			center=(mail_origin+V(0,.029,-.001)).lerp(drawn,retrieve).lerp(left,exchange)
			tilt=lerpf(.0,.69,exchange)
			if mail_hand>0.:_aim(a,center,mail_hand)
		if set_down>0.:
			center=center.lerp(STACK,set_down)
			tilt*=1.-set_down
			a.torso.rotation.x-=.44*set_down*(1.-free_left)
		var basis_card=Basis(Vector3.RIGHT,tilt)
		for i in 3:
			mail[i].position=center+basis_card*_layer(i)
			mail[i].basis=basis_card
		if mail_hand>0.:
			_grasp(a,1,center+basis_card*V(.119,.007,.071),mail_hand,"post")
		if carry_left>0.:
			_grasp(a,0,center+basis_card*V(-.121,.008,.058),carry_left*(1.-free_left),"stack")
			if set_down>0.:_aim(a,center,set_down*(1.-free_left))
	if page_index<0:return
	var page=mail[page_index]
	var down=lay_page
	var bent=page_reach*(1.-turn_page+down)
	a.torso.rotation.x-=.48*bent
	var center=STACK+_layer(page_index)
	var up=V(-.542,1.129,-1.321)
	center=center.lerp(up,turn_page).lerp(_settled(page_index),down)
	center.y+=.056*sin(PI*down)
	center=center.lerp(a.to_global(V(-.064,1.108,-.175)),tuck)
	page.position=center
	page.rotation=V(.86*turn_page*(1.-down),-.08*turn_page*(1.-down)+(.13-.1*page_index)*down,.025*turn_page*(1.-down))
	page.rotation.x+=.52*tuck
	page.rotation.z+=.35*tuck
	page.visible=tuck<.96
	var edge=page.to_global(V(-.139,.003,.069))
	_grasp(a,0,edge,page_reach*(1.-smoothstep(.05,.55,down))*(1.-smoothstep(.12,.62,tuck)),"left_edge")
	_grasp(a,1,page.to_global(V(.136,.004,.068)),maxf(catch_page,down)*page_reach,"right_edge")
	_aim(a,center,page_reach)
	if listen>0.:_aim(a,V(-3.1,2.05,-6.25),listen)

func _put_stack(g):
	await _walk_to(g,DESK,0.)
	_shot(g,V(.28,1.61,-1.86),V(-.61,1.09,-1.06),47)
	await _ease("set_down",1.,.7)
	g.sfx("paper")
	await _ease("free_left",1.,.37)
	carry_left=0.
	_shot(g,host.stage.room.PORTRAIT+V(.23,.093,.711),host.stage.room.PORTRAIT,37)
	await _pause(1.17)

func _read_page(g,i):
	page_index=i
	turn_page=0.
	lay_page=0.
	catch_page=0.
	page_reach=0.
	_shot(g,V(.187,1.562,-1.9),V(-.606,1.163,-1.111),48)
	await _ease("page_reach",1.,.55)
	g.ambience.fx("paper",-11,1.05-i*.045)
	var take=create_tween().set_trans(Tween.TRANS_SINE)
	take.tween_property(self,"turn_page",1.,.75)
	await _pause(.29)
	await _ease("catch_page",1.,.49)
	_shot(g,V(.52,1.54,-1.638),V(-.539,1.215,-1.136),42)
	await _pause(.53)

func _rest_page(g):
	await _ease("lay_page",1.,.8)
	g.ambience.fx("paper",-16,.94)
	await _ease("page_reach",0.,.4)
	page_index=-1
