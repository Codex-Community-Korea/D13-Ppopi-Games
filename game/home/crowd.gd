extends "kit.gd"
# One rigged mesh per outfit. UV.x identifies the body segment.
# INSTANCE_CUSTOM data: stand delay, resting phase, character role, gesture intensity.
const RIG = """
shader_type spatial;
render_mode cull_disabled;
uniform float elapsed=-1.;
uniform float arrival=0.;
uniform float called=-1.;
uniform float speech=-1.;
uniform float applause=-1.;
mat2 turn(float a) {
	return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}
void vertex(){
	// Visitors waiting for their name keep their seats during the ovation.
	bool office=INSTANCE_CUSTOM.z>7.5;
	float role=INSTANCE_CUSTOM.z>8.5 ? step(9.5,INSTANCE_CUSTOM.z) : INSTANCE_CUSTOM.z;
	float seed=INSTANCE_CUSTOM.y;
	float cur=TIME+seed*31.;
	float cue=elapsed-INSTANCE_CUSTOM.x-.51*seed;
	float rise=office ? 0. : smoothstep(0.,.68+.44*seed,cue);
	float cheer=office ? 0. : smoothstep(.36,1.19+.37*seed,cue);
	float stand=role>.5?1.:rise;
	if(role>7.5) stand=smoothstep(.1,.93,called);
	float seated=1.-stand;
	float bend=sin(3.14159*stand)*.34;
	float phase=sin(cur*2.1)*.012;
	float rocking=sin(cur*4.1)*.007;
	float whoop=sin(cur*(3.+seed*2.5))*.097;
	float speech_on=smoothstep(-.02,.56,speech);
	float response=smoothstep(0.,.46,applause-.86*seed);
	float speech_live=speech_on*(1.-response);
	float burst=smoothstep(-.64,.17,sin(cur*(1.15+seed*.76)));
	float listening=1.-smoothstep(-1.,.16,speech);
	float chant=office ? 0. : max(max(cheer,response)*(.65+.35*burst),listening*burst*step(.38,seed));
	float class_id=UV.x;
	float side=UV.y;
	vec3 p=VERTEX;
	vec3 hip=vec3(0.,.925,0.);
	float journey=0.;
	float walking=0.;
	float faced=0.;
	float walker_stride=0.;
	if(role>6.5 && role<7.5){
		float distance=INSTANCE_CUSTOM.w;
		float speed=1.156+.043*seed;
		float delay=.23*seed;
		float z=max(0.,arrival-delay)*speed;
		float stop=clamp((z-distance+.4)/.8,0.,1.);
		journey=min(z,distance-.4)+.4*stop*(2.-stop);
		walking=step(delay,arrival)*(1.-stop);
		walker_stride=journey*4.72+seed*6.283;
		faced=smoothstep(-.25,.63,z-distance);
	}
	if(role>7.5){
		journey=clamp((called-.92)/2.95,0.,1.);
		walking=smoothstep(.0,.08,journey)*(1.-smoothstep(.87,1.,journey));
		walker_stride=journey*19.88;
	}
	float gait_twist=walking*sin(walker_stride);
	float gesture=sin(speech*1.41);
	if(class_id<2.5){
		if(class_id>.5){
			vec3 pivot=vec3(.196*side,1.38,0.);
			vec3 elbow=vec3(.26*side,1.121,-.088);
			float a=-.26+.034*cos(cur*1.4)-.294*gait_twist*side;
			float b=0.;
			float f=a-.29;
			float g=0.;
			if(role<1.5){
				// Delayed seated applause, followed by contrasting cheers.
				if(role<.5){
					a=-.14+phase;
					f=.11;
					g=.44;
				}
				float rate=12.4+seed*7.2;
				float clap=.5+.5*cos(cur*rate);
				float interval=cur*(.87+.44*seed);
				float open=smoothstep(-.22,.48,sin(interval));
				float flag=UV2.y;
				float lift=max(open,flag)*cheer*step(.24,seed);
				float both=step(.41,seed);
				float reach=side>0.?lift:lift*both;
				float strength=INSTANCE_CUSTOM.w;
				float spread=sin(cur*3.1)*.1;
				if(role<.5 && elapsed>0.){
					a+=.38*bend;
				}
				a=mix(a,.382+phase,.98*chant);
				b=mix(b,-.143*side,chant);
				f=mix(f,.676+phase,chant);
				g=mix(g,.268+.537*clap,chant);
				a=mix(a,2.28+.23*strength+whoop,reach);
				b=mix(b,side*(-.435+spread),reach);
				f=mix(f,1.836+whoop,reach);
				g=mix(g,.13+spread,reach);
				if(side<0. && both<.5){
					a=mix(a,-.09,lift);
					f=mix(f,-.38,lift);
					g=mix(g,.056,lift);
				}
			} else if(role<2.5){
				// The leader keeps both hands by the lectern between emphatic phrases.
				float pause=smoothstep(-.5,.35,cos(speech*1.17));
				float accent=(.5+.5*cos(speech*2.26+side*1.47))*pause;
				float beat=accent*speech_live;
				float triumph=smoothstep(-.52,.87,elapsed);
				a=.213+.338*beat+.981*triumph;
				b=side*(.048+.068*beat-.32*triumph);
				f=.058+.968*beat+1.11*triumph;
				g=.298-.447*beat-.633*triumph;
			} else if(role<3.5){
				a=.265+side*.204*sin(cur*9.)*(1.-speech_on);
				f=.227+.146*cos(cur*9.)*(1.-speech_on);
				g=.124;
			} else if(role<4.5){
				a=.894+.027*sin(cur*2.)-.75*speech_on;
				f=1.383-.732*speech_on;
				g=.243;
				b=-.642*side;
			} else if(role<5.5){
				if(side>0.){
					a=2.296+whoop;
					b=-.36+whoop;
					f=1.904;
				}
			} else if(role<6.5){
				float line=.5+.5*sin(cur*2.61);
				float stroke=sin(cur*18.4);
				float release=smoothstep(.79,.94,line);
				a=.831+.012*stroke+.021*sin(cur*1.9);
				f=.784+.032*stroke+.033*release;
				g=.371+.526*(line-.5)+.036*sin(cur*22.31);
				if(side<0.){
					a=.797;
					g=.24;
					f=.669;
				}
			} else if(role<7.5){
				float clap=faced*chant;
				a=mix(a,.37+phase,clap);
				f=mix(f,.68+phase,clap);
				g=mix(g,.54+.27*cos(cur*(12.+seed*7.)),clap);
				b=mix(b,-.14*side,clap);
			} else if(role>7.5){
				a=mix(-.124,a,stand)+bend*.74;
				f=mix(.116,f,stand)+bend*.52;
				g=mix(.321,g,stand);
			}
			if(class_id>1.5){
				if(UV2.x>1.5){
					vec3 hand=vec3(.219,1.021,-.319);
					p-=hand;
					p.yz=turn(1.16)*p.yz;
					NORMAL.yz=turn(1.16)*NORMAL.yz;
					p+=hand;
				}
				p-=elbow;
				p.yz=turn(f)*p.yz;
				NORMAL.yz=turn(f)*NORMAL.yz;
				p.xz=turn(-g*side)*p.xz;
				NORMAL.xz=turn(-g*side)*NORMAL.xz;
								p+=elbow-pivot;
			} else p-=pivot;
			if(class_id>1.5){
				vec3 arm=elbow-pivot;
				arm.yz=turn(a)*arm.yz;
				arm.xy=turn(b)*arm.xy;
				p+=arm-(elbow-pivot);
			} else {
				p.yz=turn(a)*p.yz;
				NORMAL.yz=turn(a)*NORMAL.yz;
				p.xy=turn(b)*p.xy;
				NORMAL.xy=turn(b)*NORMAL.xy;
			}
			p+=pivot;
		} else if(UV2.x>3.5){
			// The brass section lowers its instruments for the speech.
			vec3 pivot=vec3(.0,1.49,-.146);
			p-=pivot;
			p.yz=turn(-.804*speech_on)*p.yz;
			NORMAL.yz=turn(-.804*speech_on)*NORMAL.yz;
			p+=pivot-vec3(0.,.186*speech_on,0.);
		} else if(UV2.x>.5){
			if(UV2.x>2.5){
				float orator=step(1.5,role)*(1.-step(2.5,role));
				float speaking=orator*max(speech_live,1.-smoothstep(.01,.9,abs(elapsed)));
				float emphasis=.5+.5*sin(TIME*19.1+seed);
				float pitch=speaking*emphasis+chant*.39*(1.-orator)*step(.28,seed);
				p.y-=(1.-step(1.494,p.y))*pitch*.017;
			}
			float scan=sin(cur*(.73+seed*.31))*(office?.17:.096);
			float nod=rocking+whoop*.23*cheer;
			if(role>1.5 && role<2.5){
				scan+=.432*sin(speech*.774)*speech_live;
				nod+=.085*sin(speech*2.6)*speech_live;
			}
			if(office)nod-=.13+.082*sin(cur*1.31);
			if(role>5.5&&role<6.5)nod=-.281+.112*sin(cur*1.48);
			p-=vec3(0.,1.469,0.);
			p.yz=turn(nod)*p.yz;
			NORMAL.yz=turn(nod)*NORMAL.yz;
			p.xz=turn(scan)*p.xz;
			NORMAL.xz=turn(scan)*NORMAL.xz;
			p+=vec3(0.,1.469,0.);
		}
		p-=hip;
		float lean=phase-bend-.036*seated;
		float sway=rocking+whoop*cheer*.34+.044*gait_twist;
		if(role>1.5 && role<2.5)lean-=speech_live*(.111+.043*gesture);
		if(role>5.5&&role<6.5)lean-=.112;
		p.yz=turn(lean)*p.yz;
		p.xy=turn(sway)*p.xy;
		NORMAL.yz=turn(lean)*NORMAL.yz;
		NORMAL.xy=turn(sway)*NORMAL.xy;
		p+=hip;
	} else if(role>6.5&&stand>.999){
		float leg_side=sign(p.x);
		float stride=sin(walker_stride)*leg_side;
		float kick=max(0.,cos(walker_stride)*leg_side);
		float tilt=(stride*.363+kick*.218)*walking;
		if(class_id>3.5){
			vec3 knee=vec3(0.,.503,0.);
			p-=knee;
			p.yz=turn(-kick*.612*walking)*p.yz;
			NORMAL.yz=turn(-kick*.612*walking)*NORMAL.yz;
			p+=knee;
		}
		p-=hip;
		p.yz=turn(tilt)*p.yz;
		NORMAL.yz=turn(tilt)*NORMAL.yz;
		p+=hip;
	} else if(class_id<3.5){
		float tilt=seated*1.54;
		p-=hip;
		p.yz=turn(tilt)*p.yz;
		NORMAL.yz=turn(tilt)*NORMAL.yz;
		p+=hip;
	}
	if(class_id<3.5){
		p.y-=.405*seated;
		if(role<.5)p.z-=.402*stand;
	} else if(role<.5){p.z-=.402;}
	if(role>6.5){
		p.y-=walking*(.014-.027*cos(walker_stride*2.));
		if(role>7.5){
			float turn_angle=-1.54*smoothstep(1.21,1.79,called)+.29*smoothstep(3.67,4.21,called);
			p.xz=turn(turn_angle)*p.xz;
			NORMAL.xz=turn(turn_angle)*NORMAL.xz;
			// Clear the next visitor's knees before turning west.
			float aisle=clamp(journey/.235,0.,1.);
			float across=clamp((journey-.15)/.85,0.,1.);
			p.xz+=vec2(-3.204*across,-.406*stand-.912*aisle);
			if(class_id>3.5)p.z-=.406*seated;
		} else {
			float face_turn=faced*clamp(-MODEL_MATRIX[3].x*.064,-.68,.68);
			p.xz=turn(face_turn)*p.xz;
			NORMAL.xz=turn(face_turn)*NORMAL.xz;
			p.z-=journey;
		}
	}
	if(role>1.5 && role<2.5){
		// He takes one short step towards the microphones, then plants both shoes.
		float first=smoothstep(.06,.56,speech);
		float second=smoothstep(.47,1.02,speech);
		float step_in=class_id<2.5 ? .5*(first+second) : (p.x>0. ? first : second);
		p.z-=.143*step_in;
		if(class_id>2.5)p.y+=.046*sin(step_in*3.14159);
	}
	VERTEX=p;
	if(!OUTPUT_IS_SRGB) COLOR.rgb=pow(COLOR.rgb,vec3(2.2));
}
void fragment(){
	ALBEDO=COLOR.rgb*.87;
	ROUGHNESS=.9;
}
"""
var mat: ShaderMaterial
var poses: Dictionary={}
var st: SurfaceTool
var forms: Dictionary={}
var elapsed=-1.
var arrival=0.
var called=-1.
var speech=-1.
var applause=-1.
var has_banner=0.
var outfit=["443b37","53483d","474847","775444","3c4c50","62352f","524e38","86715e","333944","524035","524b3e","675044","383830"]
var scarf=["b5a272","8e6d41","363439","574236","81332e","615b46","413738","575e52","996336"]
var hair=["392a23","45342b","2d2621","3c2a1e","796049","715542","50453e","6b675d"]
var skin=["bc8460","c79570","b4805d","b6825e","a87454","cf9a77"]

