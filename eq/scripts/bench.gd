extends Control

const Board = preload("res://scripts/board.gd")
const BG := Color("#10191f")
const PANEL := Color("#1a282e")
const LINE := Color("#34444a")
const MINT := Color("#9de4bb")
const INK := Color("#eaf4ec")
const MUTED := Color("#a9bbb9")
const AMBER := Color("#ffd080")
const TITLES := {"measure":"Đo nguồn cấp", "diagnose":"Tìm nguyên nhân", "repair":"Sửa lỗi", "verify":"Chạy kiểm tra", "report":"Báo cáo kỹ thuật", "complete":"Hoàn thành ca lab"}
var cases: Array
var stack := VBoxContainer.new()
var stage_space := Control.new()
var workshop := preload("res://scripts/workshop.gd").new()
var right := ScrollContainer.new()
var panel := VBoxContainer.new()
var caption := Label.new()
var room_bar := HBoxContainer.new()
var room_action:Button
var room_mode := true
var top_menu := MenuButton.new()
var guide_window:AcceptDialog
var board := Board.new()
var saved := Label.new()
var feedback := ""
var compact := false
var ready_ui := false
var note_field:TextEdit
var transfer:AcceptDialog
var transfer_field:TextEdit
var transfer_warning:Label
var history_dialog:AcceptDialog

func style(bg:Color, edge:Color, pad:int=9) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_border_width_all(1)
	s.set_corner_radius_all(7)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = 7
	s.content_margin_bottom = 7
	return s

func label(parent:Control,value:String,sz:int,color:Color=INK,wrap:=true) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size",sz)
	l.add_theme_color_override("font_color",color)
	if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

func button(parent:Control,value:String,action:Callable,active:=false) -> Button:
	var b := Button.new()
	b.text = value
	b.custom_minimum_size.y = 42
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if active: b.add_theme_stylebox_override("normal",style(Color("#32574b"),MINT))
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func row(parent:Control) -> HFlowContainer:
	var r := HFlowContainer.new()
	r.add_theme_constant_override("h_separation",7)
	parent.add_child(r)
	return r

func _ready() -> void:
	cases = JSON.parse_string(FileAccess.get_file_as_string("res://content/cases.json"))
	var theme_ui := Theme.new()
	theme_ui.default_font_size = 16
	theme_ui.set_stylebox("normal","Button",style(Color("#21333a"),LINE))
	theme_ui.set_stylebox("hover","Button",style(Color("#314b4e"),MINT))
	theme_ui.set_stylebox("pressed","Button",style(Color("#38564e"),MINT))
	theme = theme_ui
	var bg := ColorRect.new()
	bg.color = BG
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(stack)
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.add_theme_constant_override("separation",0)
	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel",style(Color("#20292b"),Color("#504337"),12))
	stack.add_child(header)
	var h := HBoxContainer.new()
	header.add_child(h)
	h.add_child(caption)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.add_theme_color_override("font_color",AMBER)
	caption.add_theme_font_size_override("font_size",17)
	button(h,"Sổ tay đo",open_guide)
	top_menu.text = "Menu"
	h.add_child(top_menu)
	for action in ["Về xưởng","Nhật ký","Hồ sơ","Dữ liệu"]:
		top_menu.get_popup().add_item(action)
	top_menu.get_popup().id_pressed.connect(menu_action)
	stack.add_child(stage_space)
	stage_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_space.add_child(board)
	stage_space.add_child(workshop)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	workshop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.point_selected.connect(set_point)
	board.dial_turned.connect(turn_dial)
	workshop.at_bench.connect(enter_bench)
	stack.add_child(room_bar)
	room_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	room_action = button(room_bar,"E   •   Đến bàn đo",workshop.approach,true)
	stack.add_child(right)
	right.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel",style(PANEL,LINE,12))
	right.add_child(card)
	card.add_child(panel)
	panel.add_theme_constant_override("separation",5)
	stack.add_child(saved)
	saved.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	saved.add_theme_color_override("font_color",MUTED)
	saved.add_theme_font_size_override("font_size",14)
	ready_ui = true
	resized.connect(layout)
	room_mode = Profile.state.get("location","bench" if Profile.revision>0 else "room")=="room"
	set_location(room_mode,false)

