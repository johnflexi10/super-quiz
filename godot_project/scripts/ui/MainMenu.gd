extends Control

@onready var profile_btn: Button = $Margin/RootVBox/TopBar/ProfileButton
@onready var coins_lbl: Label = $Margin/RootVBox/TopBar/CoinsBadge/CoinsLabel
@onready var conn_lbl: Label = $Margin/RootVBox/TopBar/ConnBadge/ConnLabel
@onready var daily_btn: Button = $Margin/RootVBox/TopBar/DailyButton
@onready var help_btn: Button = $Margin/RootVBox/TopBar/HelpButton
@onready var history_btn: Button = $Margin/RootVBox/TopBar/HistoryButton
@onready var shop_btn: Button = $Margin/RootVBox/TopBar/ShopButton

@onready var btn_play: Button = $Margin/RootVBox/MainRow/MenuPanel/MenuScroll/MenuVBox/PlayButton
@onready var btn_create: Button = $Margin/RootVBox/MainRow/MenuPanel/MenuScroll/MenuVBox/CreateRoomButton
@onready var btn_join_code: Button = $Margin/RootVBox/MainRow/MenuPanel/MenuScroll/MenuVBox/JoinCodeButton
@onready var btn_friends: Button = $Margin/RootVBox/MainRow/MenuPanel/MenuScroll/MenuVBox/PlayFriendsButton
@onready var btn_training: Button = $Margin/RootVBox/MainRow/MenuPanel/MenuScroll/MenuVBox/TrainingButton
@onready var btn_ranking: Button = $Margin/RootVBox/MainRow/MenuPanel/MenuScroll/MenuVBox/RankingButton
@onready var btn_custom: Button = $Margin/RootVBox/MainRow/MenuPanel/MenuScroll/MenuVBox/CustomizeButton
@onready var btn_settings: Button = $Margin/RootVBox/MainRow/MenuPanel/MenuScroll/MenuVBox/SettingsButton
@onready var hero_tap_area: Control = $Margin/RootVBox/MainRow/HeroInteractionZone
@onready var modal_backdrop: ColorRect = $ModalBackdrop

@onready var mode_modal: PanelContainer = $ModeModal
@onready var mode_title: Label = $ModeModal/VBox/HeaderRow/HeaderText/Title
@onready var mode_subtitle: Label = $ModeModal/VBox/HeaderRow/HeaderText/Subtitle
@onready var mode_close_btn: Button = $ModeModal/VBox/HeaderRow/CloseButton
@onready var category_lbl: Label = $ModeModal/VBox/CategoryRow/CatLbl
@onready var category_opt: OptionButton = $ModeModal/VBox/CategoryRow/CategoryOption
@onready var modes_row: HBoxContainer = $ModeModal/VBox/ModesRow
@onready var mode_classic_btn: Button = $ModeModal/VBox/ModesRow/ClassicButton
@onready var mode_survival_btn: Button = $ModeModal/VBox/ModesRow/SurvivalButton
@onready var mode_blitz_btn: Button = $ModeModal/VBox/ModesRow/BlitzButton
var _mode_duo_btn: Button = null
@onready var mode_status: Label = $ModeModal/VBox/StatusLabel

@onready var tutorial_modal: PanelContainer = $TutorialModal
@onready var tutorial_title: Label = $TutorialModal/VBox/Title
@onready var tutorial_ok_btn: Button = $TutorialModal/VBox/OkButton

@onready var code_modal: PanelContainer = $CodeModal
@onready var code_input: LineEdit = $CodeModal/VBox/CodeInput
@onready var code_status: Label = $CodeModal/VBox/StatusLabel
@onready var code_join_btn: Button = $CodeModal/VBox/JoinConfirmButton
@onready var public_rooms_box: VBoxContainer = $CodeModal/VBox/PublicRoomsScroll/PublicRoomsList
@onready var code_close_btn: Button = $CodeModal/VBox/CloseButton

var _pending_action: String = "quick_play" # quick_play | create_public | create_private | training
var _mode_cards: Dictionary = {}
var _q_count_opt: OptionButton = null
var _time_limit_opt: OptionButton = null
var _max_players_opt: OptionButton = null
var _max_players_lbl: Label = null
static var _host_welcomed: bool = false

