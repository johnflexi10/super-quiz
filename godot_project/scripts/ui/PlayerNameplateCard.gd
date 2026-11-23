class_name PlayerNameplateCard
extends PanelContainer

## Reusable broadcast-grade participant nameplate & score feedback badge.

var _name_lbl: Label
var _tag_panel: PanelContainer
var _tag_lbl: Label
var _score_lbl: Label
var _result_panel: PanelContainer
var _result_lbl: Label
var _vbox: VBoxContainer
var _top_row: HBoxContainer
var _bot_row: HBoxContainer

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()

func _build_ui() -> void:
	_vbox = VBoxContainer.new()
	_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vbox.add_theme_constant_override("separation", 4)
	add_child(_vbox)

	_top_row = HBoxContainer.new()
	_top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_row.add_theme_constant_override("separation", 5)
	_vbox.add_child(_top_row)

	_name_lbl = Label.new()
	_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_lbl.clip_text = true
	_name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name_lbl.add_theme_font_size_override("font_size", 15)
	_name_lbl.add_theme_color_override("font_color", Color.WHITE)
	_name_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.14, 1.0))
	_name_lbl.add_theme_constant_override("outline_size", 3)
	_top_row.add_child(_name_lbl)

	_tag_panel = PanelContainer.new()
	_tag_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag_lbl = Label.new()
	_tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag_lbl.add_theme_font_size_override("font_size", 11)
	_tag_lbl.add_theme_color_override("font_color", Color.WHITE)
	_tag_panel.add_child(_tag_lbl)
	_top_row.add_child(_tag_panel)

	_bot_row = HBoxContainer.new()
	_bot_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bot_row.add_theme_constant_override("separation", 6)
	_vbox.add_child(_bot_row)

	_score_lbl = Label.new()
	_score_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_score_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_score_lbl.add_theme_font_size_override("font_size", 14)
	_score_lbl.add_theme_color_override("font_color", Color(0.84, 0.92, 1.0))
	_bot_row.add_child(_score_lbl)

	_result_panel = PanelContainer.new()
	_result_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_result_lbl = Label.new()
	_result_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_result_lbl.add_theme_font_size_override("font_size", 13)
	_result_lbl.add_theme_color_override("font_color", Color.WHITE)
	_result_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.14, 0.85))
	_result_lbl.add_theme_constant_override("outline_size", 2)
	_result_panel.add_child(_result_lbl)
	_bot_row.add_child(_result_panel)

static func _make_plate_style(bg: Color, border: Color, border_w: int = 2, radius: int = 12, pad_x: int = 10, pad_y: int = 6, with_shadow: bool = true) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = float(pad_x)
	sb.content_margin_right = float(pad_x)
	sb.content_margin_top = float(pad_y)
	sb.content_margin_bottom = float(pad_y)
	if with_shadow:
		sb.shadow_color = Color(0.0, 0.02, 0.10, 0.60)
		sb.shadow_size = 8
		sb.shadow_offset = Vector2(0, 4)
	return sb

static func clean_player_name(raw: String) -> String:
	var s := raw.replace(" (Bot)", "").replace("(Bot)", "").strip_edges()
	return "Jogador" if s.is_empty() else s

