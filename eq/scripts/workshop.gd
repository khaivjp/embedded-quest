extends "res://scripts/diorama.gd"

signal at_bench
var player := Node3D.new()
var body := Node3D.new()
var legs:Array[Node3D] = []
var walking := false
var gait := 0.0
var target := Vector3(0.2,0,1.56)
var lamp_marker := Node3D.new()

func _ready() -> void:
	stretch = true
	view.own_world_3d = true
	add_child(view)
	view.add_child(world)
	world.add_child(camera)
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 49
	camera.position = Vector3(-3.25,3.27,5.50)
	camera.look_at(Vector3(0,1.68,-0.72))
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#141d29")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#d8dfeb")
	env.ambient_light_energy = 0.44
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-54,-26,0)
	moon.light_color = Color("#ffd7ad")
	moon.light_energy = 0.56
	moon.shadow_enabled = true
	world.add_child(moon)
	make_room()
	make_bench()
	make_player()
	set_dressing()
	resized.connect(frame)
	call_deferred("frame")
	gui_input.connect(tap_room)

func frame() -> void:
	if size.x < 1: return
	camera.fov = 65 if size.y>size.x else 49
	update_camera(1.0)

func update_camera(weight:float) -> void:
	var portrait := size.y > size.x
	var center := Vector3(-0.3,1.60,-0.55)
	if portrait: center = Vector3(-0.55,1.55,-0.23)
	var offset := Vector3(-1.02,3.25,4.35) if portrait else Vector3(-1.25,2.95,3.92)
	var eye := Vector3(player.position.x*0.65,0,player.position.z*0.68)+offset
	camera.position = camera.position.lerp(eye,weight)
	camera.look_at(center)


func wall_text(value:String,p:Vector3,px:float) -> void:
	var t := Label3D.new()
	t.text = value
	t.position = p
	t.font_size = 48
	t.pixel_size = px
	t.outline_size = 0
	t.modulate = Color("#f6d6a6")
	world.add_child(t)

func make_room() -> void:
	box(Vector3(0,-0.21,0),Vector3(11.2,0.42,7.6),"4c3932")
	for i in 14:
		box(Vector3(0,-0.025,-3.55+i*0.54),Vector3(11.12,0.058,0.528),["9f7655","9a7152","aa815c"][i%3])
	box(Vector3(0,2.52,-3.7),Vector3(11.2,5.04,0.2),"34444c")
	box(Vector3(-5.48,1.5,0),Vector3(0.18,3.0,7.4),"344049")
	box(Vector3(0,0.18,-3.53),Vector3(11,0.34,0.09),"273239")
	# Night window, lit buildings and a wood sash.
	box(Vector3(-2.75,3.01,-3.51),Vector3(4.03,2.54,0.13),"875f45")
	box(Vector3(-2.75,3.02,-3.4),Vector3(3.77,2.29,0.10),"183254")
	for i in 10:
		var h := 0.35+fmod(i*0.51,1.03)
		var x := -4.42+i*0.37
		box(Vector3(x,1.91+h/2,-3.328),Vector3(0.34,h,0.04),"233f58")
		for j in int(h/0.22):
			if (j+i)%3!=0: box(Vector3(x,2.0+j*0.21,-3.297),Vector3(0.12,0.07,0.01),"d7ac68")
	for x in [-3.37,-2.09]: box(Vector3(x,3.04,-3.23),Vector3(0.08,2.3,0.09),"986b48")
	box(Vector3(-2.75,2.94,-3.23),Vector3(3.84,0.08,0.10),"986b48")
	box(Vector3(-2.75,1.8,-3.27),Vector3(4.2,0.12,0.43),"b08454")
	box(Vector3(1.14,3.05,-3.48),Vector3(2.7,1.68,0.11),"8a6746")
	for i in 8:
		for j in 4:
			box(Vector3(-0.05+0.33*i,2.54+0.3*j,-3.4),Vector3(0.036,0.037,0.02),"534535")
	for i in 4:
		var x := 0.16+i*0.62
		rod(Vector3(x,2.68,-3.27),Vector3(x+0.06,3.23,-3.27),0.045,"bac1b8")
		rod(Vector3(x+0.04,3.04,-3.27),Vector3(x+0.07,3.30,-3.27),0.08,["be673c","476b71"][i%2])
	box(Vector3(3.95,3.68,-3.45),Vector3(2.05,0.83,0.12),"263139")
	wall_text("TECHCORE",Vector3(3.95,3.72,-3.36),0.006)
	for x in [-4.05,4.04]:
		box(Vector3(x,0.64,-1.84),Vector3(1.48,1.28,1.18),"415355")
		for i in 3:
			box(Vector3(x,0.25+0.39*i,-1.23),Vector3(1.35,0.30,0.06),"547072")
			box(Vector3(x,0.29+0.39*i,-1.18),Vector3(0.4,0.045,0.06),"c7aa7d")
	# Stool alongside the bench.
	disk(Vector3(2.82,0.89,1.55),0.44,0.17,"af633b")
	for i in 3:
		var d := Vector3(cos(i*TAU/3),0,sin(i*TAU/3))
		rod(Vector3(2.82,0.08,1.55)+d*0.39,Vector3(2.82,0.83,1.55)+d*0.22,0.05,"42484a")

