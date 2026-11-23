extends Node

const OP_PLAYER_READY := 1
const OP_START_MATCH := 2
const OP_SUBMIT_ANSWER := 3
const OP_USE_LIFELINE := 4
const OP_PLAYER_REACTION := 5
const OP_UPDATE_LOADOUT := 6
const OP_PLAY_AGAIN := 7
const OP_FILL_BOTS := 8
const OP_UPDATE_MATCH_SETTINGS := 9

const OP_LOBBY_STATE := 10
const OP_MATCH_STARTED := 11
const OP_QUESTION_PUSH := 12
const OP_TIMER_SYNC := 13
const OP_ANSWER_LOCKED := 14
const OP_LIFELINE_RESULT := 15
const OP_QUESTION_REVEAL := 16
const OP_ROUND_SCOREBOARD := 17
const OP_MATCH_ENDED := 18
const OP_PLAYER_CONNECTION := 19
const OP_ERROR_NOTICE := 20

var _rest: NakamaClient
var _socket: NakamaSocketClient
var session_token: String = ""
var _reconnect_timer: Timer
var _last_match_id: String = ""
var _intentional_leave: bool = false

func _ready() -> void:
	_rest = NakamaClient.new()
	add_child(_rest)

	_socket = NakamaSocketClient.new()
	add_child(_socket)

	_socket.socket_connected.connect(_on_socket_connected)
	_socket.socket_closed.connect(_on_socket_closed)
	_socket.socket_error.connect(_on_socket_error)
	_socket.match_joined.connect(_on_match_joined)
	_socket.match_data_received.connect(_on_match_data_received)

	_reconnect_timer = Timer.new()
	_reconnect_timer.one_shot = true
	_reconnect_timer.wait_time = 2.5
	_reconnect_timer.timeout.connect(_attempt_reconnect)
	add_child(_reconnect_timer)

func connect_and_authenticate(custom_username: String = "") -> Dictionary:
	var uname := custom_username if not custom_username.is_empty() else GameState.username
	# Pass empty username on device auth so Nakama guarantees a unique handle; display name is stored in profile.
	var auth := await _rest.authenticate_device(GameState.device_id, "")
	if not bool(auth.get("ok", false)):
		GameState.is_authenticated = false
		GameState.emit_signal("connection_status_changed", false, String(auth.get("error", "Offline")))
		return auth

	var data: Dictionary = auth.get("data", {})
	session_token = String(data.get("token", ""))
	GameState.is_authenticated = not session_token.is_empty()

	var acc := await _rest.get_account(session_token)
	if bool(acc.get("ok", false)):
		var user: Dictionary = acc.get("data", {}).get("user", {})
		GameState.user_id = String(user.get("id", ""))
		if GameState.username == "Jogador" and not String(user.get("display_name", "")).is_empty():
			GameState.username = String(user.get("display_name", ""))
		elif not custom_username.is_empty():
			GameState.username = uname
		GameState.save_identity()

	_socket.connect_to_server(session_token)
	await refresh_profile()
	GameState.emit_signal("connection_status_changed", true, "Conectado")
	return {"ok": true}

func authenticate_email(email: String, password: String, uname: String, create: bool) -> Dictionary:
	var auth := await _rest.authenticate_email(email, password, uname, create)
	if not bool(auth.get("ok", false)):
		return auth
	session_token = String(auth.get("data", {}).get("token", ""))
	GameState.is_authenticated = not session_token.is_empty()
	var acc := await _rest.get_account(session_token)
	if bool(acc.get("ok", false)):
		var user: Dictionary = acc.get("data", {}).get("user", {})
		GameState.user_id = String(user.get("id", ""))
		GameState.username = String(user.get("username", uname))
		GameState.save_identity()
	_socket.connect_to_server(session_token)
	await refresh_profile()
	GameState.emit_signal("connection_status_changed", true, "Conectado")
	return {"ok": true}

func is_online() -> bool:
	return GameState.is_authenticated and _socket.is_socket_connected()

