class_name NakamaSocketClient
extends Node

signal socket_connected()
signal socket_closed(code: int, reason: String)
signal socket_error(message: String)
signal match_joined(match_info: Dictionary)
signal match_data_received(op_code: int, data: Dictionary, sender: Dictionary)
signal match_presence_received(joins: Array, leaves: Array)

var _ws: WebSocketPeer = WebSocketPeer.new()
var _is_open: bool = false
var _was_connecting: bool = false
var _cid_counter: int = 1
var _pending_cids: Dictionary = {}

func _exit_tree() -> void:
	close_socket()
	_ws = null

func connect_to_server(token: String) -> Error:
	close_socket()
	_ws = WebSocketPeer.new()
	var url := "%s/ws?token=%s&format=json" % [SettingsManager.get_ws_base_url(), token.uri_encode()]
	var err := _ws.connect_to_url(url)
	if err == OK:
		_was_connecting = true
	else:
		emit_signal("socket_error", "Erro ao abrir WebSocket (%d)" % err)
	return err

func close_socket() -> void:
	_is_open = false
	_was_connecting = false
	_pending_cids.clear()
	if _ws != null and (_ws.get_ready_state() == WebSocketPeer.STATE_OPEN or _ws.get_ready_state() == WebSocketPeer.STATE_CONNECTING):
		_ws.close(1000, "client_close")

func is_socket_connected() -> bool:
	return _is_open and _ws != null and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN

func join_match(match_id: String) -> void:
	var cid := str(_cid_counter)
	_cid_counter += 1
	_pending_cids[cid] = "match_join"
	_send_json({"cid": cid, "match_join": {"match_id": match_id}})

func leave_match(match_id: String) -> void:
	var cid := str(_cid_counter)
	_cid_counter += 1
	_pending_cids[cid] = "match_leave"
	_send_json({"cid": cid, "match_leave": {"match_id": match_id}})

func send_match_state(match_id: String, op_code: int, payload: Dictionary) -> void:
	if not is_socket_connected():
		return
	var json_str := JSON.stringify(payload)
	var b64 := Marshalls.utf8_to_base64(json_str)
	_send_json({
		"match_data_send": {
			"match_id": match_id,
			"op_code": op_code,
			"data": b64,
		}
	})

func _send_json(msg: Dictionary) -> void:
	if _ws == null or _ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	_ws.send_text(JSON.stringify(msg))

func _process(_delta: float) -> void:
	if _ws == null:
		return
	var state := _ws.get_ready_state()
	if state == WebSocketPeer.STATE_CLOSED and not _was_connecting and not _is_open:
		return

	_ws.poll()
	state = _ws.get_ready_state()

	if state == WebSocketPeer.STATE_OPEN:
		if not _is_open:
			_is_open = true
			_was_connecting = false
			emit_signal("socket_connected")
		while _ws.get_available_packet_count() > 0:
			var pkt := _ws.get_packet()
			if _ws.was_string_packet():
				_handle_message(pkt.get_string_from_utf8())
	elif state == WebSocketPeer.STATE_CLOSED:
		var was_active := _is_open or _was_connecting
		_is_open = false
		_was_connecting = false
		if was_active:
			emit_signal("socket_closed", _ws.get_close_code(), _ws.get_close_reason())

func _handle_message(raw: String) -> void:
	var parsed = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return
	var msg: Dictionary = parsed

	if msg.has("error"):
		var err_obj: Dictionary = msg["error"]
		emit_signal("socket_error", String(err_obj.get("message", "Erro WebSocket")))
		return

	if msg.has("match"):
		emit_signal("match_joined", msg["match"])
		return

	if msg.has("match_data"):
		var md: Dictionary = msg["match_data"]
		var op_code := int(md.get("op_code", 0))
		var b64 := String(md.get("data", ""))
		var decoded_str := Marshalls.base64_to_utf8(b64) if not b64.is_empty() else "{}"
		var payload = JSON.parse_string(decoded_str)
		if not (payload is Dictionary):
			payload = {}
		var sender: Dictionary = md.get("presence", {})
		emit_signal("match_data_received", op_code, payload, sender)
		return

	if msg.has("match_presence_event"):
		var pe: Dictionary = msg["match_presence_event"]
		emit_signal("match_presence_received", pe.get("joins", []), pe.get("leaves", []))