func _init():
	super()
	rng.seed=19441125
	var shader=Shader.new()
	shader.code=RIG
	mat=ShaderMaterial.new()
	mat.shader=shader
	set_process(false)
	forms.box=BoxMesh.new()
	forms.orb=SphereMesh.new()
	forms.orb.radial_segments=8
	forms.orb.rings=4
	for key in ["cyl","taper","cone"]:
		var m=CylinderMesh.new()
		m.radial_segments=8
		m.rings=0
		m.height=1.
		m.top_radius=.5 if key=="cyl" else (.0 if key=="cone" else .32)
		forms[key]=m
	for key in forms:
		forms[key]=forms[key].get_mesh_arrays()

func add_person(position, angle, size, variant, role=0, distance=0.):
	if not poses.has(variant): poses[variant]=[]
	var wait=clampf((position.z+10.)*.04+randf2(-.39,.63),0.,1.44)
	var t=Transform3D(Basis(UP, angle).scaled_local(V(size,size,size)),position)
	var custom=Color(wait,rng.randf(),float(role),randf2(.48,1.09))
	if role==7: custom.a=distance/size
	poses[variant].append([t, custom])

func _segment(kind,side=0.,detail=0.):
	for key in batches:
		var geo=forms[key]
		var vert=geo[Mesh.ARRAY_VERTEX]
		var norm=geo[Mesh.ARRAY_NORMAL]
		var idx=geo[Mesh.ARRAY_INDEX]
		for pair in batches[key]:
			var t=pair[0]
			var normal=t.basis.inverse().transposed()
			for i in idx:
				st.set_uv(Vector2(kind,side))
				st.set_uv2(Vector2(detail,has_banner))
				st.set_color(pair[1])
				st.set_normal((normal*norm[i]).normalized())
				st.add_vertex(t*vert[i])
	batches.clear()

