extends Control

@onready var back_btn: Button = $Margin/RootVBox/TopBar/BackButton
@onready var body_row: HBoxContainer = $Margin/RootVBox/BodyScroll/BodyRow
@onready var panel: PanelContainer = $Margin/RootVBox/BodyScroll/BodyRow/ProfilePanel
@onready var stats_lbl: Label = $Margin/RootVBox/BodyScroll/BodyRow/ProfilePanel/VBox/StatsLabel
@onready var stats_grid: GridContainer = $Margin/RootVBox/BodyScroll/BodyRow/ProfilePanel/VBox/StatsGrid
@onready var xp_bar: ProgressBar = $Margin/RootVBox/BodyScroll/BodyRow/ProfilePanel/VBox/XpBar
@onready var nick_edit: LineEdit = $Margin/RootVBox/BodyScroll/BodyRow/ProfilePanel/VBox/NickRow/NickEdit
@onready var save_nick_btn: Button = $Margin/RootVBox/BodyScroll/BodyRow/ProfilePanel/VBox/NickRow/SaveNickButton
@onready var email_edit: LineEdit = $Margin/RootVBox/BodyScroll/BodyRow/AccountPanel/VBox/EmailEdit
@onready var pass_edit: LineEdit = $Margin/RootVBox/BodyScroll/BodyRow/AccountPanel/VBox/PassEdit
@onready var user_edit: LineEdit = $Margin/RootVBox/BodyScroll/BodyRow/AccountPanel/VBox/UserEdit
@onready var login_btn: Button = $Margin/RootVBox/BodyScroll/BodyRow/AccountPanel/VBox/Buttons/LoginButton
@onready var register_btn: Button = $Margin/RootVBox/BodyScroll/BodyRow/AccountPanel/VBox/Buttons/RegisterButton
@onready var auth_status: Label = $Margin/RootVBox/BodyScroll/BodyRow/AccountPanel/VBox/AuthStatusLabel

func _ready() -> void:
	UIThemeHelper.style_card_panel(panel, Color(0.02, 0.14, 0.26, 0.94), Color(0.18, 0.94, 0.72, 1.0), 24)
	UIThemeHelper.style_card_panel($Margin/RootVBox/BodyScroll/BodyRow/AccountPanel, Color(0.03, 0.11, 0.24, 0.94), UIThemeHelper.COL_BORDER_CYAN, 24)
	UIThemeHelper.style_label_title($Margin/RootVBox/TopBar/Title, 26, Color(0.32, 0.98, 0.84))
	UIThemeHelper.style_progress_bar(xp_bar, Color(0.20, 0.94, 0.64, 1.0))
	UIThemeHelper.style_button(back_btn, UIThemeHelper.COL_BLUE, UIThemeHelper.COL_BLUE_BORDER, 18, 17)
	UIThemeHelper.style_button(save_nick_btn, UIThemeHelper.COL_GREEN, UIThemeHelper.COL_GREEN_BORDER, 16, 15)
	UIThemeHelper.style_button(login_btn, UIThemeHelper.COL_GOLD, UIThemeHelper.COL_GOLD_BORDER, 18, 17)
	UIThemeHelper.style_button(register_btn, UIThemeHelper.COL_GREEN, UIThemeHelper.COL_GREEN_BORDER, 18, 17)

	back_btn.pressed.connect(func(): SceneRouter.navigate_back())
	save_nick_btn.pressed.connect(_on_save_nick)
	login_btn.pressed.connect(func(): _auth_email(false))
	register_btn.pressed.connect(func(): _auth_email(true))
	GameState.profile_updated.connect(_refresh)
	UIThemeHelper.attach_click_sfx(self)
	UIThemeHelper.enable_touch_scroll_children(body_row)
	_refresh()
	if NetworkManager.is_online():
		NetworkManager.refresh_profile()

func _refresh() -> void:
	var p := GameState.profile
	var lv := int(p.get("level", 1))
	var xp := int(p.get("xp", 0))
	var xp_next := lv * 200
	var correct := int(p.get("correct_count", 0))
	var wrong := int(p.get("wrong_count", 0))
	var total_ans := correct + wrong
	var acc := (float(correct) / float(total_ans) * 100.0) if total_ans > 0 else 0.0
	var uid_short := (GameState.user_id if not GameState.user_id.is_empty() else GameState.device_id)
	stats_lbl.text = "👤 %s   •   ID: %s" % [GameState.username, uid_short.left(14)]
	for c in stats_grid.get_children():
		c.queue_free()
	var tiles := [
		["⭐ Nível %d" % lv, "%d / %d XP" % [xp, xp_next], UIThemeHelper.COL_PURPLE_BORDER],
		["🪙 Moedas", "%d" % int(p.get("coins", 0)), UIThemeHelper.COL_GOLD_BORDER],
		["🏆 Vitórias", "%d de %d jogos" % [int(p.get("wins", 0)), int(p.get("matches_played", 0))], UIThemeHelper.COL_GREEN_BORDER],
		["🎯 Precisão", "%.1f%% (%d ✓ / %d ✗)" % [acc, correct, wrong], UIThemeHelper.COL_BORDER_CYAN],
		["💥 Pontuação Total", "%d pts" % int(p.get("total_score", 0)), UIThemeHelper.COL_BLUE_BORDER],
		["⚡ Sequência", "Nível Rumo ao Topo!", UIThemeHelper.COL_GOLD_BORDER],
	]
	for t in tiles:
		var tile := PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIThemeHelper.style_card_panel(tile, UIThemeHelper.COL_NAVY_DARK, t[2], 14)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 2)
		var k_lbl := Label.new()
		k_lbl.text = String(t[0])
		k_lbl.add_theme_font_size_override("font_size", 13)
		k_lbl.add_theme_color_override("font_color", Color(0.76, 0.88, 1.0))
		var v_lbl := Label.new()
		v_lbl.text = String(t[1])
		v_lbl.add_theme_font_size_override("font_size", 16)
		vb.add_child(k_lbl)
		vb.add_child(v_lbl)
		tile.add_child(vb)
		stats_grid.add_child(tile)
	UIThemeHelper.enable_touch_scroll_children(stats_grid)
	xp_bar.max_value = maxf(float(xp_next), 1.0)
	xp_bar.value = float(xp)
	nick_edit.text = GameState.username
	user_edit.text = GameState.username

func _on_save_nick() -> void:
	var new_nick := nick_edit.text.strip_edges()
	if new_nick.length() < 2:
		auth_status.text = "O nick precisa ter pelo menos 2 caracteres."
		return
	var res := await NetworkManager.save_loadout(GameState.get_equipped(), new_nick)
	if bool(res.get("ok", false)):
		auth_status.text = "Nick '%s' salvo no servidor!" % new_nick
	else:
		auth_status.text = "Nick '%s' salvo localmente!" % new_nick

func _auth_email(create: bool) -> void:
	var email := email_edit.text.strip_edges()
	var pwd := pass_edit.text
	var uname := user_edit.text.strip_edges()
	if email.is_empty() or pwd.length() < 6:
		auth_status.text = "Informe email válido e senha com 6+ caracteres."
		return
	auth_status.text = "Autenticando..."
	var res := await NetworkManager.authenticate_email(email, pwd, uname, create)
	if bool(res.get("ok", false)):
		auth_status.text = "Conta conectada com sucesso!"
	else:
		auth_status.text = "Erro: %s" % String(res.get("error", "Falha"))
