extends Node

signal screen_changed(screen_id: String)

const SCREENS := {
	"splash": "res://scenes/ui/SplashScreen.tscn",
	"main_menu": "res://scenes/ui/MainMenu.tscn",
	"character_select": "res://scenes/ui/CharacterSelect.tscn",
	"lobby": "res://scenes/ui/MultiplayerLobby.tscn",
	"loading": "res://scenes/ui/LoadingScreen.tscn",
	"match_stage": "res://scenes/ui/MatchStageScreen.tscn",
	"question": "res://scenes/ui/QuestionScreen.tscn",
	"answer_reveal": "res://scenes/ui/AnswerRevealScreen.tscn",
	"round_scoreboard": "res://scenes/ui/RoundScoreboardScreen.tscn",
	"podium": "res://scenes/ui/FinalPodiumScreen.tscn",
	"profile": "res://scenes/ui/PlayerProfileScreen.tscn",
	"history": "res://scenes/ui/MatchHistoryScreen.tscn",
	"ranking": "res://scenes/ui/GlobalRankingScreen.tscn",
	"settings": "res://scenes/ui/SettingsScreen.tscn",
	"shop": "res://scenes/ui/CustomizationShopScreen.tscn",
}

var _ui_container: Control = null
var _stage: StageController = null
var _transition_overlay: ColorRect = null
var _current_screen: Control = null
var _current_screen_id: String = ""
var _is_transitioning: bool = false
var _history_stack: Array[String] = []
var _intro_played: bool = false

const NAV_ROOT_SCREENS := ["splash", "main_menu"]
const TRANSIENT_SCREENS := ["splash", "loading", "match_stage", "question", "answer_reveal", "round_scoreboard"]

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back_action()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if handle_back_action():
			get_viewport().set_input_as_handled()

func handle_back_action() -> bool:
	if _is_transitioning:
		return false
	match _current_screen_id:
		"splash", "loading":
			return false
		"character_select", "shop", "profile", "history", "ranking", "settings":
			navigate_back()
			return true
		"lobby":
			NetworkManager.leave_current_match()
			navigate_to("main_menu")
			return true
		"podium":
			if not GameState.is_training_mode:
				NetworkManager.leave_current_match()
			GameState.is_training_mode = false
			navigate_to("main_menu")
			return true
		"match_stage":
			if _current_screen != null and _current_screen.has_method("_toggle_pause_modal"):
				_current_screen.call("_toggle_pause_modal")
				return true
	return false

func bind_shell(ui_container: Control, stage: StageController, transition_overlay: ColorRect) -> void:
	_ui_container = ui_container
	_stage = stage
	_transition_overlay = transition_overlay

func get_stage() -> StageController:
	return _stage

func get_current_screen_id() -> String:
	return _current_screen_id

func navigate_back() -> void:
	while not _history_stack.is_empty():
		var prev := String(_history_stack.pop_back())
		if prev != _current_screen_id and SCREENS.has(prev):
			navigate_to(prev, false, false)
			return
	navigate_to("main_menu", false, false)

func navigate_to(screen_id: String, with_loading: bool = false, push_history: bool = true) -> void:
	if not SCREENS.has(screen_id):
		push_error("Unknown screen_id: %s" % screen_id)
		return
	if _ui_container == null:
		return
	if _is_transitioning and screen_id == _current_screen_id:
		return

	if screen_id in NAV_ROOT_SCREENS:
		_history_stack.clear()
	elif push_history and not _current_screen_id.is_empty() and _current_screen_id != screen_id and not (_current_screen_id in TRANSIENT_SCREENS):
		if _history_stack.is_empty() or _history_stack.back() != _current_screen_id:
			_history_stack.append(_current_screen_id)

	_is_transitioning = true
	if _transition_overlay != null and not _current_screen_id.is_empty():
		var tw := create_tween()
		tw.tween_property(_transition_overlay, "modulate:a", 1.0, 0.14)
		await tw.finished

	if with_loading and screen_id != "loading":
		_swap_screen("loading")
		if _transition_overlay != null:
			var tw_in := create_tween()
			tw_in.tween_property(_transition_overlay, "modulate:a", 0.0, 0.12)
			await tw_in.finished
		await get_tree().create_timer(0.35).timeout
		if _transition_overlay != null:
			var tw_out := create_tween()
			tw_out.tween_property(_transition_overlay, "modulate:a", 1.0, 0.12)
			await tw_out.finished

	_swap_screen(screen_id)
	_sync_stage_and_audio(screen_id)

	if _transition_overlay != null:
		var tw2 := create_tween()
		tw2.tween_property(_transition_overlay, "modulate:a", 0.0, 0.18)
		await tw2.finished

	_is_transitioning = false
	emit_signal("screen_changed", screen_id)

