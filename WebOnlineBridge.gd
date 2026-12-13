extends Node

const SERVER_URL = "wss://gemarena2.onrender.com"

signal status_changed(msg: String)
signal room_created(room_code: String)
signal joined_ok(room_code: String, my_player_id: int)
signal state_updated(payload: Dictionary)

var socket: WebSocketPeer = WebSocketPeer.new()
var is_connected_ws: bool = false
var is_online_host: bool = false
var current_room_code: String = ""
var my_online_player_id: int = -1

# { player_id: { "name": "Ali", "skin": 0, "color": 1, "dir": Vector2.ZERO, "fire": false, "dash": false } }
var online_players: Dictionary = {}
var _pending_messages: Array[String] = []

func _ready() -> void:
	socket.inbound_buffer_size = 262144
	socket.outbound_buffer_size = 262144

func _process(_delta: float) -> void:
	var st = socket.get_ready_state()
	if st == WebSocketPeer.STATE_CLOSED:
		if is_connected_ws:
			is_connected_ws = false
			status_changed.emit("Sunucu bağlantısı kapandı.")
		return

	socket.poll()
	st = socket.get_ready_state()

	if st == WebSocketPeer.STATE_OPEN:
		if not is_connected_ws:
			is_connected_ws = true
			status_changed.emit("Sunucuya bağlandı!")
		for msg in _pending_messages:
			socket.send_text(msg)
		_pending_messages.clear()

		while socket.get_available_packet_count() > 0:
			var raw = socket.get_packet().get_string_from_utf8()
			_handle_packet(raw)

func _ensure_connected() -> void:
	var st = socket.get_ready_state()
	if st == WebSocketPeer.STATE_CLOSED:
		socket = WebSocketPeer.new()
		socket.inbound_buffer_size = 262144
		socket.outbound_buffer_size = 262144
		status_changed.emit("Sunucuya bağlanılıyor (Render uyanıyor olabilir)...")
		socket.connect_to_url(SERVER_URL)

func send_json(dict: Dictionary) -> void:
	var txt = JSON.stringify(dict)
	_ensure_connected()
	if socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		socket.send_text(txt)
	else:
		_pending_messages.append(txt)

func disconnect_ws() -> void:
	_pending_messages.clear()
	if socket.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		socket.close()
	is_connected_ws = false
	is_online_host = false
	current_room_code = ""
	my_online_player_id = -1
	online_players.clear()

func create_online_room() -> void:
	is_online_host = true
	online_players.clear()
	send_json({"type": "CREATE_ROOM"})

func join_online_room(player_name: String, code: String, skin_idx: int, color_idx: int) -> void:
	is_online_host = false
	online_players.clear()
	send_json({
		"type": "JOIN_ROOM",
		"name": player_name,
		"code": code.to_upper().strip_edges(),
		"skin": skin_idx,
		"color": color_idx
	})

func send_host_sync(payload: Dictionary) -> void:
	if is_online_host and current_room_code != "":
		send_json({"type": "HOST_SYNC", "payload": payload})

func send_client_input(input_dict: Dictionary) -> void:
	if not is_online_host and current_room_code != "":
		send_json({"type": "CLIENT_INPUT", "input": input_dict})

func _handle_packet(raw: String) -> void:
	var parsed = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	var msg_type = str(data.get("type", ""))
	var main_node = get_tree().current_scene

	match msg_type:
		"ROOM_CREATED":
			current_room_code = str(data.get("code", ""))
			room_created.emit(current_room_code)
			if main_node and main_node.has_method("open_web_online_lobby"):
				main_node.open_web_online_lobby(current_room_code)

		"JOINED_OK":
			current_room_code = str(data.get("code", ""))
			my_online_player_id = int(data.get("playerId", -1))
			joined_ok.emit(current_room_code, my_online_player_id)
			if main_node and main_node.has_method("on_web_client_joined_ok"):
				main_node.on_web_client_joined_ok(current_room_code, my_online_player_id)

		"PLAYER_JOINED":
			var p: Dictionary = data.get("player", {})
			var pid = int(p.get("id", -1))
			if pid != -1:
				online_players[pid] = {
					"name": str(p.get("name", "Oyuncu")),
					"skin": int(p.get("skin", 0)),
					"color": int(p.get("color", 0)),
					"dir": Vector2.ZERO,
					"fire": false,
					"dash": false
				}
				if main_node and main_node.has_method("update_web_online_players"):
					main_node.update_web_online_players(online_players)

		"PLAYER_LEFT":
			var pid = int(data.get("playerId", -1))
			online_players.erase(pid)
			if main_node and main_node.has_method("update_web_online_players"):
				main_node.update_web_online_players(online_players)

		"PLAYER_LIST":
			var arr = data.get("players", [])
			var active_ids := []
			for item in arr:
				var pid = int(item.get("id", -1))
				active_ids.append(pid)
				if not online_players.has(pid):
					online_players[pid] = {
						"name": str(item.get("name", "Oyuncu")),
						"skin": int(item.get("skin", 0)),
						"color": int(item.get("color", 0)),
						"dir": Vector2.ZERO,
						"fire": false,
						"dash": false
					}
			for existing_id in online_players.keys():
				if not existing_id in active_ids:
					online_players.erase(existing_id)
			if main_node and main_node.has_method("update_web_online_players"):
				main_node.update_web_online_players(online_players)

		"PLAYER_INPUT":
			var pid = int(data.get("playerId", -1))
			var inp: Dictionary = data.get("input", {})
			if not online_players.has(pid):
				return
			var kind = str(inp.get("kind", ""))
			if kind == "MOVE":
				online_players[pid]["dir"] = Vector2(float(inp.get("dx", 0.0)), float(inp.get("dy", 0.0)))
			elif kind == "FIRE":
				online_players[pid]["fire"] = bool(inp.get("pressed", false))
			elif kind == "DASH":
				online_players[pid]["dash"] = bool(inp.get("pressed", false))
			elif kind == "CUSTOM":
				online_players[pid]["skin"] = int(inp.get("skin", 0))
				online_players[pid]["color"] = int(inp.get("color", 0))
				if main_node and main_node.has_method("apply_web_player_custom"):
					main_node.apply_web_player_custom(pid, int(inp.get("skin", 0)), int(inp.get("color", 0)))

		"STATE_UPDATE":
			var payload: Dictionary = data.get("payload", {})
			state_updated.emit(payload)
			if main_node and main_node.has_method("on_web_state_update"):
				main_node.on_web_state_update(payload)

		"ROOM_CLOSED":
			status_changed.emit("Kurucu odayı kapattı!")
			if main_node and main_node.has_method("_on_back_to_menu"):
				main_node._on_back_to_menu()

		"ERROR":
			var err_msg = str(data.get("message", "Hata oluştu"))
			status_changed.emit(err_msg)
			if main_node and main_node.has_method("on_web_error"):
				main_node.on_web_error(err_msg)
