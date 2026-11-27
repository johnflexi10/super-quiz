extends Control

signal answer_chosen(choice_index: int)
signal lifeline_requested(lifeline: String)
signal reaction_requested(anim_name: String)
signal pause_requested()

const LETTERS := ["A", "B", "C", "D"]

@onready var score_lbl: Label = $Margin/RootVBox/TopBar/ScorePanel/HBox/ScoreLabel
@onready var streak_lbl: Label = $Margin/RootVBox/TopBar/ScorePanel/HBox/StreakLabel
@onready var lives_lbl: Label = $Margin/RootVBox/TopBar/ScorePanel/HBox/LivesLabel
@onready var timer_ring: CircularTimer = $Margin/RootVBox/TopBar/TimerBox/CircularTimer
@onready var timer_lbl: Label = $Margin/RootVBox/TopBar/TimerBox/CircularTimer/TimeLabel
@onready var btn_5050: Button = $Margin/RootVBox/TopBar/LifelinesBox/Btn5050
@onready var btn_audience: Button = $Margin/RootVBox/TopBar/LifelinesBox/BtnAudience
@onready var btn_skip: Button = $Margin/RootVBox/TopBar/LifelinesBox/BtnSkip
@onready var btn_pause: Button = $Margin/RootVBox/TopBar/PauseButton
@onready var btn_react_celebrate: Button = $Margin/RootVBox/TopBar/ReactBox/BtnReactCelebrate
@onready var btn_react_surprise: Button = $Margin/RootVBox/TopBar/ReactBox/BtnReactSurprise
@onready var btn_react_confused: Button = $Margin/RootVBox/TopBar/ReactBox/BtnReactConfused

@onready var nameplates_overlay: Control = $NameplatesOverlay
@onready var players_strip: HBoxContainer = $Margin/RootVBox/PlayersStrip
@onready var category_lbl: Label = $Margin/RootVBox/QuestionPanel/VBox/MetaRow/CategoryLabel
@onready var progress_lbl: Label = $Margin/RootVBox/QuestionPanel/VBox/MetaRow/ProgressLabel
@onready var round_progress_bar: ProgressBar = $Margin/RootVBox/QuestionPanel/VBox/RoundProgressBar
@onready var question_lbl: Label = $Margin/RootVBox/QuestionPanel/VBox/QuestionLabel
@onready var feedback_lbl: Label = $Margin/RootVBox/QuestionPanel/VBox/FeedbackLabel
@onready var audience_panel: PanelContainer = $Margin/RootVBox/AudiencePanel
@onready var audience_lbl: Label = $Margin/RootVBox/AudiencePanel/AudienceVBox/AudienceLabel
@onready var audience_bars: HBoxContainer = $Margin/RootVBox/AudiencePanel/AudienceVBox/AudienceBars

@onready var options_pad: MarginContainer = $Margin/RootVBox/OptionsPad
@onready var options_grid: GridContainer = $Margin/RootVBox/OptionsPad/OptionsGrid
@onready var option_buttons: Array[Button] = [
	$Margin/RootVBox/OptionsPad/OptionsGrid/OptA,
	$Margin/RootVBox/OptionsPad/OptionsGrid/OptB,
	$Margin/RootVBox/OptionsPad/OptionsGrid/OptC,
	$Margin/RootVBox/OptionsPad/OptionsGrid/OptD,
]

var _locked: bool = false
var _eliminated_choices: Array = []
var _last_tick_sec: int = -1
var _last_spoken_q_idx: int = -1
var _lifelines_left := {"5050": 1, "audience": 1, "skip": 1}
var _host_card: PlayerNameplateCard = null
var _comp_cards: Array[PlayerNameplateCard] = []
var _option_text_labels: Array[Label] = []
var _cards_built_for_desks: bool = false
var _is_all_in_round: bool = false

