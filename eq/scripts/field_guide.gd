extends AcceptDialog

const MODES := ["OFF","V DC","Ω","Thông mạch","Diode","mA DC"]
var lessons:Array
var menu := OptionButton.new()
var scroll := ScrollContainer.new()
var page := VBoxContainer.new()
var idx := 0
var dial_mode := "OFF"
var jack := "V/Ω"
var wiring := -1
var powered := false
var forward_done := false
var message := ""
var readout:Label
var verdict:Label
var power_btn:Button

func _ready() -> void:
	title = "Sổ tay đo mạch"
	get_ok_button().text = "Về xưởng"
	lessons = JSON.parse_string(FileAccess.get_file_as_string("res://content/measurements.json"))
	var body := VBoxContainer.new()
	add_child(body)
	for lesson in lessons: menu.add_item(lesson.title)
	body.add_child(menu)
	menu.custom_minimum_size.y = 42
	menu.item_selected.connect(select_lesson)
	body.add_child(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation",9)
	scroll.add_child(page)
	select_lesson(0)
	confirmed.connect(queue_free)
	canceled.connect(queue_free)

func line(value:String,color:Color=Color("#e6e8dd"),font_size:=16) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_color_override("font_color",color)
	l.add_theme_font_size_override("font_size",font_size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(l)
	return l

func options(items:Array,initial:int,fn:Callable) -> OptionButton:
	var picker := OptionButton.new()
	for item in items: picker.add_item(item)
	picker.select(initial)
	picker.custom_minimum_size.y = 44
	picker.item_selected.connect(fn)
	page.add_child(picker)
	return picker

func select_lesson(i:int) -> void:
	idx = i
	dial_mode = "OFF"
	jack = "V/Ω"
	wiring = -1
	powered = false
	forward_done = false
	message = ""
	for c in page.get_children():
		page.remove_child(c)
		c.queue_free()
	var l:Dictionary = lessons[i]
	line(l.en,Color("#ffd18d"),20)
	line(l.term)
	line("Sơ đồ mắc đúng  •  Đỏ và đen là hai dây đo",Color("#a6c8bc"),14)
	var diagram := preload("res://scripts/meter_diagram.gd").new()
	diagram.lesson_id = l.id
	diagram.custom_minimum_size.y = 125
	page.add_child(diagram)
	var jump := Button.new()
	jump.text = "Thử ngay trên bộ mẫu"
	page.add_child(jump)
	jump.pressed.connect(func(): scroll.ensure_control_visible(power_btn))
	for n in l.tips.size(): line("%d.  %s" % [n+1,l.tips[n]])
	line("Bàn thử  •  "+l.fixture,Color("#ffd18d"),18)
	line(l.goal)
	power_btn = Button.new()
	page.add_child(power_btn)
	power_btn.pressed.connect(toggle_power)
	line("Dây đen cắm sẵn ở COM. Chọn cổng cho dây đỏ.")
	options(["V/Ω","mA"],0,func(n):
		if powered and l.id=="current":
			powered = false
			message = "Bộ mẫu đã ngắt nguồn để chuyển cổng."
		jack = ["V/Ω","mA"][n]
		refresh())
	line("Núm xoay đồng hồ")
	options(MODES,0,func(n): dial_mode=MODES[n]; refresh())
	line("Vị trí hai que")
	var points:Array = ["Chưa đặt que"] + l.config
	options(points,0,func(n):
		if powered and l.id=="current":
			powered = false
			message = "Đã ngắt nguồn trước khi đổi cách mắc."
		wiring = n-1
		refresh())
	readout = line("",Color("#a3edbf"),24)
	var record := Button.new()
	record.text = "Ghi kết quả bàn thử"
	page.add_child(record)
	record.pressed.connect(record_result)
	verdict = line("")
	refresh()
	scroll.scroll_vertical = 0

func toggle_power() -> void:
	message = ""
	if not powered and lessons[idx].id=="current" and wiring==1:
		message = "Đã chặn cấp nguồn. Hãy mắc đồng hồ nối tiếp với tải."
	else: powered = not powered
	refresh()

func reading() -> String:
	var l:Dictionary = lessons[idx]
	if powered and l.id in ["ohm","continuity","diode"]: return "Ngắt nguồn để đo"
	if l.id=="current" and wiring==1: return "Đã chặn • mắc ngang nguồn"
	if dial_mode=="OFF": return "OFF"
	if jack!=l.socket or dial_mode!=l.mode: return "Kiểm tra cổng và thang"
	if wiring<0: return "Chờ đặt que"
	if l.has("off") and not powered: return l.off
	return l.readings[wiring]

func refresh() -> void:
	power_btn.text = "Nguồn đang bật  •  Tắt" if powered else "Nguồn đang tắt  •  Bật"
	readout.text = reading()
	var done:Array = Profile.state.get("methods",[])
	verdict.text = message if message else ("Đã đạt bài này" if lessons[idx].id in done else "")

func record_result() -> void:
	var l:Dictionary = lessons[idx]
	var right_power:bool = powered == (l.id in ["dc","current"])
	if not right_power or dial_mode!=l.mode or jack!=l.socket:
		message = "Kiểm tra nguồn, cổng dây đỏ và chế độ đo theo hướng dẫn."
	elif l.id=="diode" and wiring==0:
		forward_done = true
		message = "Đã ghi 0,66 V thuận. Hãy đảo que và ghi kết quả chiều ngược."
	elif (l.id=="diode" and wiring==1 and forward_done) or (l.id!="diode" and wiring==0):
		var done:Array = Profile.state.get("methods",[]).duplicate()
		if l.id not in done: done.append(l.id)
		Profile.state.methods = done
		Profile.save_now()
		message = "✓ "+l.result+"  •  "+Profile.status
	else: message = l.goal
	refresh()
