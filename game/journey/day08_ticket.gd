extends "res://story/remembrance.gd"

func _ticket() -> void:
	super._ticket()
	draw_set_transform_matrix(base)
	draw_circle(Vector2(249,48),11.5,Color("#ebd4a9"))
	draw_circle(Vector2(249,47),10.3,Color("#241f1a"))
	draw_arc(Vector2(249,47),10.6,PI,TAU,20,Color("#815237"),1.8,true)