func configure(data: Dictionary, mode: String) -> void:
	var is_podium := mode.begins_with("podium_")
	if is_podium:
		_configure_podium_led(data, mode)
		return

	_vbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	_vbox.add_theme_constant_override("separation", 4)
	_top_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	_bot_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_lbl.add_theme_font_size_override("font_size", 15)
	_score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_score_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tag_lbl.add_theme_font_size_override("font_size", 11)
	_result_lbl.add_theme_font_size_override("font_size", 13)

	if mode == "host":
		_name_lbl.text = "🎤 Léo"
		_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.34))
		_tag_panel.visible = false
		_score_lbl.text = "APRESENTADOR"
		_score_lbl.add_theme_font_size_override("font_size", 12)
		_score_lbl.add_theme_color_override("font_color", Color(0.95, 0.86, 0.56))
		_result_panel.visible = false
		add_theme_stylebox_override("panel", _make_plate_style(
			Color(0.05, 0.07, 0.26, 0.92),
			Color(1.0, 0.82, 0.24, 0.95),
			2, 13, 10, 6
		))
		return

	var uid := String(data.get("user_id", ""))
	var raw_name := String(data.get("username", "Jogador"))
	var is_bot := uid.begins_with("bot_") or raw_name.contains("(Bot)")
	var is_me := (not GameState.user_id.is_empty() and uid == GameState.user_id) or (GameState.is_training_mode and uid == "local") or uid == "p1"
	var is_host := (not GameState.host_user_id.is_empty() and uid == GameState.host_user_id)

	_name_lbl.text = clean_player_name(raw_name)
	_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.78) if is_me else Color.WHITE)
	_score_lbl.add_theme_font_size_override("font_size", 14)

	# Identity badge pill
	if is_me:
		_tag_panel.visible = true
		_tag_lbl.text = "👑 VOCÊ" if is_host and mode == "lobby" else "VOCÊ"
		_tag_lbl.add_theme_color_override("font_color", Color(0.04, 0.06, 0.18))
		_tag_panel.add_theme_stylebox_override("panel", _make_plate_style(Color(1.0, 0.82, 0.18), Color(1.0, 0.94, 0.55), 1, 7, 6, 2, false))
	elif is_bot:
		_tag_panel.visible = true
		_tag_lbl.text = "IA"
		_tag_lbl.add_theme_color_override("font_color", Color(0.78, 0.94, 1.0))
		_tag_panel.add_theme_stylebox_override("panel", _make_plate_style(Color(0.10, 0.22, 0.48, 0.95), Color(0.28, 0.68, 0.98), 1, 7, 6, 2, false))
	elif is_host and mode == "lobby":
		_tag_panel.visible = true
		_tag_lbl.text = "👑"
		_tag_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.30))
		_tag_panel.add_theme_stylebox_override("panel", _make_plate_style(Color(0.16, 0.12, 0.38, 0.95), Color(1.0, 0.82, 0.20), 1, 7, 5, 2, false))
	else:
		_tag_panel.visible = false

	var base_bg := Color(0.04, 0.14, 0.46, 0.93) if is_me else Color(0.02, 0.07, 0.28, 0.92)
	var base_border := UIThemeHelper.COL_GOLD_BORDER if is_me else Color(0.20, 0.64, 0.98, 0.92)

	if mode == "lobby":
		var conn := bool(data.get("connected", true))
		_score_lbl.text = "● Pronto" if conn else "○ Offline"
		_score_lbl.add_theme_color_override("font_color", Color(0.45, 0.96, 0.62) if conn else Color(1.0, 0.62, 0.42))
		_result_panel.visible = false
		add_theme_stylebox_override("panel", _make_plate_style(base_bg, base_border, 2, 12, 10, 6))
	elif mode == "question":
		var score := int(data.get("score", 0))
		var answered := bool(data.get("answered", false))
		_score_lbl.text = "%d pts" % score
		_score_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42) if is_me else Color(0.84, 0.92, 1.0))
		if answered:
			_result_panel.visible = true
			_result_lbl.text = "✓"
			_result_panel.add_theme_stylebox_override("panel", _make_plate_style(Color(0.08, 0.56, 0.28, 0.96), Color(0.45, 0.96, 0.62), 1, 7, 6, 2, false))
			base_border = Color(0.42, 0.95, 0.60, 0.95)
		else:
			_result_panel.visible = false
		add_theme_stylebox_override("panel", _make_plate_style(base_bg, base_border, 2, 12, 10, 5))
	else:
		_apply_reveal_result(data, is_me, true)