func _ready() -> void:
	_style_top_and_question_panels()
	UIThemeHelper.style_progress_bar(round_progress_bar, UIThemeHelper.COL_GOLD)
	UIThemeHelper.style_label_title(category_lbl, 13, Color(1.0, 0.88, 0.25))
	UIThemeHelper.style_label_title(progress_lbl, 13, Color(0.76, 0.92, 1.0))
	UIThemeHelper.style_label_title(question_lbl, 22, Color.WHITE)
	UIThemeHelper.style_label_title(timer_lbl, 24, Color.WHITE)
	UIThemeHelper.style_label_title(audience_lbl, 14, Color(0.92, 0.84, 1.0))

	UIThemeHelper.style_button(btn_5050, UIThemeHelper.COL_BLUE, UIThemeHelper.COL_BLUE_BORDER, 20, 15)
	UIThemeHelper.style_button(btn_audience, UIThemeHelper.COL_BLUE, UIThemeHelper.COL_BLUE_BORDER, 20, 15)
	UIThemeHelper.style_button(btn_skip, UIThemeHelper.COL_BLUE, UIThemeHelper.COL_BLUE_BORDER, 20, 15)
	UIThemeHelper.style_button(btn_pause, UIThemeHelper.COL_PURPLE, UIThemeHelper.COL_PURPLE_BORDER, 16, 17)
	UIThemeHelper.style_button(btn_react_celebrate, UIThemeHelper.COL_NAVY_DARK, UIThemeHelper.COL_GOLD_BORDER, 16, 17)
	UIThemeHelper.style_button(btn_react_surprise, UIThemeHelper.COL_NAVY_DARK, UIThemeHelper.COL_BORDER_CYAN, 16, 17)
	UIThemeHelper.style_button(btn_react_confused, UIThemeHelper.COL_NAVY_DARK, UIThemeHelper.COL_PURPLE_BORDER, 16, 17)

	_setup_arcade_option_buttons()
	for i in range(4):
		var idx := i
		option_buttons[i].pressed.connect(func(): _choose(idx))

	btn_5050.pressed.connect(func(): _use_lifeline("5050"))
	btn_audience.pressed.connect(func(): _use_lifeline("audience"))
	btn_skip.pressed.connect(func(): _use_lifeline("skip"))
	btn_pause.pressed.connect(func(): emit_signal("pause_requested"))
	btn_react_celebrate.pressed.connect(func(): emit_signal("reaction_requested", "Celebrate"))
	btn_react_surprise.pressed.connect(func(): emit_signal("reaction_requested", "Surprise"))
	btn_react_confused.pressed.connect(func(): emit_signal("reaction_requested", "Confused"))

	get_viewport().size_changed.connect(_on_resized)
	resized.connect(_on_resized)
	_update_responsive_grid()
	UIThemeHelper.attach_click_sfx(self)
	UIThemeHelper.attach_button_juice(options_grid)
	if not GameState.current_question.is_empty():
		display_question(GameState.current_question)

const CATEGORY_THEMES := {
	"Ciência": { "icon": "🔬", "col": Color(0.22, 0.94, 0.88), "border": Color(0.20, 0.90, 0.86, 0.96) },
	"Esportes": { "icon": "⚽", "col": Color(0.32, 0.98, 0.44), "border": Color(0.28, 0.92, 0.42, 0.96) },
	"Cultura Pop": { "icon": "🎬", "col": Color(1.0, 0.44, 0.86), "border": Color(0.96, 0.38, 0.84, 0.96) },
	"Geografia": { "icon": "🌍", "col": Color(0.32, 0.78, 1.0), "border": Color(0.28, 0.74, 1.0, 0.96) },
	"História": { "icon": "🏛️", "col": Color(1.0, 0.80, 0.28), "border": Color(0.98, 0.78, 0.26, 0.96) },
	"Animais": { "icon": "🐾", "col": Color(0.62, 0.98, 0.32), "border": Color(0.56, 0.94, 0.28, 0.96) },
	"Comida": { "icon": "🍕", "col": Color(1.0, 0.58, 0.24), "border": Color(0.98, 0.54, 0.22, 0.96) },
	"Cotidiano": { "icon": "💡", "col": Color(1.0, 0.88, 0.32), "border": Color(0.96, 0.82, 0.32, 0.96) },
}