func menu_action(id:int) -> void:
	match id:
		0: set_location(true)
		1: open_notes()
		2: open_history()
		3: open_transfer()

func set_location(room:bool,save:=true) -> void:
	room_mode = room
	workshop.visible = room
	workshop.set_process(room)
	board.visible = not room
	board.set_process(not room)
	room_bar.visible = room
	right.visible = not room
	top_menu.get_popup().set_item_disabled(0,room)
	if save:
		Profile.state.location = "room" if room else "bench"
		persist()
	layout()
	draw_panel()

func turn_dial() -> void:
	if Profile.state.stage != "measure": return
	var modes := ["OFF","V DC","V AC"]
	change("mode",modes[(modes.find(Profile.state.mode)+1)%modes.size()])

func enter_bench() -> void:
	set_location(false)
	board.modulate.a = 0.3
	create_tween().tween_property(board,"modulate:a",1.0,0.32)

func _unhandled_key_input(event:InputEvent) -> void:
	if room_mode and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_E:
		workshop.approach()
		get_viewport().set_input_as_handled()

func layout() -> void:
	if not ready_ui: return
	compact = size.x < 720
	right.custom_minimum_size.y = clampf(size.y*(0.30 if compact else 0.24),100,255)
	stage_space.custom_minimum_size.y = 80
	caption.text = ("TECHCORE   /   Xưởng đêm" if room_mode else "CA %02d   /   LED không sáng" % maxi(1,int(Profile.state.finished)+(0 if Profile.state.stage=="complete" else 1)))
	if compact: caption.add_theme_font_size_override("font_size",14)
	else: caption.add_theme_font_size_override("font_size",17)

func open_guide() -> void:
	guide_window = preload("res://scripts/field_guide.gd").new()
	add_child(guide_window)
	guide_window.popup_centered(Vector2i(mini(690,int(size.x)-16),mini(680,int(size.y)-35)))

func open_notes() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "Nhật ký thực hành"
	dialog.get_ok_button().text = "Đóng"
	add_child(dialog)
	note_field = TextEdit.new()
	note_field.placeholder_text = "I measured … V at …"
	note_field.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	note_field.text = Profile.state.note
	dialog.add_child(note_field)
	note_field.text_changed.connect(save_note)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(mini(520,int(size.x)-16),mini(280,int(size.y)-40)))

func persist() -> void:
	Profile.save_now()
	saved.text = Profile.status

func change(key:String,value:Variant,info:="") -> void:
	Profile.state[key] = value
	feedback = info
	persist()
	draw_panel()

func set_point(point:String) -> void:
	if Profile.state.stage != "measure":
		feedback = "Phép đo nguồn đã được ghi vào hồ sơ."
		draw_panel()
		return
	var s := Profile.state
	if s.probe == "COM":
		s.black = point
		s.probe = "V"
	else: s.red = point
	feedback = "Đã đặt que tại "+point+"."
	persist()
	draw_panel()

func voltage(point:String) -> float:
	if point == "TP1" and Profile.state.case_id == 0: return 3.3
	return 0.0

func display_reading() -> String:
	var s := Profile.state
	if s.stage != "measure": return s.reading
	if s.mode == "OFF": return "OFF"
	if s.black == "" or s.red == "": return "— —"
	if s.case_id == 0 and "PA5" in [s.black,s.red] and s.black != s.red: return "Hi-Z"
	if s.mode == "V AC": return "0.00 V ~"
	return "%.2f V" % (voltage(s.red)-voltage(s.black))

func record_measure() -> void:
	var s := Profile.state
	if s.mode != "V DC": feedback = "Chọn thang điện áp một chiều (V DC)."
	elif s.black != "GND": feedback = "Que đen COM cần đặt tại điểm tham chiếu GND."
	elif s.red != "TP1": feedback = "Đề bài yêu cầu điện áp của TP1. Đặt que đỏ tại TP1."
	else:
		s.reading = display_reading()
		change("stage","diagnose","Đã ghi số đo "+s.reading+" giữa TP1 và GND.")
		return
	draw_panel()

