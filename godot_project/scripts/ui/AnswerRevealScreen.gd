extends Control

const LETTERS := ["A", "B", "C", "D"]

@onready var nameplates_overlay: Control = $NameplatesOverlay
@onready var banner_panel: PanelContainer = $Margin/VBox/BannerPanel
@onready var banner_vbox: VBoxContainer = $Margin/VBox/BannerPanel/VBox
@onready var header_pill: PanelContainer = $Margin/VBox/BannerPanel/VBox/HeaderPill
@onready var header_lbl: Label = $Margin/VBox/BannerPanel/VBox/HeaderPill/HeaderLabel
@onready var answer_lbl: Label = $Margin/VBox/BannerPanel/VBox/CorrectAnswerLabel
@onready var explanation_lbl: Label = $Margin/VBox/BannerPanel/VBox/ExplanationLabel

var _host_card: PlayerNameplateCard = null
var _comp_cards: Array[PlayerNameplateCard] = []
var _track_time: float = 0.0

func _ready() -> void:
	_apply_banner_theme(Color(0.03, 0.14, 0.30, 0.94), Color(0.32, 0.92, 0.52), Color(0.08, 0.56, 0.28, 0.96), Color(0.45, 0.96, 0.62))
	UIThemeHelper.style_label_title(answer_lbl, 25, Color.WHITE)
	explanation_lbl.add_theme_color_override("font_color", Color(0.84, 0.92, 1.0, 0.95))
	resized.connect(_on_resized)
	_update_banner_width()
	if not GameState.last_reveal.is_empty():
		show_reveal(GameState.last_reveal)

func _process(_delta: float) -> void:
	if visible:
		_layout_nameplates()

func _on_resized() -> void:
	_update_banner_width()
	_layout_nameplates()

func _update_banner_width() -> void:
	if banner_vbox == null:
		return
	var vp_w := get_viewport_rect().size.x
	if vp_w <= 0.0:
		vp_w = 1280.0
	banner_vbox.custom_minimum_size.x = clampf(vp_w * 0.43, 380.0, 560.0)

