extends "kit.gd"

# The horizon and the sea use the same projected solar azimuth.
const NOISE = """
float hash(vec2 p){
	vec3 q = fract(vec3(p.xyx) * vec3(.1031,.1030,.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float n(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
"""
const WAVE = """
varying vec3 wp;
void vertex() {
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	float t = TIME*.92;
	vec2 p=wp.xz;
	VERTEX.y+=sin(.8*p.x-2.*p.y+t)*.035 + sin(1.9*p.x+4.*p.y-t)*.014 + sin(1.7*p.y-t*1.8)*.057;
}
void fragment(){
	vec2 p=wp.xz;
	float t = TIME*.53;
	float d=max(0.,-p.y);
	float w = n(p*vec2(.49,2.)-vec2(t*.31,t*.7));
	float v = n(p*vec2(1.9,8.)-vec2(t*.14,t*1.7)+w*.6);
	float s = n(p*vec2(4.,16.)+vec2(t*.06,-t*2.2)+v*.4);
	float h=w*.3+v*.44+s*.26;
	float glint=abs(p.x/(5.-p.y)+.285+sin(p.y*7.)*.016);
	float trail=exp(-glint*8.);
	float distant=smoothstep(8.,133.,d);
	vec3 sea=mix(vec3(.158,.277,.29),vec3(.64,.699,.708),smoothstep(.185,.93,h));
	sea=mix(sea,vec3(.96,.68,.44),min(1.,trail*(.42+smoothstep(.48,.62,h))));
	sea+=vec3(.53,.48,.34)*smoothstep(.56,.72,h)*trail;
	float foam=1.-smoothstep(.0,.78,abs(p.y+.83+sin(t*2.4+w*.37)*.39+(w-.5)*.4));
	foam=max(foam,.35*smoothstep(.72,1.,sin(p.y*2.-t*3.8+w+v)));
	sea=mix(sea,vec3(.91,.914,.871),foam*smoothstep(.23,.60,h+n(p*30.)*.23));
	vec3 sand=mix(vec3(.22,.193,.166),vec3(.59,.50,.396),n(p*125.)*.19+n(p*vec2(2.,8.))*.32+n(p*vec2(.65,2.))*.39);
	sand+=.15*smoothstep(.4,1.,1.-abs(p.y-.04));
	sand*=1.-.34*exp(-pow(abs((p.x+2.95)+(p.y-.15)*.24),2.)*34.);
	sand*=1.-.43*smoothstep(.0,2.3,p.y)*smoothstep(1.2,2.9,p.x);
	sand*=1.-.21*smoothstep(.0,2.5,p.y);
	float edge = p.y + .62 + sin(t*2.4+w*.37)*.39+(w-.5)*.4;
	sea=mix(sea, sand, smoothstep(.015,.2,edge+n(p*14.)*.19));
	sea=mix(sea,vec3(.66,.663,.637),distant*.89);
	ALBEDO=OUTPUT_IS_SRGB ? sea : pow(sea,vec3(2.2));
}
"""
const CLOUD = """
void fragment(){
	vec2 p=UV;
	vec2 q=p*vec2(9.,11.);
	q.x+=TIME*.006;
	float c=.55*n(q)+.27*n(q*2.3)+.12*n(q*6.1)+.06*n(q*13.);
	vec3 sky=mix(vec3(.275,.413,.51),vec3(.995,.821,.628),smoothstep(.06,.879,p.y));
	float s=length((p-vec2(.3931,.659))*vec2(3.32,1.));
	sky=mix(sky,vec3(1.,.821,.586),exp(-s*6.)*.86);
	sky=mix(sky,vec3(.336,.368,.407)+s*.041,smoothstep(.365,.856,c)*.70);
	sky=mix(sky,vec3(1.,.972,.806),1.-smoothstep(.024,.027,s));
	sky+=vec3(.333,.225,.111)*exp(-s*14.);
	ALBEDO=OUTPUT_IS_SRGB ? sky : pow(sky,vec3(2.2));
}
"""
func surface(mesh, pos, source):
	var instance=MeshInstance3D.new()
	instance.mesh=mesh
	instance.position=pos
	var sh=Shader.new()
	sh.code="shader_type spatial;render_mode unshaded,cull_disabled,fog_disabled;\n"+NOISE+source
	var mat=ShaderMaterial.new()
	mat.shader=sh
	mesh.material=mat
	instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)