func answer(ok:bool,next:String) -> void:
	if ok:
		if next == "complete": Profile.state.finished += 1
		change("stage",next)
	else:
		feedback = "Chưa khớp bằng chứng. Hãy đối chiếu số đo TP1 với nguồn 3,3 V và cấu hình PA5."
		draw_panel()

func draw_panel() -> void:
	for child in panel.get_children():
		panel.remove_child(child)
		child.queue_free()
	var s := Profile.state
	var c:Dictionary = cases[int(s.case_id)]
	board.update_meter(display_reading(),s.mode)
	board.set_probes(s.black,s.red)
	board.blinking = s.stage in ["report","complete"]
	saved.text = Profile.status
	layout()
	if room_mode:
		saved.text = ("Chạm bàn để đo nguồn của LED" if compact else "CA 01   •   Check the board supply.     WASD để di chuyển, E để đến bàn.")+"   •   "+Profile.status
		return
	match s.stage:
		"measure":
			label(panel,"Measure the supply voltage at TP1 relative to GND.",18,AMBER)
			var controls := row(panel)
			for m in ["OFF","V DC","V AC"]:
				button(controls,m,change.bind("mode",m),s.mode==m)
			button(controls,"Đen · COM",change.bind("probe","COM"),s.probe=="COM")
			button(controls,"Đỏ · V",change.bind("probe","V"),s.probe=="V")
			button(controls,"Ghi số đo",record_measure,true)
			var hint := "1. Que đen ở COM, đỏ ở V/Ω. Chọn V DC để đo đường nguồn 3,3 V."
			if s.mode=="V DC":
				if s.black!="GND": hint = "2. Chọn que đen, chạm GND trên board để đặt điểm tham chiếu."
				elif s.red!="TP1": hint = "3. Chọn que đỏ, chạm TP1. Hai que đo song song với nguồn."
				else: hint = "4. Đọc đồng hồ: %s. Nhấn Ghi số đo để chẩn đoán." % display_reading()
			label(panel,hint,16,MUTED)
		"diagnose":
			label(panel,"“What explains the fault?”",17)
			label(panel,"TP1 = "+s.reading+"    •    Nguồn danh định 3,3 V",15,MUTED)
			label(panel,c.code,17,MINT)
			for i in cases.size(): button(panel,cases[i].cause,answer.bind(i==int(s.case_id),"repair"))
		"repair":
			label(panel,"“Apply the fix to the board.”",17)
			label(panel,c.cause,16,MUTED)
			for option in ["Set PA5 to output","Enable the board supply"]:
				button(panel,option,answer.bind(option==c.fix,"verify"))
		"verify":
			label(panel,"“Run the blink test.”",17)
			label(panel,"Nguồn đã bật • PA5 ở chế độ OUTPUT. Chạy chương trình đảo trạng thái chân sau mỗi 500 ms và quan sát D1.",16)
			button(panel,"Chạy chương trình",change.bind("stage","report"),true)
		"report":
			label(panel,"“Select the report that matches your test.”",17)
			for i in cases.size():
				var b := button(panel,cases[i].report,answer.bind(i==int(s.case_id),"complete"))
				b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		"complete":
			label(panel,"✓  LED đang nháy",20,MINT)
			label(panel,c.report,17)
			label(panel,"Số ca đã hoàn thành   %d" % int(s.finished),15,MUTED)
			button(panel,"Bắt đầu ca tiếp theo",next_case,true)
	if feedback: label(panel,feedback,15,AMBER)
	if s.stage not in ["measure","complete"]:
		var hints := row(panel)
		button(hints,"Ẩn gợi ý" if s.hint else "Gợi ý tiếng Việt",change.bind("hint",not s.hint))
		if s.hint: label(panel,c.hint,15,MUTED)
	saved.text = "Kéo để xoay board   •   "+Profile.status

func save_note() -> void:
	if note_field.text.length()>1200:
		note_field.text = note_field.text.left(1200)
		note_field.set_caret_line(note_field.get_line_count()-1)
		note_field.set_caret_column(note_field.get_line(note_field.get_caret_line()).length())
	Profile.state.note = note_field.text
	persist()

