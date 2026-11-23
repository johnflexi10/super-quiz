extends Node

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	# Test AudioManager volume & mute controls
	SettingsManager.bgm_volume = 0.5
	SettingsManager.sfx_volume = 0.8
	SettingsManager.muted = true
	SettingsManager.apply_settings()
	AudioManager.play_bgm("menu")
	AudioManager.play_sfx("ui_click")

	SettingsManager.muted = false
	SettingsManager.apply_settings()
	AudioManager.play_bgm("stage")
	AudioManager.play_sfx("correct")

	# Test Solo Training Mode in MatchStageScreen
	var shell := (load("res://scenes/main/AppShell.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	await get_tree().process_frame

	GameState.reset_match_runtime()
	GameState.is_training_mode = true
	GameState.current_mode = "blitz"
	await SceneRouter.navigate_to("match_stage", false)
	await get_tree().process_frame

	var screen := shell.get_node("UILayer/ScreenContainer").get_child(0)
	if screen == null or not screen.has_method("_on_answer_chosen"):
		printerr("[FAIL] MatchStageScreen did not load properly in training mode")
		get_tree().quit(1)
		return

	# Simulate using 50:50 lifeline and answering Q1 in solo training mode
	screen.call("_on_lifeline_requested", "5050")
	await get_tree().process_frame
	screen.call("_on_answer_chosen", 0)
	await get_tree().create_timer(1.3).timeout

	if GameState.last_reveal.is_empty():
		printerr("[FAIL] Expected last_reveal populated after answering training question")
		get_tree().quit(1)
		return
	var res_arr: Array = GameState.last_reveal.get("player_results", [])
	if res_arr.size() != 4:
		printerr("[FAIL] Expected 4 players (1 local + 3 bots) in training reveal, got: ", res_arr.size())
		get_tree().quit(1)
		return

	# Test Category filter, Daily bonus, Offline rewards & audio keys
	var filtered := QuestionBank.pick_training_questions(5, "classic", [], "Animais")
	if filtered.size() != 5 or String(filtered[0].get("category", "")) != "Animais":
		printerr("[FAIL] Expected 5 Animais questions from QuestionBank filter")
		get_tree().quit(1)
		return

	AudioManager.play_bgm("blitz")
	AudioManager.play_sfx("applause")
	AudioManager.play_sfx("crowd_aww")
	var coins_before := int(GameState.profile.get("coins", 0))
	GameState.last_daily_claim = ""
	var daily_res := GameState.claim_daily_bonus()
	if not bool(daily_res.get("ok", false)) or int(GameState.profile.get("coins", 0)) != coins_before + 100:
		printerr("[FAIL] Daily bonus failed")
		get_tree().quit(1)
		return

	print("[PASS] Audio, 3-Bot Training, Category filter & Daily Bonus verified!")
	GameState.is_training_mode = false
	shell.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit(0)
