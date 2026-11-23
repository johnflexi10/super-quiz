extends Control

const TABS := [
	{ "key": "outfits", "eq_key": "outfit_id", "label": "👕 Roupa", "header": "👕 ROUPAS E TRAJES DE PALCO", "icon": "👕" },
	{ "key": "skins", "eq_key": "skin_id", "label": "🎨 Pele", "header": "🎨 TOM DE PELE DO PERSONAGEM", "icon": "🎨" },
	{ "key": "eyes", "eq_key": "eye_id", "label": "👁 Olhos", "header": "👁 COR DOS OLHOS", "icon": "👁" },
	{ "key": "hairs", "eq_key": "hair_id", "label": "💇 Cabelo", "header": "💇 COR E ESTILO DO CABELO", "icon": "💇" },
	{ "key": "hats", "eq_key": "hat_id", "label": "🎩 Chapéu", "header": "🎩 CHAPÉUS, COROAS E ACESSÓRIOS", "icon": "👑" },
	{ "key": "glasses", "eq_key": "glasses_id", "label": "🕶 Óculos", "header": "🕶 ÓCULOS DE ESTÚDIO", "icon": "🕶" },
	{ "key": "poses", "eq_key": "", "label": "🎭 Poses", "header": "🎭 TESTAR EXPRESSÕES E REAÇÕES 3D", "icon": "🎭" },
]

const CHAR_META := {
	"char_leo": { "icon": "🎤", "accent": Color(0.22, 0.56, 1.0), "role": "Apresentador & Astro" },
	"char_luna": { "icon": "🌟", "accent": Color(0.94, 0.34, 0.76), "role": "Estrela Pop" },
	"char_rafa": { "icon": "😎", "accent": Color(1.0, 0.74, 0.16), "role": "Estilo Urbano" },
	"char_mika": { "icon": "🎧", "accent": Color(0.20, 0.88, 0.56), "role": "Gamer Pro" },
}

const ITEM_SWATCHES := {
	"outfit_default": { "col": Color(0.32, 0.54, 0.96), "icon": "✨" },
	"outfit_royal_blue": { "col": Color(0.12, 0.36, 0.98), "icon": "👔" },
	"outfit_neon_purple": { "col": Color(0.62, 0.22, 1.0), "icon": "🧥" },
	"outfit_gold_vip": { "col": Color(1.0, 0.76, 0.14), "icon": "👑" },
	"outfit_emerald": { "col": Color(0.14, 0.82, 0.46), "icon": "💎" },
	"hair_default": { "col": Color(0.26, 0.16, 0.10), "icon": "💇" },
	"hair_gold": { "col": Color(0.96, 0.78, 0.24), "icon": "⭐" },
	"hair_cyan": { "col": Color(0.14, 0.78, 1.0), "icon": "⚡" },
	"hair_pink": { "col": Color(1.0, 0.32, 0.66), "icon": "🌸" },
	"skin_default": { "col": Color(0.88, 0.66, 0.50), "icon": "✨" },
	"skin_fair": { "col": Color(0.99, 0.88, 0.81), "icon": "🧑🏻" },
	"skin_peach": { "col": Color(0.94, 0.72, 0.59), "icon": "🧑🏼" },
	"skin_golden": { "col": Color(0.85, 0.60, 0.41), "icon": "🧑🏽" },
	"skin_tan": { "col": Color(0.68, 0.43, 0.27), "icon": "🧑🏾" },
	"skin_deep": { "col": Color(0.42, 0.24, 0.15), "icon": "🧑🏿" },
	"eye_default": { "col": Color(0.32, 0.54, 0.96), "icon": "✨" },
	"eye_brown": { "col": Color(0.49, 0.27, 0.11), "icon": "👁" },
	"eye_blue": { "col": Color(0.12, 0.53, 0.96), "icon": "👁" },
	"eye_green": { "col": Color(0.11, 0.75, 0.42), "icon": "👁" },
	"eye_amber": { "col": Color(0.90, 0.61, 0.09), "icon": "👁" },
	"eye_violet": { "col": Color(0.60, 0.30, 1.0), "icon": "👁" },
	"eye_silver": { "col": Color(0.56, 0.66, 0.76), "icon": "👁" },
	"none": { "col": Color(0.22, 0.28, 0.46), "icon": "✕" },
	"hat_crown": { "col": Color(1.0, 0.78, 0.16), "icon": "👑" },
	"hat_tophat": { "col": Color(0.24, 0.20, 0.42), "icon": "🎩" },
	"hat_cap": { "col": Color(0.16, 0.68, 1.0), "icon": "🧢" },
	"hat_halo": { "col": Color(1.0, 0.88, 0.28), "icon": "😇" },
	"glasses_shades": { "col": Color(0.16, 0.20, 0.34), "icon": "🕶" },
	"glasses_star": { "col": Color(1.0, 0.76, 0.14), "icon": "🤩" },
	"glasses_nerd": { "col": Color(0.24, 0.74, 0.98), "icon": "🤓" },
}

