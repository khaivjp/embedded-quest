extends Control

var lesson_id := "dc"
const C := Color("#d2c9ad")
const HOT := Color("#ff8f77")
const COLD := Color("#94b8ca")
const INK := Color("#f3e9d5")

func wire(a:Vector2,b:Vector2,color:Color=C) -> void:
	draw_line(a,b,color,2.5,true)

func words(p:Vector2,value:String,color:Color=INK) -> void:
	draw_string(ThemeDB.fallback_font,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,15,color)

func resistor(a:Vector2,b:Vector2) -> void:
	var mid := (a+b)*0.5
	wire(a,mid-Vector2(23,0))
	draw_rect(Rect2(mid-Vector2(23,7),Vector2(46,14)),C,false,2.5)
	wire(mid+Vector2(23,0),b)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#152526"))
	var scale_factor := minf(size.x/330.0,size.y/125.0)
	draw_set_transform((size-Vector2(330,125)*scale_factor)*0.5,0,Vector2.ONE*scale_factor)
	var a := Vector2(66,83)
	var b := Vector2(264,83)
	var meter := Vector2(165,34)
	if lesson_id=="current":
		words(Vector2(7,39),"+3,3 V",HOT)
		wire(Vector2(58,34),Vector2(83,34),HOT)
		draw_circle(Vector2(106,34),23,C,false,2.5,true)
		words(Vector2(94,40),"mA")
		wire(Vector2(129,34),Vector2(157,34),COLD)
		resistor(Vector2(157,34),Vector2(268,34))
		words(Vector2(187,69),"330 Ω")
		words(Vector2(274,40),"GND")
		words(Vector2(31,102),"Đỏ ở phía nguồn  •  Đen về phía tải")
		return
	draw_circle(meter,23,C,false,2.5,true)
	var symbols := {"dc":"V","ohm":"Ω","continuity":"♪","diode":"D"}
	words(meter+Vector2(-6,6),symbols[lesson_id])
	wire(meter-Vector2(23,0),Vector2(a.x,meter.y),HOT)
	wire(Vector2(a.x,meter.y),a,HOT)
	wire(meter+Vector2(23,0),Vector2(b.x,meter.y),COLD)
	wire(Vector2(b.x,meter.y),b,COLD)
	match lesson_id:
		"dc":
			resistor(a,b)
			words(a+Vector2(-30,27),"TP1 (+)")
			words(b+Vector2(-18,27),"GND")
		"ohm":
			resistor(a,b)
			words(Vector2(115,112),"R1 tách khỏi mạch")
		"continuity":
			wire(a,b)
			words(Vector2(123,112),"Dây jumper J1")
		"diode":
			wire(a,Vector2(148,83))
			draw_colored_polygon(PackedVector2Array([Vector2(148,69),Vector2(148,97),Vector2(175,83)]),C)
			wire(Vector2(175,68),Vector2(175,98))
			wire(Vector2(175,83),b)
			words(Vector2(98,112),"A")
			words(Vector2(205,112),"K • vạch")
	draw_circle(a,4,HOT)
	draw_circle(b,4,COLD)