func _make(variant):
	st=SurfaceTool.new()
	has_banner=1. if variant in [3,6,11,16] else 0.
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var band=variant==13 or variant==14
	var formal=band or variant==15
	var coat=outfit[variant%outfit.size()] if not formal else ("3b4144" if band else "29292c")
	var neck=scarf[variant%scarf.size()] if not formal else "943a27"
	var cloth=tone(coat,.12)
	var skin_c=pick(skin)
	var hair_c=pick(hair)
	var female=variant in [1,3,5,8,10]
	var width=randf2(.387,.473)
	var waist=width*.85
	var hat=variant in [0,3,4,7,8,9,11,12] or band
	var trousers=pick(["383635","29272a","433e36","43392d"])
	# Shoes and shins stay planted. The upper leg rotates around the hip.
	for s in [-1,1]:
		orb(.102*s,.079,-.056,.156,.156,.279,"261e1b")
		b(.102*s,.036,-.059,.142,.049,.24,"231b18")
		cyl(.102*s,.3,0,.154,.447,.16,trousers)
		orb(.102*s,.503,0,.168,.147,.184,trousers)
	_segment(4)
	if female:
		shape("taper",0,.701,0,.463,.487,.372,cloth)
		orb(0,.492,0,.468,.175,.366,cloth)
	else:
		for s in [-1,1]: cyl(.102*s,.719,0,.173,.459,.213,trousers)
	_segment(3)
	shape("taper",0,1.125,0,waist+.063,.541,.315,coat)
	orb(0,1.299,0,width+.029,.292,.298,cloth)
	cyl(0,1.032,0,waist+.029,.066,.309,"352f29" if not female else coat)
	cyl(0,1.423,0,.124,.179,.13,skin_c)
	for j in 4: orb(.018,1.114+j*.061,-.155,.023,.023,.02,"aa925f")
	for s in [-1,1]:
		b(.058*s,1.311,-.126,.089,.238,.042,cloth,0.,.047,-s*.441)
		if formal: b(.162*s,1.412,0,.081,.032,.177,"bf9858")
		b(.111*s,1.148,.095,.026,.354,.044,cloth,0.,-.076,s*.064)
		b(.123*s,1.205,-.111,.073,.037,.035,tone(coat))
	if not formal:
		cyl(0,1.429,0,.27,.102,.229,neck)
		b(-.062,1.289,-.144,.11,.287,.039,neck,0,.088,-.18)
	else:
		b(0,1.352,-.142,.034,.152,.034,neck)
		b(.113,1.326,-.146,.078,.031,.035,"cba468")
		if variant==15:
			for x1 in [-.146,-.113,-.08]:
				b(x1,1.318,-.151,.023,.059,.031,"89422a")
				orb(x1,1.282,-.151,.032,.038,.025,"b59151")
	# Facial planes, sideburns, hair and assorted worn headwear.
	_segment(0)
	place_at(0,1.578,-.011,randf2(-.13,.13) if formal else randf2(-.37,.37),randf2(-.048,.06))
	orb(0,.012,0,.243,.311,.257,skin_c)
	orb(0,-.049,-.041,.202,.213,.199,skin_c)
	b(0,-.023,-.146,.037,.063,.042,tone(skin_c),0,.216)
	_segment(0,0.,1.)
	b(0,-.084,-.137,.064,.01,.009,"532f27")
	_segment(0,0.,3.)
	for s in [-1,1]:
		orb(.118*s,-.02,0,.036,.087,.041,skin_c)
		orb(.045*s,.003,-.127,.036,.014,.016,"d7b899")
		orb(.044*s,.003,-.136,.014,.013,.01,"352619")
		b(.047*s,.024,-.127,.054,.011,.013,hair_c,.01,0,.11*s)
		b(.111*s,.044,.015,.018,.102,.081,hair_c)
		if variant in [2,9,12]:
			b(.051*s,-.006,-.143,.08,.008,.008,"735a3c")
			b(.11*s,.001,-.074,.009,.01,.148,"735a3c")
	orb(0,.064,.044,.256,.264,.225,hair_c)
	orb(.01,.112,-.028,.243,.148,.226,hair_c)
	if not hat:
		orb(-.076,.081,-.075,.071,.103,.088,hair_c,.3,0,-.31)
		orb(.039,.101,-.073,.176,.081,.099,tone(hair_c),0.,0.,.15)
	if variant in [0,4,7,9,12]:
		b(0,-.061,-.139,.091,.023,.025,hair_c)
	if female:
		orb(0,-.028,.089,.239,.246,.117,hair_c)
		orb(0,-.041,.154,.171,.155,.148,hair_c)
	if hat:
		var felt=trousers if not band else "353a39"
		if variant%3==1 and not band:
			orb(0,.133,-.036,.317,.144,.345,felt,0,-.172)
			b(0,.103,-.133,.186,.032,.163,felt,0,-.18)
		else:
			cyl(0,.103,0,.386,.026,.363,felt)
			shape("taper",0,.16,0,.297,.131,.285,felt)
			cyl(0,.131,0,.301,.043,.296,"9b753d" if band else hair_c)
	end()
	_segment(0,0.,1.)
	if variant==13:
		cyl(0,.968,-.351,.475,.366,.475,"702921")
		for j in [-1,1]: cyl(0,.966+j*.177,-.351,.5,.024,.5,"d4b77e")
		cyl(0,1.153,-.351,.445,.01,.445,"caad79")
	elif variant==14:
		cyl(0,1.49,-.492,.043,.695,.044,"9a6c3f",0.,PI*.5)
		shape("taper",0,1.49,-.756,.215,.236,.215,"c99543",0.,PI*.5)
		cyl(0,1.49,-.875,.168,.015,.168,"80562b",0.,PI*.5)
		for i in 3:
			cyl(0,1.415,-.371-.048*i,.025,.214,.027,"a8854e")
			cyl(0,1.533,-.371-.048*i,.035,.024,.041,"eed09b")
		cyl(0,1.329,-.401,.038,.196,.037,"c0a86c",0.,PI*.5)
		_segment(0,0.,4.)
	_segment(0)
	for s in [-1,1]:
		var sh=V(.196*s,1.38,0.)
		var el=V(.26*s,1.121,-.088)
		var hand=V(.219*s,1.021,-.319)
		beam(sh,el,.156,.149,coat,"cyl")
		orb(sh.x,sh.y-.032,0,.173,.164,.177,cloth)
		orb(el.x,el.y,el.z,.154,.149,.147,coat)
		_segment(1,s)
		beam(el,hand,.133,.131,cloth,"cyl")
		orb(hand.x,hand.y,hand.z,.104,.125,.139,skin_c)
		orb(hand.x-.034*s,hand.y+.037,hand.z-.012,.064,.054,.082,tone(skin_c))
		beam(el.lerp(hand,.704),el.lerp(hand,.804),.143,.139,tone(coat),"cyl")
		if variant==13: beam(hand,hand+V(-s*.087,.117,-.26),.018,.018,"ccb477")
		if variant==17 and s==1:
			var nib=hand+V(-.041,-.056,.084)
			var top=hand+V(.042,.081,-.102)
			beam(nib,top,.018,.018,"252526","cyl")
			beam(nib,nib.lerp(top,.121),.012,.012,"c99749","cyl")
			beam(nib.lerp(top,.89),nib.lerp(top,.934),.022,.022,"c99749","cyl")
		_segment(2,s)
		if s==1 and variant in [3,6,11,16]:
			beam(hand+V(0,.15,0),hand+V(0,-.47,0),.017,.017,"d4bd8b")
			b(.333,.656,-.319,.241,.171,.011,"983932")
			b(.333,.656,-.326,.241,.052,.011,"e7c896")
			b(.333,.656,-.312,.241,.052,.011,"e7c896")
			_segment(2,s,2.)
	st.index()
	var mesh=st.commit()
	mesh.surface_set_material(0,mat)
	st=null
	return mesh

