extends "res://scripts/diorama.gd"

signal point_selected(point: String)
signal dial_turned
var pads := {"GND":Vector3(-2.33,0.20,1.25), "TP1":Vector3(0.02,0.20,1.35), "PA5":Vector3(2.28,0.20,0.98)}
var hitboxes := {}
var led: MeshInstance3D
var blinking := false
var elapsed := 0.0
var lit := false
var probe_models := {}
var last_points := ["?","?"]
var leads := Node3D.new()
var framed_size := Vector2.ZERO
var lcd := Label3D.new()
var needle:MeshInstance3D
var view_angle := 0.12
var drag_start := Vector2.ZERO
var previous_pointer := Vector2.ZERO
var dragging := false
var zoom := 1.0

func trace(a:Vector2, b:Vector2) -> void:
	var d := b-a
	var seg := box(Vector3((a.x+b.x)/2,0.126,(a.y+b.y)/2),Vector3(d.length(),0.009,0.024),"73ab84")
	seg.rotation.y = -d.angle()

func _ready() -> void:
	stretch = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	view.own_world_3d = true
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
	env.ambient_light_energy = 0.56
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-54,-24,0)
	light.light_energy = 0.60
	light.light_color = Color("#ffe2b0")
	light.shadow_enabled = true
	world.add_child(light)
	# A cutting mat on a timber worktop.
	box(Vector3(0,-0.54,0),Vector3(44,0.48,28),"94623c")
	for k in range(-12,13):
		box(Vector3(0,-0.293,k*1.15),Vector3(45,0.009,0.018),"634125")
	box(Vector3(0,-0.22,0),Vector3(9.6,0.15,6.3),"295b50")
	for k in range(-11,12):
		box(Vector3(k*0.40,-0.139,0),Vector3(0.012,0.009,5.9),"578273")
	for k in range(-7,8):
		box(Vector3(0,-0.139,k*0.40),Vector3(9.3,0.009,0.012),"578273")
	make_meter()
	world.add_child(leads)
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
	var target := Vector3(1.65,0.0,0)
	camera.position = target + Vector3(sin(view_angle)*6.5,10.4,cos(view_angle)*6.5)
	camera.look_at(target)
	camera.size = maxf(5.7,11.55*size.y/size.x)*zoom
	for point in pads:
		var btn:Button = hitboxes[point]
		var pos := camera.unproject_position(pads[point])
		btn.custom_minimum_size = Vector2(60,44)
		btn.size = btn.custom_minimum_size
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
	if last_points == [black,red]: return
	last_points = [black,red]
	for segment in leads.get_children():
		leads.remove_child(segment)
		segment.queue_free()
	for key in probe_models:
		var point := black if key=="black" else red
		var model:Node3D = probe_models[key]
		model.visible = pads.has(point)
		if model.visible:
			model.position = pads[point]+Vector3(0,0.06,0)
			var i := 0 if key=="black" else 1
			var cable_start := model.to_global(Vector3(0,0.94,0))
			var x := 4.82+i*0.96-1.4
			var end := Vector3(x,-0.1,3.15+i*0.25)
			var control_a := cable_start+Vector3(-1.1 if i==0 else 0.65,0.55,0.7)
			var control_b := end+Vector3(-1.2,0.05,0.8)
			var previous := cable_start
			for step in range(1,10):
				var pos := cable_start.bezier_interpolate(control_a,control_b,end,step/9.0)
				var segment := rod(previous,pos,0.043,"303035" if i==0 else "b6453a")
				segment.reparent(leads,true)
				previous = pos

func make_meter() -> void:
	box(Vector3(5.28,0.05,0),Vector3(2.65,0.55,4.5),"d48122")
	box(Vector3(5.28,0.35,0),Vector3(2.32,0.12,4.23),"303537")
	box(Vector3(5.28,0.43,-1.22),Vector3(1.98,0.08,0.94),"c3d3a7")
	world.add_child(lcd)
	lcd.position = Vector3(5.28,0.48,-1.22)
	lcd.rotation.x = -PI/2
	lcd.modulate = Color("#182825")
	lcd.font_size = 64
	lcd.pixel_size = 0.008
	lcd.outline_size = 0
	disk(Vector3(5.28,0.48,0.32),0.60,0.2,"151c20")
	needle = box(Vector3(5.28,0.64,0.32),Vector3(0.12,0.10,0.92),"edab45")
	legend("V DC",Vector3(5.28,0.43,-0.44),0.005)
	for i in 2:
		var x := 4.82+i*0.96
		var col := "27292c" if i==0 else "b83e39"
		disk(Vector3(x,0.49,1.44),0.18,0.19,col)
		legend("COM" if i==0 else "V Ω",Vector3(x,0.42,1.83),0.004)
		rod(Vector3(x,0.58,1.44),Vector3(x+0.18,0.0,2.55+i*0.26),0.055,col)
		rod(Vector3(x+0.18,0.0,2.55+i*0.26),Vector3(x-1.4,-0.1,3.15+i*0.25),0.05,col)

func update_meter(readout:String,mode:String) -> void:
	lcd.text = readout
	needle.rotation.y = {"OFF":-0.75,"V DC":0.0,"V AC":0.75}.get(mode,0.0)

func rotate_board(by:float) -> void:
	view_angle = clampf(view_angle+by,-0.42,0.58)
	reframe()

func pick_pad(event:InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			zoom = clampf(zoom + (-0.075 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 0.075),0.85,1.2)
			reframe()
		if event.button_index != MOUSE_BUTTON_LEFT: return
		dragging = event.pressed
		if event.pressed:
			drag_start = event.position
			previous_pointer = event.position
		elif drag_start.distance_to(event.position)<8:
			var dial := camera.unproject_position(Vector3(5.28,0.64,0.32))
			var rim := camera.unproject_position(Vector3(5.88,0.64,0.32))
			if dial.distance_to(event.position)<=maxf(20,dial.distance_to(rim)):
				dial_turned.emit()
				return
			for point in pads:
				if camera.unproject_position(pads[point]).distance_to(event.position)<=20:
					point_selected.emit(point)
					return
	if event is InputEventMouseMotion and dragging:
		rotate_board((event.position.x-previous_pointer.x)*0.004)
		previous_pointer = event.position
