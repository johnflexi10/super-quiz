extends Control

@onready var title_panel: PanelContainer = $Margin/RootVBox/BottomBar/TitlePanel
@onready var title_lbl: Label = $Margin/RootVBox/BottomBar/TitlePanel/TitleLabel
@onready var board_panel: PanelContainer = $Margin/RootVBox/BodyRow/BoardPanel
@onready var rows_box: VBoxContainer = $Margin/RootVBox/BodyRow/BoardPanel/VBox/Scroll/RowsBox
@onready var rewards_lbl: Label = $Margin/RootVBox/BodyRow/BoardPanel/VBox/RewardsLabel
@onready var play_again_btn: Button = $Margin/RootVBox/BodyRow/BoardPanel/VBox/ButtonsRow/PlayAgainButton
@onready var share_btn: Button = $Margin/RootVBox/BodyRow/BoardPanel/VBox/ButtonsRow/ShareButton
@onready var menu_btn: Button = $Margin/RootVBox/BodyRow/BoardPanel/VBox/ButtonsRow/MenuButton
@onready var skip_celebration_btn: Button = $Margin/RootVBox/BottomBar/SkipCelebrationButton

var _scoreboard_shown: bool = false

func _ready() -> void:
	UIThemeHelper.style_card_panel(title_panel, UIThemeHelper.COL_PURPLE, UIThemeHelper.COL_PURPLE_BORDER, 22)
	UIThemeHelper.style_card_panel(board_panel, UIThemeHelper.COL_NAVY_PANEL, UIThemeHelper.COL_BORDER_CYAN, 24)
	UIThemeHelper.style_button(play_again_btn, UIThemeHelper.COL_BLUE, UIThemeHelper.COL_BLUE_BORDER, 18, 17)
	UIThemeHelper.style_button(share_btn, UIThemeHelper.COL_GOLD, UIThemeHelper.COL_GOLD_BORDER, 18, 17)
	UIThemeHelper.style_button(menu_btn, UIThemeHelper.COL_GREEN, UIThemeHelper.COL_GREEN_BORDER, 18, 17)
	UIThemeHelper.style_button(skip_celebration_btn, UIThemeHelper.COL_GOLD, UIThemeHelper.COL_GOLD_BORDER, 20, 17)

	play_again_btn.pressed.connect(_on_play_again)
	share_btn.pressed.connect(_on_share)
	menu_btn.pressed.connect(_on_menu)
	skip_celebration_btn.pressed.connect(reveal_final_scoreboard)
	UIThemeHelper.attach_click_sfx(self)

	_render_podium()
	_start_celebration_sequence()

