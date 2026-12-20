extends "day09.gd"

var points: Dictionary = {}
var yaw: float = 0.
var returning = false
var crowd
var risen = false
var flags_live:Dictionary
var paper_rain
var flutter_time=0.

func build(place:String, _day:int, flags:Dictionary):
	flags_live=flags
	set_process(false)
	returning = bool(flags.get("returning",false))
	match place:
		"shore":
			points={"spawn":V(0,0,5)}
			var beach=preload("shore.gd").new()
			add_child(beach)
			beach.create()
		"square":
			points={
				"spawn":V(-5,0,35), "street":V(-6,0,16), "chair":V(-9,0,7),
				"stage":V(0,0,-12), "house":V(-33,0,-17),
				"mailbox":V(-34.49,0,-16.86), "return_spawn":V(-33,0,-14),
				"studio":V(-13,0,-2), "reunion":V(-9.44,0,1.82), "family":V(-7,0,1),
				"alley":V(-20,0,-10.7), "corner":V(-9.6,0,-10.7),
				"studio_lane":V(-10.36,0,-6.92), "aisle":V(-6.32,0,-9.8),
				"bend9":V(-27.55,0,-11.6), "seat_side":V(-8.,0,7.9), "seat_front":V(-8.,0,6.13),
				"lane":V(-14.,0,-10.7)
			}
			_build_square()
		"flat":
			points={
				"near_rug":V(-.52,0,.28), "west_rug":V(-2.08,0,.09), "east_rug":V(1.99,0,.09),
				"spawn":V(0,0,3.46), "desk":V(-5,0,-4), "photo":V(5,0,-4), "letter":V(-.58,0,-1.12),
				"exit":V(0,0,6), "bed":V(-6,0,0), "sewing":V(5,0,1),
				"table":V(0,0,-2)
			}
			_build_flat()
	flush()

func rise():
	if risen: return
	risen=true
	if crowd:
		crowd.rise()
		paper_rain.visible=true
		set_process(true)

func _build_flat():
	room=preload("flat.gd").new()
	add_child(room)
	room.create()

func _build_square():
	crowd=preload("crowd.gd").new()
	add_child(crowd)
	var plaza=preload("plaza.gd").new()
	add_child(plaza)
	plaza.create(crowd,returning)
	door_outside=plaza.entry_leaf
	mail_origin=plaza.post_origin
	mail_lid=plaza.post_lid
	crowd.assemble()
	_paper()


func _process(dt):
	update_home(dt)
	if risen:
		flutter_time+=dt
		paper_rain.material_override.set_shader_parameter("age",flutter_time)
		if flutter_time>12.:
			paper_rain.visible=false
			# Keep updating Emil until the frame is entirely black.

func _paper():
	# Paper streamers drift down near the platform, clear of the foreground silhouette.
	var sh=Shader.new()
	sh.code="""
shader_type spatial;
render_mode cull_disabled,unshaded;
uniform float age=0.;
void vertex(){
	float t=max(age-INSTANCE_CUSTOM.x,0.);
	float phase=INSTANCE_CUSTOM.z*11.;
	float spin=t*(2.+INSTANCE_CUSTOM.y*3.)+phase;
	vec3 p=VERTEX;
	p.xy=mat2(vec2(cos(spin),sin(spin)),vec2(-sin(spin),cos(spin)))*p.xy;
	p.x+=sin(phase+1.63*t)*.64-.526*t;
	p.z+=t*.791;
	p.y+=sin(spin)*.18;
	p.y-=t*(1.23+.71*INSTANCE_CUSTOM.w);
	VERTEX=p;
}
void fragment(){
	vec3 c=COLOR.rgb;
	ALBEDO=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));
}
"""
	var material=ShaderMaterial.new()
	material.shader=sh
	paper_rain=MultiMeshInstance3D.new()
	paper_rain.material_override=material
	var mult=MultiMesh.new()
	mult.transform_format=MultiMesh.TRANSFORM_3D
	mult.use_colors=true
	mult.use_custom_data=true
	mult.mesh=QuadMesh.new()
	mult.mesh.size=Vector2(.057,.149)
	mult.instance_count=245
	for i in mult.instance_count:
		var pos=V(randf2(-7.23,12.46),randf2(7.87,13.89),randf2(-14.18,3.16))
		mult.set_instance_transform(i,Transform3D(Basis(),pos))
		mult.set_instance_color(i,Color(pick(["e2c588","cfa06b","d6ccb1","a73b27","953625"])))
		mult.set_instance_custom_data(i,Color(randf2(0.,2.67),rng.randf(),rng.randf(),rng.randf()))
	paper_rain.multimesh=mult
	paper_rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paper_rain.extra_cull_margin=18.
	paper_rain.visible=false
	add_child(paper_rain)