func _style_top_and_question_panels(cat_name: String = "") -> void:
	var panel_bg := Color(0.05, 0.11, 0.34, 0.93)
	var border_col := Color(0.95, 0.80, 0.36, 0.96)
	var score_bg := UIThemeHelper.COL_BLUE.darkened(0.22)
	var score_border := UIThemeHelper.COL_BLUE_BORDER
	var bar_fill := UIThemeHelper.COL_GOLD

	match GameState.current_mode:
		"survival":
			panel_bg = Color(0.26, 0.04, 0.08, 0.94)
			border_col = Color(1.0, 0.36, 0.22, 0.96)
			score_bg = Color(0.58, 0.08, 0.14, 0.95)
			score_border = Color(1.0, 0.46, 0.38, 1.0)
			bar_fill = Color(1.0, 0.32, 0.18, 1.0)
		"duo":
			panel_bg = Color(0.22, 0.04, 0.24, 0.94)
			border_col = Color(1.0, 0.34, 0.76, 0.96)
			score_bg = Color(0.50, 0.08, 0.44, 0.95)
			score_border = Color(1.0, 0.46, 0.82, 1.0)
			bar_fill = Color(1.0, 0.32, 0.72, 1.0)
		"blitz":
			panel_bg = Color(0.16, 0.04, 0.32, 0.94)
			border_col = Color(0.48, 1.0, 0.24, 0.96)
			score_bg = Color(0.36, 0.08, 0.68, 0.95)
			score_border = Color(0.56, 1.0, 0.32, 1.0)
			bar_fill = Color(0.46, 0.98, 0.22, 1.0)

	if CATEGORY_THEMES.has(cat_name) and GameState.current_mode == "classic":
		border_col = CATEGORY_THEMES[cat_name]["border"]
		bar_fill = CATEGORY_THEMES[cat_name]["col"]

	$Margin/RootVBox/TopBar/ScorePanel.add_theme_stylebox_override("panel", UIThemeHelper.make_glossy_box(score_bg, score_border, 2, true, 8, 10))
	var q_sb := StyleBoxFlat.new()
	q_sb.bg_color = panel_bg
	q_sb.border_color = border_col
	q_sb.set_border_width_all(2)
	q_sb.set_corner_radius_all(16)
	q_sb.content_margin_left = 18.0
	q_sb.content_margin_right = 18.0
	q_sb.content_margin_top = 8.0
	q_sb.content_margin_bottom = 10.0
	q_sb.shadow_color = Color(0.0, 0.02, 0.12, 0.48)
	q_sb.shadow_size = 12
	q_sb.shadow_offset = Vector2(0, 5)
	$Margin/RootVBox/QuestionPanel.add_theme_stylebox_override("panel", q_sb)
	UIThemeHelper.style_progress_bar(round_progress_bar, bar_fill)
	UIThemeHelper.style_card_panel(audience_panel, panel_bg.darkened(0.25), UIThemeHelper.COL_PURPLE_BORDER, 18)

func _setup_arcade_option_buttons() -> void:
	_option_text_labels.clear()
	var letter_cols := [
		Color(1.0, 0.82, 0.24),
		Color(0.36, 0.78, 1.0),
		Color(0.80, 0.54, 1.0),
		Color(0.38, 0.96, 0.50),
	]
	for i in range(4):
		var btn := option_buttons[i]
		UIThemeHelper.style_option_button(btn, i)
		btn.text = ""
		for ch in btn.get_children():
			ch.queue_free()

		var margin := MarginContainer.new()
		margin.set_anchors_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 10)
		margin.add_theme_constant_override("margin_right", 12)
		margin.add_theme_constant_override("margin_top", 4)
		margin.add_theme_constant_override("margin_bottom", 6)
		btn.add_child(margin)

		var hbox := HBoxContainer.new()
		hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_theme_constant_override("separation", 10)
		margin.add_child(hbox)

		var badge := PanelContainer.new()
		badge.custom_minimum_size = Vector2(38, 38)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = Color(0.05, 0.09, 0.22, 0.96)
		bsb.border_color = letter_cols[i]
		bsb.set_border_width_all(2)
		bsb.set_corner_radius_all(19)
		badge.add_theme_stylebox_override("panel", bsb)
		hbox.add_child(badge)

		var letter_lbl := Label.new()
		letter_lbl.text = LETTERS[i]
		letter_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letter_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		letter_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		letter_lbl.add_theme_font_size_override("font_size", 20)
		letter_lbl.add_theme_color_override("font_color", letter_cols[i])
		letter_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.14, 1.0))
		letter_lbl.add_theme_constant_override("outline_size", 2)
		badge.add_child(letter_lbl)

		var txt_lbl := Label.new()
		txt_lbl.custom_minimum_size = Vector2(150, 0)
		txt_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		txt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		txt_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		txt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		txt_lbl.clip_text = true
		txt_lbl.max_lines_visible = 2
		txt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		txt_lbl.add_theme_font_size_override("font_size", 20)
		txt_lbl.add_theme_constant_override("line_spacing", -2)
		txt_lbl.add_theme_color_override("font_color", Color.WHITE)
		txt_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.18, 1.0))
		txt_lbl.add_theme_constant_override("outline_size", 3)
		hbox.add_child(txt_lbl)
		_option_text_labels.append(txt_lbl)

		var right_sp := Control.new()
		right_sp.custom_minimum_size = Vector2(24, 0)
		right_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_child(right_sp)

