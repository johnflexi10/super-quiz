extends Node

@onready var stage_3d: StageController = $Stage3D
@onready var ui_layer: Control = $UILayer/ScreenContainer
@onready var host_bubble: PanelContainer = $UILayer/HostBubble
@onready var host_speaker_lbl: Label = $UILayer/HostBubble/VBox/SpeakerLabel
@onready var host_speech_lbl: Label = $UILayer/HostBubble/VBox/SpeechLabel
@onready var transition_rect: ColorRect = $UILayer/TransitionOverlay

var _bubble_token: int = 0

func _ready() -> void:
	transition_rect.modulate.a = 0.0
	if host_bubble != null:
		host_bubble.visible = false
	get_viewport().size_changed.connect(_update_adaptive_scale)
	AudioManager.host_spoke.connect(_on_host_spoke)
	AudioManager.host_speech_cleared.connect(_hide_host_bubble)
	SceneRouter.screen_changed.connect(_on_screen_changed)
	_update_adaptive_scale()
	SceneRouter.bind_shell(ui_layer, stage_3d, transition_rect)
	SceneRouter.navigate_to("splash")

func _style_host_bubble() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.09, 0.34, 0.94)
	sb.border_color = UIThemeHelper.COL_GOLD_BORDER
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(16)
	sb.corner_radius_bottom_left = 4
	sb.set_content_margin_all(10)
	sb.content_margin_left = 13
	sb.content_margin_right = 13
	sb.shadow_color = Color(0.0, 0.02, 0.12, 0.56)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 5)
	host_bubble.add_theme_stylebox_override("panel", sb)
	host_speaker_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30, 1.0))
	host_speech_lbl.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0, 1.0))

func _on_screen_changed(screen_id: String) -> void:
	if screen_id in ["splash", "character_select", "shop", "settings", "profile", "history", "ranking", "round_scoreboard"]:
		AudioManager.stop_host_speech()
	else:
		_position_host_bubble(screen_id)

func _position_host_bubble(screen_id: String) -> void:
	if host_bubble == null:
		return
	var vp_sz := get_viewport().get_visible_rect().size
	var vp_w := vp_sz.x if vp_sz.x > 0.0 else 1280.0
	var cam_mode := stage_3d.get_camera_mode() if stage_3d != null else StageController.CameraMode.MENU
	var bw := clampf(vp_w * 0.21, 210.0, 265.0)
	var bx := 16.0
	var by := 14.0

	if screen_id == "main_menu":
		bw = clampf(vp_w * 0.24, 240.0, 300.0)
		bx = maxf(vp_w - bw - 22.0, 420.0)
		by = 80.0
	elif screen_id == "podium":
		bw = clampf(vp_w * 0.22, 220.0, 280.0)
		bx = 16.0
		by = 16.0
	elif screen_id == "lobby":
		bw = clampf(vp_w * 0.22, 215.0, 265.0)
		bx = 16.0
		by = 126.0
	elif screen_id == "answer_reveal" or (screen_id == "match_stage" and cam_mode == StageController.CameraMode.REVEAL):
		# Top-left dedicated host zone: clear of centered Reveal Banner & above Presenter head
		bw = clampf(vp_w * 0.21, 210.0, 268.0)
		bx = 16.0
		by = 14.0
	else:
		# Question screen: compact top-left slot clear of TopBar & center QuestionPanel
		bw = clampf(vp_w * 0.165, 168.0, 204.0)
		bx = 14.0
		by = 70.0

	host_bubble.custom_minimum_size = Vector2(bw, 0.0)
	host_bubble.size = Vector2(bw, 0.0)
	host_bubble.position = Vector2(bx, by)

func _on_host_spoke(_speaker: String, _text: String, _anim: String, _duration: float) -> void:
	# Léo fala normalmente por voz (TTS) e animação 3D, sem exibir o balão de texto grande na tela
	_hide_host_bubble()

func _hide_host_bubble() -> void:
	_bubble_token += 1
	if host_bubble != null:
		host_bubble.visible = false

func _update_adaptive_scale() -> void:
	var win := get_window()
	if win == null:
		return
	var sz := win.size
	var min_dim := mini(sz.x, sz.y)
	var is_compact := OS.has_feature("mobile") or min_dim < 560

	win.content_scale_size = Vector2i(1280, 720)
	win.content_scale_factor = 1.16 if is_compact else 1.0
	_position_host_bubble(SceneRouter.get_current_screen_id())