func _apply_reveal_result(data: Dictionary, is_me: bool, with_pts_suffix: bool) -> void:
	var total_score := int(data.get("score", 0))
	var gained := int(data.get("points_gained", 0))
	var ok := bool(data.get("correct", false))
	var skipped := bool(data.get("skipped", false))
	var combo_mult := int(data.get("combo_mult", 1))
	var zeroed := bool(data.get("zeroed", false))
	var is_all_in := bool(data.get("is_all_in", false))
	var prev_score := maxi(0, total_score - gained)

	_result_panel.visible = true
	if ok:
		if is_all_in:
			_result_lbl.text = "🔥 +%d" % gained
		elif combo_mult >= 2:
			_result_lbl.text = "✓ +%d (%dx)" % [gained, combo_mult]
		else:
			_result_lbl.text = "✓ +%d" % gained
		_result_panel.add_theme_stylebox_override("panel", _make_plate_style(Color(0.08, 0.56, 0.28, 0.96), Color(0.45, 0.96, 0.62), 1, 8, 6, 2, false))
		var base_bg := Color(0.03, 0.18, 0.36, 0.94) if is_me else Color(0.02, 0.12, 0.28, 0.92)
		var base_border := UIThemeHelper.COL_GOLD_BORDER if is_me else Color(0.36, 0.92, 0.56, 0.95)
		add_theme_stylebox_override("panel", _make_plate_style(base_bg, base_border, 2, 11 if not with_pts_suffix else 13, 7 if not with_pts_suffix else 10, 4 if not with_pts_suffix else 6, with_pts_suffix))
	elif skipped:
		_result_lbl.text = "⏭ Pulou" if with_pts_suffix else "⏭"
		_result_panel.add_theme_stylebox_override("panel", _make_plate_style(Color(0.38, 0.14, 0.68, 0.96), Color(0.76, 0.48, 1.0), 1, 8, 6, 2, false))
		var base_bg := Color(0.04, 0.14, 0.46, 0.93) if is_me else Color(0.02, 0.07, 0.28, 0.92)
		add_theme_stylebox_override("panel", _make_plate_style(base_bg, Color(0.74, 0.44, 0.98, 0.92), 2, 11 if not with_pts_suffix else 13, 7 if not with_pts_suffix else 10, 4 if not with_pts_suffix else 6, with_pts_suffix))
	elif zeroed:
		_result_lbl.text = "💥 ZEROU!"
		_result_panel.add_theme_stylebox_override("panel", _make_plate_style(Color(0.62, 0.12, 0.22, 0.96), Color(1.0, 0.48, 0.54), 1, 8, 6, 2, false))
		var base_bg := Color(0.04, 0.14, 0.46, 0.93) if is_me else Color(0.02, 0.07, 0.28, 0.92)
		add_theme_stylebox_override("panel", _make_plate_style(base_bg, Color(0.95, 0.36, 0.44, 0.90), 2, 11 if not with_pts_suffix else 13, 7 if not with_pts_suffix else 10, 4 if not with_pts_suffix else 6, with_pts_suffix))
	else:
		_result_lbl.text = "✗ 0"
		_result_panel.add_theme_stylebox_override("panel", _make_plate_style(Color(0.62, 0.12, 0.22, 0.96), Color(1.0, 0.48, 0.54), 1, 8, 6, 2, false))
		var base_bg := Color(0.04, 0.14, 0.46, 0.93) if is_me else Color(0.02, 0.07, 0.28, 0.92)
		add_theme_stylebox_override("panel", _make_plate_style(base_bg, Color(0.95, 0.36, 0.44, 0.90), 2, 11 if not with_pts_suffix else 13, 7 if not with_pts_suffix else 10, 4 if not with_pts_suffix else 6, with_pts_suffix))

	_score_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.38) if is_me else Color(0.86, 0.94, 1.0))
	var fmt := "%d pts" if with_pts_suffix else "%d"
	if is_inside_tree() and prev_score != total_score:
		_score_lbl.text = fmt % prev_score
		var tw := create_tween()
		tw.tween_method(func(val: float):
			if is_instance_valid(_score_lbl):
				_score_lbl.text = fmt % roundi(val)
		, float(prev_score), float(total_score), 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_score_lbl.text = fmt % total_score

func _configure_podium_led(data: Dictionary, mode: String) -> void:
	_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_vbox.add_theme_constant_override("separation", 1)
	_top_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_bot_row.alignment = BoxContainer.ALIGNMENT_CENTER

	if mode == "podium_host":
		_name_lbl.text = "🎤 Léo"
		_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_name_lbl.add_theme_font_size_override("font_size", 14)
		_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.42))
		_tag_panel.visible = false
		_score_lbl.text = "APRESENTADOR"
		_score_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_score_lbl.add_theme_font_size_override("font_size", 10)
		_score_lbl.add_theme_color_override("font_color", Color(0.98, 0.90, 0.62))
		_result_panel.visible = false
		add_theme_stylebox_override("panel", _make_plate_style(
			Color(0.08, 0.07, 0.04, 0.90),
			Color(1.0, 0.84, 0.28, 0.95),
			2, 9, 5, 2, false
		))
		return

	var uid := String(data.get("user_id", ""))
	var raw_name := String(data.get("username", "Jogador"))
	var clean_name := clean_player_name(raw_name)
	var is_me := (not GameState.user_id.is_empty() and uid == GameState.user_id) or (GameState.is_training_mode and uid == "local") or uid == "p1"
	var is_leader := bool(data.get("is_leader", false))

	_name_lbl.text = ("👑 " + clean_name) if (is_leader and not is_me) else clean_name
	_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_lbl.add_theme_font_size_override("font_size", 14)
	_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.82) if (is_me or is_leader) else Color.WHITE)

	if is_me:
		_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL if clean_name.length() > 7 else Control.SIZE_SHRINK_CENTER
		_tag_panel.visible = true
		_tag_lbl.text = "👑 VOCÊ" if is_leader else "VOCÊ"
		_tag_lbl.add_theme_font_size_override("font_size", 9)
		_tag_lbl.add_theme_color_override("font_color", Color(0.04, 0.06, 0.18))
		_tag_panel.add_theme_stylebox_override("panel", _make_plate_style(Color(1.0, 0.82, 0.18), Color(1.0, 0.94, 0.55), 1, 6, 4, 1, false))
	else:
		_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_tag_panel.visible = false

	_score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_score_lbl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_score_lbl.add_theme_font_size_override("font_size", 16)
	_result_lbl.add_theme_font_size_override("font_size", 11)

	if mode == "podium_question":
		var score := int(data.get("score", 0))
		var answered := bool(data.get("answered", false))
		_score_lbl.text = str(score)
		_score_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42) if is_me else Color(0.90, 0.96, 1.0))
		var base_bg := Color(0.03, 0.11, 0.36, 0.92) if is_me else Color(0.03, 0.08, 0.28, 0.90)
		var base_border := Color(0.32, 0.84, 1.0, 0.95)
		if GameState.current_mode == "survival":
			base_bg = Color(0.20, 0.06, 0.10, 0.92) if is_me else Color(0.14, 0.04, 0.08, 0.90)
			base_border = Color(1.0, 0.50, 0.24, 0.95)
		elif GameState.current_mode == "duo":
			base_bg = Color(0.22, 0.05, 0.22, 0.92) if is_me else Color(0.14, 0.04, 0.18, 0.90)
			base_border = Color(1.0, 0.38, 0.78, 0.96)
		elif GameState.current_mode == "blitz":
			base_bg = Color(0.07, 0.14, 0.30, 0.92) if is_me else Color(0.05, 0.08, 0.24, 0.90)
			base_border = Color(0.34, 1.0, 0.58, 0.95)
		if answered:
			_result_panel.visible = true
			_result_lbl.text = "✓"
			_result_lbl.add_theme_font_size_override("font_size", 11)
			_result_panel.add_theme_stylebox_override("panel", _make_plate_style(Color(0.08, 0.58, 0.30, 0.98), Color(0.45, 0.96, 0.62), 1, 7, 4, 1, false))
			base_border = Color(0.38, 0.94, 0.62, 0.98)
		else:
			_result_panel.visible = false
		add_theme_stylebox_override("panel", _make_plate_style(base_bg, base_border, 2, 9, 5, 2, false))
	else:
		_apply_reveal_result(data, is_me, false)

