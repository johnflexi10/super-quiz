extends Control

@onready var back_btn: Button = $Margin/RootVBox/TopBar/BackButton
@onready var tab_global_btn: Button = $Margin/RootVBox/Tabs/GlobalButton
@onready var tab_friends_btn: Button = $Margin/RootVBox/Tabs/FriendsButton
@onready var panel: PanelContainer = $Margin/RootVBox/Panel
@onready var list_box: VBoxContainer = $Margin/RootVBox/Panel/Scroll/ListBox
@onready var status_lbl: Label = $Margin/RootVBox/StatusLabel

var _showing_friends: bool = false
var _data: Dictionary = {"global": [], "friends": []}

func _ready() -> void:
	UIThemeHelper.style_card_panel(panel, Color(0.18, 0.11, 0.04, 0.94), UIThemeHelper.COL_GOLD_BORDER, 24)
	UIThemeHelper.style_label_title($Margin/RootVBox/TopBar/Title, 26, Color(1.0, 0.88, 0.24))
	UIThemeHelper.style_button(back_btn, UIThemeHelper.COL_BLUE, UIThemeHelper.COL_BLUE_BORDER, 18, 17)
	UIThemeHelper.style_button(tab_global_btn, UIThemeHelper.COL_GOLD, UIThemeHelper.COL_GOLD_BORDER, 16, 16)
	UIThemeHelper.style_button(tab_friends_btn, UIThemeHelper.COL_PURPLE, UIThemeHelper.COL_PURPLE_BORDER, 16, 16)

	back_btn.pressed.connect(func(): SceneRouter.navigate_back())
	tab_global_btn.pressed.connect(func():
		_showing_friends = false
		_render_list()
	)
	tab_friends_btn.pressed.connect(func():
		_showing_friends = true
		_render_list()
	)
	UIThemeHelper.attach_click_sfx(self)
	_load_rankings()

func _load_rankings() -> void:
	status_lbl.text = "Carregando placar global..."
	_data = await NetworkManager.fetch_rankings()
	_render_list()

func _render_list() -> void:
	for c in list_box.get_children():
		c.queue_free()
	var rows: Array = _data.get("friends" if _showing_friends else "global", [])
	if rows.is_empty():
		status_lbl.text = "Nenhum registro encontrado nesta categoria (jogue partidas online para pontuar no ranking!)."
		return
	status_lbl.text = "🏆 Top %d jogadores (%s)" % [rows.size(), "Amigos" if _showing_friends else "Global"]
	var medals := ["🥇", "🥈", "🥉"]
	for i in range(rows.size()):
		var r: Dictionary = rows[i]
		var card := PanelContainer.new()
		var is_me := (String(r.get("owner_id", "")) == GameState.user_id)
		var bg := UIThemeHelper.COL_BLUE if is_me else (Color(0.18, 0.14, 0.42, 0.94) if i == 0 else UIThemeHelper.COL_NAVY_DARK)
		UIThemeHelper.style_card_panel(
			card,
			bg,
			UIThemeHelper.COL_GOLD_BORDER if i < 3 else UIThemeHelper.COL_BORDER_CYAN,
			16
		)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		var r_idx := int(r.get("rank", i + 1))
		var l_rank := Label.new()
		l_rank.text = medals[r_idx - 1] if r_idx >= 1 and r_idx <= 3 else "#%d" % r_idx
		l_rank.custom_minimum_size = Vector2(46, 0)
		l_rank.add_theme_font_size_override("font_size", 20 if r_idx <= 3 else 17)
		var l_name := Label.new()
		l_name.text = String(r.get("username", "Jogador")) + (" (Você)" if is_me else "")
		l_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l_name.add_theme_font_size_override("font_size", 17)
		var l_pts := Label.new()
		l_pts.text = "%d pts" % int(r.get("score", 0))
		l_pts.add_theme_font_size_override("font_size", 18)
		l_pts.add_theme_color_override("font_color", Color(1.0, 0.90, 0.28) if i < 3 else Color.WHITE)
		hb.add_child(l_rank)
		hb.add_child(l_name)
		hb.add_child(l_pts)
		card.add_child(hb)
		list_box.add_child(card)
	UIThemeHelper.enable_touch_scroll_children(list_box)
	UIThemeHelper.animate_stagger_children(list_box, 0.02, 0.035)