func _ready() -> void:
	_setup_mode_cards()
	_setup_match_settings_controls()
	_apply_styles()
	_populate_categories()
	_connect_signals()
	_refresh_header()
	_update_modal_layout()
	UIThemeHelper.attach_click_sfx(self)
	UIThemeHelper.attach_button_juice(mode_modal)
	UIThemeHelper.enable_touch_scroll_children($Margin/RootVBox/MainRow/MenuPanel/MenuScroll/MenuVBox)
	UIThemeHelper.animate_stagger_children($Margin/RootVBox/MainRow/MenuPanel/MenuScroll/MenuVBox, 0.02, 0.035)
	if not _host_welcomed:
		_host_welcomed = true
		call_deferred("_speak_welcome")

func _setup_match_settings_controls() -> void:
	var modal_vbox := $ModeModal/VBox as VBoxContainer
	if modal_vbox == null or modal_vbox.has_node("MatchConfigRow"):
		return
	var cfg_row := HBoxContainer.new()
	cfg_row.name = "MatchConfigRow"
	cfg_row.add_theme_constant_override("separation", 10)

	var q_lbl := Label.new()
	q_lbl.text = "Perguntas:"
	q_lbl.add_theme_font_size_override("font_size", 13)
	q_lbl.add_theme_color_override("font_color", Color(0.75, 0.85, 0.98))
	cfg_row.add_child(q_lbl)

	_q_count_opt = OptionButton.new()
	_q_count_opt.custom_minimum_size = Vector2(115, 38)
	_q_count_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for pair in [["Padrão", 0], ["5 Perguntas", 5], ["10 Perguntas", 10], ["15 Perguntas", 15], ["20 Perguntas", 20]]:
		var idx := _q_count_opt.item_count
		_q_count_opt.add_item(String(pair[0]))
		_q_count_opt.set_item_metadata(idx, int(pair[1]))
	cfg_row.add_child(_q_count_opt)

	var t_lbl := Label.new()
	t_lbl.text = "Tempo:"
	t_lbl.add_theme_font_size_override("font_size", 13)
	t_lbl.add_theme_color_override("font_color", Color(0.75, 0.85, 0.98))
	cfg_row.add_child(t_lbl)

	_time_limit_opt = OptionButton.new()
	_time_limit_opt.custom_minimum_size = Vector2(105, 38)
	_time_limit_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for pair in [["Padrão", 0], ["10s (Rápido)", 10], ["15s (Normal)", 15], ["20s (Calmo)", 20], ["30s (Fácil)", 30]]:
		var idx := _time_limit_opt.item_count
		_time_limit_opt.add_item(String(pair[0]))
		_time_limit_opt.set_item_metadata(idx, int(pair[1]))
	cfg_row.add_child(_time_limit_opt)

	_max_players_lbl = Label.new()
	_max_players_lbl.text = "Vagas:"
	_max_players_lbl.add_theme_font_size_override("font_size", 13)
	_max_players_lbl.add_theme_color_override("font_color", Color(0.75, 0.85, 0.98))
	cfg_row.add_child(_max_players_lbl)

	_max_players_opt = OptionButton.new()
	_max_players_opt.custom_minimum_size = Vector2(95, 38)
	_max_players_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for pair in [["8 Jog.", 8], ["6 Jog.", 6], ["4 Jog.", 4], ["2 Jog.", 2]]:
		var idx := _max_players_opt.item_count
		_max_players_opt.add_item(String(pair[0]))
		_max_players_opt.set_item_metadata(idx, int(pair[1]))
	cfg_row.add_child(_max_players_opt)

	modal_vbox.add_child(cfg_row)
	modal_vbox.move_child(cfg_row, 2)

