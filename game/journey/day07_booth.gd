extends RefCounted
## The shared station's shutter is the rear wall. Only the afternoon station
## has an open serving bay, with the old ledge and lamp behind the clerk.
const CLERK=Vector3(1.43,.02,-7.96)
const VISITOR=Vector3(1.02,.02,-6.87)
const STACK=Vector3(.96,1.048,-7.51)
const LEDGER=Vector3(1.78,1.036,-7.51)
const PASS=Vector3(1.235,1.17,-7.415)
const EDGE=.065
const FRONT=-7.21
const DESK=1.01

static func in_front(q:Vector3)->bool:
	# Don't offer E near the timetable, on the court or behind the office.
	return q.z>FRONT and q.distance_squared_to(VISITOR)<1.48*1.48 and absf(q.x-VISITOR.x)<1.14

static func build(s):
	s._part("TicketOffice7",Vector3.ZERO)
	# Side walls, plank apron and a continuous ledge. Keep the central opening
	# clear from the top of the counter up to the lintel.
	for x in [-.59,2.59]:
		s._block(Vector3(x,1.29,-8.12),Vector3(.13,2.56,1.53),s.GREEN)
	s._block(Vector3(1,.493,-7.42),Vector3(3.3,.93,.17),s.TEAL)
	s._block(Vector3(1,DESK-.046,-7.42),Vector3(3.34,.092,.42),s.WALNUT)
	s._box(Vector3(1,.971,FRONT+.004),Vector3(3.33,.021,.014),s.BRASS,"steel")
	for x in [-.58,.18,2.16,2.58]:
		s._box(Vector3(x,1.556,-7.407),Vector3(.09,1.11,.113),s.WALNUT)
		s._box(Vector3(x,.507,-7.317),Vector3(.083,.85,.048),s.GREEN)
	for x in [-.2,2.37]:
		var w=.67 if x<0 else .34
		s._box(Vector3(x,1.55,-7.461),Vector3(w,1.08,.04),s.GREEN)
		for i in (5 if x<0 else 3):
			s._box(Vector3(x-w*.5+.075+i*.13,1.56,-7.418),Vector3(.016,1.08,.02),s.BRASS,"steel")
	s._box(Vector3(1,2.32,-7.42),Vector3(3.31,.46,.17),s.TEAL)
	s._box(Vector3(1,2.091,-7.39),Vector3(3.36,.061,.18),s.WALNUT)
	s._box(Vector3(1,2.61,-7.85),Vector3(3.72,.19,1.47),s.WALNUT)
	s._box(Vector3(1.18,2.31,-7.324),Vector3(1.52,.362,.04),s.BRASS,"steel")
	s._box(Vector3(1.18,2.31,-7.298),Vector3(1.47,.32,.02),s.COAL)
	s._sign(Vector3(1.18,2.313,-7.28),"매 표 소",.227,s.PALE)
	# The ledger stays under the clerk's left hand. Only the top ticket moves.
	s._box(LEDGER-Vector3.UP*.017,Vector3(.325,.018,.214),s.LINEN,"cloth")
	for j in 4:
		s._box(LEDGER+Vector3(0,-.007,.054-j*.033),Vector3(.248,.002,.006),s.OLD)
	s._box(STACK-Vector3.UP*.021,Vector3(.079,.034,.168),s.LINEN,"cloth")
	s._box(Vector3(.51,1.06,-7.495),Vector3(.235,.10,.196),s.WALNUT)
	for j in 3:
		s._box(Vector3(.51,1.129,-7.55+.053*j),Vector3(.18,.041,.04),s.LINEN,"cloth")
	# Ticket pigeonholes at the back of the room, above the original shelf.
	s._box(Vector3(.57,1.74,-8.757),Vector3(1.64,.845,.06),s.COAL)
	for i in 5:
		s._box(Vector3(.57,1.32+.21*i,-8.69),Vector3(1.68,.024,.136),s.WALNUT)
		s._box(Vector3(-.25+.41*i,1.74,-8.69),Vector3(.025,.844,.132),s.WALNUT)
		if i<4:
			for j in 3:
				var count=1+(i*3+j*2)%4
				s._box(Vector3(-.048+.41*i,1.333+.21*j+.014*count,-8.676),Vector3(.282,.028*count,.125),s.OLD if j%2 else s.LINEN,"cloth")
	s._flush()
