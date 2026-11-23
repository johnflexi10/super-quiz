extends Control

@onready var nameplates_overlay: Control = $NameplatesOverlay
@onready var back_btn: Button = $Margin/RootVBox/TopBar/BackButton
@onready var room_code_lbl: Label = $Margin/RootVBox/TopBar/CodePanel/CodeLabel
@onready var copy_btn: Button = $Margin/RootVBox/TopBar/CopyCodeButton
@onready var count_lbl: Label = $Margin/RootVBox/TopBar/CountPanel/CountLabel
@onready var mode_panel: PanelContainer = $Margin/RootVBox/SubBar/ModePanel
@onready var mode_lbl: Label = $Margin/RootVBox/SubBar/ModePanel/ModeLabel
@onready var cat_panel: PanelContainer = $Margin/RootVBox/SubBar/CategoryPanel
@onready var cat_lbl: Label = $Margin/RootVBox/SubBar/CategoryPanel/CategoryLabel
@onready var host_panel: PanelContainer = $Margin/RootVBox/SubBar/HostPanel
@onready var host_lbl: Label = $Margin/RootVBox/SubBar/HostPanel/HostLabel
@onready var bottom_panel: PanelContainer = $Margin/RootVBox/BottomPanel
@onready var status_lbl: Label = $Margin/RootVBox/BottomPanel/VBox/StatusLabel
@onready var react_row: HBoxContainer = $Margin/RootVBox/BottomPanel/VBox/ReactionRow
@onready var fill_bots_btn: Button = $Margin/RootVBox/BottomPanel/VBox/ActionsRow/FillBotsButton
@onready var start_btn: Button = $Margin/RootVBox/BottomPanel/VBox/ActionsRow/StartButton

var _host_card: PlayerNameplateCard = null
var _comp_cards: Array[PlayerNameplateCard] = []
var _roster_panel: PanelContainer = null
var _roster_title_lbl: Label = null
var _roster_rows: VBoxContainer = null
var _track_time: float = 0.0
var _config_btn: Button = null
var _config_backdrop: ColorRect = null
var _config_modal: PanelContainer = null
var _cfg_mode_opt: OptionButton = null
var _cfg_cat_opt: OptionButton = null
var _cfg_q_opt: OptionButton = null
var _cfg_time_opt: OptionButton = null
var _cfg_maxp_opt: OptionButton = null
var _cfg_priv_opt: OptionButton = null

func _ready() -> void:
	var lobby_bg := Color(0.02, 0.16, 0.18, 0.94)
	var lobby_dark := Color(0.01, 0.11, 0.13, 0.96)
	var lobby_border := Color(0.16, 0.96, 0.62, 0.96)
	UIThemeHelper.style_card_panel($Margin/RootVBox/TopBar/CodePanel, lobby_bg, UIThemeHelper.COL_GOLD_BORDER, 18)
	UIThemeHelper.style_card_panel($Margin/RootVBox/TopBar/CountPanel, lobby_bg, lobby_border, 18)
	UIThemeHelper.style_badge_pill(mode_panel, lobby_dark, lobby_border)
	UIThemeHelper.style_badge_pill(cat_panel, lobby_dark, UIThemeHelper.COL_BLUE_BORDER)
	UIThemeHelper.style_badge_pill(host_panel, lobby_dark, UIThemeHelper.COL_GOLD_BORDER)
	UIThemeHelper.style_card_panel($Margin/RootVBox/BottomPanel, lobby_bg, lobby_border, 22)
	UIThemeHelper.style_button(back_btn, UIThemeHelper.COL_RED, UIThemeHelper.COL_RED_BORDER, 18, 16)
	UIThemeHelper.style_button(copy_btn, UIThemeHelper.COL_BLUE, UIThemeHelper.COL_BLUE_BORDER, 18, 16)
	UIThemeHelper.style_button(fill_bots_btn, UIThemeHelper.COL_GOLD, UIThemeHelper.COL_GOLD_BORDER, 18, 16)
	UIThemeHelper.style_button(start_btn, UIThemeHelper.COL_GREEN, UIThemeHelper.COL_GREEN_BORDER, 22, 20)
	UIThemeHelper.style_label_title(mode_lbl, 16, Color.WHITE)
	UIThemeHelper.style_label_title(cat_lbl, 16, Color(0.86, 0.78, 1.0))
	UIThemeHelper.style_label_title(host_lbl, 16, Color(1.0, 0.90, 0.35))

	for pair in [["Comemorar!", "Celebrate"], ["Confuso?", "Confused"], ["Surpreso!", "Surprise"]]:
		var b := Button.new()
		b.text = pair[0]
		UIThemeHelper.style_button(b, UIThemeHelper.COL_PURPLE, UIThemeHelper.COL_PURPLE_BORDER, 14, 14)
		b.pressed.connect(func(): NetworkManager.send_reaction(pair[1]))
		react_row.add_child(b)

	back_btn.pressed.connect(_on_back)
	copy_btn.pressed.connect(_on_copy_code)
	fill_bots_btn.pressed.connect(_on_fill_bots)
	start_btn.pressed.connect(_on_start_match)
	_build_side_roster_ui()
	_build_lobby_config_ui()

	GameState.lobby_updated.connect(_refresh_lobby)
	GameState.player_reaction_received.connect(_on_player_reaction)
	GameState.server_error_received.connect(func(msg): status_lbl.text = msg)
	resized.connect(_layout_nameplates)
	UIThemeHelper.attach_click_sfx(self)
	UIThemeHelper.animate_pop_in(bottom_panel, 0.04, 0.24)
	_refresh_lobby()
	var lobby_txt := HostLines.lobby_open()
	AudioManager.speak_host(lobby_txt, lobby_txt, "Celebrate", 4.0)

