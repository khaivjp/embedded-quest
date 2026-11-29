extends SubViewportContainer

signal point_selected(point: String)
var view := SubViewport.new()
var world := Node3D.new()
var camera := Camera3D.new()
var pads := {"GND":Vector3(-2.33,0.20,1.25), "TP1":Vector3(0.02,0.20,1.35), "PA5":Vector3(2.28,0.20,0.98)}
var hitboxes := {}
var led: MeshInstance3D
var blinking := false
var elapsed := 0.0
var lit := false
var mats := {}
var probe_models := {}
var framed_size := Vector2.ZERO

func mat(col: String) -> StandardMaterial3D:
	if mats.has(col): return mats[col]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col)
	m.roughness = 0.75
	mats[col] = m
	return m

func solid(mesh: PrimitiveMesh, p: Vector3, color: String) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	obj.mesh = mesh
	obj.position = p
	obj.material_override = mat(color)
	world.add_child(obj)
	return obj

func box(p:Vector3, dims:Vector3, color:String) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dims
	return solid(mesh,p,color)

func disk(p:Vector3, radius:float, h:float, color:String) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = h
	mesh.radial_segments = 24
	return solid(mesh,p,color)

func legend(value:String, p:Vector3, scale_px:float) -> void:
	var l := Label3D.new()
	l.text = value
	l.position = p
	l.rotation.x = -PI/2
	l.pixel_size = scale_px
	l.font_size = 40
	l.outline_size = 0
	l.modulate = Color("#f0ecce")
	world.add_child(l)

func trace(a:Vector2, b:Vector2) -> void:
	var d := b-a
	var seg := box(Vector3((a.x+b.x)/2,0.126,(a.y+b.y)/2),Vector3(d.length(),0.009,0.024),"73ab84")
	seg.rotation.y = -d.angle()

func _ready() -> void:
	stretch = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	view.add_child(world)
	world.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position = Vector3(1.3,8.2,5.0)
	camera.look_at(Vector3.ZERO)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#102028")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.84
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-54,-24,0)
	light.light_energy = 0.92
	world.add_child(light)
	box(Vector3(0,-0.28,0),Vector3(40,0.1,40),"152731")
	for k in range(-17,18):
		box(Vector3(k*0.6,-0.22,0),Vector3(0.009,0.009,22),"29404b")
		box(Vector3(0,-0.22,k*0.6),Vector3(22,0.009,0.009),"29404b")
	box(Vector3(0,0,0),Vector3(6.5,0.24,4.1),"1c7556")
	for x in [-3.0,3.0]:
		for z in [-1.8,1.8]:
			disk(Vector3(x,0.13,z),0.14,0.03,"c7a871")
			disk(Vector3(x,0.16,z),0.085,0.02,"21313a")
	for k in range(8):
		var x := -0.63+k*0.18
		var z := -1.36+k*0.045
		trace(Vector2(x,-0.4),Vector2(x,z+0.23))
		trace(Vector2(x,z+0.23),Vector2(x+0.23,z))
		trace(Vector2(x+0.23,z),Vector2(2.35,z))
		trace(Vector2(x,0.49),Vector2(x,0.80+k*0.025))
		trace(Vector2(x,0.80+k*0.025),Vector2(x-0.33,1.13+k*0.025))
	box(Vector3(0,0.23,-0.12),Vector3(1.5,0.22,1.38),"242b33")
	for k in range(10):
		var s := -0.56+k*0.124
		for sign_i in [-1,1]:
			box(Vector3(s,0.17,-0.12+sign_i*0.76),Vector3(0.057,0.06,0.17),"b2bebd")
			box(Vector3(sign_i*0.81,0.17,-0.12+s),Vector3(0.16,0.06,0.055),"b2bebd")
	legend("EQ • MCU",Vector3(0,0.35,-0.11),0.0037)
	legend("TECHCORE   /   DEV 01",Vector3(-1.05,0.135,-1.62),0.0055)
	box(Vector3(-2.94,0.32,-0.28),Vector3(0.83,0.45,0.86),"bdc7c6")
	box(Vector3(-3.36,0.33,-0.28),Vector3(0.016,0.26,0.62),"252b32")
	for k in range(7):
		var x := -1.8+k*0.32
		box(Vector3(x,0.21,-1.95),Vector3(0.30,0.16,0.23),"292f36")
		box(Vector3(x,0.4,-1.95),Vector3(0.07,0.35,0.07),"cfb976")
	for k in range(5):
		var z := -0.80+k*0.30
		box(Vector3(-1.65,0.16,z),Vector3(0.41,0.08,0.13),"c7b598")
		box(Vector3(-1.65,0.21,z),Vector3(0.23,0.03,0.14),"4e4741")
	led = disk(Vector3(2.24,0.26,-0.55),0.22,0.22,"553e2b")
	legend("D1   /   STATUS",Vector3(2.14,0.14,-1.02),0.004)
	for point in pads:
		disk(pads[point],0.19,0.09,"ddbd74")
		disk(pads[point]+Vector3(0,0.051,0),0.079,0.015,"594f36")
		var btn := Button.new()
		btn.text = point
		btn.focus_mode = Control.FOCUS_ALL
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.tooltip_text = "Đặt que đo tại "+point
		btn.pressed.connect(func(): point_selected.emit(point))
		add_child(btn)
		hitboxes[point] = btn
	for probe in ["black","red"]:
		var handle := Node3D.new()
		world.add_child(handle)
		handle.rotation.z = 0.62 if probe == "black" else -0.62
		var tip := disk(Vector3.ZERO,0.04,0.30,"d5dbd9")
		tip.reparent(handle,false)
		tip.position.y = 0.17
		var grip := disk(Vector3.ZERO,0.08,0.62,"242833" if probe=="black" else "d95444")
		grip.reparent(handle,false)
		grip.position.y = 0.62
		var flange := disk(Vector3.ZERO,0.13,0.075,"4d5560" if probe=="black" else "ea6254")
		flange.reparent(handle,false)
		flange.position.y = 0.34
		handle.visible = false
		probe_models[probe] = handle
	gui_input.connect(pick_pad)
	resized.connect(reframe)
	call_deferred("reframe")

func reframe() -> void:
	if size.x < 1 or size.y < 1: return
	camera.size = maxf(5.75,8.45*size.y/size.x)
	for point in pads:
		var btn:Button = hitboxes[point]
		var pos := camera.unproject_position(pads[point])
		btn.size = Vector2(60,44)
		btn.position = pos + Vector2(-30,4)

func _process(delta:float) -> void:
	if framed_size != Vector2(view.size):
		reframe()
		framed_size = Vector2(view.size)
	elapsed += delta
	var on := blinking and fmod(elapsed,1.0)<0.5
	if on != lit:
		lit = on
		led.material_override = mat("ffbe4d" if on else "553e2b")

func set_probes(black:String,red:String) -> void:
	for key in probe_models:
		var point := black if key=="black" else red
		var model:Node3D = probe_models[key]
		model.visible = pads.has(point)
		if model.visible: model.position = pads[point]+Vector3(0,0.06,0)

func pick_pad(event:InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for point in pads:
			if camera.unproject_position(pads[point]).distance_to(event.position) <= 18:
				point_selected.emit(point)
				accept_event()
				return
