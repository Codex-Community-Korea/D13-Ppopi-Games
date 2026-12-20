extends "res://journey/region.gd"

# Make only this envelope movable. The neighbours' name tags stay batched.
var packet: Node3D
const SPOT=Vector3(-7.76,.284,-4.74)

func _item(kind: String,pos: Vector3,size: Vector3,rgb: int,surf: String,rot:=Vector3.ZERO) -> void:
	if pos==Vector3(-7.64,.097,-4.89) or pos==Vector3(-7.64,.119,-4.89): return
	if surf=="light" and size.y>.61:rgb=0x24334a
	super._item(kind,pos,size,rgb,surf,rot)

func build(place: String,day: int,flags: Dictionary) -> void:
	super.build(place,day,flags)
	points.ledger=Vector3(1.18,0,.42)
	# A slip across the lines points to the same classroom as the wall plaque.
	var slip=MeshInstance3D.new()
	var sheet=BoxMesh.new()
	sheet.size=Vector3(.458,.003,.078)
	slip.mesh=sheet
	var ink=StandardMaterial3D.new()
	ink.albedo_color=Color("c8b995")
	slip.material_override=ink
	add_child(slip)
	slip.position=Vector3(1.35,.893,.42)
	var row=Label3D.new()
	add_child(row)
	row.text="벌목길     안나 바우어     2B"
	var type=SystemFont.new()
	type.font_names=PackedStringArray(["Malgun Gothic","Noto Sans KR"])
	row.font=type
	row.font_size=48
	row.outline_size=0
	row.pixel_size=.00069
	row.modulate=Color("38291f")
	row.position=Vector3(1.35,.896,.42)
	row.rotation.x=-PI/2
	var tray=BoxMesh.new()
	tray.size=Vector3(.27,.274,.19)
	packet=Node3D.new()
	add_child(packet)
	packet.position=SPOT
	part(tray,"684634",Vector3(0,-.147,0))
	packet=Node3D.new()
	add_child(packet)
	packet.position=SPOT
	packet.visible=not flags.get("ring",false)
	var paper=BoxMesh.new()
	paper.size=Vector3(.167,.009,.11)
	part(paper,"d2ba94",Vector3.ZERO)
	var flap=BoxMesh.new()
	flap.size=Vector3(.166,.003,.045)
	part(flap,"bb9c72",Vector3(0,.006,-.032))
	var band=TorusMesh.new()
	band.inner_radius=.014
	band.outer_radius=.021
	part(band,"ecae41",Vector3(-.043,.013,-.021))

func part(mesh: Mesh,color: String,at: Vector3):
	var piece=MeshInstance3D.new()
	packet.add_child(piece)
	piece.mesh=mesh
	piece.position=at
	var tint=StandardMaterial3D.new()
	tint.albedo_color=Color(color)
	if mesh is TorusMesh:
		tint.metallic=.4
		tint.roughness=.23
	piece.material_override=tint
