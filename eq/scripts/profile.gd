extends Node

const SLOT := "user://bench_%d.json"
const POINTS := ["", "GND", "TP1", "PA5"]
const STAGES := ["measure", "diagnose", "repair", "verify", "report", "complete"]
var state: Dictionary
var revision := 0
var slot := -1
var status := "Sẵn sàng"
var writable := true
var web_checkpoint := preload("res://scripts/web_checkpoint.gd").new()

func fresh(case_id: int, finished: int) -> Dictionary:
	return {"version":1, "case_id":case_id, "finished":finished, "stage":"measure", "mode":"OFF", "probe":"COM", "black":"", "red":"", "reading":"", "note":"", "hint":false, "history":[]}

func _ready() -> void:
	state = fresh(0, 0)
	var found_file := false
	for index in 2:
		var path := SLOT % index
		var candidates := [web_checkpoint.observed[index]]
		if FileAccess.file_exists(path):
			found_file = true
			candidates.append(FileAccess.get_file_as_string(path))
		for raw in candidates:
			if raw == "": continue
			found_file = true
			var data = decode(raw)
			if typeof(data) != TYPE_DICTIONARY or not valid(data.get("state")): continue
			var serial = data.get("revision", -1)
			if typeof(serial) not in [TYPE_INT, TYPE_FLOAT] or serial < 1 or serial != floor(serial): continue
			if int(serial) > revision:
				revision = int(serial)
				slot = index
				state = data.state
				status = "Đã khôi phục tiến trình"
	if found_file and slot < 0:
		status = "Save lỗi · hãy nhập bản sao"
		writable = false

func valid(v: Variant) -> bool:
	if typeof(v) != TYPE_DICTIONARY: return false
	for key in fresh(0,0):
		if key != "history" and not v.has(key): return false
	if not valid_history(v.get("history", [])): return false
	if v.get("location","bench") not in ["room","bench"]: return false
	if typeof(v.get("methods",[])) != TYPE_ARRAY: return false
	for method in v.get("methods",[]):
		if method not in ["dc","ohm","continuity","diode","current"]: return false
	return v.version == 1 and (v.case_id == 0 or v.case_id == 1) and typeof(v.finished) in [TYPE_INT,TYPE_FLOAT] and v.finished >= 0 and v.finished == floor(v.finished) and v.stage in STAGES and v.mode in ["OFF","V DC","V AC"] and v.probe in ["COM","V"] and v.black in POINTS and v.red in POINTS and typeof(v.reading) == TYPE_STRING and v.reading.length() < 32 and typeof(v.note) == TYPE_STRING and v.note.length() <= 1200 and typeof(v.hint) == TYPE_BOOL

func save_now() -> void:
	if not writable: return
	var next := (slot + 1) % 2
	var raw := JSON.stringify({"revision":revision+1,"state":state})
	var mirror := web_checkpoint.write(next,raw)
	if mirror == "conflict":
		status = "Tab khác đã lưu · sao chép ghi chú và tải lại"
		writable = false
		return
	var file := FileAccess.open(SLOT % next, FileAccess.WRITE)
	if file == null:
		status = "Lỗi lưu · hãy xuất bản sao"
		return
	file.store_string(raw)
	file.flush()
	var err := file.get_error()
	file.close()
	if err != OK:
		status = "Lỗi ghi · hãy xuất bản sao"
		return
	slot = next
	revision += 1
	status = "Đã lưu trên máy"
	if OS.has_feature("web") and mirror != "saved" and not OS.is_userfs_persistent(): status = "Lưu tạm · hãy xuất bản sao"

func valid_history(history: Variant) -> bool:
	if typeof(history) != TYPE_ARRAY: return false
	for entry in history:
		if typeof(entry) != TYPE_DICTIONARY: return false
		if entry.get("case_id") != 0 and entry.get("case_id") != 1: return false
		if typeof(entry.get("note")) != TYPE_STRING or entry.note.length() > 1200: return false
		if entry.get("reading") not in ["3.30 V","0.00 V"]: return false
	return true

func decode(raw:String) -> Variant:
	var parser := JSON.new()
	if parser.parse(raw) != OK: return null
	return parser.data