func _process(_delta: float) -> void:
	if visible:
		_layout_nameplates()

func _on_resized() -> void:
	_update_responsive_grid()
	_layout_nameplates()

func _update_responsive_grid() -> void:
	if options_grid == null:
		return
	var vp_sz := get_viewport_rect().size
	var w := vp_sz.x if vp_sz.x > 0.0 else 1280.0
	var is_portrait := (w < 820.0)
	options_grid.columns = 1 if is_portrait else 2
	if options_pad != null:
		var side_pad := 12 if is_portrait else 68
		options_pad.add_theme_constant_override("margin_left", side_pad)
		options_pad.add_theme_constant_override("margin_right", side_pad)
	var q_panel := $Margin/RootVBox/QuestionPanel as PanelContainer
	if q_panel != null:
		q_panel.size_flags_horizontal = Control.SIZE_FILL if is_portrait else Control.SIZE_SHRINK_CENTER
	var q_vbox := $Margin/RootVBox/QuestionPanel/VBox as VBoxContainer
	if q_vbox != null:
		q_vbox.custom_minimum_size.x = 0.0 if is_portrait else clampf(w * 0.54, 480.0, 660.0)
	for b in option_buttons:
		b.custom_minimum_size = Vector2(240, 60) if not is_portrait else Vector2(200, 66)
	var lf_w := 98 if is_portrait else 112
	btn_5050.custom_minimum_size = Vector2(lf_w, 46)
	btn_audience.custom_minimum_size = Vector2(lf_w + 10, 46)
	btn_skip.custom_minimum_size = Vector2(lf_w - 4, 46)

func reset_lifelines(counts: Dictionary) -> void:
	_lifelines_left = counts.duplicate()
	_refresh_lifeline_buttons()

func _refresh_lifeline_buttons() -> void:
	btn_5050.text = "🔄 50:50 (%d)" % int(_lifelines_left.get("5050", 0))
	btn_5050.disabled = _locked or int(_lifelines_left.get("5050", 0)) <= 0
	btn_audience.text = "👥 Público (%d)" % int(_lifelines_left.get("audience", 0))
	btn_audience.disabled = _locked or int(_lifelines_left.get("audience", 0)) <= 0
	btn_skip.text = "⏭ Pular (%d)" % int(_lifelines_left.get("skip", 0))
	btn_skip.disabled = _locked or int(_lifelines_left.get("skip", 0)) <= 0