func _setup_mode_cards() -> void:
	_mode_cards.clear()
	var modes_row := mode_classic_btn.get_parent()
	if modes_row != null and _mode_duo_btn == null:
		_mode_duo_btn = Button.new()
		_mode_duo_btn.name = "DuoButton"
		_mode_duo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		modes_row.add_child(_mode_duo_btn)
		modes_row.move_child(_mode_duo_btn, 1)
		_mode_duo_btn.pressed.connect(func(): _execute_mode_choice("duo"))
	_build_mode_card_content(mode_classic_btn, "classic", "🏆 CLÁSSICO", Color(1.0, 0.85, 0.34))
	if _mode_duo_btn != null:
		_build_mode_card_content(_mode_duo_btn, "duo", "⚔️ DUO 1v1", Color(1.0, 0.42, 0.78))
		_style_mode_card(_mode_duo_btn, Color(0.20, 0.05, 0.24, 0.94), Color(1.0, 0.36, 0.76, 0.96))
	_build_mode_card_content(mode_survival_btn, "survival", "❤️ SOBREVIVÊNCIA", Color(0.82, 0.64, 1.0))
	_build_mode_card_content(mode_blitz_btn, "blitz", "⚡ RÁPIDA", Color(0.45, 0.96, 0.66))

func _build_mode_card_content(btn: Button, key: String, title_txt: String, accent_col: Color) -> void:
	for child in btn.get_children():
		child.queue_free()
	btn.text = ""
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 12)
	btn.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	var title_lbl := Label.new()
	title_lbl.name = "IconTitle"
	title_lbl.text = title_txt
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_lbl.add_theme_font_size_override("font_size", 16)
	title_lbl.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0))
	title_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.14, 0.9))
	title_lbl.add_theme_constant_override("outline_size", 2)
	vbox.add_child(title_lbl)

	var spec_lbl := Label.new()
	spec_lbl.name = "SpecLabel"
	spec_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spec_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spec_lbl.add_theme_font_size_override("font_size", 13)
	spec_lbl.add_theme_color_override("font_color", accent_col)
	vbox.add_child(spec_lbl)

	var desc_lbl := Label.new()
	desc_lbl.name = "DescLabel"
	desc_lbl.custom_minimum_size = Vector2(130, 0)
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc_lbl.add_theme_font_size_override("font_size", 12)
	desc_lbl.add_theme_color_override("font_color", Color(0.75, 0.84, 0.98, 0.88))
	vbox.add_child(desc_lbl)

	_mode_cards[key] = {
		"title": title_lbl,
		"spec": spec_lbl,
		"desc": desc_lbl,
	}

func _populate_categories() -> void:
	category_opt.clear()
	category_opt.add_item("Todas as Categorias")
	category_opt.set_item_metadata(0, "Todas")
	var cats := QuestionBank.get_categories()
	var sel_idx := 0
	for i in range(cats.size()):
		category_opt.add_item(cats[i])
		category_opt.set_item_metadata(i + 1, cats[i])
		if cats[i] == GameState.selected_category:
			sel_idx = i + 1
	category_opt.select(sel_idx)

func _speak_welcome() -> void:
	var line := HostLines.welcome(GameState.username)
	AudioManager.speak_host(line, line, "Celebrate", 4.8)