func _render_podium() -> void:
	var data := GameState.last_match_end
	var standings: Array = data.get("standings", [])
	var is_training := bool(data.get("is_training", false))

	var my_rank := 0
	for i in range(standings.size()):
		var p_chk: Dictionary = standings[i]
		var uid_chk := String(p_chk.get("user_id", ""))
		if uid_chk == GameState.user_id or (GameState.is_training_mode and uid_chk == "local"):
			my_rank = i + 1
			break

	var medals := ["🥇", "🥈", "🥉"]
	if my_rank == 1:
		title_lbl.text = "🏆 VOCÊ É O GRANDE CAMPEÃO!" if not is_training else "🏆 CAMPEÃO DO TREINO!"
		UIThemeHelper.style_card_panel(title_panel, UIThemeHelper.COL_GOLD, UIThemeHelper.COL_GOLD_BORDER, 22)
		UIThemeHelper.style_label_title(title_lbl, 22, Color.WHITE)
	elif my_rank in [2, 3]:
		title_lbl.text = "%s NO PÓDIO! (#%d LUGAR)" % [medals[my_rank - 1], my_rank]
		UIThemeHelper.style_card_panel(title_panel, UIThemeHelper.COL_PURPLE, UIThemeHelper.COL_GOLD_BORDER, 22)
		UIThemeHelper.style_label_title(title_lbl, 22, Color(1.0, 0.92, 0.40))
	elif my_rank > 3:
		title_lbl.text = "FIM DA RODADA • #%d LUGAR" % my_rank
		UIThemeHelper.style_card_panel(title_panel, UIThemeHelper.COL_NAVY_PANEL, UIThemeHelper.COL_BORDER_CYAN, 22)
		UIThemeHelper.style_label_title(title_lbl, 22, Color.WHITE)
	else:
		title_lbl.text = "Fim do Treinamento!" if is_training else "🏆 Campeões no Pódio!"

	AudioManager.play_sfx("victory")
	AudioManager.play_sfx("applause")
	var stage := SceneRouter.get_stage()
	if stage != null:
		stage.set_camera_mode(StageController.CameraMode.PODIUM_HERO, true)
		stage.setup_podium(standings)

	for c in rows_box.get_children():
		c.queue_free()

	for i in range(standings.size()):
		var p: Dictionary = standings[i]
		var card := PanelContainer.new()
		var uid_s := String(p.get("user_id", ""))
		var is_me := (uid_s == GameState.user_id) or (GameState.is_training_mode and uid_s == "local")
		UIThemeHelper.style_card_panel(
			card,
			UIThemeHelper.COL_BLUE if is_me else UIThemeHelper.COL_NAVY_DARK,
			UIThemeHelper.COL_GOLD_BORDER if i == 0 else UIThemeHelper.COL_BORDER_CYAN,
			16
		)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		var top_row := HBoxContainer.new()
		var rank_name := Label.new()
		var badge: String = medals[i] if i < 3 else ("#%d" % (i + 1))
		var uname_disp := String(p.get("username", "Jogador"))
		var you_tag := " (Você)" if (is_me and uname_disp != "Você") else ""
		rank_name.text = "%s  %s%s" % [badge, uname_disp, you_tag]
		rank_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rank_name.add_theme_font_size_override("font_size", 18)
		var pts_lbl := Label.new()
		pts_lbl.text = "%d pts" % int(p.get("score", 0))
		pts_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		pts_lbl.add_theme_font_size_override("font_size", 18)
		pts_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.28))
		top_row.add_child(rank_name)
		top_row.add_child(pts_lbl)

		var detail_lbl := Label.new()
		var avg_s := float(p.get("avg_response_ms", 0)) / 1000.0
		detail_lbl.text = "✓ %d acertos   •   ✗ %d erros   •   Tempo médio: %.1fs" % [
			int(p.get("correct", 0)),
			int(p.get("wrong", 0)),
			avg_s
		]
		detail_lbl.add_theme_font_size_override("font_size", 13)
		detail_lbl.add_theme_color_override("font_color", Color(0.80, 0.88, 1.0))

		col.add_child(top_row)
		col.add_child(detail_lbl)
		card.add_child(col)
		rows_box.add_child(card)

	var xp := int(data.get("xp_earned", 0))
	var coins := int(data.get("coins_earned", 0))
	if is_training:
		rewards_lbl.text = "Treino com Bots: +%d XP  |  +%d Moedas salvos!" % [xp, coins]
	else:
		rewards_lbl.text = "Recompensas: +%d XP  |  +%d Moedas" % [xp, coins]

	if not standings.is_empty():
		var podium_line := HostLines.podium_line(standings, is_training)
		AudioManager.speak_host(podium_line, podium_line, "Celebrate", 5.2)

func _start_celebration_sequence() -> void:
	_scoreboard_shown = false
	board_panel.visible = false
	board_panel.modulate.a = 0.0
	skip_celebration_btn.visible = true

	await get_tree().create_timer(3.8).timeout
	if is_inside_tree() and not _scoreboard_shown:
		reveal_final_scoreboard()

func reveal_final_scoreboard() -> void:
	if _scoreboard_shown:
		return
	_scoreboard_shown = true
	skip_celebration_btn.visible = false

	var stage := SceneRouter.get_stage()
	if stage != null:
		stage.set_camera_mode(StageController.CameraMode.PODIUM, false)

	board_panel.visible = true
	UIThemeHelper.animate_pop_in(board_panel, 0.0, 0.30)
	UIThemeHelper.animate_stagger_children(rows_box, 0.08, 0.06)

func _on_play_again() -> void:
	if GameState.is_training_mode:
		SceneRouter.navigate_to("match_stage", true)
	else:
		NetworkManager.send_play_again()
		SceneRouter.navigate_to("lobby")

func _on_share() -> void:
	var standings: Array = GameState.last_match_end.get("standings", [])
	var lines := PackedStringArray(["SUPER QUIZ 3D - Resultado Oficial!"])
	for i in range(standings.size()):
		var p: Dictionary = standings[i]
		lines.append("#%d %s: %d pts (%d acertos)" % [i + 1, String(p.get("username", "")), int(p.get("score", 0)), int(p.get("correct", 0))])
	DisplayServer.clipboard_set("\n".join(lines))
	rewards_lbl.text = "Resultado copiado para a área de transferência!"

func _on_menu() -> void:
	if not GameState.is_training_mode:
		NetworkManager.leave_current_match()
	GameState.is_training_mode = false
	SceneRouter.navigate_to("main_menu")