func display_question(q: Dictionary) -> void:
	_locked = false
	_eliminated_choices.clear()
	_last_tick_sec = -1
	audience_panel.visible = false
	feedback_lbl.text = ""
	feedback_lbl.visible = false

	var q_num := int(q.get("question_index", 0)) + 1
	var q_total := int(q.get("total_questions", 10))
	var is_all_in := bool(q.get("is_all_in", GameState.is_all_in_round(q_num - 1, q_total, GameState.current_mode)))
	_is_all_in_round = is_all_in
	var cat_raw := String(q.get("category", "Geral"))
	_style_top_and_question_panels(cat_raw)
	var cat_icon := "★"
	var cat_col := Color(1.0, 0.88, 0.25)
	if CATEGORY_THEMES.has(cat_raw):
		cat_icon = String(CATEGORY_THEMES[cat_raw]["icon"])
		cat_col = CATEGORY_THEMES[cat_raw]["col"]
	var mode_tag := " • 🔥 SOBREVIVÊNCIA" if GameState.current_mode == "survival" else (" • ⚡ BLITZ" if GameState.current_mode == "blitz" else (" • ⚔️ DUO 1v1" if GameState.current_mode == "duo" else ""))
	category_lbl.text = "%s %s%s" % [cat_icon, cat_raw.to_upper(), mode_tag]
	UIThemeHelper.style_label_title(category_lbl, 13, cat_col)
	if is_all_in:
		progress_lbl.text = "🔥 VALENDO TUDO OU ZERAR! (%d/%d)" % [q_num, q_total] if q_total > 0 else "🔥 VALENDO TUDO OU ZERAR! (#%d)" % q_num
		UIThemeHelper.style_label_title(progress_lbl, 14, Color(1.0, 0.84, 0.16))
		feedback_lbl.text = "🔥 RODADA VALENDO TUDO OU ZERAR! Acertou: DOBRA seus pontos • Errou: ZERA tudo!"
		feedback_lbl.visible = true
	else:
		progress_lbl.text = "Pergunta %d/%d" % [q_num, q_total] if q_total > 0 else "Pergunta %d" % q_num
		UIThemeHelper.style_label_title(progress_lbl, 13, Color(0.76, 0.92, 1.0))
	round_progress_bar.max_value = float(maxi(q_total, 1))
	round_progress_bar.value = float(q_num)
	question_lbl.text = String(q.get("prompt", "Pergunta?"))
	UIThemeHelper.animate_pop_in($Margin/RootVBox/QuestionPanel, 0.0, 0.22)

	var opts: Array = q.get("options", ["A", "B", "C", "D"])
	for i in range(4):
		var txt := String(opts[i]) if i < opts.size() else ""
		if i < _option_text_labels.size() and is_instance_valid(_option_text_labels[i]):
			_option_text_labels[i].text = txt
		else:
			option_buttons[i].text = "%s:  %s" % [LETTERS[i], txt]
		option_buttons[i].disabled = false
		option_buttons[i].scale = Vector2.ONE
		option_buttons[i].modulate = Color.WHITE
		UIThemeHelper.style_option_button(option_buttons[i], i)

	if q.has("lifelines_remaining"):
		_lifelines_left = q["lifelines_remaining"].duplicate()
	_refresh_lifeline_buttons()
	update_timer(float(q.get("time_limit", 15.0)), float(q.get("time_limit", 15.0)), 0, max(1, GameState.lobby_players.size()))
	var stage := SceneRouter.get_stage()
	if stage != null:
		stage.reset_pedestal_rings()
	update_players_bar(GameState.lobby_players)
	_speak_question_intro(q, q_num, q_total)

var _tension_spoken_q_idx: int = -1

func _speak_question_intro(q: Dictionary, q_num: int, total_q: int) -> void:
	var raw_idx := int(q.get("question_index", 0))
	if raw_idx != _last_spoken_q_idx:
		_last_spoken_q_idx = raw_idx
		_tension_spoken_q_idx = -1
		var prompt_txt := String(q.get("prompt", "Pergunta?"))
		var cat_txt := String(q.get("category", "Geral"))
		var intro := HostLines.question_intro(q_num, total_q, cat_txt, GameState.current_mode)
		var bubble_txt := String(intro[0])
		var anim := String(intro[1])
		var tts_txt := "Pergunta %d, %s: %s" % [q_num, cat_txt, prompt_txt]
		if _is_all_in_round:
			tts_txt = "Valendo tudo ou zerar! " + tts_txt
		AudioManager.speak_host(bubble_txt, tts_txt, anim, 5.2)

func update_timer(time_left: float, max_time: float, answered_count: int, total_players: int) -> void:
	timer_ring.set_timer(time_left, max_time)
	var secs := ceili(maxf(time_left, 0.0))
	timer_lbl.text = str(secs)
	if secs <= 5 and secs > 0 and secs != _last_tick_sec:
		_last_tick_sec = secs
		AudioManager.play_sfx("tick")
		if secs == 5 and not _locked and _tension_spoken_q_idx != _last_spoken_q_idx:
			_tension_spoken_q_idx = _last_spoken_q_idx
			var t_line := HostLines.countdown_tension()
			AudioManager.speak_host(String(t_line[0]), String(t_line[1]), "Surprise", 2.8)
			var st_c := SceneRouter.get_stage()
			if st_c != null:
				st_c.trigger_stage_light_cue("countdown")
	if _locked:
		var tot := maxi(total_players, 1)
		if answered_count < tot:
			feedback_lbl.text = "Resposta confirmada! Aguardando os outros amigos responderem (%d/%d)..." % [answered_count, tot]
		else:
			feedback_lbl.text = "Todos responderam (%d/%d)! Revelando o resultado..." % [answered_count, tot]
		feedback_lbl.visible = true