const POSES_LIST := [
	{ "id": "Celebrate", "name": "Comemorar Vitória", "sub": "Pulo vibrante de festa", "icon": "🎉", "col": Color(1.0, 0.78, 0.18) },
	{ "id": "Excited", "name": "Super Empolgado", "sub": "Energia total no palco", "icon": "🔥", "col": Color(1.0, 0.48, 0.20) },
	{ "id": "Confident", "name": "Pose Confiante", "sub": "Pronto pro desafio", "icon": "😎", "col": Color(0.24, 0.72, 1.0) },
	{ "id": "Present", "name": "Apresentador TV", "sub": "Gesto de boas-vindas", "icon": "🎤", "col": Color(0.72, 0.40, 1.0) },
	{ "id": "Thinking", "name": "Pensando na Resposta", "sub": "Mão no queixo", "icon": "🤔", "col": Color(0.22, 0.86, 0.56) },
	{ "id": "Surprise", "name": "Surpresa / Espanto", "sub": "Reação de reviravolta", "icon": "😱", "col": Color(1.0, 0.34, 0.56) },
	{ "id": "Confused", "name": "Caiu na Pegadinha", "sub": "Alternativa enrolada", "icon": "😵", "col": Color(0.64, 0.52, 1.0) },
	{ "id": "Sad", "name": "Quase Acertou", "sub": "Reação de erro", "icon": "😅", "col": Color(0.38, 0.62, 0.90) },
]

@onready var back_btn: Button = $Margin/RootVBox/TopBar/BackButton
@onready var coins_badge: PanelContainer = $Margin/RootVBox/TopBar/CoinsBadge
@onready var coins_lbl: Label = $Margin/RootVBox/TopBar/CoinsBadge/CoinsLabel
@onready var shop_btn: Button = $Margin/RootVBox/TopBar/ShopButton

@onready var hero_drag_zone: Control = $Margin/RootVBox/ContentRow/ShowroomCol/HeroDragZone
@onready var rot_left_btn: Button = $Margin/RootVBox/ContentRow/ShowroomCol/TurntableBar/RotLeftBtn
@onready var rot_right_btn: Button = $Margin/RootVBox/ContentRow/ShowroomCol/TurntableBar/RotRightBtn
@onready var pose_btn: Button = $Margin/RootVBox/ContentRow/ShowroomCol/TurntableBar/PoseBtn
@onready var hero_led_plate: PanelContainer = $Margin/RootVBox/ContentRow/ShowroomCol/TurntableBar/HeroLedPlate
@onready var hero_title_lbl: Label = $Margin/RootVBox/ContentRow/ShowroomCol/TurntableBar/HeroLedPlate/PlateVBox/HeroTitleLabel
@onready var hero_sub_lbl: Label = $Margin/RootVBox/ContentRow/ShowroomCol/TurntableBar/HeroLedPlate/PlateVBox/HeroSubLabel
@onready var char_dock: HBoxContainer = $Margin/RootVBox/ContentRow/ShowroomCol/CharDock

@onready var right_panel: PanelContainer = $Margin/RootVBox/ContentRow/RightPanel
@onready var name_lbl: Label = $Margin/RootVBox/ContentRow/RightPanel/PanelVBox/NameRow/Lbl
@onready var name_edit: LineEdit = $Margin/RootVBox/ContentRow/RightPanel/PanelVBox/NameRow/NameEdit
@onready var category_tabs_box: HBoxContainer = $Margin/RootVBox/ContentRow/RightPanel/PanelVBox/CategoryTabs
@onready var scroll_box: ScrollContainer = $Margin/RootVBox/ContentRow/RightPanel/PanelVBox/Scroll
@onready var scroll_vbox: VBoxContainer = $Margin/RootVBox/ContentRow/RightPanel/PanelVBox/Scroll/VBox
@onready var section_header_lbl: Label = $Margin/RootVBox/ContentRow/RightPanel/PanelVBox/Scroll/VBox/SectionHeader
@onready var items_grid: GridContainer = $Margin/RootVBox/ContentRow/RightPanel/PanelVBox/Scroll/VBox/ItemsGrid
@onready var status_lbl: Label = $Margin/RootVBox/ContentRow/RightPanel/PanelVBox/StatusLabel
@onready var save_btn: Button = $Margin/RootVBox/ContentRow/RightPanel/PanelVBox/SaveButton

