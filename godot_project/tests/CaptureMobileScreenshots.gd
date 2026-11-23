extends Node

const OUT_DIR := "C:/Users/felix/.gemini/antigravity/brain/4f3a4c07-2a48-4f3a-bc93-8dac466dbb31"

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var win := get_window()
	win.size = Vector2i(960, 440)
	var shell := (load("res://scenes/main/AppShell.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(shell)
	await _wait_frames(10)

	var stage := shell.get_node("Stage3D") as StageController

	await SceneRouter.navigate_to("splash", false)
	stage.set_camera_mode(StageController.CameraMode.SPLASH, true)
	await _wait_frames(20)
	_save_shot("mobile_v3_splash.png")

	await SceneRouter.navigate_to("main_menu", false)
	stage.set_camera_mode(StageController.CameraMode.MENU, true)
	await _wait_frames(26)
	_save_shot("mobile_v3_land_menu.png")

	var menu_node := shell.get_node("UILayer/ScreenContainer").get_child(0)
	menu_node.call("_open_mode_modal", "training", "TREINAMENTO SOLO")
	await _wait_frames(18)
	_save_shot("mobile_v3_menu_modal.png")

	if not GameState.profile.has("equipped") or typeof(GameState.profile["equipped"]) != TYPE_DICTIONARY:
		GameState.profile["equipped"] = {}
	GameState.profile["equipped"]["character_id"] = "char_luna"
	await SceneRouter.navigate_to("character_select", false)
	stage.set_camera_mode(StageController.CameraMode.CHAR_SELECT, true)
	await _wait_frames(24)
	_save_shot("mobile_v3_char_select.png")

	await SceneRouter.navigate_to("shop", false)
	stage.set_camera_mode(StageController.CameraMode.CHAR_SELECT, true)
	await _wait_frames(26)
	_save_shot("mobile_v3_shop.png")

	await SceneRouter.navigate_to("profile", false)
	stage.set_camera_mode(StageController.CameraMode.MENU, true)
	await _wait_frames(24)
	_save_shot("mobile_v3_profile.png")

	GameState.current_room_code = "4827"
	GameState.current_mode = "classic"
	GameState.host_user_id = "p1"
	GameState.user_id = "p1"
	GameState.lobby_players = [
		{"user_id": "p1", "username": "SuperJogadorPro99", "score": 255, "correct": 2, "wrong": 0, "streak": 2, "lives": 3, "answered": true, "connected": true, "equipped": {"character_id": "char_leo", "hat_id": "hat_crown"}},
		{"user_id": "bot_luna", "username": "Luna (Bot)", "score": 230, "correct": 2, "wrong": 0, "streak": 2, "lives": 3, "answered": true, "connected": true, "equipped": {"character_id": "char_luna"}},
		{"user_id": "bot_rafa", "username": "Rafa7 (Bot)", "score": 121, "correct": 1, "wrong": 1, "streak": 0, "lives": 3, "answered": false, "connected": true, "equipped": {"character_id": "char_rafa"}},
		{"user_id": "bot_mika", "username": "Mika (Bot)", "score": 189, "correct": 2, "wrong": 0, "streak": 1, "lives": 3, "answered": true, "connected": true, "equipped": {"character_id": "char_mika"}},
	]
	await SceneRouter.navigate_to("lobby", false)
	stage.set_camera_mode(StageController.CameraMode.LOBBY, true)
	await _wait_frames(24)
	_save_shot("mobile_v3_lobby.png")

	GameState.current_question = {
		"question_index": 2,
		"total_questions": 10,
		"category": "Animais",
		"prompt": "Qual é o animal que mia?",
		"options": [
			"O animal que late quando está feliz.",
			"Aquele que possui quatro patas e não paga aluguel.",
			"O gato.",
			"O animal que aparece quando você abre uma lata de sardinha."
		],
		"time_limit": 15.0,
		"lifelines_remaining": {"5050": 1, "audience": 1, "skip": 1}
	}
	await SceneRouter.navigate_to("question", false)
	stage.set_camera_mode(StageController.CameraMode.QUESTION, true)
	stage.update_stage_players(GameState.lobby_players)
	await _wait_frames(24)
	_save_shot("mobile_v3_question.png")

	GameState.last_reveal = {
		"correct_index": 1,
		"correct_text": "Lavar com água e sabão",
		"explanation": "Lavar as mãos com água e sabão previne doenças.",
		"player_results": [
			{"user_id": "p1", "username": "SuperJogadorPro99", "score": 255, "correct": true, "skipped": false, "points_gained": 130},
			{"user_id": "bot_luna", "username": "Luna (Bot)", "score": 230, "correct": true, "skipped": false, "points_gained": 130},
			{"user_id": "bot_rafa", "username": "Rafa7 (Bot)", "score": 121, "correct": false, "skipped": false, "points_gained": 0},
			{"user_id": "bot_mika", "username": "Mika (Bot)", "score": 189, "correct": true, "skipped": false, "points_gained": 119},
		]
	}
	await SceneRouter.navigate_to("answer_reveal", false)
	stage.set_camera_mode(StageController.CameraMode.REVEAL, true)
	await _wait_frames(38)
	_save_shot("mobile_v3_reveal.png")

	GameState.last_match_end = {
		"mode": "classic",
		"is_training": false,
		"standings": GameState.lobby_players,
		"xp_earned": 120,
		"coins_earned": 95
	}
	await SceneRouter.navigate_to("podium", false)
	var pod := shell.get_node("UILayer/ScreenContainer").get_child(0)
	pod.call("reveal_final_scoreboard")
	stage.set_camera_mode(StageController.CameraMode.PODIUM, true)
	await _wait_frames(30)
	_save_shot("mobile_v3_podium.png")

	shell.queue_free()
	await _wait_frames(2)
	get_tree().quit(0)

func _wait_frames(n: int) -> void:
	for _i in range(n):
		await get_tree().process_frame

func _save_shot(fname: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s" % [OUT_DIR, fname])
	print("[MOBILE SHOT] ", fname, " ", img.get_size())
