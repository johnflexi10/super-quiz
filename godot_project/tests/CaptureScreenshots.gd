extends Node

const OUT_DIR := "C:/Users/felix/.gemini/antigravity/brain/c0888a1e-0feb-4f89-88d9-df9de14c4432"

func _ready() -> void:
	call_deferred("_capture_all")

func _capture_all() -> void:
	var shell := (load("res://scenes/main/AppShell.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(shell)
	await _wait_frames(8)

	var stage := shell.get_node("Stage3D") as StageController

	# 1. Splash
	await SceneRouter.navigate_to("splash", false)
	stage.set_camera_mode(StageController.CameraMode.SPLASH, true)
	await _wait_frames(20)
	_save_shot("preview_01_splash.png")

	# 2. Main Menu + ModeModal
	await SceneRouter.navigate_to("main_menu", false)
	stage.set_camera_mode(StageController.CameraMode.MENU, true)
	await _wait_frames(26)
	_save_shot("preview_02_menu.png")
	var menu_node := shell.get_node("UILayer/ScreenContainer").get_child(0)
	menu_node.call("_open_mode_modal", "training", "TREINAMENTO SOLO — Modalidade")
	await _wait_frames(20)
	_save_shot("preview_full_menu_modal.png")

	# 2b. Character Select (Front, Back View via Touch/Flip, and Items Verification!)
	if not GameState.profile.has("equipped") or typeof(GameState.profile["equipped"]) != TYPE_DICTIONARY:
		GameState.profile["equipped"] = {}
	GameState.profile["equipped"] = {
		"character_id": "char_luna",
		"outfit_id": "outfit_default",
		"hair_id": "hair_default",
		"hat_id": "none",
		"glasses_id": "none",
	}
	await SceneRouter.navigate_to("character_select", false)
	stage.set_camera_mode(StageController.CameraMode.CHAR_SELECT, true)
	await _wait_frames(24)
	_save_shot("preview_05_char_select.png")

	# Tap character to rotate 180 degrees and view the BACK!
	var cs_node := shell.get_node("UILayer/ScreenContainer").get_child(0)
	cs_node.call("_toggle_back_view")
	await _wait_frames(28)
	_save_shot("preview_char_back_view.png")

	# Verify Glasses + Hat + Coordinated Outfit combinations across all 4 characters!
	# Combo 1: Rafa7 + Coroa do Campeão + Óculos VIP Escuros + Visual Original
	GameState.profile["equipped"] = {
		"character_id": "char_rafa",
		"outfit_id": "outfit_default",
		"hair_id": "hair_default",
		"hat_id": "hat_crown",
		"glasses_id": "glasses_shades",
	}
	GameState.emit_signal("profile_updated")
	stage.reset_hero_rotation(14.0)
	await _wait_frames(22)
	_save_shot("preview_char_items_test.png")

	# Combo 2: Luna + Cartola de Gala + Óculos Gênio + Estilo Esmeralda + Loiro Estrela
	GameState.profile["equipped"] = {
		"character_id": "char_luna",
		"outfit_id": "outfit_emerald",
		"hair_id": "hair_gold",
		"hat_id": "hat_tophat",
		"glasses_id": "glasses_nerd",
	}
	GameState.emit_signal("profile_updated")
	stage.reset_hero_rotation(14.0)
	await _wait_frames(22)
	_save_shot("preview_items_luna_nerd_tophat.png")

	# Combo 3: Léo + Boné Neon + Óculos Estrela + Edição Ouro VIP
	GameState.profile["equipped"] = {
		"character_id": "char_leo",
		"outfit_id": "outfit_gold_vip",
		"hair_id": "hair_default",
		"hat_id": "hat_cap",
		"glasses_id": "glasses_star",
	}
	GameState.emit_signal("profile_updated")
	stage.reset_hero_rotation(14.0)
	await _wait_frames(22)
	_save_shot("preview_items_leo_cap_star.png")

	# Combo 4: Mika + Auréola Dourada + Óculos VIP Escuros + Terno Azul Real + Rosa Pop
	GameState.profile["equipped"] = {
		"character_id": "char_mika",
		"outfit_id": "outfit_royal_blue",
		"hair_id": "hair_pink",
		"hat_id": "hat_halo",
		"glasses_id": "glasses_shades",
	}
	await SceneRouter.navigate_to("shop", false)
	stage.set_camera_mode(StageController.CameraMode.SHOP, true)
	await _wait_frames(28)
	_save_shot("preview_full_shop.png")

	await SceneRouter.navigate_to("profile", false)
	stage.set_camera_mode(StageController.CameraMode.PROFILE, true)
	await _wait_frames(24)
	_save_shot("preview_full_profile.png")

	await SceneRouter.navigate_to("loading", false)
	await _wait_frames(24)
	_save_shot("preview_full_loading.png")

	# 3. Multiplayer Lobby (4 distinct stylized players on pedestals)
	GameState.current_room_code = "4827"
	GameState.current_mode = "classic"
	GameState.host_user_id = "p1"
	GameState.user_id = "p1"
	GameState.lobby_players = [
		{"user_id": "p1", "username": "SuperJogadorPro99", "score": 255, "correct": 2, "wrong": 0, "streak": 2, "lives": 3, "answered": true, "connected": true, "equipped": {"character_id": "char_leo", "hat_id": "hat_crown", "glasses_id": "none", "outfit_id": "outfit_default", "hair_id": "hair_default"}},
		{"user_id": "bot_luna", "username": "Luna (Bot)", "score": 230, "correct": 2, "wrong": 0, "streak": 2, "lives": 3, "answered": true, "connected": true, "equipped": {"character_id": "char_luna", "hat_id": "none", "glasses_id": "none", "outfit_id": "outfit_default", "hair_id": "hair_default"}},
		{"user_id": "bot_rafa", "username": "Rafa7 (Bot)", "score": 121, "correct": 1, "wrong": 1, "streak": 0, "lives": 3, "answered": false, "connected": true, "equipped": {"character_id": "char_rafa", "hat_id": "none", "glasses_id": "glasses_shades", "outfit_id": "outfit_default", "hair_id": "hair_default"}},
		{"user_id": "bot_mika", "username": "Mika (Bot)", "score": 189, "correct": 2, "wrong": 0, "streak": 1, "lives": 3, "answered": true, "connected": true, "equipped": {"character_id": "char_mika", "hat_id": "none", "glasses_id": "none", "outfit_id": "outfit_default", "hair_id": "hair_default"}},
	]
	await SceneRouter.navigate_to("lobby", false)
	stage.set_camera_mode(StageController.CameraMode.LOBBY, true)
	await _wait_frames(24)
	_save_shot("preview_03_lobby.png")

	# 4. Question Screen (with Audience Poll bars!)
	GameState.current_question = {
		"question_index": 2,
		"total_questions": 10,
		"category": "Animais",
		"prompt": "Qual é o animal doméstico famoso por fazer 'miau'?",
		"options": [
			"O bicho peludo que late toda vez que toca a campainha",
			"O pássaro colorido que repete o nome do vizinho na varanda",
			"Aquele que tem quatro patas, bigodes e é chamado de gato",
			"O peixinho laranja que faz bolhas redondas no aquário"
		],
		"time_limit": 15.0,
		"lifelines_remaining": {"5050": 1, "audience": 1, "skip": 1}
	}
	await SceneRouter.navigate_to("question", false)
	stage.set_camera_mode(StageController.CameraMode.QUESTION, true)
	stage.update_stage_players(GameState.lobby_players)
	var q_screen := shell.get_node("UILayer/ScreenContainer").get_child(0)
	q_screen.call("apply_lifeline_result", {"lifeline": "audience", "votes": [12, 18, 62, 8], "lifelines_remaining": {"5050": 1, "audience": 0, "skip": 1}})
	await _wait_frames(38)
	_save_shot("preview_09_telao_desktop.png")

	# 4a1b. 50:50 Lifeline on 3D Backdrop Telão (spinning 50:50 emblem + slashed wrong options!)
	q_screen.call("display_question", GameState.current_question)
	await _wait_frames(4)
	q_screen.call("apply_lifeline_result", {"lifeline": "5050", "removed_indices": [0, 3], "lifelines_remaining": {"5050": 0, "audience": 1, "skip": 1}})
	await _wait_frames(22)
	_save_shot("preview_lifeline_5050.png")

	# 4a1c. Skip Lifeline on 3D Backdrop Telão (PULOU! + purple banner!)
	q_screen.call("display_question", GameState.current_question)
	await _wait_frames(4)
	q_screen.call("apply_lifeline_result", {"lifeline": "skip", "lifelines_remaining": {"5050": 1, "audience": 1, "skip": 0}})
	await _wait_frames(22)
	_save_shot("preview_lifeline_skip.png")
	stage.hide_lifeline_jumbotron(true)

	# 4a2. Survival Mode Question (Crimson Red / Fire Orange 3D Arena & UI!)
	GameState.current_mode = "survival"
	stage.set_camera_mode(StageController.CameraMode.QUESTION, true)
	q_screen.call("display_question", GameState.current_question)
	await _wait_frames(20)
	_save_shot("preview_survival_mode.png")

	# 4a3. Blitz Mode Question (Laser Violet / Neon Lime 3D Arena & UI!)
	GameState.current_mode = "blitz"
	stage.set_camera_mode(StageController.CameraMode.QUESTION, true)
	q_screen.call("display_question", GameState.current_question)
	await _wait_frames(20)
	_save_shot("preview_blitz_mode.png")
	GameState.current_mode = "classic"

	# 4b. Answer Reveal Screen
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
	_save_shot("preview_full_reveal.png")

	# 4c. Round Scoreboard Screen
	GameState.last_scoreboard = {
		"question_index": 2,
		"total_questions": 10,
		"standings": [
			{"user_id": "p1", "username": "Você", "score": 385, "correct": 3, "wrong": 0, "streak": 3, "lives": 3},
			{"user_id": "p2", "username": "Luna", "score": 340, "correct": 3, "wrong": 0, "streak": 3, "lives": 3},
			{"user_id": "p3", "username": "Rafa7", "score": 210, "correct": 2, "wrong": 1, "streak": 0, "lives": 2},
			{"user_id": "p4", "username": "Mika", "score": 150, "correct": 1, "wrong": 2, "streak": 0, "lives": 1},
		]
	}
	await SceneRouter.navigate_to("round_scoreboard", false)
	await _wait_frames(28)
	_save_shot("preview_full_scoreboard.png")

	# 5a. Final Podium - Celebration phase (champions only!)
	GameState.last_match_end = {
		"mode": "classic",
		"is_training": false,
		"standings": GameState.lobby_players,
		"xp_earned": 120,
		"coins_earned": 95
	}
	await SceneRouter.navigate_to("podium", false)
	stage.set_camera_mode(StageController.CameraMode.PODIUM_HERO, true)
	await _wait_frames(24)
	_save_shot("preview_07a_podium_clean.png")

	# 5b. Final Podium - Scoreboard reveal after celebration
	var podium_screen := shell.get_node("UILayer/ScreenContainer").get_child(0)
	podium_screen.call("reveal_final_scoreboard")
	stage.set_camera_mode(StageController.CameraMode.PODIUM, true)
	await _wait_frames(32)
	_save_shot("preview_07b_podium_board_clean.png")

	# 6. 8-Player Full Match Showcase (Lobby + Question with 8 players + Léo = 9 on stage!)
	var roster_8: Array = [
		{"user_id": "p1", "username": "SuperJ", "score": 320, "streak": 3, "answered": true, "connected": true, "equipped": {"character_id": "char_leo", "outfit_id": "outfit_royal_blue", "hair_id": "hair_default", "hat_id": "hat_crown", "glasses_id": "none"}},
		{"user_id": "p2", "username": "Luna", "score": 290, "streak": 2, "answered": true, "connected": true, "equipped": {"character_id": "char_luna", "outfit_id": "outfit_default", "hair_id": "hair_default", "hat_id": "none", "glasses_id": "none"}},
		{"user_id": "p3", "username": "Rafa7", "score": 265, "streak": 1, "answered": true, "connected": true, "equipped": {"character_id": "char_rafa", "outfit_id": "outfit_default", "hair_id": "hair_default", "hat_id": "none", "glasses_id": "glasses_shades"}},
		{"user_id": "p4", "username": "Mika", "score": 240, "streak": 2, "answered": false, "connected": true, "equipped": {"character_id": "char_mika", "outfit_id": "outfit_default", "hair_id": "hair_cyan", "hat_id": "none", "glasses_id": "none"}},
		{"user_id": "p5", "username": "Bia", "score": 215, "streak": 1, "answered": true, "connected": true, "equipped": {"character_id": "char_luna", "outfit_id": "outfit_emerald", "hair_id": "hair_blonde", "hat_id": "hat_tophat", "glasses_id": "glasses_nerd"}},
		{"user_id": "p6", "username": "Caio", "score": 190, "streak": 0, "answered": false, "connected": true, "equipped": {"character_id": "char_leo", "outfit_id": "outfit_gold_vip", "hair_id": "hair_default", "hat_id": "hat_cap", "glasses_id": "glasses_star"}},
		{"user_id": "p7", "username": "Nina", "score": 170, "streak": 1, "answered": true, "connected": true, "equipped": {"character_id": "char_mika", "outfit_id": "outfit_neon_purple", "hair_id": "hair_pink", "hat_id": "hat_halo", "glasses_id": "none"}},
		{"user_id": "p8", "username": "Téo", "score": 150, "streak": 0, "answered": true, "connected": true, "equipped": {"character_id": "char_rafa", "outfit_id": "outfit_royal_blue", "hair_id": "hair_red", "hat_id": "none", "glasses_id": "glasses_shades"}},
	]
	GameState.lobby_players = roster_8
	GameState.custom_max_players = 8
	await SceneRouter.navigate_to("lobby", false)
	stage.set_camera_mode(StageController.CameraMode.LOBBY, true)
	stage.update_stage_players(roster_8)
	stage.camera.position = stage._cam_target_pos
	stage.camera.look_at(stage._cam_target_look, Vector3.UP)
	await _wait_frames(20)
	_save_shot("preview_8p_lobby.png")

	await SceneRouter.navigate_to("question", false)
	stage.set_camera_mode(StageController.CameraMode.QUESTION, true)
	stage.update_stage_players(roster_8)
	stage.camera.position = stage._cam_target_pos
	stage.camera.look_at(stage._cam_target_look, Vector3.UP)
	await _wait_frames(20)
	_save_shot("preview_8p_question.png")

	shell.queue_free()
	await _wait_frames(2)
	get_tree().quit(0)

func _wait_frames(n: int) -> void:
	for _i in range(n):
		await get_tree().process_frame

func _save_shot(fname: String) -> void:
	var img := get_viewport().get_texture().get_image()
	var full := "%s/%s" % [OUT_DIR, fname]
	img.save_png(full)
	print("[SHOT] ", full)