var _draft_equipped: Dictionary = {}
var _unlocked: Array = []
var _active_tab_idx: int = 0
var _pose_cycle_idx: int = 0
var _dragging_hero: bool = false
var _drag_accum_px: float = 0.0
var _flip_back_btn: Button = null
var _touch_hint_lbl: Label = null
var _previewed_locked_id: String = ""

func _ready() -> void:
	_setup_back_view_controls()
	_apply_Base_styles()
	_draft_equipped = GameState.get_equipped().duplicate(true)
	_unlocked = GameState.profile.get("unlocked_items", [])
	name_edit.text = GameState.username

	_build_char_dock()
	_build_category_tabs()
	_rebuild_active_tab_items()
	_refresh_hero_led_plate()
	_refresh_back_btn_label()

	back_btn.pressed.connect(func(): SceneRouter.navigate_back())
	shop_btn.pressed.connect(func(): SceneRouter.navigate_to("shop"))
	save_btn.pressed.connect(_on_save)
	rot_left_btn.pressed.connect(func(): _rotate_stage_hero(-36.0))
	rot_right_btn.pressed.connect(func(): _rotate_stage_hero(36.0))
	pose_btn.pressed.connect(_cycle_hero_pose)
	hero_drag_zone.gui_input.connect(_on_hero_drag_input)
	name_edit.text_changed.connect(func(_t): _refresh_hero_led_plate())
	GameState.profile_updated.connect(_on_profile_updated)
	resized.connect(_update_responsive_layout)
	_update_responsive_layout()
	UIThemeHelper.attach_click_sfx(self)
	UIThemeHelper.attach_button_juice($Margin/RootVBox/ContentRow/ShowroomCol/TurntableBar)

func _setup_back_view_controls() -> void:
	var tbar := $Margin/RootVBox/ContentRow/ShowroomCol/TurntableBar as HBoxContainer
	if tbar != null and _flip_back_btn == null:
		_flip_back_btn = Button.new()
		_flip_back_btn.name = "FlipBackBtn"
		_flip_back_btn.custom_minimum_size = Vector2(96, 42)
		_flip_back_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_flip_back_btn.text = "🔄 Costas"
		_flip_back_btn.pressed.connect(_toggle_back_view)
		tbar.add_child(_flip_back_btn)
		tbar.move_child(_flip_back_btn, tbar.get_child_count() - 2)

	if hero_drag_zone != null and _touch_hint_lbl == null:
		var badge := PanelContainer.new()
		badge.name = "TouchHintBadge"
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.set_anchors_preset(Control.PRESET_TOP_WIDE)
		badge.offset_left = 24.0
		badge.offset_right = -24.0
		badge.offset_top = 6.0
		badge.offset_bottom = 34.0
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = Color(0.01, 0.10, 0.18, 0.76)
		bsb.border_color = Color(0.18, 0.94, 0.82, 0.65)
		bsb.set_border_width_all(1)
		bsb.set_corner_radius_all(12)
		bsb.content_margin_left = 10.0
		bsb.content_margin_right = 10.0
		bsb.content_margin_top = 3.0
		bsb.content_margin_bottom = 3.0
		badge.add_theme_stylebox_override("panel", bsb)
		_touch_hint_lbl = Label.new()
		_touch_hint_lbl.text = "👆 Toque no personagem para ver as COSTAS ou arraste 360°"
		_touch_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_touch_hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_touch_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_touch_hint_lbl.add_theme_font_size_override("font_size", 12)
		_touch_hint_lbl.add_theme_color_override("font_color", Color(0.76, 0.98, 0.94))
		badge.add_child(_touch_hint_lbl)
		hero_drag_zone.add_child(badge)

