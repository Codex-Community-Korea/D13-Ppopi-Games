extends Node
# Only the 3D buffer is scaled. Canvas text, journal and the HUD stay at display size.
var pending=0.
func _ready():
	if DisplayServer.get_name()=="headless":
		set_process(false)
		return
	var win=get_window()
	win.size_changed.connect(_resize)
	_apply()
	set_process(false)

func _resize():
	pending=.22
	set_process(true)

func _process(dt):
	pending-=dt
	if pending<=0.:
		_apply()
		set_process(false)

func _apply():
	var vp=get_viewport()
	var px=get_window().size
	if px.x<1 or px.y<1:return
	var scale_3d=clampf(sqrt(1024000./(float(px.x)*px.y)),.30,1.)
	if absf(vp.scaling_3d_scale-scale_3d)>.005:vp.scaling_3d_scale=scale_3d
	vp.msaa_3d=Viewport.MSAA_DISABLED