func make_bench() -> void:
	box(Vector3(0,1.48,-0.89),Vector3(6.55,0.22,2.63),"aa7448")
	for x in [-2.93,2.93]:
		for z in [-1.95,0.14]:
			box(Vector3(x,0.68,z),Vector3(0.14,1.4,0.14),"39484a")
	box(Vector3(0,1.61,-0.56),Vector3(3.42,0.03,1.55),"3e7968")
	box(Vector3(0.12,1.65,-0.43),Vector3(1.26,0.07,0.8),"287858")
	box(Vector3(0.12,1.72,-0.42),Vector3(0.32,0.09,0.28),"21282b")
	for i in 7: box(Vector3(-0.35+i*0.14,1.74,-0.73),Vector3(0.065,0.14,0.07),"d4b57c")
	box(Vector3(1.35,1.70,-0.52),Vector3(0.63,0.19,0.89),"dd912f")
	box(Vector3(1.35,1.81,-0.72),Vector3(0.43,0.02,0.22),"a8c3a5")
	disk(Vector3(1.35,1.82,-0.36),0.14,0.05,"283238")
	# Oscilloscope with a square-wave trace.
	box(Vector3(-2.30,2.02,-1.27),Vector3(1.58,0.87,0.74),"b6b5a1")
	box(Vector3(-2.49,2.07,-0.88),Vector3(0.88,0.55,0.04),"284a4b")
	for i in 3:
		var a := Vector3(-2.87+i*0.25,2.01,-0.844)
		rod(a,a+Vector3(0.09,0,0),0.014,"9eddb3")
		rod(a+Vector3(0.09,0,0),a+Vector3(0.09,0.14,0),0.014,"9eddb3")
		rod(a+Vector3(0.09,0.14,0),a+Vector3(0.25,0.14,0),0.014,"9eddb3")
	for dy in [-0.15,0.14]: ball(Vector3(-1.75,2.08+dy,-0.87),Vector3(0.14,0.14,0.07),"535c59")
	disk(Vector3(2.27,1.67,-1.61),0.43,0.12,"44463d")
	rod(Vector3(2.27,1.7,-1.61),Vector3(2.55,2.63,-1.66),0.057,"49493f")
	rod(Vector3(2.55,2.63,-1.66),Vector3(1.86,3.05,-1.60),0.057,"49493f")
	var shade := CylinderMesh.new()
	shade.top_radius = 0.15
	shade.bottom_radius = 0.46
	shade.height = 0.40
	solid(shade,Vector3(1.82,2.97,-1.59),"d49b4e")
	disk(Vector3(1.82,2.75,-1.59),0.40,0.025,"ffe5a0")
	var light := OmniLight3D.new()
	light.position = Vector3(1.7,2.62,-1.45)
	light.light_color = Color("#ffc570")
	light.light_energy = 1.55
	light.omni_range = 4.9
	world.add_child(light)
	world.add_child(lamp_marker)
	var marker := box(Vector3(0.15,2.26,-0.36),Vector3(0.19,0.19,0.19),"ffbc48")
	marker.rotation_degrees = Vector3(45,35,35)
	marker.reparent(lamp_marker)

func make_player() -> void:
	world.add_child(player)
	player.add_child(body)
	player.position = Vector3(-2.35,0,2.38)
	var top := ball(Vector3(0,1.29,0),Vector3(0.79,0.86,0.49),"bf6538")
	top.reparent(body,false)
	for side in [-1,1]:
		var leg := Node3D.new()
		body.add_child(leg)
		leg.position = Vector3(side*0.18,0.88,0)
		legs.append(leg)
		var jeans := box(Vector3(0,-0.38,0),Vector3(0.26,0.79,0.32),"334450")
		jeans.reparent(leg,false)
		var shoe := box(Vector3(0,-0.77,-0.07),Vector3(0.28,0.19,0.47),"3c352f")
		shoe.reparent(leg,false)
		var sleeve := rod(Vector3(side*0.32,1.53,0),Vector3(side*0.45,1.03,-0.08),0.14,"c16a40")
		sleeve.reparent(body,false)
		var hand := ball(Vector3(side*0.44,0.98,-0.09),Vector3(0.21,0.24,0.20),"ca916d")
		hand.reparent(body,false)
	var head := ball(Vector3(0,1.88,-0.01),Vector3(0.56,0.67,0.51),"d19e78")
	head.reparent(body,false)
	var hair := ball(Vector3(0,2.04,0.03),Vector3(0.59,0.47,0.54),"31292a")
	hair.reparent(body,false)
	var back := box(Vector3(0,1.37,0.24),Vector3(0.48,0.55,0.18),"534c44")
	back.reparent(body,false)