func _apply_Base_styles() -> void:
	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.02, 0.13, 0.22, 0.94)
	panel_sb.border_color = Color(0.16, 0.94, 0.82, 0.85)
	panel_sb.set_border_width_all(2)
	panel_sb.set_corner_radius_all(22)
	panel_sb.content_margin_left = 16.0
	panel_sb.content_margin_right = 16.0
	panel_sb.content_margin_top = 14.0
	panel_sb.content_margin_bottom = 14.0
	panel_sb.shadow_color = Color(0.0, 0.04, 0.08, 0.62)
	panel_sb.shadow_size = 18
	panel_sb.shadow_offset = Vector2(0, 8)
	right_panel.add_theme_stylebox_override("panel", panel_sb)

	var led_sb := StyleBoxFlat.new()
	led_sb.bg_color = Color(0.02, 0.15, 0.24, 0.95)
	led_sb.border_color = Color(0.18, 0.96, 0.84, 0.95)
	led_sb.set_border_width_all(2)
	led_sb.set_corner_radius_all(14)
	led_sb.content_margin_left = 14.0
	led_sb.content_margin_right = 14.0
	led_sb.content_margin_top = 5.0
	led_sb.content_margin_bottom = 5.0
	led_sb.shadow_color = Color(0.0, 0.03, 0.10, 0.55)
	led_sb.shadow_size = 10
	led_sb.shadow_offset = Vector2(0, 4)
	hero_led_plate.add_theme_stylebox_override("panel", led_sb)
	hero_title_lbl.add_theme_color_override("font_color", Color(0.38, 1.0, 0.90))
	hero_title_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.14, 1.0))
	hero_title_lbl.add_theme_constant_override("outline_size", 2)
	hero_sub_lbl.add_theme_color_override("font_color", Color(0.84, 0.96, 0.98, 0.94))

	var edit_normal := StyleBoxFlat.new()
	edit_normal.bg_color = Color(0.03, 0.18, 0.28, 0.95)
	edit_normal.border_color = Color(0.18, 0.88, 0.80, 0.72)
	edit_normal.set_border_width_all(1)
	edit_normal.set_corner_radius_all(11)
	edit_normal.content_margin_left = 12.0
	edit_normal.content_margin_right = 12.0
	edit_normal.content_margin_top = 6.0
	edit_normal.content_margin_bottom = 6.0
	var edit_focus := edit_normal.duplicate() as StyleBoxFlat
	edit_focus.border_color = Color(0.24, 1.0, 0.88, 0.98)
	edit_focus.set_border_width_all(2)
	name_edit.add_theme_stylebox_override("normal", edit_normal)
	name_edit.add_theme_stylebox_override("focus", edit_focus)
	name_edit.add_theme_font_size_override("font_size", 15)
	name_edit.add_theme_color_override("font_color", Color.WHITE)
	name_lbl.add_theme_color_override("font_color", Color(0.84, 0.98, 0.96))

	section_header_lbl.add_theme_color_override("font_color", Color(0.32, 0.98, 0.88))
	status_lbl.add_theme_color_override("font_color", Color(0.84, 0.96, 0.98, 0.95))

	UIThemeHelper.style_badge_pill(coins_badge, Color(0.02, 0.14, 0.22, 0.95), UIThemeHelper.COL_GOLD_BORDER)
	UIThemeHelper.style_label_title($Margin/RootVBox/TopBar/Title, 23, Color(0.35, 1.0, 0.90))
	coins_lbl.text = "🪙 %d Moedas" % int(GameState.profile.get("coins", 0))
	UIThemeHelper.style_button(back_btn, UIThemeHelper.COL_BLUE, UIThemeHelper.COL_BLUE_BORDER, 18, 16)
	UIThemeHelper.style_button(shop_btn, UIThemeHelper.COL_PURPLE, UIThemeHelper.COL_PURPLE_BORDER, 18, 15)
	UIThemeHelper.style_button(save_btn, UIThemeHelper.COL_GREEN, UIThemeHelper.COL_GREEN_BORDER, 20, 18)
	UIThemeHelper.style_button(rot_left_btn, UIThemeHelper.COL_NAVY_DARK, UIThemeHelper.COL_BORDER_CYAN, 14, 18)
	UIThemeHelper.style_button(rot_right_btn, UIThemeHelper.COL_NAVY_DARK, UIThemeHelper.COL_BORDER_CYAN, 14, 18)
	if _flip_back_btn != null:
		UIThemeHelper.style_button(_flip_back_btn, UIThemeHelper.COL_BLUE, UIThemeHelper.COL_BLUE_BORDER, 14, 14)
	UIThemeHelper.style_button(pose_btn, UIThemeHelper.COL_PURPLE, UIThemeHelper.COL_PURPLE_BORDER, 14, 14)

func _update_responsive_layout() -> void:
	if right_panel == null:
		return
	var vp_w := get_viewport_rect().size.x
	if vp_w <= 0.0:
		vp_w = 1280.0
	right_panel.custom_minimum_size.x = clampf(vp_w * 0.45, 450.0, 560.0)

func _on_profile_updated() -> void:
	_unlocked = GameState.profile.get("unlocked_items", [])
	coins_lbl.text = "🪙 %d Moedas" % int(GameState.profile.get("coins", 0))

func _rotate_stage_hero(delta_deg: float) -> void:
	var stage := SceneRouter.get_stage()
	if stage != null:
		stage.rotate_hero(delta_deg)
		_refresh_back_btn_label()

