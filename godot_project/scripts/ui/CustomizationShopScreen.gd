extends Control

const CATEGORY_LABELS := [
	["characters", "Personagens", "character_id"],
	["outfits", "Roupas", "outfit_id"],
	["hairs", "Cabelos", "hair_id"],
	["glasses", "Óculos", "glasses_id"],
	["hats", "Chapéus", "hat_id"],
	["animations", "Animações", "victory_anim_id"],
	["effects", "Efeitos", "effect_id"],
]

@onready var back_btn: Button = $Margin/RootVBox/TopBar/BackButton
@onready var coins_badge: PanelContainer = $Margin/RootVBox/TopBar/CoinsBadge
@onready var coins_lbl: Label = $Margin/RootVBox/TopBar/CoinsBadge/CoinsLabel
@onready var preview_spacer: Control = $Margin/RootVBox/BodyRow/PreviewSpacer
@onready var right_panel: PanelContainer = $Margin/RootVBox/BodyRow/ShopPanel
@onready var tabs_box: HBoxContainer = $Margin/RootVBox/BodyRow/ShopPanel/VBox/TabsScroll/TabsBox
@onready var items_box: VBoxContainer = $Margin/RootVBox/BodyRow/ShopPanel/VBox/ItemsScroll/ItemsBox
@onready var status_lbl: Label = $Margin/RootVBox/BodyRow/ShopPanel/VBox/StatusLabel

var _active_cat_idx: int = 1
var _dragging_hero: bool = false
var _drag_accum_px: float = 0.0

func _ready() -> void:
	UIThemeHelper.style_card_panel(right_panel, Color(0.17, 0.05, 0.32, 0.95), UIThemeHelper.COL_GOLD_BORDER, 24)
	UIThemeHelper.style_badge_pill(coins_badge, Color(0.12, 0.03, 0.24, 0.96), UIThemeHelper.COL_GOLD_BORDER)
	UIThemeHelper.style_label_title($Margin/RootVBox/TopBar/Title, 24, Color(1.0, 0.88, 0.24))
	UIThemeHelper.style_button(back_btn, UIThemeHelper.COL_PURPLE, UIThemeHelper.COL_PURPLE_BORDER, 18, 17)
	back_btn.pressed.connect(func(): SceneRouter.navigate_back())
	GameState.profile_updated.connect(_refresh_view)
	if preview_spacer != null:
		preview_spacer.mouse_filter = Control.MOUSE_FILTER_STOP
		preview_spacer.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		preview_spacer.gui_input.connect(_on_preview_drag_input)
	_build_tabs()
	_refresh_view()
	UIThemeHelper.attach_click_sfx(self)
	UIThemeHelper.enable_touch_scroll_children(tabs_box)
	UIThemeHelper.enable_touch_scroll_children(items_box)

func _on_preview_drag_input(event: InputEvent) -> void:
	var stage := SceneRouter.get_stage()
	if stage == null:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragging_hero = true
			_drag_accum_px = 0.0
		else:
			var was_tap := _dragging_hero and (_drag_accum_px < 12.0)
			_dragging_hero = false
			if was_tap:
				AudioManager.play_sfx("ui_click")
				var now_back := stage.toggle_hero_back_view(false)
				status_lbl.text = "🔄 Mostrando as costas do personagem!" if now_back else "🔄 Mostrando a frente do personagem!"
	elif event is InputEventScreenTouch:
		if event.pressed:
			_dragging_hero = true
			_drag_accum_px = 0.0
		else:
			var was_tap_t := _dragging_hero and (_drag_accum_px < 16.0)
			_dragging_hero = false
			if was_tap_t:
				AudioManager.play_sfx("ui_click")
				var now_back_t := stage.toggle_hero_back_view(false)
				status_lbl.text = "🔄 Mostrando as costas do personagem!" if now_back_t else "🔄 Mostrando a frente do personagem!"
	elif event is InputEventMouseMotion and _dragging_hero:
		_drag_accum_px += absf(event.relative.x) + absf(event.relative.y)
		stage.rotate_hero(event.relative.x * 0.65)
	elif event is InputEventScreenDrag:
		_drag_accum_px += absf(event.relative.x) + absf(event.relative.y)
		stage.rotate_hero(event.relative.x * 0.65)