func create():
	var sea=PlaneMesh.new()
	sea.size=Vector2(540,205)
	sea.subdivide_width=235
	sea.subdivide_depth=206
	surface(sea, V(0,-.07,-97.5), WAVE)
	var sky=QuadMesh.new()
	sky.size=Vector2(540,162)
	surface(sky, V(0,60,-198), CLOUD)
	# Low rocks and a worn breakwater ending in a navigational beacon.
	for i in 75:
		var x=randf2(11.,49.)
		var f=(x-10.)/42.
		var h=randf2(1.,3.)+f*10.
		orb(x,h*.18,-45+randf2(-4.,4.)-f*4.,randf2(4.,8.),h,randf2(3.,6.),tone("655f54",.14),randf2(-1.,1.),0.,randf2(-.3,.3))
	for i in 20:
		var x=randf2(23.,49.)
		var h=randf2(3.,8.)
		var zc=-47.+randf2(-2.,3.)
		var yc=(x-10.)*.165
		cyl(x,yc+h*.4,zc,.25,h,.25,"302f2b")
		for j in 5:
			var r=h*(.37-j*.043)*randf2(.82,1.1)
			shape("cone",x,yc+h*(.29+j*.13),zc,r,h*.48,r,tone("1a2d29"),0.,0.,randf2(-.08,.08))
	for i in 18:
		orb(-32.-i*2.5,randf2(-3.,-1.),-91.-i,16.,randf2(6.,15.),10.,tone("636868"))
	place_at(18.7,2.6,-44.)
	cyl(0,.45,0,3.6,.9,3.6,"383839")
	shape("taper",0,3.85,0,2.8,6.7,2.8,"d5c7aa")
	shape("taper",0,4.7,0,2.75,1.3,2.75,"813932")
	cyl(0,7.23,0,2.45,.25,2.45,"3e3632")
	for k in 8:
		place_at(0,0,0,k*PI*.25)
		cyl(0,7.98,1.03,.09,1.45,.09,"3f3932")
		end()
	glow(0,7.92,0,1.48,1.2,1.48,"ffc987",2.2)
	shape("cone",0,9.16,0,2.65,1.31,2.65,"652f24")
	cyl(0,9.86,0,.11,1.32,.11,"3d3935")
	end()
	for i in 7:
		var x=-2.95-i*.32
		var z=.51-i*1.19
		var h=randf2(.7,1.36)
		place_at(x,0,z,0,0,randf2(-.19,.19))
		cyl(0,h*.45,0,.26,h*1.23,.26,tone("3b302a",.27))
		for j in 9:
			var a=PI*2.*j/9.
			cyl(sin(a)*.125,h*.45,cos(a)*.125,.016,h*randf2(.88,1.22),.019,tone("291e1a",.24))
		for j in 4:
			cyl(0,h-.04*j,0,.28,.028,.28,"806c53")
		end()
	for i in 225:
		var r=.012+pow(rng.randf(),4.)*.19
		orb(randf2(-3.7,3.7),-.055,randf2(.3,2.9),r*2.,r*.69,r*1.6,tone(pick(["514c45","534b40","918373"]),.18),randf2(-1.,1.))
	for i in 90:
		var x=randf2(1.9,3.6)
		var z=randf2(.68,2.35)
		var high=randf2(.26,1.04)
		var tip=V(x+randf2(-.55,.11),high,z+.15)
		beam(V(x,-.11,z),tip,.013,.012,tone("816e3f",.3))
		if i%4==0:
			beam(tip,tip+V(-.063,.16,0),.035,.023,"ad9061")
	flush()
	var art_shader=Shader.new()
	art_shader.code="""shader_type spatial;
render_mode unshaded,fog_disabled;
varying vec3 wn;
varying vec3 wp;
void vertex(){
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	float f=smoothstep(10.,80.,-wp.z);
	float sun=max(0.,dot(normalize(wn),normalize(vec3(-.44,.34,-.9))));
	float hemi=max(wn.y,0.);
	vec3 c=COLOR.rgb*(vec3(.48,.52,.54)+hemi*.33+sun*vec3(1.16,.89,.52));
	c=mix(c,vec3(.96,.755,.546),.34*f+.037);
	ALBEDO=OUTPUT_IS_SRGB ? c : pow(c,vec3(2.2));
}"""
	var art=ShaderMaterial.new()
	art.shader=art_shader
	for part in get_children():
		if part is MultiMeshInstance3D: part.material_override=art
	for i in 6:
		var bird=Node3D.new()
		var a=V(-6.+i*.69,randf2(2.2,3.6),-19.+i)
		add_child(bird)
		for side in [-1,1]:
			var wing=MeshInstance3D.new()
			wing.mesh=BoxMesh.new()
			wing.mesh.size=V(.37,.03,.096)
			wing.mesh.material=StandardMaterial3D.new()
			wing.mesh.material.albedo_color=Color("423d3e")
			wing.position=V(side*.176,0,0)
			wing.rotation.z=side*.31
			bird.add_child(wing)
			var flap=create_tween().set_loops().set_trans(Tween.TRANS_SINE)
			flap.tween_property(wing,"rotation:z",-.27*side,.52+i*.06)
			flap.tween_property(wing,"rotation:z",.36*side,.42+i*.06)
			flap.tween_interval(1.2+i*.35)
		bird.position=a
		var flight=create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		flight.tween_property(bird,"position",a+V(11.,.54,-4.),14.+i)
		flight.tween_property(bird,"position",a,14.+i)