func _process(delta: float) -> void:
	if _track_time > 0.0 and visible:
		_track_time -= delta
		_layout_nameplates()

func _refresh_lobby() -> void:
	var code := GameState.current_room_code if not GameState.current_room_code.is_empty() else "----"
	room_code_lbl.text = "Código da Sala: %s" % code
	var players := GameState.lobby_players
	var min_p := _min_players_for_mode(GameState.current_mode)
	var max_p := GameState.custom_max_players if GameState.custom_max_players >= 2 else 8
	count_lbl.text = "%d/%d Jogadores" % [players.size(), max_p]

	var mode_names := {"classic": "Clássico", "duo": "Duo 1v1", "survival": "Sobrevivência", "blitz": "Batalha Rápida"}
	var q_cnt := GameState.custom_question_count if GameState.custom_question_count > 0 else (5 if GameState.current_mode == "blitz" else (8 if GameState.current_mode == "duo" else (25 if GameState.current_mode == "survival" else 10)))
	var t_lim := GameState.custom_time_limit if GameState.custom_time_limit > 0 else (12 if GameState.current_mode == "blitz" else 15)
	mode_lbl.text = "🎭 %s (%s) • %d Perg. • %ds" % [
		mode_names.get(GameState.current_mode, "Clássico"),
		"Privada" if GameState.current_is_private else "Pública",
		q_cnt,
		t_lim
	]
	var cat_txt := GameState.selected_category if not GameState.selected_category.is_empty() else "Todas"
	cat_lbl.text = "📚 Tema: %s" % cat_txt
	if _config_btn != null:
		_config_btn.visible = GameState.is_host()

	var host_name := "Anfitrião"
	for p in players:
		if String(p.get("user_id", "")) == GameState.host_user_id:
			host_name = String(p.get("username", "Anfitrião"))
			break
	host_lbl.text = "👑 Anfitrião: %s" % host_name

	var stage := SceneRouter.get_stage()
	if stage != null:
		stage.reset_pedestal_rings()
		stage.update_stage_players(players)

	for c in nameplates_overlay.get_children():
		c.queue_free()
	_host_card = null
	_comp_cards.clear()
	_rebuild_side_roster(players, max_p)
	_layout_nameplates()
	_track_time = 0.65

	var can_start := GameState.is_host() and players.size() >= min_p
	fill_bots_btn.visible = GameState.is_host() and players.size() < mini(max_p, 4)
	start_btn.visible = GameState.is_host()
	start_btn.disabled = not can_start
	if players.size() < min_p:
		status_lbl.text = "Aguardando jogadores... (%d/%d mínimos para iniciar)" % [players.size(), min_p]
	elif GameState.is_host():
		status_lbl.text = "Tudo pronto! Clique em INICIAR PARTIDA quando desejar."
	else:
		status_lbl.text = "Aguardando o anfitrião (%s) iniciar a partida..." % host_name

func _min_players_for_mode(mode: String) -> int:
	return 4 if mode == "classic" else 2

