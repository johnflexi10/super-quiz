extends Control

@onready var back_btn: Button = $Margin/RootVBox/TopBar/BackButton
@onready var panel: PanelContainer = $Margin/RootVBox/Panel
@onready var list_box: VBoxContainer = $Margin/RootVBox/Panel/Scroll/ListBox
@onready var status_lbl: Label = $Margin/RootVBox/StatusLabel

func _ready() -> void:
	UIThemeHelper.style_card_panel(panel, Color(0.13, 0.05, 0.26, 0.94), UIThemeHelper.COL_PURPLE_BORDER, 24)
	UIThemeHelper.style_label_title($Margin/RootVBox/TopBar/Title, 26, Color(0.86, 0.64, 1.0))
	UIThemeHelper.style_button(back_btn, UIThemeHelper.COL_BLUE, UIThemeHelper.COL_BLUE_BORDER, 18, 17)
	back_btn.pressed.connect(func(): SceneRouter.navigate_back())
	UIThemeHelper.attach_click_sfx(self)
	_load_history()

func _load_history() -> void:
	status_lbl.text = "Buscando histórico no servidor..."
	var history := await NetworkManager.fetch_match_history()
	for c in list_box.get_children():
		c.queue_free()
	if history.is_empty():
		status_lbl.text = "Nenhuma partida online registrada ainda."
		return
	status_lbl.text = "📜 %d partidas registradas" % history.size()
	var medals := ["🥇", "🥈", "🥉"]
	for item in history:
		var rank := int(item.get("rank", 1))
		var card := PanelContainer.new()
		UIThemeHelper.style_card_panel(
			card,
			Color(0.18, 0.14, 0.42, 0.94) if rank == 1 else UIThemeHelper.COL_NAVY_DARK,
			UIThemeHelper.COL_GOLD_BORDER if rank == 1 else UIThemeHelper.COL_BORDER_CYAN,
			16
		)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		var l_medal := Label.new()
		l_medal.text = medals[rank - 1] if rank >= 1 and rank <= 3 else "#%d" % rank
		l_medal.custom_minimum_size = Vector2(44, 0)
		l_medal.add_theme_font_size_override("font_size", 22 if rank <= 3 else 18)
		var l_info := Label.new()
		l_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l_info.text = "%s • Posição #%d de %d\n✓ %d acertos  |  ✗ %d erros  |  +%d XP  |  +%d Moedas" % [
			String(item.get("mode", "classic")).capitalize(),
			rank,
			int(item.get("player_count", 1)),
			int(item.get("correct", 0)),
			int(item.get("wrong", 0)),
			int(item.get("xp_earned", 0)),
			int(item.get("coins_earned", 0)),
		]
		var l_score := Label.new()
		l_score.text = "%d pts" % int(item.get("score", 0))
		l_score.add_theme_font_size_override("font_size", 18)
		l_score.add_theme_color_override("font_color", Color(1.0, 0.90, 0.28) if rank == 1 else Color.WHITE)
		hb.add_child(l_medal)
		hb.add_child(l_info)
		hb.add_child(l_score)
		card.add_child(hb)
		list_box.add_child(card)
	UIThemeHelper.enable_touch_scroll_children(list_box)
	UIThemeHelper.animate_stagger_children(list_box, 0.02, 0.04)
