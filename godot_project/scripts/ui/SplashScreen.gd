extends Control

@onready var splash_bg: TextureRect = $SplashBg
@onready var status_lbl: Label = $Margin/VBox/StatusLabel
@onready var nick_panel: PanelContainer = $Margin/VBox/NickPanel
@onready var nick_edit: LineEdit = $Margin/VBox/NickPanel/NickRow/NickEdit
@onready var enter_btn: Button = $Margin/VBox/EnterButton

func _ready() -> void:
	UIThemeHelper.style_card_panel(nick_panel, Color(0.03, 0.08, 0.24, 0.94), UIThemeHelper.COL_BORDER_CYAN, 22)
	UIThemeHelper.style_label_title(status_lbl, 15, Color(0.88, 0.96, 1.0))
	status_lbl.add_theme_constant_override("outline_size", 4)
	UIThemeHelper.style_button(enter_btn, UIThemeHelper.COL_GOLD, UIThemeHelper.COL_GOLD_BORDER, 26, 23)
	UIThemeHelper.attach_click_sfx(self)

	splash_bg.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(splash_bg, "modulate:a", 1.0, 0.22)

	if GameState.username != "Jogador":
		nick_edit.text = GameState.username
	nick_edit.text_submitted.connect(func(_t): _on_enter_pressed())
	enter_btn.pressed.connect(_on_enter_pressed)
	_connect_server()

func _connect_server() -> void:
	status_lbl.text = "Conectando ao servidor Nakama..."
	var res := await NetworkManager.connect_and_authenticate()
	if bool(res.get("ok", false)):
		if nick_edit.text.strip_edges().is_empty() and GameState.username != "Jogador":
			nick_edit.text = GameState.username
		status_lbl.text = "Servidor conectado! Bem-vindo, %s!" % GameState.username
	else:
		status_lbl.text = "Modo Offline / Treinamento com Bots disponível!"

func _on_enter_pressed() -> void:
	var typed := nick_edit.text.strip_edges()
	if typed.length() >= 2:
		GameState.username = typed
		GameState.profile["username"] = typed
		GameState.save_identity()
		if NetworkManager.is_online():
			NetworkManager.save_loadout(GameState.get_equipped(), typed)
	SceneRouter.navigate_to("main_menu")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		_on_enter_pressed()