func _on_player_reaction(uid: String, anim_name: String) -> void:
	var stage := SceneRouter.get_stage()
	if stage != null:
		stage.play_player_reaction(GameState.lobby_players, uid, anim_name)

func _on_copy_code() -> void:
	if not GameState.current_room_code.is_empty():
		DisplayServer.clipboard_set(GameState.current_room_code)
		status_lbl.text = "Código %s copiado! Compartilhe com seus amigos." % GameState.current_room_code

func _on_fill_bots() -> void:
	var max_p := GameState.custom_max_players if GameState.custom_max_players >= 2 else 8
	var target := mini(max_p, maxi(4, _min_players_for_mode(GameState.current_mode)))
	NetworkManager.send_fill_bots(target)

func _on_start_match() -> void:
	NetworkManager.send_start_match()

func _build_side_roster_ui() -> void:
	_roster_panel = PanelContainer.new()
	_roster_panel.name = "SideRosterPanel"
	_roster_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIThemeHelper.style_card_panel(_roster_panel, Color(0.02, 0.13, 0.16, 0.92), Color(0.16, 0.96, 0.62, 0.92), 18)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	_roster_panel.add_child(vb)

	_roster_title_lbl = Label.new()
	_roster_title_lbl.text = "✓ PRONTOS (0/8)"
	_roster_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label_title(_roster_title_lbl, 14, Color(0.45, 0.98, 0.68))
	vb.add_child(_roster_title_lbl)

	var sep := HSeparator.new()
	sep.modulate = Color(0.18, 0.92, 0.62, 0.45)
	vb.add_child(sep)

	_roster_rows = VBoxContainer.new()
	_roster_rows.add_theme_constant_override("separation", 4)
	vb.add_child(_roster_rows)
	add_child(_roster_panel)

func _rebuild_side_roster(players: Array, max_p: int) -> void:
	if _roster_rows == null:
		return
	for c in _roster_rows.get_children():
		c.queue_free()

	var ready_cnt := 0
	for p in players:
		if bool(p.get("connected", true)):
			ready_cnt += 1
	_roster_title_lbl.text = "✓ PRONTOS (%d/%d)" % [ready_cnt, max_p]

	for p in players:
		var uid := String(p.get("user_id", ""))
		var raw_name := String(p.get("username", "Jogador"))
		var clean_name := PlayerNameplateCard.clean_player_name(raw_name)
		var is_bot := uid.begins_with("bot_") or raw_name.contains("(Bot)")
		var is_me := (not GameState.user_id.is_empty() and uid == GameState.user_id) or (GameState.is_training_mode and uid == "local") or uid == "p1"
		var conn := bool(p.get("connected", true))

		var row_bg := PanelContainer.new()
		var bg_col := Color(0.05, 0.22, 0.44, 0.92) if is_me else Color(0.02, 0.08, 0.20, 0.86)
		var bd_col := UIThemeHelper.COL_GOLD_BORDER if is_me else Color(0.18, 0.68, 0.62, 0.65)
		UIThemeHelper.style_card_panel(row_bg, bg_col, bd_col, 10)
		var sb := row_bg.get_theme_stylebox("panel") as StyleBoxFlat
		if sb != null:
			sb.content_margin_left = 8
			sb.content_margin_right = 8
			sb.content_margin_top = 4
			sb.content_margin_bottom = 4

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		row_bg.add_child(hb)

		var name_l := Label.new()
		name_l.text = ("👑 " + clean_name) if (uid == GameState.host_user_id) else clean_name
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.clip_text = true
		name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_l.add_theme_font_size_override("font_size", 13)
		name_l.add_theme_color_override("font_color", Color(1.0, 0.94, 0.56) if is_me else Color.WHITE)
		hb.add_child(name_l)

		if is_me or is_bot:
			var tag_l := Label.new()
			tag_l.text = "VOCÊ" if is_me else "IA"
			tag_l.add_theme_font_size_override("font_size", 10)
			tag_l.add_theme_color_override("font_color", Color(1.0, 0.86, 0.26) if is_me else Color(0.68, 0.88, 1.0))
			hb.add_child(tag_l)

		var ok_l := Label.new()
		ok_l.text = "✓ OK" if conn else "○ ..."
		ok_l.add_theme_font_size_override("font_size", 12)
		ok_l.add_theme_color_override("font_color", Color(0.38, 1.0, 0.60) if conn else Color(1.0, 0.60, 0.36))
		hb.add_child(ok_l)

		_roster_rows.add_child(row_bg)

	_position_side_roster()