func refresh_profile() -> Dictionary:
	if session_token.is_empty():
		return {"ok": false, "error": "Não autenticado"}
	var res := await _rest.call_rpc(session_token, "get_player_profile", {"username": GameState.username})
	if bool(res.get("ok", false)) and res.get("data", {}) is Dictionary:
		GameState.set_profile_data(res["data"])
	return res

func save_loadout(equipped: Dictionary, new_username: String = "") -> Dictionary:
	GameState.profile["equipped"] = equipped.duplicate(true)
	if not new_username.is_empty():
		GameState.username = new_username
		GameState.profile["username"] = new_username
	GameState.save_identity()
	GameState.emit_signal("profile_updated")

	if not GameState.current_match_id.is_empty() and _socket.is_socket_connected():
		_socket.send_match_state(GameState.current_match_id, OP_UPDATE_LOADOUT, {"equipped": equipped, "username": GameState.username})

	if session_token.is_empty():
		return {"ok": false, "error": "Offline"}
	var res := await _rest.call_rpc(session_token, "update_loadout", {"equipped": equipped, "username": GameState.username})
	if bool(res.get("ok", false)) and res.get("data", {}) is Dictionary:
		GameState.set_profile_data(res["data"])
	return res

func buy_shop_item(category: String, item_id: String) -> Dictionary:
	if session_token.is_empty():
		return GameState.buy_offline_item(category, item_id)
	var res := await _rest.call_rpc(session_token, "buy_shop_item", {"category": category, "item_id": item_id})
	if bool(res.get("ok", false)) and res.get("data", {}) is Dictionary:
		var d: Dictionary = res["data"]
		if bool(d.get("ok", true)) and d.has("profile"):
			GameState.set_profile_data(d["profile"])
		elif d.has("error"):
			return {"ok": false, "error": String(d["error"])}
	return res

func create_room(mode: String, is_private: bool, max_players: int = 8, category: String = "Todas", question_count: int = 0, time_limit: int = 0) -> Dictionary:
	if session_token.is_empty():
		var auth := await connect_and_authenticate()
		if not bool(auth.get("ok", false)):
			return auth
	var res := await _rest.call_rpc(session_token, "create_room", {
		"mode": mode,
		"is_private": is_private,
		"max_players": max_players,
		"category": category,
		"question_count": question_count,
		"time_limit": time_limit,
		"equipped": GameState.get_equipped(),
	})
	if not bool(res.get("ok", false)):
		return res
	var d: Dictionary = res.get("data", {})
	if d.has("error"):
		return {"ok": false, "error": String(d["error"])}
	_enter_match_id(String(d.get("match_id", "")), String(d.get("code", "")), mode, is_private)
	return {"ok": true, "data": d}

func join_room_by_code(code: String) -> Dictionary:
	if session_token.is_empty():
		var auth := await connect_and_authenticate()
		if not bool(auth.get("ok", false)):
			return auth
	var clean_code := code.strip_edges().to_upper()
	var res := await _rest.call_rpc(session_token, "join_room_by_code", {"code": clean_code})
	if not bool(res.get("ok", false)):
		return res
	var d: Dictionary = res.get("data", {})
	if not bool(d.get("ok", false)):
		return {"ok": false, "error": String(d.get("error", "Sala não encontrada"))}
	_enter_match_id(
		String(d.get("match_id", "")),
		String(d.get("code", clean_code)),
		String(d.get("mode", "classic")),
		bool(d.get("is_private", false))
	)
	return {"ok": true, "data": d}

func find_or_join_public_room(mode: String = "classic", category: String = "Todas") -> Dictionary:
	if session_token.is_empty():
		var auth := await connect_and_authenticate()
		if not bool(auth.get("ok", false)):
			return auth
	var res := await _rest.call_rpc(session_token, "quick_match", {"mode": mode, "category": category, "equipped": GameState.get_equipped()})
	if not bool(res.get("ok", false)):
		return res
	var d: Dictionary = res.get("data", {})
	if not bool(d.get("ok", false)):
		return {"ok": false, "error": String(d.get("error", "Erro ao buscar partida"))}
	_enter_match_id(String(d.get("match_id", "")), String(d.get("code", "")), String(d.get("mode", mode)), false)
	return {"ok": true, "data": d}