func _apply_styles() -> void:
	UIThemeHelper.style_card_panel($Margin/RootVBox/TopBar/CoinsBadge, UIThemeHelper.COL_NAVY_DARK, UIThemeHelper.COL_GOLD_BORDER, 18)
	UIThemeHelper.style_card_panel($Margin/RootVBox/TopBar/ConnBadge, UIThemeHelper.COL_NAVY_DARK, UIThemeHelper.COL_BORDER_CYAN, 18)
	UIThemeHelper.style_card_panel($Margin/RootVBox/MainRow/MenuPanel, UIThemeHelper.COL_NAVY_PANEL, UIThemeHelper.COL_BORDER_CYAN, 24)
	UIThemeHelper.style_card_panel(code_modal, UIThemeHelper.COL_NAVY_PANEL, UIThemeHelper.COL_BORDER_CYAN, 24)
	UIThemeHelper.style_card_panel(tutorial_modal, UIThemeHelper.COL_NAVY_PANEL, UIThemeHelper.COL_GOLD_BORDER, 24)
	UIThemeHelper.style_label_title(tutorial_title, 22, Color(1.0, 0.90, 0.25))

	UIThemeHelper.style_button(profile_btn, UIThemeHelper.COL_NAVY_DARK, UIThemeHelper.COL_BORDER_CYAN, 18, 17)
	UIThemeHelper.style_button(help_btn, UIThemeHelper.COL_BLUE, UIThemeHelper.COL_BORDER_CYAN, 16, 15)
	UIThemeHelper.style_button(history_btn, UIThemeHelper.COL_BLUE, UIThemeHelper.COL_BLUE_BORDER, 18, 16)
	UIThemeHelper.style_button(shop_btn, UIThemeHelper.COL_PURPLE, UIThemeHelper.COL_PURPLE_BORDER, 18, 16)
	UIThemeHelper.style_button(tutorial_ok_btn, UIThemeHelper.COL_GOLD, UIThemeHelper.COL_GOLD_BORDER, 20, 18)

	UIThemeHelper.style_button(btn_play, UIThemeHelper.COL_GOLD, UIThemeHelper.COL_GOLD_BORDER, 22, 22)
	UIThemeHelper.style_button(btn_create, UIThemeHelper.COL_BLUE, UIThemeHelper.COL_BLUE_BORDER, 20, 18)
	UIThemeHelper.style_button(btn_join_code, UIThemeHelper.COL_PURPLE, UIThemeHelper.COL_PURPLE_BORDER, 20, 18)
	UIThemeHelper.style_button(btn_friends, UIThemeHelper.COL_GREEN, UIThemeHelper.COL_GREEN_BORDER, 20, 18)
	UIThemeHelper.style_button(btn_training, UIThemeHelper.COL_NAVY_DARK, UIThemeHelper.COL_GOLD_BORDER, 18, 17)
	UIThemeHelper.style_button(btn_ranking, UIThemeHelper.COL_NAVY_DARK, UIThemeHelper.COL_BORDER_CYAN, 18, 17)
	UIThemeHelper.style_button(btn_custom, UIThemeHelper.COL_NAVY_DARK, UIThemeHelper.COL_PURPLE_BORDER, 18, 17)
	UIThemeHelper.style_button(btn_settings, UIThemeHelper.COL_NAVY_DARK, UIThemeHelper.COL_BORDER_CYAN, 18, 17)

	_style_mode_modal()

	UIThemeHelper.style_button(code_join_btn, UIThemeHelper.COL_GREEN, UIThemeHelper.COL_GREEN_BORDER, 18, 18)
	UIThemeHelper.style_button(code_close_btn, UIThemeHelper.COL_RED, UIThemeHelper.COL_RED_BORDER, 16, 16)