func _position_side_roster() -> void:
	if _roster_panel == null or not is_inside_tree():
		return
	var sz := get_viewport_rect().size
	if sz.x <= 0.0 or sz.y <= 0.0:
		sz = Vector2(1280.0, 720.0)
	var pw := clampf(sz.x * 0.185, 210.0, 248.0)
	_roster_panel.custom_minimum_size = Vector2(pw, 0.0)
	_roster_panel.size = Vector2(pw, 0.0)
	_roster_panel.reset_size()
	_roster_panel.position = Vector2(sz.x - pw - 16.0, 128.0)

func _on_back() -> void:
	NetworkManager.leave_current_match()
	SceneRouter.navigate_to("main_menu")

func _build_lobby_config_ui() -> void:
	var sub_bar := $Margin/RootVBox/SubBar as HBoxContainer
	if sub_bar != null and _config_btn == null:
		_config_btn = Button.new()
		_config_btn.name = "ConfigRoomButton"
		_config_btn.text = "⚙️ Configurar Partida"
		_config_btn.custom_minimum_size = Vector2(185, 38)
		UIThemeHelper.style_button(_config_btn, UIThemeHelper.COL_BLUE, UIThemeHelper.COL_BLUE_BORDER, 15, 14)
		_config_btn.pressed.connect(_open_lobby_config_modal)
		sub_bar.add_child(_config_btn)
		sub_bar.move_child(_config_btn, 2)

	if _config_modal != null:
		return

	_config_backdrop = ColorRect.new()
	_config_backdrop.visible = false
	_config_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_config_backdrop.color = Color(0.01, 0.025, 0.11, 0.82)
	_config_backdrop.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			_config_backdrop.visible = false
			_config_modal.visible = false
	)
	add_child(_config_backdrop)

	_config_modal = PanelContainer.new()
	_config_modal.visible = false
	_config_modal.custom_minimum_size = Vector2(520, 0)
	_config_modal.set_anchors_preset(Control.PRESET_CENTER)
	_config_modal.offset_left = -260.0
	_config_modal.offset_right = 260.0
	_config_modal.offset_top = -195.0
	_config_modal.offset_bottom = 195.0
	UIThemeHelper.style_card_panel(_config_modal, UIThemeHelper.COL_NAVY_PANEL, UIThemeHelper.COL_GOLD_BORDER, 22)
	add_child(_config_modal)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_config_modal.add_child(vb)

	var title := Label.new()
	title.text = "⚙️ CONFIGURAÇÕES DA PARTIDA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIThemeHelper.style_label_title(title, 20, Color(1.0, 0.90, 0.28))
	vb.add_child(title)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 10)
	vb.add_child(grid)

	_cfg_mode_opt = _add_cfg_dropdown(grid, "🎭 Modalidade:", [
		["Clássico (4-8 Jog.)", "classic"],
		["Duo 1v1 (2 Jogadores)", "duo"],
		["Sobrevivência (3 Vidas)", "survival"],
		["Batalha Rápida (Expressa)", "blitz"],
	])

	var cat_pairs: Array = [["Todas as Categorias", "Todas"]]
	for c in QuestionBank.get_categories():
		cat_pairs.append([c, c])
	_cfg_cat_opt = _add_cfg_dropdown(grid, "📚 Categoria / Tema:", cat_pairs)

	_cfg_q_opt = _add_cfg_dropdown(grid, "❓ Nº de Perguntas:", [
		["5 Perguntas (Rápida)", 5],
		["10 Perguntas (Padrão)", 10],
		["15 Perguntas (Longa)", 15],
		["20 Perguntas (Maratona)", 20],
	])

	_cfg_time_opt = _add_cfg_dropdown(grid, "⏱️ Tempo por Pergunta:", [
		["10 Segundos (Turbo)", 10],
		["12 Segundos (Ágil)", 12],
		["15 Segundos (Normal)", 15],
		["20 Segundos (Calmo)", 20],
		["30 Segundos (Fácil)", 30],
	])

	_cfg_maxp_opt = _add_cfg_dropdown(grid, "👥 Limite da Sala:", [
		["8 Jogadores", 8],
		["6 Jogadores", 6],
		["4 Jogadores", 4],
		["2 Jogadores", 2],
	])

	_cfg_priv_opt = _add_cfg_dropdown(grid, "🔒 Visibilidade:", [
		["Sala Privada (Só com Código)", true],
		["Sala Pública (Aberta a Todos)", false],
	])

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	vb.add_child(btn_row)

	var cancel_b := Button.new()
	cancel_b.text = "CANCELAR"
	cancel_b.custom_minimum_size = Vector2(150, 44)
	UIThemeHelper.style_button(cancel_b, UIThemeHelper.COL_RED, UIThemeHelper.COL_RED_BORDER, 16, 15)
	cancel_b.pressed.connect(func():
		_config_backdrop.visible = false
		_config_modal.visible = false
	)
	btn_row.add_child(cancel_b)

	var save_b := Button.new()
	save_b.text = "✓ APLICAR NA SALA"
	save_b.custom_minimum_size = Vector2(210, 44)
	UIThemeHelper.style_button(save_b, UIThemeHelper.COL_GREEN, UIThemeHelper.COL_GREEN_BORDER, 16, 15)
	save_b.pressed.connect(_apply_lobby_config_changes)
	btn_row.add_child(save_b)

