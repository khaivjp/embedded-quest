extends SubViewportContainer

var view := SubViewport.new()
var world := Node3D.new()
var camera := Camera3D.new()
var mats := {}

func mat(col: String) -> StandardMaterial3D:
	if mats.has(col): return mats[col]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col)
	m.roughness = 0.78
	if col in ["94623c","aa7448","9f7655","9a7152","aa815c","295b50","1c7556"]:
		var noise := FastNoiseLite.new()
		noise.frequency = 0.045
		noise.fractal_octaves = 3
		var ramp := Gradient.new()
		ramp.set_color(0,Color("#a8a19a"))
		ramp.set_color(1,Color.WHITE)
		var texture := NoiseTexture2D.new()
		texture.width = 128
		texture.height = 128
		texture.noise = noise
		texture.seamless = true
		texture.color_ramp = ramp
		m.albedo_texture = texture
		m.uv1_scale = Vector3(3.0,1.0,1.0)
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


func rod(a:Vector3,b:Vector3,radius:float,color:String) -> MeshInstance3D:
	var axis := b-a
	var obj := disk((a+b)*0.5,radius,axis.length(),color)
	obj.quaternion = Quaternion(Vector3.UP,axis.normalized())
	return obj

func ball(p:Vector3, dims:Vector3, color:String) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 16
	mesh.rings = 8
	var obj := solid(mesh,p,color)
	obj.scale = dims
	return obj