func _apply_banner_theme(bg: Color, border: Color, pill_bg: Color, pill_border: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(20)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	sb.shadow_color = Color(0.0, 0.02, 0.12, 0.55)
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(0, 6)
	banner_panel.add_theme_stylebox_override("panel", sb)

	var psb := StyleBoxFlat.new()
	psb.bg_color = pill_bg
	psb.border_color = pill_border
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(10)
	psb.content_margin_left = 12
	psb.content_margin_right = 12
	psb.content_margin_top = 4
	psb.content_margin_bottom = 4
	header_pill.add_theme_stylebox_override("panel", psb)
	header_lbl.add_theme_color_override("font_color", Color.WHITE)

func show_reveal(data: Dictionary) -> void:
	_update_banner_width()
	var c_idx := int(data.get("correct_index", 0))
	var c_text := String(data.get("correct_text", ""))
	answer_lbl.text = "%s:  %s" % [LETTERS[clampi(c_idx, 0, 3)], c_text]
	explanation_lbl.text = String(data.get("explanation", ""))
	explanation_lbl.visible = not explanation_lbl.text.is_empty()

	# Clear previous nameplates
	for child in nameplates_overlay.get_children():
		child.queue_free()
	_host_card = null
	_comp_cards.clear()

	# Map current lobby roster scores by user_id
	var score_by_uid := {}
	for lp in GameState.lobby_players:
		score_by_uid[String(lp.get("user_id", ""))] = int(lp.get("score", 0))

	var stage := SceneRouter.get_stage()
	if stage != null:
		stage.set_camera_mode(StageController.CameraMode.REVEAL)
		stage.update_stage_players(GameState.lobby_players)
	var use_desks := (stage != null and stage.is_desks_active())
	var host_mode := "podium_host" if use_desks else "host"
	var comp_mode := "podium_reveal" if use_desks else "reveal"

	# Build Dedicated Host Plate under Presenter Léo
	_host_card = PlayerNameplateCard.new()
	nameplates_overlay.add_child(_host_card)
	_host_card.configure({}, host_mode)

	# Build Competitor Nameplate + Answer Feedback Cards aligned to 3D pedestals
	var results: Array = data.get("player_results", [])
	var top_score := 0
	for r_item in results:
		var ru := String(r_item.get("user_id", ""))
		var rs := int(r_item.get("total_score", int(score_by_uid.get(ru, 0)) + int(r_item.get("points_gained", 0))))
		top_score = maxi(top_score, rs)

	var is_all_in := bool(data.get("is_all_in", false))
	var my_correct := false
	var my_skipped := false
	var my_streak := 0
	var my_lives := 3
	var my_gained := 0
	var my_combo_mult := 1
	var my_zeroed := false
	for idx in range(results.size()):
		var r: Dictionary = results[idx]
		var uid := String(r.get("user_id", ""))
		var ok := bool(r.get("correct", false))
		var skipped := bool(r.get("skipped", false))
		var gained := int(r.get("points_gained", 0))
		var is_me := (not GameState.user_id.is_empty() and uid == GameState.user_id) or (GameState.is_training_mode and uid == "local") or uid == "p1"
		if is_me:
			my_correct = ok
			my_skipped = skipped
			my_streak = int(r.get("streak", 0))
			my_lives = int(r.get("lives", 3))
			my_gained = gained
			my_combo_mult = int(r.get("combo_mult", GameState.combo_multiplier_for_streak(my_streak) if ok else 1))
			my_zeroed = bool(r.get("zeroed", false))

		var card_data := r.duplicate()
		if card_data.has("total_score"):
			card_data["score"] = int(card_data.get("total_score", 0))
		elif not card_data.has("score"):
			card_data["score"] = int(score_by_uid.get(uid, 0)) + gained
		card_data["is_leader"] = (top_score > 0 and int(card_data["score"]) == top_score)
		card_data["is_all_in"] = bool(r.get("is_all_in", is_all_in))

		var card := PlayerNameplateCard.new()
		nameplates_overlay.add_child(card)
		card.configure(card_data, comp_mode)
		_comp_cards.append(card)

		if stage != null:
			var ring_state := "correct" if ok else ("skipped" if skipped else "wrong")
			stage.set_pedestal_ring_state(idx, ring_state)

	_layout_nameplates()
	for idx in range(_comp_cards.size()):
		var r: Dictionary = results[idx]
		var ok := bool(r.get("correct", false))
		var gained := int(r.get("points_gained", 0))
		_comp_cards[idx].play_feedback_motion(ok, 0.05 + float(idx) * 0.045, gained if ok else 0)

	if is_all_in and my_correct:
		header_lbl.text = "🔥 VALENDO TUDO! +%d PTS (PLACAR DOBRADO!)" % my_gained
		_apply_banner_theme(Color(0.03, 0.16, 0.30, 0.94), UIThemeHelper.COL_GOLD_BORDER, Color(0.08, 0.56, 0.28, 0.96), Color(0.45, 0.96, 0.62))
	elif is_all_in and my_zeroed:
		header_lbl.text = "💥 VALENDO TUDO! ERROU E ZEROU O PLACAR!"
		_apply_banner_theme(Color(0.14, 0.05, 0.22, 0.94), UIThemeHelper.COL_GOLD_BORDER, Color(0.62, 0.12, 0.22, 0.96), Color(1.0, 0.48, 0.54))
	elif my_correct and my_combo_mult >= 2:
		header_lbl.text = "✓ ACERTOU! 🔥 COMBO %dx (+%d PTS)" % [my_combo_mult, my_gained]
		_apply_banner_theme(Color(0.03, 0.16, 0.30, 0.94), UIThemeHelper.COL_GOLD_BORDER, Color(0.08, 0.56, 0.28, 0.96), Color(0.45, 0.96, 0.62))
	elif my_correct:
		header_lbl.text = "✓ RESPOSTA CORRETA! (+%d PTS)" % my_gained
		_apply_banner_theme(Color(0.03, 0.16, 0.30, 0.94), UIThemeHelper.COL_GOLD_BORDER, Color(0.08, 0.56, 0.28, 0.96), Color(0.45, 0.96, 0.62))
	elif my_skipped:
		header_lbl.text = "⏭ PERGUNTA PULADA (+0 PTS) • A CERTA ERA:"
		_apply_banner_theme(Color(0.07, 0.08, 0.30, 0.94), UIThemeHelper.COL_PURPLE_BORDER, Color(0.38, 0.14, 0.68, 0.96), Color(0.78, 0.52, 1.0))
	else:
		header_lbl.text = "✗ NÃO FOI DESSA VEZ (+0 PTS) • A CERTA É:"
		_apply_banner_theme(Color(0.14, 0.05, 0.22, 0.94), UIThemeHelper.COL_GOLD_BORDER, Color(0.62, 0.12, 0.22, 0.96), Color(1.0, 0.48, 0.54))

	UIThemeHelper.animate_pop_in(banner_panel, 0.0, 0.24)
	_layout_nameplates()
	_track_time = 0.65

	AudioManager.play_sfx("correct" if my_correct else "wrong")
	AudioManager.play_sfx("applause" if my_correct else "crowd_aww")
	if stage != null:
		stage.play_reveal_reactions(results)
		stage.trigger_stage_light_cue("correct" if my_correct else ("lifeline_skip" if my_skipped else "wrong"))
		if my_correct:
			stage.trigger_confetti(true)

	var rev_pick := HostLines.reveal_line(my_correct, my_skipped, c_text, my_streak, my_lives, GameState.current_mode, my_combo_mult, is_all_in, my_zeroed)
	var host_line := String(rev_pick[0])
	var host_anim := String(rev_pick[1])
	AudioManager.speak_host(host_line, host_line, host_anim, 3.0, true)

func _layout_nameplates() -> void:
	if nameplates_overlay == null or not is_inside_tree():
		return
	var sz := get_viewport_rect().size
	if sz.x <= 0.0 or sz.y <= 0.0:
		sz = Vector2(1280.0, 720.0)
	var stage := SceneRouter.get_stage()
	if stage != null and stage.is_desks_active():
		var h_rect := stage.get_podium_screen_rect(true, -1)
		PlayerNameplateCard.place_card_in_podium_rect(_host_card, h_rect, sz)
		for i in range(_comp_cards.size()):
			var p_rect := stage.get_podium_screen_rect(false, i)
			PlayerNameplateCard.place_card_in_podium_rect(_comp_cards[i], p_rect, sz)
		return

	var host_x := -1000.0
	var anchor_y := sz.y * 0.72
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
			anchor_y = clampf(max_y + 6.0, sz.y * 0.56, sz.y - 84.0)

	PlayerNameplateCard.layout_host_and_competitors(
		_host_card,
		host_x,
		_comp_cards,
		comp_xs,
		sz,
		anchor_y,
		16.0,
		10.0
	)
