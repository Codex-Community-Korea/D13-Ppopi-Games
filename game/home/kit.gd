extends Node3D
# Unit primitives are instanced once per shape. The stack is also used for placing facades.
func V(x,y,z): return Vector3(x,y,z)
const UP = Vector3.UP
var stack = [Transform3D.IDENTITY]
var batches: Dictionary = {}
var rng = RandomNumberGenerator.new()
var solid: StaticBody3D
var grain: Material

func _init():
	rng.seed = 19241125

func place_at(x, y, z, yaw = 0., pitch = 0., roll = 0.):
	stack.push_back(stack.back() * Transform3D(Basis.from_euler(V(pitch, yaw, roll)), V(x,y,z)))

func end():
	stack.pop_back()

func pick(options):
	return options[rng.randi_range(0,options.size()-1)]

func randf2(a,b):
	return rng.randf_range(a,b)

func tone(c, d = 0.065):
	var v = Color(c) if c is String else c
	var f = randf2(1.-d, 1.+d)
	return Color(v.r*f,v.g*f,v.b*f)

func piece(kind, t, c):
	if not batches.has(kind): batches[kind] = []
	var color = Color(c) if c is String else c
	batches[kind].append([stack.back()*t, color])

func shape(kind,x,y,z,w,h,d,c,yaw=0.,pitch=0.,roll=0.):
	piece(kind, Transform3D(Basis.from_euler(V(pitch,yaw,roll)).scaled_local(V(w,h,d)), V(x,y,z)), c)

func b(x,y,z,w,h,d,c,yaw=0.,pitch=0.,roll=0.):
	shape("box",x,y,z,w,h,d,c,yaw,pitch,roll)

func orb(x,y,z,w,h,d,c,yaw=0.,pitch=0.,roll=0.):
	shape("orb",x,y,z,w,h,d,c,yaw,pitch,roll)

func cyl(x,y,z,w,h,d,c,yaw=0.,pitch=0.,roll=0.):
	shape("cyl",x,y,z,w,h,d,c,yaw,pitch,roll)

func beam(a,d,width,depth,c,kind="box"):
	var v = d-a
	var rot = Basis(Quaternion(UP, v.normalized()))
	piece(kind,Transform3D(rot.scaled_local(V(width,v.length(),depth)),(a+d)*0.5),c)

func collision(x,y,z,w,h,d):
	if not solid:
		solid = StaticBody3D.new()
		solid.name = "Masonry"
		add_child(solid)
	var cs = CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = V(w,h,d)
	cs.transform = stack.back()*Transform3D(Basis(),V(x,y,z))
	solid.add_child(cs)

func flush():
	if not grain:
		grain = StandardMaterial3D.new()
		grain.vertex_color_use_as_albedo = true
		grain.vertex_color_is_srgb = true
		grain.roughness = 0.9
	for key in batches:
		var instances = batches[key]
		if instances.is_empty(): continue
		var unit
		match key:
			"box": unit = BoxMesh.new()
			"orb":
				unit = SphereMesh.new()
				unit.height = 1.0
				unit.radius = .5
				unit.radial_segments = 8
				unit.rings = 4
			_:
				unit = CylinderMesh.new()
				unit.height = 1.0
				unit.top_radius = 0.5 if key == "cyl" else (0.0 if key == "cone" else 0.32)
				unit.bottom_radius = 0.5
				unit.radial_segments = 10 if key != "cone" else 6
				unit.rings = 0
		unit.material = grain
		var mult = MultiMesh.new()
		mult.transform_format = MultiMesh.TRANSFORM_3D
		mult.use_colors = true
		mult.mesh = unit
		mult.instance_count = instances.size()
		for i in instances.size():
			mult.set_instance_transform(i,instances[i][0])
			mult.set_instance_color(i,instances[i][1])
		var inst = MultiMeshInstance3D.new()
		inst.multimesh = mult
		add_child(inst)
	batches.clear()

func glow(x,y,z,w,h,d,c,power=1.25):
	var m = MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	m.mesh.size = V(w,h,d)
	m.transform = stack.back()*Transform3D(Basis(),V(x,y,z))
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(c)
	mat.emission_enabled = true
	mat.emission = Color(c)
	mat.emission_energy_multiplier = power
	m.mesh.material = mat
	add_child(m)

func lamp(x,y,z,c,energy,radius):
	var light = OmniLight3D.new()
	light.position = stack.back()*V(x,y,z)
	light.light_color = Color(c)
	light.light_energy = energy
	light.omni_range = radius
	add_child(light)