func list_public_rooms() -> Dictionary:
	if session_token.is_empty():
		return {"ok": false, "rooms": []}
	return await _rest.call_rpc(session_token, "list_public_rooms", {})

func fetch_match_history() -> Array:
	if session_token.is_empty():
		return []
	var res := await _rest.call_rpc(session_token, "get_match_history", {})
	if bool(res.get("ok", false)) and res.get("data", {}) is Dictionary:
		GameState.match_history = res["data"].get("history", [])
	return GameState.match_history

func fetch_rankings() -> Dictionary:
	if session_token.is_empty():
		return {"global": [], "friends": []}
	var res := await _rest.call_rpc(session_token, "get_rankings", {})
	if bool(res.get("ok", false)) and res.get("data", {}) is Dictionary:
		var d: Dictionary = res["data"]
		GameState.global_ranking = d.get("global", [])
		GameState.friends_ranking = d.get("friends", [])
		return d
	return {"global": [], "friends": []}

func _enter_match_id(match_id: String, code: String, mode: String, is_private: bool) -> void:
	_intentional_leave = false
	GameState.is_training_mode = false
	GameState.current_match_id = match_id
	GameState.current_room_code = code
	GameState.current_mode = mode
	GameState.current_is_private = is_private
	_last_match_id = match_id
	if _socket.is_socket_connected():
		_socket.join_match(match_id)
	else:
		_socket.connect_to_server(session_token)

func leave_current_match() -> void:
	_intentional_leave = true
	if not GameState.current_match_id.is_empty() and _socket.is_socket_connected():
		_socket.leave_match(GameState.current_match_id)
	_last_match_id = ""
	GameState.reset_match_runtime()

func send_start_match() -> void:
	_socket.send_match_state(GameState.current_match_id, OP_START_MATCH, {})

func send_answer(question_index: int, choice_index: int) -> void:
	_socket.send_match_state(GameState.current_match_id, OP_SUBMIT_ANSWER, {
		"question_index": question_index,
		"choice_index": choice_index,
	})

func send_use_lifeline(question_index: int, lifeline: String) -> void:
	_socket.send_match_state(GameState.current_match_id, OP_USE_LIFELINE, {
		"question_index": question_index,
		"lifeline": lifeline,
	})

func send_reaction(anim_name: String) -> void:
	_socket.send_match_state(GameState.current_match_id, OP_PLAYER_REACTION, {"anim": anim_name})

func send_play_again() -> void:
	_socket.send_match_state(GameState.current_match_id, OP_PLAY_AGAIN, {})

func send_fill_bots(target_count: int = 4) -> void:
	_socket.send_match_state(GameState.current_match_id, OP_FILL_BOTS, {"target_count": target_count})

func send_update_match_settings(settings: Dictionary) -> void:
	_socket.send_match_state(GameState.current_match_id, OP_UPDATE_MATCH_SETTINGS, settings)

func _on_socket_connected() -> void:
	GameState.emit_signal("connection_status_changed", true, "Conectado em tempo real")
	if not _last_match_id.is_empty() and not _intentional_leave:
		_socket.join_match(_last_match_id)

func _on_socket_closed(_code: int, _reason: String) -> void:
	GameState.emit_signal("connection_status_changed", false, "Reconectando...")
	if not _intentional_leave and GameState.is_authenticated and not session_token.is_empty():
		_reconnect_timer.start()

func _on_socket_error(msg: String) -> void:
	GameState.emit_signal("connection_status_changed", false, msg)

func _attempt_reconnect() -> void:
	if not _intentional_leave and not session_token.is_empty():
		_socket.connect_to_server(session_token)

