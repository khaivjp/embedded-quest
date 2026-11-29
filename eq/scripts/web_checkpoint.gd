extends RefCounted

# Mirror small checkpoints synchronously before the browser flushes Godot's IndexedDB.
# The bridge receives player data as ordinary arguments, including free-form notes.
var api: JavaScriptObject
var observed := ["",""]

func _init() -> void:
	if not OS.has_feature("web"): return
	JavaScriptBridge.eval("""
		window.embeddedQuestCheckpoint = {
			read(i) {
				try { return localStorage.getItem('embedded-quest.v1.' + i) || ''; }
				catch { return ''; }
			},
			write(i, text, first, second) {
				try {
					if (this.read(0) !== first || this.read(1) !== second) return 'conflict';
					localStorage.setItem('embedded-quest.v1.' + i, text);
					return 'saved';
				} catch { return 'unavailable'; }
			}
		};
	""",true)
	api = JavaScriptBridge.get_interface("embeddedQuestCheckpoint")
	refresh()

func refresh() -> void:
	if api == null: return
	for index in 2: observed[index] = api.read(index)

func write(index:int, raw:String) -> String:
	if api == null: return "unavailable"
	var result:String = api.write(index,raw,observed[0],observed[1])
	if result == "saved": observed[index] = raw
	return result
