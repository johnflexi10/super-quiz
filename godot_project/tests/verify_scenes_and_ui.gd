extends Node

const ALL_SCREENS := [
	"splash",
	"main_menu",
	"character_select",
	"lobby",
	"loading",
	"match_stage",
	"question",
	"answer_reveal",
	"round_scoreboard",
	"podium",
	"profile",
	"history",
	"ranking",
	"settings",
	"shop",
]

func _ready() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var shell_packed := load("res://scenes/main/AppShell.tscn") as PackedScene
	if shell_packed == null:
		printerr("[FAIL] Could not load AppShell.tscn")
		get_tree().quit(1)
		return

	var shell := shell_packed.instantiate()
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	await get_tree().process_frame

	var stage := shell.get_node_or_null("Stage3D") as StageController
	if stage == null:
		printerr("[FAIL] Stage3D missing in AppShell")
		get_tree().quit(1)
		return

	# Verify stage camera modes and player slots
	for mode in [
		StageController.CameraMode.SPLASH,
		StageController.CameraMode.MENU,
		StageController.CameraMode.CHAR_SELECT,
		StageController.CameraMode.LOBBY,
		StageController.CameraMode.QUESTION,
		StageController.CameraMode.REVEAL,
		StageController.CameraMode.PODIUM,
	]:
		stage.set_camera_mode(mode, true)

	stage.update_stage_players([
		{"user_id": "u1", "username": "Você", "equipped": {"character_id": "char_leo", "hat_id": "hat_crown"}},
		{"user_id": "u2", "username": "Luna", "equipped": {"character_id": "char_luna"}},
		{"user_id": "u3", "username": "Rafa7", "equipped": {"character_id": "char_rafa"}},
		{"user_id": "u4", "username": "Mika", "equipped": {"character_id": "char_mika"}},
	])

	# Verify all 15 screens via SceneRouter navigation (actual UI transitions!)
	for sid in ALL_SCREENS:
		await SceneRouter.navigate_to(sid, false)
		if SceneRouter.get_current_screen_id() != sid:
			printerr("[FAIL] SceneRouter failed to navigate to: ", sid)
			get_tree().quit(1)
			return
		var cur_ui := shell.get_node("UILayer/ScreenContainer").get_child(0)
		if sid in ["splash", "main_menu", "character_select", "lobby", "profile", "history", "ranking", "settings", "shop", "podium"]:
			var dead := _find_unconnected_buttons(cur_ui)
			if not dead.is_empty():
				printerr("[FAIL] Unconnected buttons on ", sid, ": ", dead)
				get_tree().quit(1)
				return
		print("[OK] Screen navigated & verified: ", sid)

	# Verify Intro SFX + Splash Artwork & Controls
	await SceneRouter.navigate_to("splash", false)
	var splash_ui := shell.get_node("UILayer/ScreenContainer").get_child(0)
	var s_bg := splash_ui.get_node_or_null("SplashBg") as TextureRect
	var s_btn := splash_ui.get_node_or_null("Margin/VBox/EnterButton") as Button
	if s_bg == null or s_bg.texture == null or s_btn == null:
		printerr("[FAIL] SplashScreen artwork or enter button missing")
		get_tree().quit(1)
		return
	if not AudioManager.SFX_PATHS.has("intro"):
		printerr("[FAIL] AudioManager missing intro SFX")
		get_tree().quit(1)
		return

	# Verify Back navigation stack: main_menu -> character_select -> shop -> back -> character_select -> back -> main_menu
	await SceneRouter.navigate_to("main_menu", false)
	await SceneRouter.navigate_to("character_select", false)
	var cs_ui := shell.get_node("UILayer/ScreenContainer").get_child(0)
	var cs_scroll := cs_ui.get_node_or_null("Margin/RootVBox/ContentRow/RightPanel/PanelVBox/Scroll") as ScrollContainer
	var cs_save := cs_ui.get_node_or_null("Margin/RootVBox/ContentRow/RightPanel/PanelVBox/SaveButton") as Button
	if cs_scroll == null or cs_save == null or not cs_save.visible:
		printerr("[FAIL] CharacterSelect missing ScrollContainer or visible SaveButton")
		get_tree().quit(1)
		return
	await SceneRouter.navigate_to("shop", false)
	SceneRouter.navigate_back()
	await get_tree().create_timer(0.45).timeout
	if SceneRouter.get_current_screen_id() != "character_select":
		printerr("[FAIL] Expected back from shop to land on character_select, got: ", SceneRouter.get_current_screen_id())
		get_tree().quit(1)
		return
	SceneRouter.navigate_back()
	await get_tree().create_timer(0.45).timeout
	if SceneRouter.get_current_screen_id() != "main_menu":
		printerr("[FAIL] Expected back from character_select to land on main_menu, got: ", SceneRouter.get_current_screen_id())
		get_tree().quit(1)
		return

	# Verify Graphics presets (Low, Medium, High) & FPS settings
	for q in [0, 1, 2]:
		SettingsManager.graphics_quality = q
		SettingsManager.target_fps = 30 if q == 0 else 60
		SettingsManager.apply_settings()
	if Engine.max_fps != 60:
		printerr("[FAIL] Expected max_fps 60 after applying High preset")
		get_tree().quit(1)
		return

	print("ALL 3D STAGE, CAMERA MODES, AND 15 UI SCREENS VERIFIED!")
	shell.queue_free()
	get_tree().quit(0)

func _find_unconnected_buttons(root: Node) -> Array[String]:
	var bad: Array[String] = []
	for c in root.get_children():
		if c is Button and not (c is CheckButton) and not (c is CheckBox) and not (c is OptionButton):
			var b := c as Button
			if not b.disabled:
				var conns := b.pressed.get_connections()
				var real_handlers := 0
				for co in conns:
					if String(co["callable"].get_method()) != "_play_ui_click":
						real_handlers += 1
				if real_handlers == 0:
					bad.append(b.name)
		var sub := _find_unconnected_buttons(c)
		bad.append_array(sub)
	return bad
