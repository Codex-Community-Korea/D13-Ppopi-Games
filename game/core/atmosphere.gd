extends Node3D
## November, days 1 and 2. The director owns the story, the score, and both camera transforms.
## Atmosphere controls sunlight, precipitation, foley, and a short, reversible lens shift.

const BANK := "res://core/weather/"
# sky at zenith, horizon, sky power, bounced light and strength, direct light and strength,
# sun elevation / yaw, fog density / energy, exposure, precipitation.
const LIGHT := {
	"bridge": ["485966","cecabe",0.91,"c3d1d3",0.61,"ffe2b9",0.66,-31.0,-131.0,0.010,0.64,1.06,0.0],
	"rain":   ["354755","a5b4b7",0.76,"bdcdd8",0.59,"e4e6dc",0.37,-26.0,-124.0,0.020,0.62,1.09,0.98],
	"dusk":   ["404759","e6b496",0.75,"adb9cf",0.54,"ffc487",0.64,-14.0,-111.0,0.014,0.44,1.08,0.82],
	"return": ["182538","687d96",0.38,"9db7cf",0.51,"d5e4ff",0.38,-34.0,-128.0,0.016,0.27,1.09,0.0],
	"night":  ["162537","7991a9",0.38,"b7bfce",0.40,"a7c8ef",0.28,-29.0,-126.0,0.006,0.18,1.08,0.82],
	"morning":["5f7880","e4d7b9",0.99,"d2c7b7",0.54,"ffdfa4",0.88,-22.0,-117.0,0.004,0.59,1.05,0.0],
	"canopy": ["568094","d4e1d3",0.97,"c7d3d6",0.66,"ffdda2",1.06,-34.0,-71.0,0.009,0.63,1.06,0.0],
	"midday": ["587e97","ebdec2",.99,"d6ded8",0.61,"ffe4b5",.91,-45.0,-35.0,0.007,0.65,1.02,0.0],
	"amber":  ["667d83","f3d0a3",0.94,"cbd2d4",0.58,"ffcf90",.98,-27.0,33.0,0.009,0.57,1.05,0.0],
	"last_light":["665f67","fab278",0.83,"d4bfac",0.49,"ffae69",1.07,-16.0,23.0,0.005,0.47,1.07,0.0],
	"evening":["625a67","efac78",0.73,"cec1b6",0.45,"ffb265",0.73,-12.0,-139.0,0.005,0.35,1.08,0.0],
	"supper": ["263751","948694",0.47,"b5c1d2",0.41,"b4ccff",0.29,-26.0,-132.0,0.004,0.21,1.09,0.0],
	"market": ["0e1b30","52657d",0.43,"a3c0e4",0.53,"abc9f7",0.50,-37.0,-145.0,0.020,0.25,1.11,0.0],
}
# A low, clouded ceiling with light just under the cloud bank. No external texture.
const CEILING := """
shader_type sky;
uniform vec3 zenith : source_color;
uniform vec3 rim : source_color;
uniform vec3 glow : source_color;
uniform vec3 from_sun;
uniform float cover;
float hash(vec2 u) {
	vec3 p = fract(vec3(u.xyx) * vec3(0.1031,0.1030,0.0973));
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float cloud(vec2 p) {
	vec2 u = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash(u),hash(u+vec2(1,0)),f.x),mix(hash(u+vec2(0,1)),hash(u+vec2(1,1)),f.x),f.y);
}
void sky() {
	float h = max(0.0,EYEDIR.y);
	vec2 p = EYEDIR.xz / (0.16 + h) * vec2(2.0,3.4) + vec2(31,8);
	float body = 0.56*cloud(p) + 0.26*cloud(2.15*p) + 0.13*cloud(4.8*p) + 0.05*cloud(10.6*p);
	float patch = smoothstep(0.2,0.85,body)*smoothstep(0.02,0.36,h);
	vec3 sky_color = mix(rim,zenith,smoothstep(0.0,0.81,pow(h,0.67)));
	sky_color *= 1.0 + (0.15-patch*0.43)*cover;
	float spot = max(0.0,dot(EYEDIR,from_sun));
	sky_color += glow*(0.21*pow(spot,9.0)+0.26*pow(spot,108.0))*(1.0-0.8*patch);
	COLOR = sky_color;
}
"""
# One mesh. The drops wrap in world space instead of sliding sideways when the player moves.
const STREAKS := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform vec3 follow;
uniform float rain_time;
uniform float wet;
uniform vec4 shelter;
uniform vec3 tint : source_color;
void vertex() {
	vec3 p = VERTEX;
	float velocity = 7.5 + 4.0*COLOR.g;
	bool eaves = COLOR.a < 0.5;
	float height = mod(p.y - rain_time * velocity - follow.y,10.0) + follow.y - 2.75;
	p.xz += vec2(-0.124,0.047)*height;
	p.xz = mod(p.xz - follow.xz + vec2(11.0),vec2(22.0)) - vec2(11.0) + follow.xz;
	p.y = height;
	if(eaves){
		p = vec3(VERTEX.x,mod(VERTEX.y - rain_time*velocity*0.63,3.4),VERTEX.z);
		p.xz += vec2(-0.04,0.03)*p.y;
	}
	float d = length(p - CAMERA_POSITION_WORLD);
	float visible = smoothstep(0.52,1.8,d)*(1.0-smoothstep(7.5,10.9,d));
	if(eaves){visible = shelter.x<0.0 ? 1.37 : 0.0;}
	float inside = step(shelter.x,p.x)*step(p.x,shelter.z)*step(shelter.y,p.z)*step(p.z,shelter.w);
	visible *= (1.0-inside)*smoothstep(COLOR.r-0.12,COLOR.r+0.09,wet);
	COLOR.a = visible*(0.12+0.19*COLOR.b);
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	float length_y = (0.11+0.19*COLOR.g)*(UV.y-0.5);
	VERTEX = p + right * ((UV.x-0.5)*(0.004+0.0012*d)) + vec3(-0.124,1.0,0.047)*length_y;
}
void fragment() {
	ALBEDO=tint;
	ALPHA=COLOR.a * (1.0 - abs(UV.y*2.0-1.0)*0.84);
}
"""

var host
var _sun: DirectionalLight3D
var _env: Environment
var _sky: Sky
var _cloud: ShaderMaterial
var _shower: MeshInstance3D
var _rain: ShaderMaterial
var _wet := 0.0
var _time := 0.0
var _key := ""
var _place := ""
var _day := 0
var _next := 0.0
var _rng := RandomNumberGenerator.new()
var _shift := 0.0
var _camera: Camera3D
var _rest := Vector2.ZERO
var _beds := {}
var _weather_tween: Tween
var _last: Array = []

func bind(g):
	host = g
	_env = g.env
	_sun = g.sun
	_rng.seed = 441117
	_cloud = ShaderMaterial.new()
	_cloud.shader = Shader.new()
	_cloud.shader.code = CEILING
	_sky = Sky.new()
	_sky.radiance_size = Sky.RADIANCE_SIZE_64
	_sky.sky_material = _cloud
	_build_shower()

func _build_shower():
	_shower = MeshInstance3D.new()
	_shower.name = "November rain"
	_shower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv := [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]
	for i in 3920:
		var p := Vector3(_rng.randf_range(-11,11),_rng.randf_range(0,10),_rng.randf_range(-11,11))
		var seed_color := Color(_rng.randf(),_rng.randf(),_rng.randf())
		# Water falling off the two eaves is denser, slower and just outside the windows.
		if i >= 3550:
			seed_color.a = 0.0
			if i % 2 == 0:
				p = Vector3(_rng.randf_range(-5.51,-5.09),p.y,_rng.randf_range(-2.7,0.7))
			else:
				p = Vector3(_rng.randf_range(0.4,3.85),p.y,_rng.randf_range(-4.85,-4.37))
		for j in [0,1,2,2,3,0]:
			st.set_uv(uv[j])
			st.set_color(seed_color)
			st.add_vertex(p)
	_shower.mesh = st.commit()
	_shower.custom_aabb = AABB(Vector3(-220,-35,-220),Vector3(440,90,440))
	_rain = ShaderMaterial.new()
	_rain.shader = Shader.new()
	_rain.shader.code = STREAKS
	_shower.material_override = _rain
	_shower.visible = false
	add_child(_shower)

func change(place: String, day: int, phase: String):
	var key := "market" if place == "market" else phase
	var valid := (place=="trail" and day==1 and key in ["bridge","rain","dusk","return"]) \
		or (place=="spring" and day==2 and key in ["canopy","midday","amber"]) \
		or (place=="cabin" and ((day==1 and key=="night") or (day==2 and key in ["morning","last_light","evening","supper"]))) \
		or (place=="market" and day==2)
	if not valid:
		_clear()
		return
	var gradual := _place == place and _day == day and _key != key and not _last.is_empty()
	var same := _place == place and _day == day and _key == key
	if same and _weather_tween and _weather_tween.is_valid() and _env.sky == _sky:return
	if _place != place: _reset_shift()
	_place = place
	_key = key
	_day = day
	_env.sky = _sky
	_env.background_mode = Environment.BG_SKY
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.fog_enabled = true
	_env.fog_sky_affect = 0.14
	_sun.shadow_enabled = true
	_sun.shadow_bias = 0.055
	_sun.shadow_normal_bias = 1.05
	_sun.directional_shadow_max_distance = 16.0 if place == "cabin" else 27.0
	_sun.directional_shadow_blend_splits = false
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_rain.set_shader_parameter("shelter",Vector4(-5.04,-4.15,5.04,4.95) if place=="cabin" else Vector4(1,1,-1,-1))
	_rain.set_shader_parameter("tint",Color("a8bdd2") if place=="cabin" else Color("d2e2eb"))
	var data: Array = LIGHT[key].duplicate()
	for i in [0,1,3,5]: data[i] = Color(data[i])
	if _weather_tween and _weather_tween.is_valid(): _weather_tween.kill()
	if gradual:
		var prior := _last.duplicate()
		_weather_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_weather_tween.tween_method(_blend.bind(prior,data),0.0,1.0,3.6 if place=="trail" else 2.6)
	else:
		_blend(1.0,data,data)
	if same:return
	_next = {"bridge":17.0,"night":10.0,"market":19.0}.get(key,-1.0)
	_mix(key)

func _blend(f:float, a:Array, b:Array):
	var state := []
	for i in a.size(): state.append(lerp(a[i],b[i],f))
	_last = state
	_sun.rotation_degrees = Vector3(state[7],state[8],0)
	_sun.light_color = state[5]
	_sun.light_energy = state[6]
	_cloud.set_shader_parameter("zenith",state[0])
	_cloud.set_shader_parameter("rim",state[1])
	_cloud.set_shader_parameter("glow",state[5]*float(state[6]))
	_cloud.set_shader_parameter("from_sun",_sun.transform.basis.z)
	_cloud.set_shader_parameter("cover",0.53+float(state[12])*.46)
	_env.background_energy_multiplier = state[2]
	_env.ambient_light_color = state[3]
	_env.ambient_light_energy = state[4]
	_env.fog_density = state[9]
	_env.fog_light_color = state[1]
	_env.fog_light_energy = state[10]
	_env.tonemap_exposure = state[11]
	_wet = state[12]
	_shower.visible = _wet > 0.025
	_rain.set_shader_parameter("wet",_wet)

func _stream(id:String, loop:bool):
	var stream: AudioStreamOggVorbis = load(BANK+id+".ogg")
	if stream == null:return null
	stream.loop = loop
	return stream

func _ramp(src, db:float, seconds:float, remove:bool=false):
	var old = src.get_meta(&"fade",null) if src.has_meta(&"fade") else null
	if old and old.is_valid(): old.kill()
	var tween: Tween = src.create_tween().set_trans(Tween.TRANS_SINE)
	src.set_meta(&"fade",tween)
	tween.tween_property(src,"volume_db",db,seconds)
	if remove:tween.tween_callback(src.queue_free)

func _mix(key:String):
	var want: Dictionary = {
		"bridge":{"ridge":-7.0},
		"return":{"ridge":-12.0},
		"rain":{"ridge":-12.0,"wet":-1.5},
		"dusk":{"ridge":-12.0,"wet":-3.0},
		"night":{"rafters":-5.0,"stove":-2.0},
		"morning":{"ridge":-16.0,"stove":-4.0},
		"canopy":{"ridge":-6.0},
		"midday":{"ridge":-9.0},
		"amber":{"ridge":-7.5},
		"last_light":{"ridge":-13.0,"stove":-4.0},
		"evening":{"ridge":-17.0,"stove":-1.0},
		"supper":{"town":-14.0,"stove":0.0},
		"market":{"town":-1.5,"truck":-7.5}
	}[key]
	for id in _beds.keys():
		if id not in want:
			_ramp(_beds[id],-65.0,1.45,true)
			_beds.erase(id)
	for id in want:
		if not _beds.has(id):
			var src
			if id == "truck":
				src = AudioStreamPlayer3D.new()
				src.position = Vector3(-6.8,1.12,5.64)
				src.unit_size = 4.5
				src.max_distance = 27.0
				src.max_db = -6.5
				src.attenuation_filter_cutoff_hz = 3900.0
			else:
				src = AudioStreamPlayer.new()
			src.stream = _stream(id,true)
			src.name = "Weather_" + id
			src.volume_db = -48.0
			add_child(src,true)
			src.play()
			_beds[id] = src
		_ramp(_beds[id],float(want[id]),1.55)

func _play(id:String, db:float, pitch:float=1.0):
	var src := AudioStreamPlayer.new()
	src.stream = _stream(id,false)
	src.volume_db = db
	src.pitch_scale = pitch
	src.finished.connect(src.queue_free)
	add_child(src)
	src.play()

func boost(id:String):
	match id:
		"blast":
			# The main score plays the impact. Keep the camera's original shoulder offsets.
			_reset_shift()
			if is_instance_valid(host) and is_instance_valid(host.player) and is_instance_valid(host.player.camera):
				_camera = host.player.camera
				_rest = Vector2(_camera.h_offset,_camera.v_offset)
				_shift = 0.86
		"knock": _play("panel",-11.0)
		"plane": _play("plane",-4.2)
		"bread": _play("bread",-3.0)
		"creak": _play("creak",-6.0,_rng.randf_range(0.93,1.03))
		"boots": _play("boots",-4.5)
		"siren": _play("siren",-9.0)
		"thunder": _play("thunder",-7.5)
		"guns": _play("guns",-9.0)

func _reset_shift():
	if is_instance_valid(_camera):
		_camera.h_offset = _rest.x
		_camera.v_offset = _rest.y
	_camera = null
	_shift = 0.0

func _process(dt:float):
	if _key.is_empty():return
	if _shift>0.0:
		_shift -= dt
		if _shift <= 0.0 or not is_instance_valid(_camera):
			_reset_shift()
		else:
			var t := 0.86 - _shift
			var a := 0.058 * pow(_shift/0.86,2.3)
			_camera.h_offset = _rest.x + a*(sin(72*t)+0.26*sin(127*t))
			_camera.v_offset = _rest.y + a*(0.83*cos(56*t)+0.28*sin(99*t))
	if _shower.visible and is_instance_valid(host.player):
		_time += dt
		_rain.set_shader_parameter("rain_time",_time)
		_rain.set_shader_parameter("follow",host.player.global_position)
	if _next > 0.0:
		_next -= dt
		if _next <= 0.0:
			if _key in ["rain","night"]:
				_play("thunder",-14.5 if _key=="night" else -7.0,_rng.randf_range(0.83,1.05))
			else:
				_play("guns",-12.0 if _key=="market" else -10.0,_rng.randf_range(0.88,1.03))
			_next = _rng.randf_range(31.0,51.0)

func _clear():
	_reset_shift()
	if _weather_tween and _weather_tween.is_valid(): _weather_tween.kill()
	_key = ""
	_place = ""
	_last = []
	_next = -1.0
	if is_instance_valid(_shower):_shower.visible = false
	_beds.clear()
	for src in get_children():
		if src is AudioStreamPlayer or src is AudioStreamPlayer3D:
			src.stop()
			src.stream = null
			src.queue_free()

func _exit_tree():
	_clear()