func _style_mode_modal() -> void:
	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.035, 0.075, 0.22, 0.96)
	panel_sb.border_color = Color(0.32, 0.62, 1.0, 0.42)
	panel_sb.set_border_width_all(2)
	panel_sb.set_corner_radius_all(22)
	panel_sb.content_margin_left = 24.0
	panel_sb.content_margin_right = 24.0
	panel_sb.content_margin_top = 18.0
	panel_sb.content_margin_bottom = 20.0
	panel_sb.shadow_color = Color(0.0, 0.01, 0.08, 0.65)
	panel_sb.shadow_size = 24
	panel_sb.shadow_offset = Vector2(0, 10)
	mode_modal.add_theme_stylebox_override("panel", panel_sb)

	mode_title.add_theme_font_size_override("font_size", 22)
	mode_title.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
	mode_title.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.14, 0.9))
	mode_title.add_theme_constant_override("outline_size", 2)

	var muted_col := Color(0.70, 0.80, 0.96, 0.90)
	mode_subtitle.add_theme_color_override("font_color", muted_col)
	category_lbl.add_theme_color_override("font_color", muted_col)
	mode_status.add_theme_color_override("font_color", Color(0.95, 0.84, 0.56, 0.95))

	var close_normal := StyleBoxFlat.new()
	close_normal.bg_color = Color(0.10, 0.16, 0.36, 0.82)
	close_normal.border_color = Color(0.55, 0.70, 0.96, 0.32)
	close_normal.set_border_width_all(1)
	close_normal.set_corner_radius_all(12)
	var close_hover := close_normal.duplicate() as StyleBoxFlat
	close_hover.bg_color = Color(0.78, 0.16, 0.26, 0.92)
	close_hover.border_color = Color(1.0, 0.62, 0.68, 0.9)
	var close_pressed := close_hover.duplicate() as StyleBoxFlat
	close_pressed.bg_color = Color(0.62, 0.12, 0.20, 0.95)
	mode_close_btn.add_theme_stylebox_override("normal", close_normal)
	mode_close_btn.add_theme_stylebox_override("hover", close_hover)
	mode_close_btn.add_theme_stylebox_override("focus", close_hover)
	mode_close_btn.add_theme_stylebox_override("pressed", close_pressed)
	mode_close_btn.add_theme_font_size_override("font_size", 16)
	mode_close_btn.add_theme_color_override("font_color", Color.WHITE)
	mode_close_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	mode_close_btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	mode_close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var opt_normal := StyleBoxFlat.new()
	opt_normal.bg_color = Color(0.06, 0.12, 0.33, 0.94)
	opt_normal.border_color = Color(0.30, 0.62, 1.0, 0.50)
	opt_normal.set_border_width_all(1)
	opt_normal.set_corner_radius_all(12)
	opt_normal.content_margin_left = 14.0
	opt_normal.content_margin_right = 14.0
	opt_normal.content_margin_top = 8.0
	opt_normal.content_margin_bottom = 8.0
	var opt_hover := opt_normal.duplicate() as StyleBoxFlat
	opt_hover.bg_color = Color(0.09, 0.18, 0.45, 0.98)
	opt_hover.border_color = Color(0.45, 0.74, 1.0, 0.78)
	var opt_list: Array[OptionButton] = [category_opt, _q_count_opt, _time_limit_opt, _max_players_opt]
	for ob in opt_list:
		if ob == null:
			continue
		ob.add_theme_stylebox_override("normal", opt_normal)
		ob.add_theme_stylebox_override("hover", opt_hover)
		ob.add_theme_stylebox_override("focus", opt_hover)
		ob.add_theme_stylebox_override("pressed", opt_hover)
		ob.add_theme_font_size_override("font_size", 14)
		ob.add_theme_color_override("font_color", Color.WHITE)
		ob.add_theme_color_override("font_hover_color", Color.WHITE)
		ob.add_theme_color_override("font_pressed_color", Color.WHITE)
		ob.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var pop: PopupMenu = ob.get_popup()
		if pop != null:
			var pop_panel := StyleBoxFlat.new()
			pop_panel.bg_color = Color(0.04, 0.09, 0.26, 0.98)
			pop_panel.border_color = Color(0.32, 0.64, 1.0, 0.55)
			pop_panel.set_border_width_all(1)
			pop_panel.set_corner_radius_all(12)
			pop_panel.set_content_margin_all(6)
			var pop_hover := StyleBoxFlat.new()
			pop_hover.bg_color = Color(0.14, 0.32, 0.72, 0.92)
			pop_hover.set_corner_radius_all(8)
			pop.add_theme_stylebox_override("panel", pop_panel)
			pop.add_theme_stylebox_override("hover", pop_hover)
			pop.add_theme_font_size_override("font_size", 14)
			pop.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
			pop.add_theme_color_override("font_hover_color", Color.WHITE)

	_style_mode_card(mode_classic_btn, Color(0.11, 0.11, 0.22, 0.94), Color(1.0, 0.78, 0.22, 0.95))
	_style_mode_card(mode_survival_btn, Color(0.10, 0.08, 0.26, 0.94), Color(0.72, 0.44, 1.0, 0.95))
	_style_mode_card(mode_blitz_btn, Color(0.05, 0.14, 0.23, 0.94), Color(0.26, 0.88, 0.54, 0.95))

func _style_mode_card(btn: Button, tint_bg: Color, accent_col: Color) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = tint_bg
	normal.border_color = accent_col
	normal.border_width_top = 4
	normal.border_width_left = 1
	normal.border_width_right = 1
	normal.border_width_bottom = 1
	normal.set_corner_radius_all(16)
	normal.shadow_color = Color(0.0, 0.02, 0.10, 0.36)
	normal.shadow_size = 8
	normal.shadow_offset = Vector2(0, 4)

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = tint_bg.lightened(0.12)
	hover.border_color = accent_col.lightened(0.18)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = tint_bg.darkened(0.14)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("pressed", pressed)