func next_case() -> void:
	var previous := Profile.state
	var history:Array = previous.get("history",[]).duplicate(true)
	history.append({"case_id":previous.case_id, "note":previous.note, "reading":previous.reading})
	Profile.state = Profile.fresh(1-int(previous.case_id),int(previous.finished))
	Profile.state.history = history
	Profile.state.methods = previous.get("methods",[]).duplicate()
	Profile.state.location = "bench"
	feedback = ""
	right.scroll_vertical = 0
	persist()
	draw_panel()

func open_transfer() -> void:
	transfer = AcceptDialog.new()
	transfer.title = "Dữ liệu tiến trình"
	transfer.get_ok_button().text = "Đóng"
	add_child(transfer)
	var v := VBoxContainer.new()
	transfer.add_child(v)
	label(v,"Sao chép mã dưới đây để mang tiến trình sang máy khác. Để khôi phục, dán mã đã lưu rồi chọn Nhập.",16)
	transfer_field = TextEdit.new()
	transfer_field.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	transfer_field.custom_minimum_size.y = 100
	transfer_field.text = JSON.stringify(Profile.state)
	v.add_child(transfer_field)
	var actions := row(v)
	button(actions,"Chọn toàn bộ",func(): transfer_field.grab_focus(); transfer_field.select_all())
	button(actions,"Nhập tiến trình",confirm_import)
	transfer_warning = label(v,"",15,AMBER)
	transfer.confirmed.connect(transfer.queue_free)
	transfer.canceled.connect(transfer.queue_free)
	transfer.popup_centered(Vector2i(mini(int(size.x)-16,550),300))

func confirm_import() -> void:
	var candidate = Profile.decode(transfer_field.text)
	if not Profile.valid(candidate):
		transfer_warning.text = "Mã không hợp lệ. Tiến trình hiện tại vẫn còn."
		return
	var confirm := ConfirmationDialog.new()
	confirm.dialog_text = "Thay tiến trình đang chơi bằng bản sao này?"
	confirm.ok_button_text = "Khôi phục"
	confirm.cancel_button_text = "Hủy"
	transfer.add_child(confirm)
	confirm.confirmed.connect(func():
		Profile.web_checkpoint.refresh()
		# The user explicitly chose this backup over any newer save from another tab.
		for raw in Profile.web_checkpoint.observed:
			var latest = Profile.decode(raw)
			if typeof(latest) == TYPE_DICTIONARY and Profile.valid(latest.get("state")) and typeof(latest.get("revision")) in [TYPE_INT,TYPE_FLOAT]:
				Profile.revision = maxi(Profile.revision,int(latest.revision))
		Profile.state = candidate
		Profile.writable = true
		persist()
		feedback = "Đã nhập tiến trình."
		transfer.queue_free()
		set_location(candidate.get("location","bench")=="room",false))
	confirm.canceled.connect(confirm.queue_free)
	confirm.popup_centered()

func open_history() -> void:
	history_dialog = AcceptDialog.new()
	history_dialog.title = "Hồ sơ thực hành"
	history_dialog.get_ok_button().text = "Đóng"
	add_child(history_dialog)
	var list := RichTextLabel.new()
	list.scroll_active = true
	history_dialog.add_child(list)
	var entries:Array = Profile.state.get("history",[]).duplicate()
	if Profile.state.stage == "complete":
		entries.append(Profile.state)
	if entries.is_empty():
		list.add_text("Hoàn thành một ca lab để xem kết quả và nhật ký tại đây.")
	for i in range(entries.size()-1,-1,-1):
		var entry:Dictionary = entries[i]
		list.add_text("CA %02d   •   TP1 = %s\n%s\n%s\n\n" % [i+1,entry.reading,cases[int(entry.case_id)].report,entry.note])
	history_dialog.confirmed.connect(history_dialog.queue_free)
	history_dialog.canceled.connect(history_dialog.queue_free)
	history_dialog.popup_centered(Vector2i(mini(int(size.x)-16,540),310))
