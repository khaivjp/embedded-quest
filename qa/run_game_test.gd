extends SceneTree

var profile:Node
var game:Control
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok:bool, explanation:String) -> void:
	if not ok:
		printerr("FAIL ",explanation)
		failures += 1

func press(value:String) -> void:
	for b in game.find_children("*","Button",true,false):
		if b.text == value and b.is_visible_in_tree():
			b.pressed.emit()
			return
	check(false,"Missing UI button "+value)

func run() -> void:
	profile = root.get_node("Profile")
	game = load("res://scenes/Bench.tscn").instantiate()
	root.add_child(game)
	for i in 5: await process_frame
	var phase := OS.get_cmdline_user_args()[0]
	match phase:
		"start":
			check(profile.state.stage=="measure" and game.room_mode, "fresh profile starts in workshop")
			press("E   •   Đến bàn đo")
			for i in 100:
				await process_frame
				if not game.room_mode: break
			check(not game.room_mode,"walk to bench")
			press("Ghi số đo")
			check(profile.state.stage=="measure", "wrong range blocked")
			press("V DC")
			press("GND")
			press("TP1")
			check(game.display_reading()=="3.30 V","probe selection")
			press("Ghi số đo")
			press("The board supply is off.")
			check(profile.state.stage=="diagnose","wrong diagnosis blocked")
			game.open_notes()
			game.note_field.text="Measured at TP1"
			game.note_field.text_changed.emit()
		"resume":
			check(profile.state.stage=="diagnose" and profile.state.note=="Measured at TP1","restart mid-case")
			press("GPIO is configured as input.")
			press("Enable the board supply")
			check(profile.state.stage=="repair","wrong repair blocked")
			press("Set PA5 to output")
			press("Chạy chương trình")
			check(game.board.blinking,"LED turns on after fix")
			press(game.cases[0].report)
			check(profile.state.finished==1,"completed first case")
			press("Bắt đầu ca tiếp theo")
			check(profile.state.history[0].note=="Measured at TP1","history preserved")
			press("V DC")
			press("GND")
			press("TP1")
			check(game.display_reading()=="0.00 V","supply fault")
			press("Ghi số đo")
			press("The board supply is off.")
			press("Enable the board supply")
			press("Chạy chương trình")
			press(game.cases[0].report)
			check(profile.state.stage=="report","wrong report blocked")
			press(game.cases[1].report)
			check(profile.state.finished==2,"second case complete")
			game.menu_action(3)
			game.transfer_field.text="{broken"
			game.confirm_import()
			check(profile.state.finished==2 and game.transfer_warning.text!="","reject malformed import")
			game.transfer_field.text=JSON.stringify(profile.state)
			game.confirm_import()
			var confirmation = game.transfer.get_child(-1)
			confirmation.confirmed.emit()
			check(profile.state.finished==2,"restore valid snapshot")
			game.change("hint",true)
		"recover":
			check(profile.revision>0 and profile.state.finished==2,"backup selected after corrupt newest slot")
			check(profile.state.history[0].note=="Measured at TP1","backup retains history")
		"damaged":
			check(not profile.writable,"both damaged files are preserved")
			game.change("mode","V DC")
		"legacy":
			check(not game.room_mode and profile.state.stage=="diagnose","old save opens at bench")
			check(profile.state.note=="Measured at TP1","old journal retained")
		"guide":
			game.open_guide()
			var guide = game.guide_window
			for i in guide.lessons.size():
				guide.select_lesson(i)
				guide.record_result()
				check(guide.lessons[i].id not in profile.state.get("methods",[]),"incomplete circuit blocked")
				guide.wiring=0
				guide.jack=guide.lessons[i].socket
				guide.dial_mode=guide.lessons[i].mode
				guide.powered=guide.lessons[i].id in ["dc","current"]
				check(guide.reading()==guide.lessons[i].readings[0],"nominal display")
				guide.record_result()
				if guide.lessons[i].id=="diode":
					check("diode" not in profile.state.get("methods",[]),"reverse measurement required")
					guide.wiring=1
					guide.record_result()
				check(guide.lessons[i].id in profile.state.methods,"practice completion")
			guide.select_lesson(4)
			guide.wiring=1
			guide.toggle_power()
			check(not guide.powered,"parallel ammeter interlock")
			guide.select_lesson(1)
			guide.powered=true
			check(guide.reading()=="Ngắt nguồn để đo","powered resistance interlock")
		"guide_resume":
			check(profile.state.get("methods",[]).size()==5,"all five lessons persisted across restart")
		"layout":
			game.set_location(false,false)
			for w in [Vector2i(1180,760),Vector2i(390,844),Vector2i(360,640),Vector2i(844,390)]:
				game.size=w
				for i in 6: await process_frame
				check(game.right.size.x>=240 and game.right.size.y>=75,"control area at "+str(w))
				for p in game.board.hitboxes.values():
					check(p.get_rect().size.x>=44 and p.get_rect().size.y>=44,"touch target " + p.text + " " + str(p.get_rect().size))
				if w==Vector2i(1180,760) or w==Vector2i(390,844):
					for b in game.find_children("*","Button",true,false):
						if b.text in ["V DC","GND","TP1","Ghi số đo"]:
							print("HIT ",w.x," ",b.text," ",b.get_global_rect().get_center())
	print("QA ",phase,": ",failures," failures")
	quit(1 if failures else 0)