func _connect_signals() -> void:
	GameState.profile_updated.connect(_refresh_header)
	GameState.connection_status_changed.connect(func(_ok, _txt): _refresh_header())
	resized.connect(_update_modal_layout)

	profile_btn.pressed.connect(func(): SceneRouter.navigate_to("profile"))
	daily_btn.pressed.connect(_on_claim_daily)
	help_btn.pressed.connect(func():
		AudioManager.stop_host_speech()
		mode_modal.visible = false
		code_modal.visible = false
		modal_backdrop.visible = true
		tutorial_modal.visible = true
		UIThemeHelper.animate_pop_in(tutorial_modal, 0.0, 0.22)
	)
	tutorial_ok_btn.pressed.connect(func():
		tutorial_modal.visible = false
		modal_backdrop.visible = false
		GameState.tutorial_seen = true
		GameState.save_identity()
	)
	history_btn.pressed.connect(func(): SceneRouter.navigate_to("history"))
	shop_btn.pressed.connect(func(): SceneRouter.navigate_to("shop"))

	btn_play.pressed.connect(func(): _open_mode_modal("quick_play", "JOGAR ONLINE"))
	btn_create.pressed.connect(func(): _open_mode_modal("create_public", "CRIAR SALA PÚBLICA"))
	btn_friends.pressed.connect(func(): _open_mode_modal("create_private", "JOGAR COM AMIGOS"))
	btn_training.pressed.connect(func(): _open_mode_modal("training", "TREINAMENTO SOLO"))
	btn_join_code.pressed.connect(_open_code_modal)
	btn_ranking.pressed.connect(func(): SceneRouter.navigate_to("ranking"))
	btn_custom.pressed.connect(func(): SceneRouter.navigate_to("character_select"))
	btn_settings.pressed.connect(func(): SceneRouter.navigate_to("settings"))

	mode_classic_btn.pressed.connect(func(): _execute_mode_choice("classic"))
	mode_survival_btn.pressed.connect(func(): _execute_mode_choice("survival"))
	mode_blitz_btn.pressed.connect(func(): _execute_mode_choice("blitz"))
	mode_close_btn.pressed.connect(_close_all_modals)

	code_join_btn.pressed.connect(_on_join_code_confirm)
	code_close_btn.pressed.connect(_close_all_modals)
	modal_backdrop.gui_input.connect(_on_modal_backdrop_input)

	hero_tap_area.gui_input.connect(_on_hero_tap)

func _close_all_modals() -> void:
	mode_modal.visible = false
	code_modal.visible = false
	tutorial_modal.visible = false
	modal_backdrop.visible = false

func _on_modal_backdrop_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or (event is InputEventScreenTouch and event.pressed):
		_close_all_modals()

func _refresh_header() -> void:
	var lv := int(GameState.profile.get("level", 1))
	profile_btn.text = "👤 %s  (Nv. %d)" % [GameState.username, lv]
	coins_lbl.text = "🪙 %d Moedas" % int(GameState.profile.get("coins", 0))
	if GameState.can_claim_daily():
		daily_btn.text = "🎁 +100"
		daily_btn.disabled = false
		UIThemeHelper.style_button(daily_btn, UIThemeHelper.COL_GOLD, UIThemeHelper.COL_GOLD_BORDER, 16, 15)
	else:
		daily_btn.text = "🎁 Hoje ✓"
		daily_btn.disabled = true
		UIThemeHelper.style_button(daily_btn, UIThemeHelper.COL_NAVY_DARK, UIThemeHelper.COL_BORDER_CYAN, 16, 14)
	if NetworkManager.is_online():
		conn_lbl.text = "● Online"
		conn_lbl.modulate = Color(0.45, 1.0, 0.55)
	else:
		conn_lbl.text = "○ Reconectando / Offline"
		conn_lbl.modulate = Color(1.0, 0.72, 0.35)

