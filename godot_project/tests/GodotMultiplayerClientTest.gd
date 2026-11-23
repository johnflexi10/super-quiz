extends Node

## Real two-process Godot multiplayer test runner.
## Launch Process 1 with: -- --role=host --coord=<path>
## Launch Process 2 with: -- --role=guest --coord=<path>

var _role: String = "host"
var _coord_path: String = ""
var _questions_seen: int = 0
var _reveals_seen: int = 0
var _match_ended: bool = false

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--role="):
			_role = arg.substr(7)
		elif arg.begins_with("--coord="):
			_coord_path = arg.substr(8)

	# Isolate identity per test role so both Godot clients are distinct real accounts
	GameState.device_id = "godot_real_%s_%d" % [_role, Time.get_ticks_usec()]
	GameState.username = "GodotHost" if _role == "host" else "GodotGuest"

	GameState.lobby_updated.connect(_on_lobby_updated)
	GameState.match_question_received.connect(_on_question_received)
	GameState.match_reveal_received.connect(_on_reveal_received)
	GameState.match_ended_received.connect(_on_match_ended)

	call_deferred("_run_client")

func _run_client() -> void:
	var auth := await NetworkManager.connect_and_authenticate(GameState.username)
	if not bool(auth.get("ok", false)):
		printerr("[%s] Auth failed: %s" % [_role, str(auth)])
		get_tree().quit(1)
		return

	# Wait for WebSocket open
	var wait_ws := 0
	while not NetworkManager.is_online() and wait_ws < 40:
		await get_tree().create_timer(0.1).timeout
		wait_ws += 1
	if not NetworkManager.is_online():
		printerr("[%s] WebSocket failed to connect" % _role)
		get_tree().quit(1)
		return

	if _role == "host":
		var res := await NetworkManager.create_room("blitz", true, 4)
		if not bool(res.get("ok", false)):
			printerr("[host] create_room failed: %s" % str(res))
			get_tree().quit(1)
			return
		var code := String(res["data"]["code"])
		print("[host] Created room code: ", code)
		var f := FileAccess.open(_coord_path, FileAccess.WRITE)
		f.store_string(code)
		f.close()
	else:
		var code := ""
		for _i in range(80):
			if FileAccess.file_exists(_coord_path):
				code = FileAccess.get_file_as_string(_coord_path).strip_edges()
				if not code.is_empty():
					break
			await get_tree().create_timer(0.25).timeout
		if code.is_empty():
			printerr("[guest] Timed out waiting for room code")
			get_tree().quit(1)
			return
		var res := await NetworkManager.join_room_by_code(code)
		if not bool(res.get("ok", false)):
			printerr("[guest] join_room_by_code failed: %s" % str(res))
			get_tree().quit(1)
			return
		print("[guest] Joined room code: ", code)

	# Safety timeout
	await get_tree().create_timer(45.0).timeout
	if not _match_ended:
		printerr("[%s] Match timed out before ending! q=%d r=%d" % [_role, _questions_seen, _reveals_seen])
		get_tree().quit(1)

func _on_lobby_updated() -> void:
	if _role == "host" and GameState.lobby_players.size() >= 2 and _questions_seen == 0:
		print("[host] Both real Godot clients in lobby! Starting Blitz match...")
		NetworkManager.send_start_match()

func _on_question_received(q: Dictionary) -> void:
	_questions_seen += 1
	var q_idx := int(q.get("question_index", 0))
	var choice := (q_idx % 4) if _role == "host" else ((q_idx + 2) % 4)
	print("[%s] Received Q%d: '%s' -> answering choice %d" % [_role, q_idx + 1, String(q.get("prompt", "")), choice])
	await get_tree().create_timer(0.2).timeout
	NetworkManager.send_answer(q_idx, choice)

func _on_reveal_received(rev: Dictionary) -> void:
	_reveals_seen += 1
	print("[%s] Reveal Q%d -> correct=%d" % [_role, _reveals_seen, int(rev.get("correct_index", -1))])

func _on_match_ended(end_data: Dictionary) -> void:
	_match_ended = true
	var standings: Array = end_data.get("standings", [])
	print("[%s] MATCH ENDED! Standings count=%d" % [_role, standings.size()])
	if standings.size() != 2 or _questions_seen != 5 or _reveals_seen != 5:
		printerr("[%s] Unexpected counts: q=%d r=%d s=%d" % [_role, _questions_seen, _reveals_seen, standings.size()])
		get_tree().quit(1)
		return
	NetworkManager.leave_current_match()
	get_tree().quit(0)
