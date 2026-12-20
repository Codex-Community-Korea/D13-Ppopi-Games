extends Node3D

const MODEL = preload("res://art/karl.glb")
var actor: Node3D
var head: Node3D
var torso: Node3D
var parts: Array[MeshInstance3D] = []
var companion_arm: Array[MeshInstance3D] = []
var paired := false

func set_companion(enabled: bool) -> void:
 paired = enabled
 for obj in companion_arm:
  obj.set_blend_shape_value(obj.find_blend_shape_by_name("Companion"),float(enabled))
  obj.rotation.z = -torso.rotation.z if enabled else 0.0

var skin:ShaderMaterial
var eye_mat:ShaderMaterial
var clock := -1.0

func _ready() -> void:
 actor = MODEL.instantiate()
 add_child(actor)
 head = actor.find_child("Head",true,false)
 torso = actor.find_child("Torso",true,false)
 for obj in actor.find_children("*","MeshInstance3D",true,false):
  if DisplayServer.get_name()=="headless":continue
  var label=String(obj.name).get_slice("_",0)
  var kind={"Face":0,"Eyes":1,"Wave":2,"Brow":5,"Lash":6,"Hand":4}.get(label,3)
  if kind>=5 or label in ["Point","Shirt","Lapel","Gorge","Pick","Bias","Cuff"]:obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  if label in ["Oxford","Sole","Horn","Pick","Buttonhole"]:continue
  for i in obj.mesh.get_surface_count():
   var original=obj.mesh.surface_get_material(i)
   if not original is StandardMaterial3D:continue
   var material=ShaderMaterial.new()
   material.shader=preload("res://art/karl_fibers.gdshader") if kind>=5 else preload("res://art/karl.gdshader")
   material.set_shader_parameter("surface_kind",kind)
   if original.albedo_texture:material.set_shader_parameter("map_tex",original.albedo_texture)
   if kind<5:material.set_shader_parameter("dye",Color("38261d").lightened(.014*i) if kind==2 else original.albedo_color)
   if kind==0:skin=material
   if kind==1:eye_mat=material
   obj.set_surface_override_material(i,material)
 for label in ["Face","Brow","Lash"]:
  parts.append(actor.find_child(label,true,false))
 for obj in torso.get_children():
  if obj is MeshInstance3D and obj.find_blend_shape_by_name("Companion") >= 0:
   companion_arm.append(obj)
 set_reaction(0.0)

func set_reaction(amount: float) -> void:
 var q := clampf(amount,0,1)
 for part in parts:
  part.set_blend_shape_value(part.find_blend_shape_by_name("Laugh"),q)
 if skin:skin.set_shader_parameter("reaction",q)
 if eye_mat:eye_mat.set_shader_parameter("gaze",Vector2(-.49*q,.15*q))
 torso.rotation.z = -.058*q
 if paired:
  for obj in companion_arm: obj.rotation.z = -torso.rotation.z
 head.quaternion = Quaternion(Vector3.UP,.13*q)*Quaternion(Vector3.BACK,-.067*q)*Quaternion(Vector3.RIGHT,.065*q)

func poke() -> void:
 clock = 0.0

func _process(delta: float) -> void:
 if clock < 0: return
 clock += delta
 var frame := clock*24.0
 var q := smoothstep(0,10,frame) - .14*smoothstep(10,15,frame) + .10*smoothstep(15,19,frame) - .96*smoothstep(19,49,frame)
 set_reaction(q)
 if frame>=49: clock=-1





