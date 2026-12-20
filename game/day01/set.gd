extends "res://home/kit.gd"
## Local scenery only. One material per batch, independent of the playable world.

const HAZE = preload("res://day01/haze.gdshader")
const SURFACE = preload("res://day01/surface.gdshader")
var light: DirectionalLight3D
var atmosphere: Environment
var puffs := {}
var glow_batch
var clouds: ShaderMaterial

func horizon(high, middle, rim, hue, target, energy):
	clouds = ShaderMaterial.new()
	clouds.shader = preload("res://day01/horizon.gdshader")
	clouds.set_shader_parameter("high",Color(high))
	clouds.set_shader_parameter("middle",Color(middle))
	clouds.set_shader_parameter("rim",Color(rim))
	clouds.set_shader_parameter("sun_color",Color(hue))
	clouds.set_shader_parameter("toward",target)
	clouds.set_shader_parameter("power",energy)
	atmosphere.sky.sky_material = clouds

func finish():
	grain = ShaderMaterial.new()
	grain.shader = SURFACE
	flush()
	if glow_batch:
		glow_batch.grain = StandardMaterial3D.new()
		glow_batch.grain.vertex_color_use_as_albedo = true
		glow_batch.grain.vertex_color_is_srgb = true
		glow_batch.grain.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow_batch.flush()
		for part in glow_batch.get_children():
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func lit(x,y,z,w,h,d,c):
	if not glow_batch:
		glow_batch = preload("res://home/kit.gd").new()
		add_child(glow_batch)
	glow_batch.stack = stack
	glow_batch.b(x,y,z,w,h,d,c)

func illuminate(zenith, horizon, fog, density, ambient, bounce, key, energy, angles, distance):
	atmosphere = Environment.new()
	var sky := Sky.new()
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color(zenith)
	mat.sky_horizon_color = Color(horizon)
	mat.ground_horizon_color = Color(horizon)
	mat.ground_bottom_color = Color(fog)
	mat.sky_curve = .2
	mat.sun_angle_max = 0
	sky.sky_material = mat
	atmosphere.sky = sky
	atmosphere.background_mode = Environment.BG_SKY
	atmosphere.background_energy_multiplier = 1
	atmosphere.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	atmosphere.ambient_light_color = Color(ambient)
	atmosphere.ambient_light_energy = bounce
	atmosphere.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	atmosphere.tonemap_exposure = 1.08
	atmosphere.fog_enabled = density>0
	atmosphere.fog_light_color = Color(fog)
	atmosphere.fog_density = density
	atmosphere.fog_light_energy = .9
	atmosphere.fog_sky_affect = .06
	light = DirectionalLight3D.new()
	add_child(light)
	light.light_color = Color(key)
	light.light_energy = energy
	light.rotation_degrees = angles
	light.shadow_enabled = distance>0
	light.directional_shadow_max_distance = distance
	light.directional_shadow_blend_splits = false
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	light.shadow_normal_bias = .72
	light.shadow_bias = .04

func light_at(at, hue, power, reach):
	var point := OmniLight3D.new()
	add_child(point)
	point.position = at
	point.light_color = Color(hue)
	point.light_energy = power
	point.omni_range = reach
	return point

func veil(at: Vector3, extent: Vector2, tone_hex: String, alpha: float, kind: int, angle := 0.) -> MeshInstance3D:
	# Camera-facing smoke, diffuse glints and searchlight shafts have no collisions.
	var id := [tone_hex,alpha,kind]
	if not puffs.has(id):
		var sprite := QuadMesh.new()
		var ink := ShaderMaterial.new()
		ink.shader = HAZE
		ink.set_shader_parameter("tint",Color(tone_hex,alpha))
		ink.set_shader_parameter("shape",kind)
		sprite.material = ink
		puffs[id] = sprite
	var mote := MeshInstance3D.new()
	mote.mesh = puffs[id]
	mote.position = at
	mote.scale = Vector3(extent.x,extent.y,1)
	mote.rotation.z = angle
	mote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mote.extra_cull_margin = maxf(extent.x,extent.y)
	add_child(mote)
	return mote

func span(a, end_point, gauge, tint):
	beam(a,end_point,gauge,gauge,tint,"cyl")

func wire(a, end_point, sag, gauge, tint):
	var last: Vector3 = a
	for i in range(1,13):
		var t := i/12.
		var next: Vector3 = a.lerp(end_point,t)+Vector3.DOWN*4*t*(1-t)*sag
		span(last,next,gauge,tint)
		last = next

func pine(x,y,z,h,palette):
	place_at(x,y,z,randf2(-PI,PI))
	cyl(0,h*.33,0,h*.025,h*.66,h*.025,"292735")
	for i in 4:
		var diameter = h*(.39-i*.064)*randf2(.8,1.19)
		shape("cone",0,h*(.36+.155*i),0,diameter,h*(.41-.018*i),diameter,tone(palette,.09))
	end()
