extends Node

signal online_lobby_opened(room_code: String)
signal online_player_joined(player_id: int, player_name: String)
signal online_player_left(player_id: int)
signal online_player_input(player_id: int, input_data: Dictionary)

var is_online_host: bool = false
var current_room_code: String = ""
# { player_id: { "name": "Ali", "dir": Vector2.ZERO, "fire": false, "quiz": "", "score": 0 } }
var online_players: Dictionary = {}

var _js_callback = null

func _ready() -> void:
	if OS.has_feature("web"):
		_setup_web_listener()

func _setup_web_listener() -> void:
	_js_callback = JavaScriptBridge.create_callback(_on_web_message)
	var window = JavaScriptBridge.get_interface("window")
	window.addEventListener("message", _js_callback)

func _on_web_message(args: Array) -> void:
	if args.is_empty():
		return
	var event_obj = args[0]
	var data = event_obj.data
	if data == null:
		return
	
	var src = str(data.source) if "source" in data else ""
	if src != "GEMARENA_WEB":
		return
	
	var ev_name = str(data.event)
	
	match ev_name:
		"HOST_ROOM_OPENED":
			is_online_host = true
			current_room_code = str(data.code)
			online_players.clear()
			online_lobby_opened.emit(current_room_code)
			_trigger_godot_lobby()
			
		"PLAYER_JOINED":
			var p = data.player
			var pid = int(p.id)
			var pname = str(p.name)
			online_players[pid] = {
				"name": pname,
				"dir": Vector2.ZERO,
				"fire": false,
				"quiz": "",
				"score": 0
			}
			online_player_joined.emit(pid, pname)
			_sync_lobby_ui()
			
		"PLAYER_LEFT":
			var pid = int(data.playerId)
			online_players.erase(pid)
			online_player_left.emit(pid)
			_sync_lobby_ui()
			
		"PLAYER_LIST":
			# Liste senkronizasyonu (sayfa yenilenmesi veya gecikmeli girişler için)
			var arr = data.players
			var active_ids := []
			for i in range(arr.length):
				var item = arr[i]
				var pid = int(item.id)
				active_ids.append(pid)
				if not online_players.has(pid):
					online_players[pid] = {
						"name": str(item.name),
						"dir": Vector2.ZERO,
						"fire": false,
						"quiz": "",
						"score": int(item.score) if "score" in item else 0
					}
			for existing_id in online_players.keys():
				if not existing_id in active_ids:
					online_players.erase(existing_id)
			_sync_lobby_ui()
			
		"PLAYER_INPUT":
			var pid = int(data.playerId)
			var inp = data.input
			if not online_players.has(pid):
				return
			var kind = str(inp.kind)
			var dict_inp := {"kind": kind}
			if kind == "MOVE":
				var v = Vector2(float(inp.dx), float(inp.dy))
				online_players[pid]["dir"] = v
				dict_inp["dir"] = v
			elif kind == "FIRE":
				var pressed = bool(inp.pressed)
				online_players[pid]["fire"] = pressed
				dict_inp["pressed"] = pressed
			elif kind == "QUIZ":
				var ans = str(inp.ans)
				online_players[pid]["quiz"] = ans
				dict_inp["ans"] = ans
			online_player_input.emit(pid, dict_inp)

func _trigger_godot_lobby() -> void:
	var main_node = get_tree().current_scene
	if main_node and main_node.has_method("open_web_online_lobby"):
		main_node.open_web_online_lobby(current_room_code)

func _sync_lobby_ui() -> void:
	var main_node = get_tree().current_scene
	if main_node and main_node.has_method("update_web_online_players"):
		main_node.update_web_online_players(online_players)