func _toggle_back_view() -> void:
	var stage := SceneRouter.get_stage()
	if stage == null:
		return
	AudioManager.play_sfx("ui_click")
	var now_back := stage.toggle_hero_back_view(false)
	if _flip_back_btn != null:
		_flip_back_btn.text = "🔄 Frente" if now_back else "🔄 Costas"
	if _touch_hint_lbl != null:
		_touch_hint_lbl.text = "👆 Mostrando as COSTAS! Toque para voltar à frente ou arraste 360°" if now_back else "👆 Toque no personagem para ver as COSTAS ou arraste 360°"
	status_lbl.text = "🔄 Visualizando as costas do personagem! Toque novamente para voltar à frente." if now_back else "🔄 Visualizando a frente do personagem!"

func _refresh_back_btn_label() -> void:
	var stage := SceneRouter.get_stage()
	var showing_back := (stage != null and stage.is_hero_showing_back())
	if _flip_back_btn != null:
		_flip_back_btn.text = "🔄 Frente" if showing_back else "🔄 Costas"
	if _touch_hint_lbl != null:
		_touch_hint_lbl.text = "👆 Mostrando as COSTAS! Toque para voltar à frente ou arraste 360°" if showing_back else "👆 Toque no personagem para ver as COSTAS ou arraste 360°"

func _cycle_hero_pose() -> void:
	var pose: Dictionary = POSES_LIST[_pose_cycle_idx % POSES_LIST.size()]
	_pose_cycle_idx += 1
	var stage := SceneRouter.get_stage()
	if stage != null:
		stage.play_hero_animation(String(pose["id"]))
	status_lbl.text = "Pose '%s'! Toque no personagem para ver as costas ou arraste 360°." % String(pose["name"])

func _on_hero_drag_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragging_hero = true
			_drag_accum_px = 0.0
		else:
			var was_tap := _dragging_hero and (_drag_accum_px < 12.0)
			_dragging_hero = false
			if was_tap:
				_toggle_back_view()
	elif event is InputEventScreenTouch:
		if event.pressed:
			_dragging_hero = true
			_drag_accum_px = 0.0
		else:
			var was_tap_t := _dragging_hero and (_drag_accum_px < 16.0)
			_dragging_hero = false
			if was_tap_t:
				_toggle_back_view()
	elif event is InputEventMouseMotion and _dragging_hero:
		_drag_accum_px += absf(event.relative.x) + absf(event.relative.y)
		_rotate_stage_hero(event.relative.x * 0.65)
	elif event is InputEventScreenDrag:
		_drag_accum_px += absf(event.relative.x) + absf(event.relative.y)
		_rotate_stage_hero(event.relative.x * 0.65)

func _refresh_hero_led_plate() -> void:
	var cid := String(_draft_equipped.get("character_id", "char_leo"))
	var ch_info := CatalogData.find_item("characters", cid)
	var cname := String(ch_info.get("name", "Léo")).to_upper()
	var cdesc := String(ch_info.get("description", "Pronto para brilhar no palco!"))
	var meta: Dictionary = CHAR_META.get(cid, CHAR_META["char_leo"])
	var nick := name_edit.text.strip_edges()
	if nick.is_empty():
		nick = GameState.username
	hero_title_lbl.text = "%s %s  •  %s" % [String(meta["icon"]), cname, nick]
	hero_sub_lbl.text = cdesc

