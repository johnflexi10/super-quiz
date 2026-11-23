extends Control

@onready var back_btn: Button = $Margin/RootVBox/TopBar/BackButton
@onready var panel: PanelContainer = $Margin/RootVBox/Panel
@onready var scroll_vbox: VBoxContainer = $Margin/RootVBox/Panel/PanelVBox/Scroll/VBox
@onready var bgm_slider: HSlider = $Margin/RootVBox/Panel/PanelVBox/Scroll/VBox/BgmRow/BgmSlider
@onready var sfx_slider: HSlider = $Margin/RootVBox/Panel/PanelVBox/Scroll/VBox/SfxRow/SfxSlider
@onready var mute_check: CheckButton = $Margin/RootVBox/Panel/PanelVBox/Scroll/VBox/MuteCheck
@onready var voice_check: CheckButton = $Margin/RootVBox/Panel/PanelVBox/Scroll/VBox/VoiceCheck
@onready var gfx_opt: OptionButton = $Margin/RootVBox/Panel/PanelVBox/Scroll/VBox/GfxRow/GfxOption
@onready var fps_opt: OptionButton = $Margin/RootVBox/Panel/PanelVBox/Scroll/VBox/FpsRow/FpsOption
@onready var host_edit: LineEdit = $Margin/RootVBox/Panel/PanelVBox/Scroll/VBox/ServerRow/HostEdit
@onready var port_edit: LineEdit = $Margin/RootVBox/Panel/PanelVBox/Scroll/VBox/ServerRow/PortEdit
@onready var localhost_btn: Button = $Margin/RootVBox/Panel/PanelVBox/Scroll/VBox/PresetRow/LocalhostButton
@onready var lan_btn: Button = $Margin/RootVBox/Panel/PanelVBox/Scroll/VBox/PresetRow/LanButton
@onready var ssl_check: CheckButton = $Margin/RootVBox/Panel/PanelVBox/Scroll/VBox/SslCheck
@onready var apply_btn: Button = $Margin/RootVBox/Panel/PanelVBox/ActionsRow/ApplyButton
@onready var test_btn: Button = $Margin/RootVBox/Panel/PanelVBox/ActionsRow/TestConnButton
@onready var status_lbl: Label = $Margin/RootVBox/Panel/PanelVBox/StatusLabel

func _ready() -> void:
	UIThemeHelper.style_card_panel(panel, Color(0.05, 0.10, 0.18, 0.95), Color(0.56, 0.80, 0.98, 1.0), 24)
	UIThemeHelper.style_label_title($Margin/RootVBox/TopBar/Title, 26, Color(0.72, 0.90, 1.0))
	UIThemeHelper.style_button(back_btn, UIThemeHelper.COL_BLUE, UIThemeHelper.COL_BLUE_BORDER, 18, 17)
	UIThemeHelper.style_button(apply_btn, UIThemeHelper.COL_GREEN, UIThemeHelper.COL_GREEN_BORDER, 18, 18)
	UIThemeHelper.style_button(test_btn, UIThemeHelper.COL_GOLD, UIThemeHelper.COL_GOLD_BORDER, 18, 18)
	UIThemeHelper.style_button(localhost_btn, UIThemeHelper.COL_NAVY_DARK, UIThemeHelper.COL_BORDER_CYAN, 14, 14)
	UIThemeHelper.style_button(lan_btn, UIThemeHelper.COL_PURPLE, UIThemeHelper.COL_PURPLE_BORDER, 14, 14)

	bgm_slider.value = SettingsManager.bgm_volume * 100.0
	sfx_slider.value = SettingsManager.sfx_volume * 100.0
	mute_check.button_pressed = SettingsManager.muted
	voice_check.button_pressed = SettingsManager.host_voice_enabled

	gfx_opt.clear()
	gfx_opt.add_item("Baixa (Celulares modestos)")
	gfx_opt.add_item("Média (Celulares intermediários)")
	gfx_opt.add_item("Alta (PC / Flagships)")
	gfx_opt.select(clampi(SettingsManager.graphics_quality, 0, 2))

	fps_opt.clear()
	fps_opt.add_item("30 FPS (Economia de bateria)")
	fps_opt.add_item("60 FPS (Fluidez máxima)")
	fps_opt.select(0 if SettingsManager.target_fps == 30 else 1)

	host_edit.text = SettingsManager.server_host
	port_edit.text = str(SettingsManager.server_port)
	ssl_check.button_pressed = SettingsManager.server_use_ssl

	back_btn.pressed.connect(func(): SceneRouter.navigate_back())
	localhost_btn.pressed.connect(func():
		host_edit.text = "127.0.0.1"
		port_edit.text = "7350"
		ssl_check.button_pressed = false
		_on_apply()
	)
	lan_btn.pressed.connect(_on_use_lan_ip)
	apply_btn.pressed.connect(_on_apply)
	test_btn.pressed.connect(_on_test_conn)
	UIThemeHelper.attach_click_sfx(self)
	UIThemeHelper.enable_touch_scroll_children(scroll_vbox)
	var local_ip := _detect_lan_ip()
	if not local_ip.is_empty():
		status_lbl.text = "IP local deste dispositivo na rede Wi-Fi: %s" % local_ip

func _detect_lan_ip() -> String:
	for addr in IP.get_local_addresses():
		if addr.begins_with("192.168.") or addr.begins_with("10.") or addr.begins_with("172."):
			return addr
	return ""

func _on_use_lan_ip() -> void:
	var ip := _detect_lan_ip()
	if ip.is_empty():
		status_lbl.text = "Nenhum IP de rede Wi-Fi detectado automaticamente."
		return
	host_edit.text = ip
	port_edit.text = "7350"
	ssl_check.button_pressed = false
	_on_apply()
	status_lbl.text = "Servidor configurado para %s:7350!" % ip

func _on_apply() -> void:
	SettingsManager.bgm_volume = bgm_slider.value / 100.0
	SettingsManager.sfx_volume = sfx_slider.value / 100.0
	SettingsManager.muted = mute_check.button_pressed
	SettingsManager.host_voice_enabled = voice_check.button_pressed
	SettingsManager.graphics_quality = gfx_opt.selected
	SettingsManager.target_fps = 30 if fps_opt.selected == 0 else 60
	SettingsManager.server_host = host_edit.text.strip_edges() if not host_edit.text.strip_edges().is_empty() else "127.0.0.1"
	SettingsManager.server_port = clampi(int(port_edit.text), 1, 65535)
	SettingsManager.server_use_ssl = ssl_check.button_pressed
	SettingsManager.apply_settings()
	status_lbl.text = "Configurações salvas e aplicadas!"

func _on_test_conn() -> void:
	_on_apply()
	status_lbl.text = "Testando conexão com %s..." % SettingsManager.get_http_base_url()
	var res := await NetworkManager.connect_and_authenticate()
	if bool(res.get("ok", false)):
		status_lbl.text = "Conexão Nakama OK! Sessão autenticada como %s." % GameState.username
	else:
		status_lbl.text = "Falha de conexão: %s" % String(res.get("error", ""))
