extends Node3D
## Concentric volumes share a gentle radial falloff. Their distance is clipped
## at the centre ray hit so a sweeping beam doesn't continue through a wall.
var _last_range := 0.0

func _ready() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;
void fragment() {
	float tilt = abs(dot(VIEW, NORMAL));
	float distance_fade = (1.0 - smoothstep(0.14,1.0,UV.y));
	float camera_fade = smoothstep(0.24,1.18,-VERTEX.z);
	float bloom = 0.011 + 0.036 * tilt;
	ALBEDO = vec3(1.0,0.84,0.60) * camera_fade * distance_fade * bloom;
	ALPHA = 1.0;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var shape := SurfaceTool.new()
	shape.begin(Mesh.PRIMITIVE_TRIANGLES)
	shape.set_material(mat)
	for slope in [0.133,0.218,0.308]:
		for seg in 24:
			var a := (TAU/24.0)*seg
			var b := (TAU/24.0)*(seg+1)
			for pair: Vector2 in [Vector2(a,0),Vector2(a,1),Vector2(b,1),Vector2(a,0),Vector2(b,1),Vector2(b,0)]:
				var radial := Vector3(cos(pair.x),sin(pair.x),0)
				shape.set_normal((radial + Vector3.BACK * slope).normalized())
				shape.set_uv(Vector2(0,pair.y))
				shape.add_vertex(radial*(0.018+pair.y*slope) + Vector3.FORWARD*pair.y)
	var shaft := MeshInstance3D.new()
	shaft.mesh = shape.commit()
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shaft)

func clip() -> void:
	var start := global_position
	var dir := -global_basis.z.normalized()
	var query := PhysicsRayQueryParameters3D.create(start,start+dir*6.9,1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var reach := 6.9
	if not hit.is_empty():
		reach = maxf(0.1,start.distance_to(hit.position))
	if absf(reach-_last_range) > 0.02:
		scale = Vector3.ONE*reach
		_last_range = reach