func assemble():
	set_process(true)
	for variant in poses:
		var data=poses[variant]
		var group=MultiMesh.new()
		group.transform_format=MultiMesh.TRANSFORM_3D
		group.use_custom_data=true
		group.use_colors=true
		group.mesh=_make(variant)
		group.instance_count=data.size()
		for i in data.size():
			group.set_instance_transform(i,data[i][0])
			group.set_instance_custom_data(i,data[i][1])
			group.set_instance_color(i,Color.WHITE)
		var obj=MultiMeshInstance3D.new()
		obj.multimesh=group
		obj.extra_cull_margin=25. if variant in [0,2,4,7,9,12] else 1.47
		add_child(obj)

func rise():
	elapsed=0.
	set_process(true)

func next_in_line():
	if called>=0.: return
	called=0.
	mat.set_shader_parameter("called",called)
	set_process(true)

func speech_start():
	speech=0.
	set_process(true)

func speech_end():
	applause=0.
	set_process(true)

func _process(dt):
	if called>=0. and called<4.7:
		called+=dt
		mat.set_shader_parameter("called",called)
	if arrival<28.:
		arrival+=dt
		mat.set_shader_parameter("arrival",arrival)
	if speech>=0. and applause<1.:
		speech+=dt
		mat.set_shader_parameter("speech",speech)
	if applause>=0. and applause<2.:
		applause+=dt
		mat.set_shader_parameter("applause",applause)
	if elapsed>=0. and elapsed<4.:
		elapsed+=dt
		mat.set_shader_parameter("elapsed",elapsed)
	if elapsed>4. and arrival>22. and (called<0. or called>4.7): set_process(false)