func text(x,y,z,caption,size,c,yaw=0.):
	var label = Label3D.new()
	var font = SystemFont.new()
	font.font_names = PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	font.font_weight = 700
	label.font = font
	label.font_size = 70
	label.outline_size = 0
	label.modulate = Color(c)
	label.text = caption
	label.pixel_size = size/70.
	label.transform = stack.back()*Transform3D(Basis(UP,yaw),V(x,y,z))
	add_child(label)


# A common plaster / street treatment. All detail stays in world coordinates when revisiting.
func patina(interior):
	var surface=Shader.new()
	surface.code="""
shader_type spatial;
uniform bool indoors=false;
varying vec3 wp;
varying vec3 wn;
varying vec3 tint;
float hash(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float grain(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
float spot(vec2 a,vec2 b,vec2 r){
	vec2 q=(a-b)/r;
	return 1.-smoothstep(.15,1.36,dot(q,q));
}
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	tint=COLOR.rgb;
}
void fragment(){
	vec3 p=wp;
	vec2 t=abs(wn.y)>.62?p.xz:(abs(wn.x)>.61?p.zy:p.xy);
	float farfade=1.-smoothstep(2.,14.,length(VERTEX));
	float fine=grain(t*vec2(13.,68.))-.5;
	float brush=grain(t*vec2(2.5,6.3))-.5;
	float clay=grain(t*1.425)-.5;
	float wear=.22*fine*farfade+.133*brush+.159*clay;
	float foot=1.-smoothstep(.01,.403,abs(p.y));
	float ao=1.-foot*.17*(1.-abs(wn.y));
	float shade=clamp(1.-wp.y,0.,1.);
	ao*=.94+.056*wn.y;
	vec3 refl=vec3(0.);
	if(indoors){
		float wall=min(7.4-abs(p.x),6.82-abs(p.z));
		ao*=1.-(.32-.062*brush)*(1.-smoothstep(.0,.69,wall))*foot;
		ao*=1.-.24*shade*spot(abs(p.xz*vec2(1.,0.))+vec2(0.,p.z),vec2(5.,-4.537),vec2(1.64,1.32));
		ao*=1.-.32*shade*spot(p.xz,vec2(0.,-2.),vec2(1.92,1.26));
		ao*=1.-.36*shade*spot(p.xz,vec2(5.,1.),vec2(1.76,1.3));
		ao*=1.-.43*shade*spot(p.xz,vec2(-6.46,0.),vec2(1.29,1.94));
		float box=abs(mod(p.x-(p.z+6.5)*.174+2.4,4.8)-2.4);
		float rays=(1.-smoothstep(1.,1.14,box))*smoothstep(.02,.139,box);
		float stream=rays*(1.-smoothstep(-5.,.89,p.z))*smoothstep(-6.65,-5.9,p.z);
		refl=vec3(.32,.24,.137)*stream*foot*(.74+.21*clay);
		ao*=1.-.06*clay;
	}else{
		wear+=.074*(grain(t*.42)-.5);
		if(p.y<.06){
			float edge=min(abs(p.x)-14.87,18.-abs(p.z));
			float gap=abs(p.x+5.);
			float frontage=min(abs(14.89-abs(p.x)),abs(17.93-abs(p.z)));
			if (p.z>17.8)frontage=5.-gap;
			if (p.x< -15.)frontage=min(abs(p.z+6.31),abs(p.z+17.86));
			ao*=1.-.26*(1.-smoothstep(.08,.97,frontage))*(1.-step(17.5,p.z)*step(gap,4.9)*.24);
			ao*=1.-.27*spot(p.xz,vec2(-9.91,7.),vec2(1.91,.711));
			ao*=1.-.25*spot(abs(p.xz),vec2(13.78,12.91),vec2(1.59,1.47));
			if(p.z<10.08 && p.z> -9.46 && abs(p.x)>1.09 && abs(p.x)<5.16){
				ao*=.831+.13*sin((p.z+.37)*4.69);
			}
		}
		ao*=.823;
	}
	vec3 col=tint*(1.+wear)*ao;
	ALBEDO=OUTPUT_IS_SRGB?col:pow(col,vec3(2.2));
	EMISSION=OUTPUT_IS_SRGB?refl:pow(refl,vec3(2.2));
	ROUGHNESS=.88;
}
"""
	grain=ShaderMaterial.new()
	grain.shader=surface
	grain.set_shader_parameter("indoors",interior)