func play_lock_pulse() -> void:
	if not is_inside_tree():
		return
	set_deferred("pivot_offset", size * 0.5)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.09, 1.09), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_SINE)
	play_shine_sweep(Color(0.42, 1.0, 0.72, 0.52))

func play_shine_sweep(tint: Color = Color(1.0, 0.96, 0.72, 0.48)) -> void:
	if not is_inside_tree():
		return
	clip_contents = true
	var gleam := ColorRect.new()
	gleam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gleam.color = tint
	gleam.size = Vector2(28.0, maxf(size.y, 72.0))
	gleam.position = Vector2(-34.0, 0.0)
	add_child(gleam)
	var target_x := maxf(size.x, 120.0) + 18.0
	var tw := create_tween()
	tw.tween_property(gleam, "position:x", target_x, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(gleam.queue_free)

func spawn_floating_delta(gained: int) -> void:
	if gained <= 0 or not is_inside_tree() or get_parent() == null:
		return
	var pop := Label.new()
	pop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pop.text = "+%d!" % gained
	pop.add_theme_font_size_override("font_size", 22)
	pop.add_theme_color_override("font_color", Color(1.0, 0.92, 0.28))
	pop.add_theme_color_override("font_outline_color", Color(0.03, 0.14, 0.06, 0.96))
	pop.add_theme_constant_override("outline_size", 5)
	get_parent().add_child(pop)
	var start_pos := position + Vector2(size.x * 0.5 - 28.0, -18.0)
	pop.position = start_pos
	pop.scale = Vector2(0.7, 0.7)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(pop, "position:y", start_pos.y - 44.0, 0.95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(pop, "scale", Vector2(1.15, 1.15), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(pop, "modulate:a", 0.0, 0.35).set_delay(0.60)
	tw.chain().tween_callback(pop.queue_free)

func play_feedback_motion(ok: bool, delay: float = 0.04, gained: int = 0) -> void:
	if not is_inside_tree():
		return
	modulate.a = 0.0
	set_deferred("pivot_offset", size * 0.5)
	scale = Vector2(0.88, 0.88)
	var tw := create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if ok:
		tw.tween_property(self, "scale", Vector2(1.08, 1.08), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.chain().tween_property(self, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func():
			play_shine_sweep(Color(0.45, 1.0, 0.65, 0.55))
			if gained > 0:
				spawn_floating_delta(gained)
		)
	else:
		tw.tween_property(self, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		var base_x := position.x
		var shake_tw := create_tween()
		if delay > 0.0:
			shake_tw.tween_interval(delay + 0.06)
		shake_tw.tween_property(self, "position:x", base_x - 6.0, 0.045)
		shake_tw.tween_property(self, "position:x", base_x + 6.0, 0.045)
		shake_tw.tween_property(self, "position:x", base_x - 3.0, 0.04)
		shake_tw.tween_property(self, "position:x", base_x, 0.04)

static func layout_cards_over_stage(cards: Array, target_xs: Array, container_size: Vector2, anchor_y: float, safe_margin_x: float = 16.0, gap: float = 10.0, min_card_w: float = 132.0, max_card_w: float = 188.0) -> void:
	var n := cards.size()
	if n == 0 or container_size.x <= 0.0:
		return
	var avail_w := maxf(container_size.x - safe_margin_x * 2.0 - gap * float(maxi(n - 1, 0)), 80.0)
	var card_w := clampf(avail_w / float(n), 96.0, max_card_w)
	if card_w < min_card_w and avail_w / float(n) >= min_card_w:
		card_w = min_card_w

	# Compute initial desired left X centered at projected pedestal X
	var xs: Array[float] = []
	for i in range(n):
		var c := cards[i] as Control
		c.custom_minimum_size.x = card_w
		c.size.x = card_w
		c.reset_size()
		var cx := float(target_xs[i]) if i < target_xs.size() and float(target_xs[i]) > -500.0 else (safe_margin_x + (float(i) + 0.5) * (container_size.x - safe_margin_x * 2.0) / float(n))
		xs.append(cx - card_w * 0.5)

	# Pass 1: Left-to-right non-overlap push
	xs[0] = maxf(xs[0], safe_margin_x)
	for i in range(1, n):
		xs[i] = maxf(xs[i], xs[i - 1] + card_w + gap)

	# Pass 2: Right-to-left clamp & push back inside right safe boundary
	var max_right := container_size.x - safe_margin_x
	xs[n - 1] = minf(xs[n - 1], max_right - card_w)
	for i in range(n - 2, -1, -1):
		xs[i] = minf(xs[i], xs[i + 1] - card_w - gap)
	xs[0] = maxf(xs[0], safe_margin_x)

	for i in range(n):
		var c := cards[i] as Control
		var clamped_y := clampf(anchor_y, 8.0, maxf(8.0, container_size.y - c.size.y - 10.0))
		c.position = Vector2(roundf(xs[i]), roundf(clamped_y))

static func layout_host_and_competitors(host_card: Control, host_x: float, comp_cards: Array, comp_xs: Array, container_size: Vector2, anchor_y: float, safe_margin_x: float = 14.0, gap: float = 10.0) -> void:
	if container_size.x <= 0.0:
		return
	var comp_start_x := safe_margin_x
	if host_card != null and is_instance_valid(host_card):
		var host_w := clampf(container_size.x * 0.135, 118.0, 152.0)
		host_card.custom_minimum_size.x = host_w
		host_card.size.x = host_w
		host_card.reset_size()
		var hx := host_x if host_x > -500.0 else (safe_margin_x + host_w * 0.5)
		hx = clampf(hx - host_w * 0.5, safe_margin_x, container_size.x * 0.25)
		var hy := clampf(anchor_y, 8.0, maxf(8.0, container_size.y - host_card.size.y - 10.0))
		host_card.position = Vector2(roundf(hx), roundf(hy))
		comp_start_x = hx + host_w + 18.0

	if not comp_cards.is_empty():
		var avail_comp := container_size.x - comp_start_x - safe_margin_x - gap * float(maxi(comp_cards.size() - 1, 0))
		var card_w := clampf(avail_comp / float(comp_cards.size()), 92.0, 186.0)
		var n := comp_cards.size()
		var xs: Array[float] = []
		for i in range(n):
			var c := comp_cards[i] as Control
			c.custom_minimum_size.x = card_w
			c.size.x = card_w
			c.reset_size()
			var cx := float(comp_xs[i]) if i < comp_xs.size() and float(comp_xs[i]) > -500.0 else (comp_start_x + (float(i) + 0.5) * (container_size.x - comp_start_x - safe_margin_x) / float(n))
			xs.append(cx - card_w * 0.5)
		xs[0] = maxf(xs[0], comp_start_x)
		for i in range(1, n):
			xs[i] = maxf(xs[i], xs[i - 1] + card_w + gap)
		var max_right := container_size.x - safe_margin_x
		xs[n - 1] = minf(xs[n - 1], max_right - card_w)
		for i in range(n - 2, -1, -1):
			xs[i] = minf(xs[i], xs[i + 1] - card_w - gap)
		xs[0] = maxf(xs[0], comp_start_x)
		for i in range(n):
			var c := comp_cards[i] as Control
			var cy := clampf(anchor_y, 8.0, maxf(8.0, container_size.y - c.size.y - 10.0))
			c.position = Vector2(roundf(xs[i]), roundf(cy))

static func place_card_in_podium_rect(card: Control, rect: Rect2, vp_size: Vector2) -> void:
	if card == null or not is_instance_valid(card) or rect.size.x <= 4.0 or rect.size.y <= 4.0:
		return
	var c := rect.get_center()
	var target_w := clampf(rect.size.x - 4.0, 72.0, 172.0)
	var target_h := clampf(rect.size.y - 4.0, 44.0, 96.0)
	card.custom_minimum_size = Vector2(target_w, target_h)
	var min_sz := card.get_combined_minimum_size()
	var w := maxf(target_w, min_sz.x)
	var h := maxf(target_h, min_sz.y)
	card.size = Vector2(w, h)
	var px := clampf(c.x - w * 0.5, 6.0, maxf(6.0, vp_size.x - w - 6.0))
	var py := clampf(c.y - h * 0.5, 6.0, maxf(6.0, vp_size.y - h - 6.0))
	card.position = Vector2(roundf(px), roundf(py))