func _add_cfg_dropdown(grid: GridContainer, label_txt: String, pairs: Array) -> OptionButton:
	var lbl := Label.new()
	lbl.text = label_txt
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", Color(0.84, 0.92, 1.0))
	grid.add_child(lbl)

	var ob := OptionButton.new()
	ob.custom_minimum_size = Vector2(230, 38)
	ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for p in pairs:
		var idx := ob.item_count
		ob.add_item(String(p[0]))
		ob.set_item_metadata(idx, p[1])
	grid.add_child(ob)
	return ob

func _select_metadata(ob: OptionButton, target_val) -> void:
	if ob == null:
		return
	for i in range(ob.item_count):
		if ob.get_item_metadata(i) == target_val:
			ob.select(i)
			return
	ob.select(0)

func _open_lobby_config_modal() -> void:
	if _config_modal == null:
		return
	var cur_q := GameState.custom_question_count if GameState.custom_question_count > 0 else (5 if GameState.current_mode == "blitz" else 10)
	var cur_t := GameState.custom_time_limit if GameState.custom_time_limit > 0 else (12 if GameState.current_mode == "blitz" else 15)
	var cur_mp := GameState.custom_max_players if GameState.custom_max_players >= 2 else 8

	_select_metadata(_cfg_mode_opt, GameState.current_mode)
	_select_metadata(_cfg_cat_opt, GameState.selected_category if not GameState.selected_category.is_empty() else "Todas")
	_select_metadata(_cfg_q_opt, cur_q)
	_select_metadata(_cfg_time_opt, cur_t)
	_select_metadata(_cfg_maxp_opt, cur_mp)
	_select_metadata(_cfg_priv_opt, GameState.current_is_private)

	_config_backdrop.visible = true
	_config_modal.visible = true
	UIThemeHelper.animate_pop_in(_config_modal, 0.0, 0.20)

func _apply_lobby_config_changes() -> void:
	var new_mode := String(_cfg_mode_opt.get_item_metadata(_cfg_mode_opt.selected))
	var new_cat := String(_cfg_cat_opt.get_item_metadata(_cfg_cat_opt.selected))
	var new_q := int(_cfg_q_opt.get_item_metadata(_cfg_q_opt.selected))
	var new_t := int(_cfg_time_opt.get_item_metadata(_cfg_time_opt.selected))
	var new_mp := int(_cfg_maxp_opt.get_item_metadata(_cfg_maxp_opt.selected))
	var new_priv := bool(_cfg_priv_opt.get_item_metadata(_cfg_priv_opt.selected))

	GameState.current_mode = new_mode
	GameState.selected_category = new_cat
	GameState.custom_question_count = new_q
	GameState.custom_time_limit = new_t
	GameState.custom_max_players = new_mp
	GameState.current_is_private = new_priv

	NetworkManager.send_update_match_settings({
		"mode": new_mode,
		"category": new_cat,
		"question_count": new_q,
		"time_limit": new_t,
		"max_players": new_mp,
		"is_private": new_priv,
	})
	_config_backdrop.visible = false
	_config_modal.visible = false
	_refresh_lobby()
	status_lbl.text = "✓ Configurações da partida atualizadas para todos na sala!"

func _layout_nameplates() -> void:
	_position_side_roster()