func _swap_screen(screen_id: String) -> void:
	if _current_screen != null:
		_current_screen.queue_free()
		_current_screen = null
	var packed := load(SCREENS[screen_id]) as PackedScene
	if packed == null:
		push_error("Failed to load screen scene: %s" % SCREENS[screen_id])
		return
	_current_screen = packed.instantiate() as Control
	_ui_container.add_child(_current_screen)
	_current_screen_id = screen_id
	UIThemeHelper.attach_button_juice(_current_screen)
	if screen_id != "splash":
		_current_screen.modulate.a = 0.0
		var tw := _current_screen.create_tween()
		tw.tween_property(_current_screen, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _sync_stage_and_audio(screen_id: String) -> void:
	if _stage != null:
		match screen_id:
			"splash":
				_stage.set_camera_mode(StageController.CameraMode.SPLASH)
				_stage.trigger_confetti(true)
			"main_menu":
				_stage.set_camera_mode(StageController.CameraMode.MENU)
				_stage.trigger_confetti(false)
			"profile":
				_stage.set_camera_mode(StageController.CameraMode.PROFILE)
				_stage.trigger_confetti(false)
			"history":
				_stage.set_camera_mode(StageController.CameraMode.HISTORY)
				_stage.trigger_confetti(false)
			"ranking":
				_stage.set_camera_mode(StageController.CameraMode.RANKING)
				_stage.trigger_confetti(false)
			"settings":
				_stage.set_camera_mode(StageController.CameraMode.SETTINGS)
				_stage.trigger_confetti(false)
			"character_select":
				_stage.set_camera_mode(StageController.CameraMode.CHAR_SELECT)
				_stage.trigger_confetti(false)
			"shop":
				_stage.set_camera_mode(StageController.CameraMode.SHOP)
				_stage.trigger_confetti(false)
			"lobby":
				_stage.set_camera_mode(StageController.CameraMode.LOBBY)
				_stage.update_stage_players(GameState.lobby_players)
				_stage.trigger_confetti(false)
			"match_stage", "question":
				_stage.set_camera_mode(StageController.CameraMode.QUESTION)
				_stage.update_stage_players(GameState.lobby_players)
				_stage.trigger_confetti(false)
			"answer_reveal":
				_stage.set_camera_mode(StageController.CameraMode.REVEAL)
			"round_scoreboard":
				_stage.set_camera_mode(StageController.CameraMode.SCOREBOARD)
			"podium":
				_stage.set_camera_mode(StageController.CameraMode.PODIUM_HERO, true)

	match screen_id:
		"splash":
			if not _intro_played:
				_intro_played = true
				AudioManager.play_sfx("intro")
				AudioManager.play_bgm_after_intro("menu", 1.15)
			else:
				AudioManager.play_bgm("menu")
		"main_menu", "character_select", "lobby", "profile", "history", "ranking", "settings", "shop":
			AudioManager.play_bgm("menu")
		"match_stage", "question", "answer_reveal", "round_scoreboard":
			AudioManager.play_bgm("blitz" if GameState.current_mode == "blitz" else "stage")
		"podium":
			AudioManager.play_bgm("podium")