func _build_tabs() -> void:
	for c in tabs_box.get_children():
		c.queue_free()
	for i in range(CATEGORY_LABELS.size()):
		var cat_info: Array = CATEGORY_LABELS[i]
		var b := Button.new()
		b.text = cat_info[1]
		var idx := i
		UIThemeHelper.style_button(
			b,
			UIThemeHelper.COL_GOLD if idx == _active_cat_idx else Color(0.12, 0.04, 0.24, 0.96),
			UIThemeHelper.COL_GOLD_BORDER if idx == _active_cat_idx else UIThemeHelper.COL_PURPLE_BORDER,
			14,
			14
		)
		b.pressed.connect(func():
			_active_cat_idx = idx
			_build_tabs()
			_refresh_view()
		)
		tabs_box.add_child(b)
	UIThemeHelper.attach_click_sfx(tabs_box)
	UIThemeHelper.attach_button_juice(tabs_box)
	UIThemeHelper.enable_touch_scroll_children(tabs_box)

func _refresh_view() -> void:
	coins_lbl.text = "🪙 %d Moedas" % int(GameState.profile.get("coins", 0))
	for c in items_box.get_children():
		c.queue_free()

	var cat_info: Array = CATEGORY_LABELS[_active_cat_idx]
	var cat_key: String = cat_info[0]
	var eq_key: String = cat_info[2]
	var items: Array = CatalogData.get_catalog().get(cat_key, [])
	var unlocked: Array = GameState.profile.get("unlocked_items", [])
	var equipped: Dictionary = GameState.get_equipped()

	for item in items:
		var iid := String(item.get("id", ""))
		var iname := String(item.get("name", iid))
		var price := int(item.get("price", 0))
		var owned := (price == 0) or (iid in unlocked)
		var is_eq := (String(equipped.get(eq_key, "")) == iid)

		var card := PanelContainer.new()
		UIThemeHelper.style_card_panel(card, Color(0.11, 0.03, 0.22, 0.96), UIThemeHelper.COL_GOLD_BORDER if is_eq else UIThemeHelper.COL_PURPLE_BORDER, 14)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)

		var lbl := Label.new()
		lbl.text = "%s\n%s" % [iname, "Grátis" if price == 0 else ("%d Moedas" % price)]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var act := Button.new()
		act.custom_minimum_size = Vector2(130, 40)
		if is_eq:
			act.text = "EQUIPADO"
			act.disabled = true
			UIThemeHelper.style_button(act, UIThemeHelper.COL_GREEN, UIThemeHelper.COL_GREEN_BORDER, 14, 14)
		elif owned:
			act.text = "EQUIPAR"
			UIThemeHelper.style_button(act, UIThemeHelper.COL_BLUE, UIThemeHelper.COL_BLUE_BORDER, 14, 14)
			act.pressed.connect(func(): _equip_item(eq_key, iid, cat_key))
		else:
			act.text = "COMPRAR"
			UIThemeHelper.style_button(act, UIThemeHelper.COL_GOLD, UIThemeHelper.COL_GOLD_BORDER, 14, 14)
			act.pressed.connect(func(): _buy_item(cat_key, iid, eq_key))

		hb.add_child(lbl)
		hb.add_child(act)
		card.add_child(hb)
		items_box.add_child(card)
	UIThemeHelper.attach_click_sfx(items_box)
	UIThemeHelper.attach_button_juice(items_box)
	UIThemeHelper.enable_touch_scroll_children(items_box)
	UIThemeHelper.animate_stagger_children(items_box, 0.01, 0.025)

func _equip_item(eq_key: String, iid: String, cat_key: String) -> void:
	var eq := GameState.get_equipped().duplicate(true)
	eq[eq_key] = iid
	await NetworkManager.save_loadout(eq)
	if cat_key == "animations":
		var stage := SceneRouter.get_stage()
		if stage != null:
			stage.play_hero_animation(iid)
	status_lbl.text = "Item equipado!"

func _buy_item(cat_key: String, iid: String, eq_key: String) -> void:
	status_lbl.text = "Processando compra..."
	var res := await NetworkManager.buy_shop_item(cat_key, iid)
	if bool(res.get("ok", false)):
		status_lbl.text = "Compra concluída!"
		await _equip_item(eq_key, iid, cat_key)
	else:
		status_lbl.text = String(res.get("error", "Erro na compra."))