var _prev_answered_uids: Dictionary = {}

func update_players_bar(players: Array) -> void:
	for c in players_strip.get_children():
		c.queue_free()
	for c in nameplates_overlay.get_children():
		c.queue_free()

	var stage := SceneRouter.get_stage()
	if stage != null:
		stage.update_stage_players(players)
	var use_desks := (stage != null and stage.is_desks_active())
	_cards_built_for_desks = use_desks
	var host_mode := "podium_host" if use_desks else "host"
	var comp_mode := "podium_question" if use_desks else "question"

	_host_card = PlayerNameplateCard.new()
	nameplates_overlay.add_child(_host_card)
	_host_card.configure({}, host_mode)
	_comp_cards.clear()

	# Find current score leader (> 0) for the desk leader crown
	var top_score := 0
	for p_item in players:
		top_score = maxi(top_score, int(p_item.get("score", 0)))

	var my_score := 0
	var my_streak := 0
	var my_lives := 3
	var next_answered := {}
	var newly_locked_cards: Array[PlayerNameplateCard] = []

	for i in range(players.size()):
		var p: Dictionary = players[i]
		var uid := String(p.get("user_id", ""))
		var pscore := int(p.get("score", 0))
		if uid == GameState.user_id or (GameState.is_training_mode and uid == "local") or uid == "p1":
			my_score = pscore
			my_streak = int(p.get("streak", 0))
			my_lives = int(p.get("lives", 3))
		var answered := bool(p.get("answered", false))
		if answered:
			next_answered[uid] = true

		var card_data := p.duplicate()
		card_data["is_leader"] = (top_score > 0 and pscore == top_score)

		var card := PlayerNameplateCard.new()
		nameplates_overlay.add_child(card)
		card.configure(card_data, comp_mode)
		_comp_cards.append(card)
		if answered and not _prev_answered_uids.has(uid):
			newly_locked_cards.append(card)

		if stage != null:
			stage.set_pedestal_ring_state(i, "answered" if answered else "default")

	_prev_answered_uids = next_answered
	var next_mult := GameState.combo_multiplier_for_streak(my_streak + 1)
	if _is_all_in_round:
		score_lbl.text = "Pontos: %d • 🔥 TUDO OU ZERAR!" % my_score
	elif my_streak >= 1:
		score_lbl.text = "Pontos: %d • 🔥%d (Próx %dx)" % [my_score, my_streak, next_mult]
	else:
		score_lbl.text = "Pontos: %d • 100 pts" % my_score
	streak_lbl.visible = false
	lives_lbl.visible = (GameState.current_mode == "survival")
	lives_lbl.text = "Vidas: %d ♥" % my_lives
	_layout_nameplates()
	for lc in newly_locked_cards:
		lc.play_lock_pulse()

func _layout_nameplates() -> void:
	if nameplates_overlay == null or not is_inside_tree():
		return
	var sz := get_viewport_rect().size
	if sz.x <= 0.0 or sz.y <= 0.0:
		sz = Vector2(1280.0, 720.0)
	var stage := SceneRouter.get_stage()
	if stage != null and stage.is_desks_active() != _cards_built_for_desks and not GameState.lobby_players.is_empty():
		update_players_bar(GameState.lobby_players)
		return
	if stage != null and stage.is_desks_active():
		var h_rect := stage.get_podium_screen_rect(true, -1)
		PlayerNameplateCard.place_card_in_podium_rect(_host_card, h_rect, sz)
		for i in range(_comp_cards.size()):
			var p_rect := stage.get_podium_screen_rect(false, i)
			PlayerNameplateCard.place_card_in_podium_rect(_comp_cards[i], p_rect, sz)
		return

	var opt_top := options_grid.global_position.y if options_grid != null and options_grid.global_position.y > 120.0 else sz.y * 0.74
	var card_h := 56.0
	var host_x := -1000.0
	var anchor_y := opt_top - card_h - 8.0
	var comp_xs: Array = []

	if stage != null:
		var hp := stage.get_presenter_screen_pos(Vector3(0.0, 0.0, 0.62))
		host_x = hp.x
		var valid_ys: Array[float] = []
		if hp.y > 0.0:
			valid_ys.append(hp.y)
		for i in range(_comp_cards.size()):
			var pp := stage.get_pedestal_screen_pos(i, Vector3(0.0, 0.0, 0.62))
			comp_xs.append(pp.x)
			if pp.y > 0.0:
				valid_ys.append(pp.y)
		if not valid_ys.is_empty():
			var max_y := valid_ys[0]
			for yv in valid_ys:
				max_y = maxf(max_y, yv)
			anchor_y = minf(maxf(max_y + 2.0, sz.y * 0.50), opt_top - card_h - 6.0)

	PlayerNameplateCard.layout_host_and_competitors(
		_host_card,
		host_x,
		_comp_cards,
		comp_xs,
		sz,
		anchor_y,
		16.0,
		8.0
	)