func approach() -> void:
	walking = true

func tap_room(event:InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		approach()

func _process(delta:float) -> void:
	if not is_visible_in_tree() or not is_inside_tree(): return
	var dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): dir.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): dir.x += 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): dir.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): dir.y += 1
	var velocity := Vector3(dir.x,0,dir.y).normalized()
	if velocity != Vector3.ZERO: walking = false
	if walking: velocity = player.position.direction_to(target)
	if velocity != Vector3.ZERO:
		player.position += velocity*minf(3.9*delta,player.position.distance_to(target) if walking else 1.0)
		player.position.x = clampf(player.position.x,-4.2,2.15)
		player.position.z = clampf(player.position.z,0.95,3.15)
		player.rotation.y = lerp_angle(player.rotation.y,atan2(-velocity.x,-velocity.z),minf(1,12*delta))
		gait += delta*10
		for i in legs.size(): legs[i].rotation.x = sin(gait+PI*i)*0.32
	else:
		for leg in legs: leg.rotation.x = 0
	update_camera(minf(1.0,delta*6.0))
	lamp_marker.position.y = 0.06*sin(Time.get_ticks_msec()*0.003)
	if walking and player.position.distance_to(target)<0.06:
		walking = false
		at_bench.emit()

func set_dressing() -> void:
	# Bench consumables and a metal-parts tray.
	for i in 3:
		var x := -1.40+i*0.22
		disk(Vector3(x,1.72,-1.72),0.15,0.15,"51483d")
		disk(Vector3(x,1.80,-1.72),0.12,0.025,"b49469")
	for i in 4:
		box(Vector3(-2.12+i*0.22,1.61,-0.24),Vector3(0.18,0.035,0.39),"626660")
	box(Vector3(0.1,1.62,-1.68),Vector3(1.3,0.07,0.6),"687471")
	for i in 4:
		disk(Vector3(-0.23+i*0.18,1.68,-1.70),0.065,0.035,"c8b58f")
	# Cable and USB plug leaving the training board.
	box(Vector3(-0.59,1.69,-0.46),Vector3(0.28,0.13,0.27),"a9aca1")
	rod(Vector3(-0.69,1.67,-0.45),Vector3(-1.02,1.65,-0.48),0.042,"292e32")
	rod(Vector3(-1.02,1.65,-0.48),Vector3(-1.47,1.65,-0.82),0.042,"292e32")
	for i in 2:
		var col := "32383b" if i==0 else "ac493b"
		var origin := Vector3(1.25+i*0.23,1.78,-0.12)
		rod(origin,Vector3(1.03+i*0.28,1.64,0.13),0.023,col)
		rod(Vector3(1.03+i*0.28,1.64,0.13),Vector3(0.68+i*0.24,1.65,-0.10),0.032,col)
	# Upper shelving and component boxes add depth behind the playable bench.
	for y in [2.0,3.17]:
		box(Vector3(-4.8,y,-0.89),Vector3(0.95,0.11,2.95),"89644d")
		for k in 4:
			var z := -1.88+k*0.64
			box(Vector3(-4.78,y+0.23,z),Vector3(0.69,0.39,0.54),["475b63","a0734c","626c5c"][k%3])
			box(Vector3(-4.425,y+0.26,z),Vector3(0.015,0.10,0.28),"d0c3a5")
	for i in 6:
		var x := 3.4+i*0.19
		var h := 0.45+0.09*(i%3)
		box(Vector3(x,1.3+h*0.5,-1.88),Vector3(0.15,h,0.56),["a46d44","566e73","b19d71"][i%3])
	# Matte safety glasses and hair silhouette.
	for side in [-1,1]:
		var glasses := box(Vector3(0.16*side,1.93,-0.222),Vector3(0.24,0.104,0.07),"474a45")
		glasses.reparent(body,false)
		var strap := rod(Vector3(side*0.19,1.59,0.23),Vector3(side*0.21,1.13,0.24),0.042,"8c795d")
		strap.reparent(body,false)
		var ear := ball(Vector3(side*0.26,1.88,0),Vector3(0.09,0.14,0.08),"b98260")
		ear.reparent(body,false)
	var fringe := ball(Vector3(-0.12,2.01,-0.15),Vector3(0.32,0.20,0.23),"31292a")
	fringe.reparent(body,false)