func _on_match_joined(_info: Dictionary) -> void:
	_socket.send_match_state(GameState.current_match_id, OP_UPDATE_LOADOUT, {
		"equipped": GameState.get_equipped(),
		"username": GameState.username,
	})

func _on_match_data_received(op_code: int, data: Dictionary, _sender: Dictionary) -> void:
	match op_code:
		OP_LOBBY_STATE:
			GameState.current_room_code = String(data.get("code", GameState.current_room_code))
			GameState.current_mode = String(data.get("mode", GameState.current_mode))
			if data.has("category"):
				GameState.selected_category = String(data.get("category", "Todas"))
			if data.has("question_count"):
				GameState.custom_question_count = int(data.get("question_count", 0))
			if data.has("time_limit"):
				GameState.custom_time_limit = int(data.get("time_limit", 0))
			if data.has("max_players"):
				GameState.custom_max_players = int(data.get("max_players", 8))
			if data.has("is_private"):
				GameState.current_is_private = bool(data.get("is_private", GameState.current_is_private))
			GameState.host_user_id = String(data.get("host_id", ""))
			GameState.lobby_players = data.get("players", [])
			GameState.emit_signal("lobby_updated")
		OP_MATCH_STARTED:
			GameState.current_mode = String(data.get("mode", GameState.current_mode))
			GameState.lobby_players = data.get("players", GameState.lobby_players)
			SceneRouter.navigate_to("match_stage")
		OP_QUESTION_PUSH:
			for lp in GameState.lobby_players:
				if lp is Dictionary:
					lp["answered"] = false
			GameState.current_question = data
			GameState.emit_signal("match_question_received", data)
		OP_TIMER_SYNC:
			GameState.emit_signal(
				"match_timer_updated",
				float(data.get("time_left", 0.0)),
				float(data.get("max_time", 15.0)),
				int(data.get("answered_count", 0)),
				int(data.get("total_players", 1))
			)
		OP_ANSWER_LOCKED:
			GameState.emit_signal("match_answer_locked", int(data.get("choice_index", -1)))
		OP_LIFELINE_RESULT:
			GameState.emit_signal("match_lifeline_received", data)
		OP_QUESTION_REVEAL:
			GameState.last_reveal = data
			GameState.emit_signal("match_reveal_received", data)
		OP_ROUND_SCOREBOARD:
			GameState.last_scoreboard = data
			var st_list: Array = data.get("standings", [])
			if not st_list.is_empty():
				var by_uid := {}
				for st_item in st_list:
					if st_item is Dictionary:
						by_uid[String(st_item.get("user_id", ""))] = st_item
				for lp in GameState.lobby_players:
					if lp is Dictionary:
						var luid := String(lp.get("user_id", ""))
						if by_uid.has(luid):
							var src: Dictionary = by_uid[luid]
							lp["score"] = int(src.get("score", lp.get("score", 0)))
							lp["correct"] = int(src.get("correct", lp.get("correct", 0)))
							lp["wrong"] = int(src.get("wrong", lp.get("wrong", 0)))
							lp["streak"] = int(src.get("streak", lp.get("streak", 0)))
							lp["lives"] = int(src.get("lives", lp.get("lives", 3)))
						lp["answered"] = false
			GameState.emit_signal("match_scoreboard_received", data)
		OP_MATCH_ENDED:
			GameState.last_match_end = data
			GameState.emit_signal("match_ended_received", data)
			refresh_profile()
		OP_PLAYER_CONNECTION:
			GameState.lobby_players = data.get("players", GameState.lobby_players)
			GameState.emit_signal("lobby_updated")
		OP_PLAYER_REACTION:
			GameState.emit_signal("player_reaction_received", String(data.get("user_id", "")), String(data.get("anim", "Celebrate")))
		OP_ERROR_NOTICE:
			GameState.emit_signal("server_error_received", String(data.get("message", "Erro no servidor")))