func _build_char_dock() -> void:
	for c in char_dock.get_children():
		c.queue_free()
	var chars: Array = CatalogData.get_catalog().get("characters", [])
	var cur_cid := String(_draft_equipped.get("character_id", "char_leo"))

	for ch in chars:
		var cid := String(ch.get("id", "char_leo"))
		var cname := String(ch.get("name", cid))
		var is_sel := (cid == cur_cid)
		var meta: Dictionary = CHAR_META.get(cid, CHAR_META["char_leo"])
		var accent: Color = meta["accent"]

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(114, 58)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.text = ""
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_style_arcade_card_button(btn, is_sel, accent, true)

		var margin := MarginContainer.new()
		margin.set_anchors_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 8)
		margin.add_theme_constant_override("margin_right", 8)
		margin.add_theme_constant_override("margin_top", 5)
		margin.add_theme_constant_override("margin_bottom", 5)
		btn.add_child(margin)

		var vb := VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_theme_constant_override("separation", 1)
		margin.add_child(vb)

		var top_l := Label.new()
		top_l.text = "%s %s" % [String(meta["icon"]), cname]
		top_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		top_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_l.add_theme_font_size_override("font_size", 15)
		top_l.add_theme_color_override("font_color", Color(1.0, 0.95, 0.72) if is_sel else Color.WHITE)
		top_l.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.14, 1.0))
		top_l.add_theme_constant_override("outline_size", 2)
		vb.add_child(top_l)

		var sub_l := Label.new()
		sub_l.text = "✓ ATIVO" if is_sel else String(meta["role"])
		sub_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sub_l.add_theme_font_size_override("font_size", 11)
		sub_l.add_theme_color_override("font_color", Color(0.45, 0.98, 0.62) if is_sel else Color(0.74, 0.84, 0.98, 0.88))
		vb.add_child(sub_l)

		btn.pressed.connect(func():
			_draft_equipped["character_id"] = cid
			_preview()
			var stage := SceneRouter.get_stage()
			if stage != null:
				stage.reset_hero_rotation(14.0)
				stage.play_hero_animation("Confident")
			_build_char_dock()
			_refresh_hero_led_plate()
			_refresh_back_btn_label()
			status_lbl.text = "%s em cena! Toque no personagem para ver as costas ou escolha roupas e acessórios." % cname
		)
		char_dock.add_child(btn)

	UIThemeHelper.attach_click_sfx(char_dock)
	UIThemeHelper.attach_button_juice(char_dock)

func _build_category_tabs() -> void:
	for c in category_tabs_box.get_children():
		c.queue_free()
	for i in range(TABS.size()):
		var t: Dictionary = TABS[i]
		var is_active := (i == _active_tab_idx)
		var b := Button.new()
		b.text = String(t["label"])
		b.custom_minimum_size = Vector2(58, 36)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIThemeHelper.style_button(
			b,
			UIThemeHelper.COL_GOLD if is_active else UIThemeHelper.COL_NAVY_DARK,
			UIThemeHelper.COL_GOLD_BORDER if is_active else UIThemeHelper.COL_BORDER_CYAN,
			12,
			11
		)
		var idx := i
		b.pressed.connect(func():
			_active_tab_idx = idx
			_build_category_tabs()
			_rebuild_active_tab_items()
		)
		category_tabs_box.add_child(b)
	UIThemeHelper.attach_click_sfx(category_tabs_box)
	UIThemeHelper.attach_button_juice(category_tabs_box)

func _rebuild_active_tab_items() -> void:
	for c in items_grid.get_children():
		c.queue_free()
	var tab: Dictionary = TABS[_active_tab_idx]
	section_header_lbl.text = String(tab["header"])
	var cat_key := String(tab["key"])
	if cat_key == "poses":
		_build_poses_grid()
	else:
		_build_wardrobe_category_grid(cat_key, String(tab["eq_key"]), String(tab["icon"]))
	UIThemeHelper.attach_click_sfx(items_grid)
	UIThemeHelper.attach_button_juice(items_grid)
	UIThemeHelper.enable_touch_scroll_children(scroll_vbox)

