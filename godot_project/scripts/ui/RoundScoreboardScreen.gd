extends Control

@onready var panel: PanelContainer = $Center/Panel
@onready var round_lbl: Label = $Center/Panel/VBox/RoundLabel
@onready var rows_box: VBoxContainer = $Center/Panel/VBox/RowsBox

func _ready() -> void:
	UIThemeHelper.style_card_panel(panel, UIThemeHelper.COL_NAVY_PANEL, UIThemeHelper.COL_GOLD_BORDER, 24)
	UIThemeHelper.style_label_title(round_lbl, 24, Color(1.0, 0.90, 0.28))
	if not GameState.last_scoreboard.is_empty():
		show_scoreboard(GameState.last_scoreboard)

func show_scoreboard(data: Dictionary) -> void:
	var q_num := int(data.get("question_index", 0)) + 1
	var q_total := int(data.get("total_questions", 10))
	round_lbl.text = "🏆 PLACAR DA RODADA (%d/%d)" % [q_num, q_total] if q_total > 0 else "🏆 PLACAR DA RODADA %d" % q_num

	for c in rows_box.get_children():
		c.queue_free()

	var standings: Array = data.get("standings", [])
	var medals := ["🥇", "🥈", "🥉"]
	for idx in range(standings.size()):
		var s: Dictionary = standings[idx]
		var row := PanelContainer.new()
		var is_me := (String(s.get("user_id", "")) == GameState.user_id) or (GameState.is_training_mode and String(s.get("user_id", "")) == "local")
		var bg := UIThemeHelper.COL_BLUE if is_me else (Color(0.18, 0.14, 0.42, 0.94) if idx == 0 else UIThemeHelper.COL_NAVY_DARK)
		var border := UIThemeHelper.COL_GOLD_BORDER if idx == 0 else (UIThemeHelper.COL_BORDER_CYAN if is_me else UIThemeHelper.COL_PURPLE_BORDER)
		UIThemeHelper.style_card_panel(row, bg, border, 16)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		var l_rank := Label.new()
		l_rank.text = medals[idx] if idx < 3 else "#%d" % (idx + 1)
		l_rank.custom_minimum_size = Vector2(46, 0)
		l_rank.add_theme_font_size_override("font_size", 20 if idx < 3 else 17)
		var l_name := Label.new()
		var uname_disp := String(s.get("username", "Jogador"))
		l_name.text = uname_disp + (" (Você)" if (is_me and uname_disp != "Você") else "")
		l_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l_name.add_theme_font_size_override("font_size", 17)
		var l_stats := Label.new()
		var streak_val := int(s.get("streak", 0))
		var c_mult := GameState.combo_multiplier_for_streak(streak_val)
		var streak_str := "  🔥%dx" % c_mult if c_mult >= 2 else "  Seq:%d" % streak_val
		var lives_str := "  ♥%d" % int(s.get("lives", 3)) if GameState.current_mode == "survival" else ""
		l_stats.text = "✓%d  ✗%d%s%s" % [
			int(s.get("correct", 0)),
			int(s.get("wrong", 0)),
			streak_str,
			lives_str
		]
		var l_score := Label.new()
		l_score.text = "%d pts" % int(s.get("score", 0))
		l_score.custom_minimum_size = Vector2(106, 0)
		l_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l_score.add_theme_font_size_override("font_size", 18)
		l_score.add_theme_color_override("font_color", Color(1.0, 0.90, 0.28) if idx == 0 else Color.WHITE)

		hb.add_child(l_rank)
		hb.add_child(l_name)
		hb.add_child(l_stats)
		hb.add_child(l_score)
		row.add_child(hb)
		rows_box.add_child(row)

	UIThemeHelper.animate_pop_in(panel, 0.0, 0.22)
	UIThemeHelper.animate_stagger_children(rows_box, 0.06, 0.05)
	var sb_line := HostLines.scoreboard_line(standings, q_num, q_total)
	if not sb_line.is_empty() and not AudioManager.is_host_speaking():
		AudioManager.speak_host(sb_line, sb_line, "Present", 3.0, false)
