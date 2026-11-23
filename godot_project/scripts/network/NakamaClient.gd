class_name NakamaClient
extends Node

## Lightweight, cross-platform Nakama REST client using Godot HTTPRequest.

func authenticate_device(device_id: String, username: String = "") -> Dictionary:
	var path := "/v2/account/authenticate/device?create=true"
	if not username.is_empty():
		path += "&username=%s" % username.uri_encode()
	return await _request_json(HTTPClient.METHOD_POST, path, {"id": device_id}, false, "")

func authenticate_email(email: String, password: String, username: String = "", create: bool = true) -> Dictionary:
	var path := "/v2/account/authenticate/email?create=%s" % ("true" if create else "false")
	if not username.is_empty():
		path += "&username=%s" % username.uri_encode()
	return await _request_json(HTTPClient.METHOD_POST, path, {"email": email, "password": password}, false, "")

func get_account(token: String) -> Dictionary:
	return await _request_json(HTTPClient.METHOD_GET, "/v2/account", null, true, token)

func call_rpc(token: String, rpc_id: String, payload: Dictionary = {}) -> Dictionary:
	var path := "/v2/rpc/%s?unwrap" % rpc_id.uri_encode()
	return await _request_json(HTTPClient.METHOD_POST, path, payload, true, token)

func _request_json(method: int, path: String, body_data: Variant, use_bearer: bool, token: String) -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = 10.0
	add_child(http)

	var url := SettingsManager.get_http_base_url() + path
	var headers := PackedStringArray(["Content-Type: application/json", "Accept: application/json"])
	if use_bearer:
		headers.append("Authorization: Bearer %s" % token)
	else:
		var basic := Marshalls.utf8_to_base64("%s:" % SettingsManager.server_key)
		headers.append("Authorization: Basic %s" % basic)

	var body_str := ""
	if body_data != null:
		body_str = JSON.stringify(body_data)

	var err := http.request(url, headers, method, body_str)
	if err != OK:
		http.queue_free()
		return {"ok": false, "code": 0, "error": "Falha ao iniciar requisição HTTP (%d)" % err}

	var result: Array = await http.request_completed
	http.queue_free()

	var req_result: int = result[0]
	var status_code: int = result[1]
	var raw_bytes: PackedByteArray = result[3]
	var text := raw_bytes.get_string_from_utf8()

	if req_result != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "code": status_code, "error": "Sem conexão com o servidor (%d)" % req_result}

	var parsed: Variant = {}
	if not text.is_empty():
		var json := JSON.new()
		if json.parse(text) == OK:
			parsed = json.data
		else:
			parsed = {"raw": text}

	if status_code >= 200 and status_code < 300:
		return {"ok": true, "code": status_code, "data": parsed}

	var err_msg := "Erro HTTP %d" % status_code
	if parsed is Dictionary and parsed.has("message"):
		err_msg = String(parsed["message"])
	return {"ok": false, "code": status_code, "error": err_msg, "data": parsed}