func _build_wardrobe_category_grid(category: String, eq_key: String, default_icon: String) -> void:
	var items: Array = CatalogData.get_catalog().get(category, [])
	var fallback_id := "skin_default" if eq_key == "skin_id" else ("eye_default" if eq_key == "eye_id" else "")
	var cur_id := String(_draft_equipped.get(eq_key, fallback_id))
	if cur_id.is_empty():
		cur_id = fallback_id

	for item in items:
		var iid := String(item.get("id", ""))
		var iname := String(item.get("name", iid))
		var price := int(item.get("price", 0))
		var unlocked := (price == 0) or (iid in _unlocked)
		var is_sel := (iid == cur_id)

		var sw: Dictionary = ITEM_SWATCHES.get(iid, { "col": Color(0.24, 0.56, 0.98), "icon": default_icon })
		var sw_col: Color = sw["col"]
		var sw_icon: String = sw["icon"]

		var card_btn := Button.new()
		card_btn.custom_minimum_size = Vector2(210, 62)
		card_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_btn.text = ""
		card_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_style_arcade_card_button(card_btn, is_sel, sw_col, unlocked)

		var margin := MarginContainer.new()
		margin.set_anchors_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 10)
		margin.add_theme_constant_override("margin_right", 10)
		margin.add_theme_constant_override("margin_top", 7)
		margin.add_theme_constant_override("margin_bottom", 7)
		card_btn.add_child(margin)

		var hb := HBoxContainer.new()
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_theme_constant_override("separation", 10)
		margin.add_child(hb)

		var swatch := PanelContainer.new()
		swatch.custom_minimum_size = Vector2(40, 40)
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ssb := StyleBoxFlat.new()
		ssb.bg_color = sw_col.darkened(0.18)
		ssb.border_color = sw_col.lightened(0.32)
		ssb.set_border_width_all(2)
		ssb.set_corner_radius_all(12)
		swatch.add_theme_stylebox_override("panel", ssb)
		hb.add_child(swatch)

		var icon_lbl := Label.new()
		icon_lbl.text = sw_icon
		icon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		icon_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		icon_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_lbl.add_theme_font_size_override("font_size", 18)
		swatch.add_child(icon_lbl)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		info_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info_vb.add_theme_constant_override("separation", 2)
		hb.add_child(info_vb)

		var title_l := Label.new()
		title_l.text = iname
		title_l.clip_text = true
		title_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_l.add_theme_font_size_override("font_size", 14)
		title_l.add_theme_color_override("font_color", Color(1.0, 0.96, 0.78) if is_sel else Color.WHITE)
		title_l.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.14, 1.0))
		title_l.add_theme_constant_override("outline_size", 2)
		info_vb.add_child(title_l)

		var is_prev := (not unlocked and iid == _previewed_locked_id)
		var status_l := Label.new()
		status_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		status_l.add_theme_font_size_override("font_size", 12)
		if is_sel:
			status_l.text = "✓ EQUIPADO"
			status_l.add_theme_color_override("font_color", Color(0.45, 0.98, 0.62))
		elif unlocked:
			status_l.text = "● Desbloqueado"
			status_l.add_theme_color_override("font_color", Color(0.68, 0.86, 1.0))
		elif is_prev:
			status_l.text = "👁 PRÉVIA • Toque p/ Comprar (%d 🪙)" % price
			status_l.add_theme_color_override("font_color", Color(0.32, 1.0, 0.88))
		else:
			status_l.text = "🔒 🪙 %d Moedas" % price
			status_l.add_theme_color_override("font_color", Color(1.0, 0.82, 0.28))
		info_vb.add_child(status_l)

		card_btn.pressed.connect(func():
			_on_wardrobe_item_pressed(category, eq_key, iid, iname, price, unlocked)
		)
		items_grid.add_child(card_btn)

func _build_poses_grid() -> void:
	for p in POSES_LIST:
		var pid := String(p["id"])
		var pname := String(p["name"])
		var psub := String(p["sub"])
		var picon := String(p["icon"])
		var pcol: Color = p["col"]

		var card_btn := Button.new()
		card_btn.custom_minimum_size = Vector2(210, 60)
		card_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_btn.text = ""
		card_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_style_arcade_card_button(card_btn, false, pcol, true)

		var margin := MarginContainer.new()
		margin.set_anchors_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 10)
		margin.add_theme_constant_override("margin_right", 10)
		margin.add_theme_constant_override("margin_top", 6)
		margin.add_theme_constant_override("margin_bottom", 6)
		card_btn.add_child(margin)

		var hb := HBoxContainer.new()
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_theme_constant_override("separation", 10)
		margin.add_child(hb)

		var swatch := PanelContainer.new()
		swatch.custom_minimum_size = Vector2(38, 38)
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ssb := StyleBoxFlat.new()
		ssb.bg_color = pcol.darkened(0.25)
		ssb.border_color = pcol.lightened(0.25)
		ssb.set_border_width_all(2)
		ssb.set_corner_radius_all(11)
		swatch.add_theme_stylebox_override("panel", ssb)
		hb.add_child(swatch)

		var icon_lbl := Label.new()
		icon_lbl.text = picon
		icon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		icon_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		icon_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_lbl.add_theme_font_size_override("font_size", 18)
		swatch.add_child(icon_lbl)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		info_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info_vb.add_theme_constant_override("separation", 2)
		hb.add_child(info_vb)

		var title_l := Label.new()
		title_l.text = pname
		title_l.clip_text = true
		title_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_l.add_theme_font_size_override("font_size", 14)
		title_l.add_theme_color_override("font_color", Color.WHITE)
		title_l.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.14, 1.0))
		title_l.add_theme_constant_override("outline_size", 2)
		info_vb.add_child(title_l)

		var sub_l := Label.new()
		sub_l.text = psub
		sub_l.clip_text = true
		sub_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		sub_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sub_l.add_theme_font_size_override("font_size", 11)
		sub_l.add_theme_color_override("font_color", Color(0.74, 0.86, 1.0))
		info_vb.add_child(sub_l)

		card_btn.pressed.connect(func():
			var stage := SceneRouter.get_stage()
			if stage != null:
				stage.play_hero_animation(pid)
			status_lbl.text = "Reproduzindo expressão: %s!" % pname
		)
		items_grid.add_child(card_btn)