func _on_hero_tap(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var pick := HostLines.hero_tap()
		AudioManager.speak_host(String(pick[0]), String(pick[0]), String(pick[1]), 4.0)

func _open_mode_modal(action: String, title_txt: String) -> void:
	_pending_action = action
	AudioManager.stop_host_speech()
	var clean_title := title_txt.replace(" — Escolha a Modalidade", "").replace(" — Modalidade", "").replace(" (Sala Privada)", "")
	mode_title.text = clean_title
	_refresh_mode_modal_copy()
	mode_status.text = ""
	mode_status.visible = false
	modal_backdrop.visible = true
	mode_modal.visible = true
	code_modal.visible = false
	tutorial_modal.visible = false
	_update_modal_layout()
	UIThemeHelper.animate_pop_in(mode_modal, 0.0, 0.22)

func _refresh_mode_modal_copy() -> void:
	var is_training := (_pending_action == "training")
	var show_room_cap := (_pending_action in ["create_public", "create_private"])
	if _max_players_lbl != null:
		_max_players_lbl.visible = show_room_cap
	if _max_players_opt != null:
		_max_players_opt.visible = show_room_cap
	if is_training:
		mode_subtitle.text = "Pratique contra 3 bots • Escolha o tema, nº de perguntas, tempo e estilo"
	elif _pending_action == "create_public":
		mode_subtitle.text = "Configure sua sala pública (tema, nº de perguntas, tempo e vagas)"
	elif _pending_action == "create_private":
		mode_subtitle.text = "Configure sua sala privada com código para jogar com amigos"
	else:
		mode_subtitle.text = "Entre rápido em uma partida online do Super Quiz"

	if _mode_cards.has("classic"):
		(_mode_cards["classic"]["spec"] as Label).text = "10 perguntas • 15s"
		(_mode_cards["classic"]["desc"] as Label).text = "Você vs 3 Bots" if is_training else "4 a 8 jogadores"
	if _mode_cards.has("duo"):
		(_mode_cards["duo"]["spec"] as Label).text = "8 perguntas • 15s"
		(_mode_cards["duo"]["desc"] as Label).text = "Você vs 1 Bot" if is_training else "Duelo 1v1 (2 Jog.)"
	if _mode_cards.has("survival"):
		(_mode_cards["survival"]["spec"] as Label).text = "3 vidas"
		(_mode_cards["survival"]["desc"] as Label).text = "Errou, perde 1 vida" if is_training else "Último no palco vence"
	if _mode_cards.has("blitz"):
		(_mode_cards["blitz"]["spec"] as Label).text = "5 perguntas • 12s"
		(_mode_cards["blitz"]["desc"] as Label).text = "Partida expressa" if is_training else "2 a 4 jogadores"

func _update_modal_layout() -> void:
	if mode_modal == null:
		return
	var vp_sz := get_viewport_rect().size
	if vp_sz.x <= 0.0 or vp_sz.y <= 0.0:
		vp_sz = Vector2(1280.0, 720.0)
	var modal_w := clampf(vp_sz.x * 0.78, 660.0, 840.0)
	var compact := vp_sz.y < 520.0
	var card_h := 112.0 if compact else 132.0
	for btn in [mode_classic_btn, _mode_duo_btn, mode_survival_btn, mode_blitz_btn]:
		if btn != null:
			btn.custom_minimum_size = Vector2(148.0 if compact else 174.0, card_h)
	mode_modal.custom_minimum_size = Vector2(modal_w, 0.0)
	var min_sz := mode_modal.get_combined_minimum_size()
	var w := maxf(modal_w, min_sz.x)
	var h := min_sz.y
	mode_modal.offset_left = -w * 0.5
	mode_modal.offset_right = w * 0.5
	mode_modal.offset_top = -h * 0.5
	mode_modal.offset_bottom = h * 0.5
	mode_modal.size = Vector2(w, h)
	mode_modal.pivot_offset = Vector2(w * 0.5, h * 0.5)

func _on_claim_daily() -> void:
	var res := GameState.claim_daily_bonus()
	if bool(res.get("ok", false)):
		AudioManager.play_sfx("victory")
		_refresh_header()
		var dl := HostLines.daily_bonus()
		AudioManager.speak_host(String(dl[0]), String(dl[1]), "Celebrate", 4.0)

func _execute_mode_choice(mode: String) -> void:
	var sel_cat := String(category_opt.get_item_metadata(category_opt.selected)) if category_opt.selected >= 0 else "Todas"
	var sel_q := int(_q_count_opt.get_item_metadata(_q_count_opt.selected)) if (_q_count_opt != null and _q_count_opt.selected >= 0) else 0
	var sel_t := int(_time_limit_opt.get_item_metadata(_time_limit_opt.selected)) if (_time_limit_opt != null and _time_limit_opt.selected >= 0) else 0
	var sel_mp := int(_max_players_opt.get_item_metadata(_max_players_opt.selected)) if (_max_players_opt != null and _max_players_opt.selected >= 0) else 8

	GameState.selected_category = sel_cat
	GameState.custom_question_count = sel_q
	GameState.custom_time_limit = sel_t
	GameState.custom_max_players = 2 if mode == "duo" else sel_mp

	if _pending_action == "training":
		GameState.reset_match_runtime()
		GameState.is_training_mode = true
		GameState.current_mode = mode
		mode_modal.visible = false
		modal_backdrop.visible = false
		SceneRouter.navigate_to("match_stage", true)
		return

	mode_status.text = "Conectando ao servidor Nakama..."
	mode_status.visible = true
	_update_modal_layout()
	var res: Dictionary
	if _pending_action == "quick_play":
		res = await NetworkManager.find_or_join_public_room(mode, sel_cat)
	elif _pending_action == "create_public":
		res = await NetworkManager.create_room(mode, false, sel_mp, sel_cat, sel_q, sel_t)
	else:
		res = await NetworkManager.create_room(mode, true, sel_mp, sel_cat, sel_q, sel_t)

	if bool(res.get("ok", false)):
		mode_modal.visible = false
		modal_backdrop.visible = false
		SceneRouter.navigate_to("lobby", true)
	else:
		mode_status.text = "Sem conexão (%s). Você pode jogar TREINAMENTO com 3 Bots ou configurar o IP do servidor em Configurações." % String(res.get("error", "Offline"))
		mode_status.visible = true
		_update_modal_layout()

func _open_code_modal() -> void:
	AudioManager.stop_host_speech()
	mode_modal.visible = false
	tutorial_modal.visible = false
	modal_backdrop.visible = true
	code_modal.visible = true
	code_status.text = "Digite o código de 4 dígitos ou escolha uma sala pública abaixo:"
	code_input.text = ""
	code_input.grab_focus()
	UIThemeHelper.animate_pop_in(code_modal, 0.0, 0.22)
	_load_public_rooms()

func _load_public_rooms() -> void:
	for c in public_rooms_box.get_children():
		c.queue_free()
	var res := await NetworkManager.list_public_rooms()
	var rooms: Array = res.get("data", {}).get("rooms", []) if bool(res.get("ok", false)) else []
	if rooms.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "Nenhuma sala pública aberta no momento. Crie uma!"
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		public_rooms_box.add_child(empty_lbl)
		return
	for r in rooms:
		var b := Button.new()
		var code := String(r.get("code", ""))
		var mode := String(r.get("mode", "classic")).capitalize()
		var cnt := int(r.get("player_count", 1))
		var max_p := int(r.get("max_players", 8))
		var host := String(r.get("host_name", "Anfitrião"))
		b.text = "Sala %s • %s (%s) • %d/%d" % [code, mode, host, cnt, max_p]
		UIThemeHelper.style_button(b, UIThemeHelper.COL_BLUE, UIThemeHelper.COL_BLUE_BORDER, 14, 15)
		b.pressed.connect(func():
			code_input.text = code
			_on_join_code_confirm()
		)
		public_rooms_box.add_child(b)

func _on_join_code_confirm() -> void:
	var code := code_input.text.strip_edges().to_upper()
	if code.length() < 4:
		code_status.text = "Informe um código válido (ex: 4827)."
		return
	code_status.text = "Entrando na sala %s..." % code
	var res := await NetworkManager.join_room_by_code(code)
	if bool(res.get("ok", false)):
		code_modal.visible = false
		modal_backdrop.visible = false
		SceneRouter.navigate_to("lobby", true)
	else:
		code_status.text = String(res.get("error", "Não foi possível entrar na sala."))