func lock_choice(choice_index: int) -> void:
	_locked = true
	for i in range(4):
		option_buttons[i].disabled = true
		if i == choice_index:
			option_buttons[i].modulate = Color(1.15, 1.15, 1.15, 1.0)
		else:
			option_buttons[i].modulate = Color(0.55, 0.58, 0.72, 0.75)
	_refresh_lifeline_buttons()
	if choice_index == -1:
		feedback_lbl.text = "Pergunta pulada! Aguardando os outros amigos responderem..."
	else:
		feedback_lbl.text = "Resposta %s confirmada! Aguardando os outros amigos responderem..." % LETTERS[clampi(choice_index, 0, 3)]
	feedback_lbl.visible = true

func apply_lifeline_result(data: Dictionary) -> void:
	AudioManager.play_sfx("lifeline")
	var ltype := String(data.get("lifeline", ""))
	if data.has("lifelines_remaining"):
		_lifelines_left = data["lifelines_remaining"].duplicate()
	_refresh_lifeline_buttons()

	var stage := SceneRouter.get_stage()
	if stage != null:
		stage.play_lifeline_jumbotron(ltype, data)
		if ltype == "5050":
			stage.trigger_stage_light_cue("lifeline_5050")
		elif ltype == "audience":
			stage.trigger_stage_light_cue("lifeline_audience")
		elif ltype == "skip":
			stage.trigger_stage_light_cue("lifeline_skip")

	if ltype == "5050":
		var removed: Array = data.get("removed_indices", [])
		var rem_set := {}
		for idx_v in removed:
			var idx := int(idx_v)
			if idx >= 0 and idx < 4:
				rem_set[idx] = true
				_eliminated_choices.append(idx)
				var btn := option_buttons[idx]
				btn.disabled = true
				if idx < _option_text_labels.size() and is_instance_valid(_option_text_labels[idx]):
					_option_text_labels[idx].text = "✗  " + _option_text_labels[idx].text
				else:
					btn.text = "✗  " + btn.text
				btn.set_deferred("pivot_offset", btn.size * 0.5)
				var bx := btn.position.x
				var tw := create_tween()
				tw.tween_property(btn, "position:x", bx - 8.0, 0.045)
				tw.tween_property(btn, "position:x", bx + 8.0, 0.045)
				tw.tween_property(btn, "position:x", bx, 0.04)
				tw.set_parallel(true)
				tw.tween_property(btn, "scale", Vector2(0.92, 0.92), 0.20).set_trans(Tween.TRANS_CUBIC)
				tw.tween_property(btn, "modulate", Color(0.32, 0.30, 0.40, 0.38), 0.24)
		# Highlight pulse on the 2 remaining valid choices
		for i in range(4):
			if not rem_set.has(i):
				var keep_btn := option_buttons[i]
				keep_btn.set_deferred("pivot_offset", keep_btn.size * 0.5)
				var ktw := create_tween()
				ktw.tween_interval(0.14)
				ktw.tween_property(keep_btn, "scale", Vector2(1.04, 1.04), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				ktw.tween_property(keep_btn, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_SINE)
		feedback_lbl.text = "50:50 ativado! Duas alternativas incorretas removidas."
		feedback_lbl.visible = true
		var l50 := HostLines.lifeline_5050()
		AudioManager.speak_host(String(l50[0]), String(l50[1]), "Surprise", 3.2)
	elif ltype == "audience":
		var votes: Array = data.get("votes", [25, 25, 25, 25])
		var max_v := 0
		for v in votes:
			max_v = maxi(max_v, int(v))
		audience_panel.visible = true
		audience_lbl.text = "📊 PALPITE DA PLATEIA"
		for c in audience_bars.get_children():
			c.queue_free()
		var bar_cols := [UIThemeHelper.COL_GOLD, UIThemeHelper.COL_BLUE, UIThemeHelper.COL_PURPLE, UIThemeHelper.COL_GREEN]
		for i in range(4):
			var pct := int(votes[i]) if i < votes.size() else 0
			var is_top := (pct == max_v and pct > 0)
			var item_vb := VBoxContainer.new()
			item_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			item_vb.add_theme_constant_override("separation", 3)
			var top_l := Label.new()
			top_l.text = "%s: 0%%" % LETTERS[i]
			top_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			top_l.add_theme_font_size_override("font_size", 15 if is_top else 14)
			if is_top:
				top_l.add_theme_color_override("font_color", Color(1.0, 0.90, 0.28))
			var pb := ProgressBar.new()
			pb.custom_minimum_size = Vector2(0, 15 if is_top else 14)
			pb.max_value = 100.0
			pb.value = 0.0
			pb.show_percentage = false
			UIThemeHelper.style_progress_bar(pb, UIThemeHelper.COL_GOLD if is_top else bar_cols[i])
			item_vb.add_child(top_l)
			item_vb.add_child(pb)
			audience_bars.add_child(item_vb)

			var btw := create_tween().set_parallel(true)
			var delay_s := 0.10 + float(i) * 0.07
			btw.tween_property(pb, "value", float(pct), 0.72).set_delay(delay_s).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			btw.tween_method(func(val: float):
				if is_instance_valid(top_l):
					var prefix := "⭐ " if is_top else ""
					top_l.text = "%s%s: %d%%" % [prefix, LETTERS[i], roundi(val)]
			, 0.0, float(pct), 0.72).set_delay(delay_s).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		UIThemeHelper.animate_pop_in(audience_panel, 0.0, 0.22)
		var laud := HostLines.lifeline_audience()
		AudioManager.speak_host(String(laud[0]), String(laud[1]), "Celebrate", 3.2)
	elif ltype == "skip":
		lock_choice(-1)
		if stage != null:
			for i in range(GameState.lobby_players.size()):
				var uid := String(GameState.lobby_players[i].get("user_id", ""))
				if uid == GameState.user_id or (GameState.is_training_mode and uid == "local") or uid == "p1":
					stage.set_pedestal_ring_state(i, "skipped")
					break
		_spawn_skip_banner()
		var lsk := HostLines.lifeline_skip()
		AudioManager.speak_host(String(lsk[0]), String(lsk[1]), "Surprise", 2.8)

func _spawn_skip_banner() -> void:
	if not is_inside_tree():
		return
	var banner := PanelContainer.new()
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIThemeHelper.style_card_panel(banner, Color(0.32, 0.10, 0.58, 0.96), Color(0.84, 0.56, 1.0), 18)
	var lbl := Label.new()
	lbl.text = "⏭  PERGUNTA PULADA!"
	UIThemeHelper.style_label_title(lbl, 24, Color(1.0, 0.94, 0.65))
	banner.add_child(lbl)
	add_child(banner)
	var vp := get_viewport_rect().size
	banner.position = Vector2(-360.0, vp.y * 0.42)
	var target_x := (vp.x - 320.0) * 0.5
	var tw := create_tween()
	tw.tween_property(banner, "position:x", target_x, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.15)
	tw.tween_property(banner, "position:x", vp.x + 80.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_callback(banner.queue_free)

func _choose(idx: int) -> void:
	if _locked or idx in _eliminated_choices:
		return
	AudioManager.play_sfx("answer_lock")
	lock_choice(idx)
	emit_signal("answer_chosen", idx)

func _use_lifeline(ltype: String) -> void:
	if _locked or int(_lifelines_left.get(ltype, 0)) <= 0:
		return
	emit_signal("lifeline_requested", ltype)

func _unhandled_input(event: InputEvent) -> void:
	if not visible or _locked:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1, KEY_A: _choose(0)
			KEY_2, KEY_B: _choose(1)
			KEY_3, KEY_C: _choose(2)
			KEY_4, KEY_D: _choose(3)