func _style_arcade_card_button(btn: Button, is_sel: bool, accent_col: Color, is_unlocked: bool) -> void:
	var normal := StyleBoxFlat.new()
	if is_sel:
		normal.bg_color = Color(0.14, 0.14, 0.30, 0.96)
		normal.border_color = Color(1.0, 0.82, 0.24, 0.98)
		normal.border_width_top = 4
		normal.border_width_left = 2
		normal.border_width_right = 2
		normal.border_width_bottom = 2
	elif is_unlocked:
		normal.bg_color = Color(0.06, 0.12, 0.34, 0.94)
		normal.border_color = accent_col.lightened(0.15)
		normal.border_width_top = 4
		normal.border_width_left = 1
		normal.border_width_right = 1
		normal.border_width_bottom = 1
	else:
		normal.bg_color = Color(0.08, 0.09, 0.26, 0.90)
		normal.border_color = Color(0.54, 0.42, 0.86, 0.72)
		normal.border_width_top = 3
		normal.border_width_left = 1
		normal.border_width_right = 1
		normal.border_width_bottom = 1
	normal.set_corner_radius_all(14)
	normal.shadow_color = Color(0.0, 0.02, 0.10, 0.38)
	normal.shadow_size = 6
	normal.shadow_offset = Vector2(0, 3)

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = normal.bg_color.lightened(0.12)
	hover.border_color = normal.border_color.lightened(0.20)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = normal.bg_color.darkened(0.12)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("pressed", pressed)

func _on_wardrobe_item_pressed(category: String, eq_key: String, iid: String, iname: String, price: int, unlocked: bool) -> void:
	if unlocked:
		_previewed_locked_id = ""
		_draft_equipped[eq_key] = iid
		_preview()
		var stage := SceneRouter.get_stage()
		if stage != null:
			stage.play_hero_animation("Celebrate")
		_rebuild_active_tab_items()
		status_lbl.text = "'%s' equipado! Toque em SALVAR VISUAL para gravar." % iname
		return

	var my_coins := int(GameState.profile.get("coins", 0))
	# 1st tap on a locked item: preview it on the 3D character without spending coins yet!
	if _previewed_locked_id != iid or my_coins < price:
		_previewed_locked_id = iid
		var stage_preview := _draft_equipped.duplicate(true)
		stage_preview[eq_key] = iid
		var stage := SceneRouter.get_stage()
		if stage != null and stage._menu_hero_rig != null:
			stage._menu_hero_rig.apply_loadout(stage_preview, false)
			stage.play_hero_animation("Confident")
		_rebuild_active_tab_items()
		if my_coins >= price:
			status_lbl.text = "👁 Experimentando '%s' no palco! Toque novamente no item para desbloquear por %d moedas." % [iname, price]
		else:
			status_lbl.text = "👁 Prévia de '%s' (%d moedas — faltam %d moedas). Jogue partidas para ganhar mais!" % [iname, price, price - my_coins]
		return

	# 2nd tap on the previewed item with enough coins: purchase & unlock!
	status_lbl.text = "Desbloqueando '%s' por %d moedas..." % [iname, price]
	var res := await NetworkManager.buy_shop_item(category, iid)
	if bool(res.get("ok", false)):
		AudioManager.play_sfx("victory")
		_previewed_locked_id = ""
		_unlocked = GameState.profile.get("unlocked_items", [])
		_draft_equipped[eq_key] = iid
		_preview()
		var stage := SceneRouter.get_stage()
		if stage != null:
			stage.play_hero_animation("Celebrate")
		_rebuild_active_tab_items()
		status_lbl.text = "🎉 '%s' desbloqueado e equipado!" % iname
	else:
		status_lbl.text = String(res.get("error", "Não foi possível desbloquear o item."))

func _preview() -> void:
	GameState.profile["equipped"] = _draft_equipped.duplicate(true)
	GameState.emit_signal("profile_updated")

func _on_save() -> void:
	var new_name := name_edit.text.strip_edges()
	if new_name.length() < 2:
		status_lbl.text = "O apelido precisa ter pelo menos 2 caracteres."
		return
	status_lbl.text = "Salvando visual..."
	var res := await NetworkManager.save_loadout(_draft_equipped, new_name)
	AudioManager.play_sfx("victory")
	_refresh_hero_led_plate()
	if bool(res.get("ok", false)):
		status_lbl.text = "✓ Visual e apelido '%s' salvos na sua conta!" % new_name
	else:
		status_lbl.text = "✓ Visual e apelido '%s' salvos localmente!" % new_name
