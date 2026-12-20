extends RefCounted

# Look for the same hand twice. The patrol and the curfew stay paused.
static func play(g):
	var alone = g.r.day == 5
	var camera = g.cut_cam
	var center = g.pts.door
	var bell = center + Vector3(.88, 1.38, .25)
	var elapsed = 0.0
	var reached = -1.0
	var eye = center + Vector3(.23, 1.47, 1.14)
	var previous = g.hero.rotation.y
	var start = g.hero.global_position
	g.forced_view = true
	g.ui.toast("")
	camera.position = eye
	camera.fov = 36
	camera.look_at(bell)
	camera.make_current()
	# A shoulder can obstruct a close shot when E is pressed from the jamb.
	g.hero.visible = false
	while elapsed < (3.35 if alone else 4.1):
		await g.get_tree().physics_frame
		var dt = g.get_physics_process_delta_time()
		elapsed += dt
		if not alone:
			if elapsed > .52:
				g.field.tick_door(dt)
			if g.field.holding_door and reached < 0.0:
				reached = elapsed
			if reached > 0.0 and elapsed > reached + 1.32:
				break
			var k = smoothstep(.45, 1.65, elapsed)
			camera.position = eye.lerp(center + Vector3(.52,1.46,.19),k)
			camera.fov = 36.0 - 7.0*k
			camera.look_at(bell.lerp(center + Vector3(-.52,1.39,-2.03),k))
		elif elapsed > .85:
			# The second visit looks back along the path from the market.
			g.hero.visible = true
			var k = smoothstep(1.0,2.05,elapsed)
			var turn = smoothstep(1.24,2.48,elapsed)
			var side = 1.0 if start.x < .1 else -1.0
			var height = 1.14 if g.player.crouched else 1.48
			g.hero.rotation.y = lerp_angle(previous,0.0,smoothstep(.85,1.25,elapsed)) - side*turn*1.40
			g.hero.head.rotation.y = -side*(k-turn*.65)
			camera.position = start + Vector3(side*(1.29 + .12*turn),height+.08,.42+.77*turn)
			camera.fov = 39.0
			camera.look_at(start + Vector3(-side*.37*turn,height-.09,turn*.32))
	g.hero.rotation.y = previous
	g.forced_view = false
	g.hero.visible = true
	g.player.camera.make_current()
	g.input_block = .17
