class_name UIThemeHelper
extends RefCounted

## Shared glossy 3D TV game-show UI styling matching the SUPER QUIZ visual identity.

const COL_NAVY_PANEL := Color(0.03, 0.11, 0.44, 0.94)
const COL_NAVY_DARK := Color(0.02, 0.07, 0.28, 0.96)
const COL_BORDER_CYAN := Color(0.18, 0.70, 1.0, 1.0)
const COL_GOLD := Color(1.0, 0.72, 0.04, 1.0)
const COL_GOLD_BORDER := Color(1.0, 0.90, 0.40, 1.0)
const COL_BLUE := Color(0.06, 0.42, 0.98, 1.0)
const COL_BLUE_BORDER := Color(0.38, 0.76, 1.0, 1.0)
const COL_PURPLE := Color(0.48, 0.14, 0.92, 1.0)
const COL_PURPLE_BORDER := Color(0.76, 0.48, 1.0, 1.0)
const COL_GREEN := Color(0.22, 0.74, 0.05, 1.0)
const COL_GREEN_BORDER := Color(0.56, 0.98, 0.28, 1.0)
const COL_RED := Color(0.86, 0.14, 0.24, 1.0)
const COL_RED_BORDER := Color(1.0, 0.48, 0.54, 1.0)

static var _glossy_tex_cache: Dictionary = {}

static func clear_caches() -> void:
	_glossy_tex_cache.clear()

static func _get_glossy_pill_texture(bg: Color, border: Color, border_w: int, with_lip: bool) -> ImageTexture:
	var key := "%s|%s|%d|%s" % [bg.to_html(true), border.to_html(true), border_w, str(with_lip)]
	if _glossy_tex_cache.has(key):
		return _glossy_tex_cache[key]

	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var radius := 21.0
	var pad := 2.0
	var half := sz * 0.5
	var box_ext := Vector2(half - pad - radius, half - pad - radius)
	var top_col := bg.lightened(0.22)
	var bot_col := bg.darkened(0.20)
	var lip_col := bg.darkened(0.44)
	var bw := float(maxi(border_w, 2))

	for y in range(sz):
		var v_t := float(y) / float(sz - 1)
		var base_grad := top_col.lerp(bot_col, clampf((v_t - 0.1) * 1.15, 0.0, 1.0))
		for x in range(sz):
			var p := Vector2(float(x) + 0.5 - half, float(y) + 0.5 - half)
			var q := Vector2(absf(p.x) - box_ext.x, absf(p.y) - box_ext.y)
			var dist := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - radius

			if dist > 1.2:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
				continue
			if dist > 0.0:
				var aa := clampf(1.2 - dist, 0.0, 1.0)
				img.set_pixel(x, y, Color(border.r, border.g, border.b, border.a * aa * 0.5))
				continue

			var col := base_grad
			# Glossy upper-half specular highlight (Pixar/arcade pill look)
			if v_t >= 0.06 and v_t <= 0.46 and dist < -bw:
				var shine := sin(((v_t - 0.06) / 0.40) * PI) * 0.26
				col = col.lerp(Color(1.0, 1.0, 1.0, col.a), shine)

			# Bottom 3D bevel lip
			if with_lip and p.y > 0.0 and dist > -(bw + 3.5) and dist <= -bw:
				col = lip_col

			# Crisp border ring
			if dist > -bw:
				col = border

			img.set_pixel(x, y, col)

	var tex := ImageTexture.create_from_image(img)
	_glossy_tex_cache[key] = tex
	return tex

static func make_glossy_box(bg: Color, border: Color, border_w: int = 3, with_lip: bool = true, top_pad: int = 10, bot_pad: int = 14) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = _get_glossy_pill_texture(bg, border, border_w, with_lip)
	sb.texture_margin_left = 22.0
	sb.texture_margin_right = 22.0
	sb.texture_margin_top = 22.0
	sb.texture_margin_bottom = 22.0
	sb.content_margin_left = 18.0
	sb.content_margin_right = 18.0
	sb.content_margin_top = float(top_pad)
	sb.content_margin_bottom = float(bot_pad)
	return sb

static func make_panel_style(bg: Color = COL_NAVY_PANEL, border: Color = COL_BORDER_CYAN, radius: int = 22, border_w: int = 3) -> StyleBox:
	return make_glossy_box(bg, border, border_w, false, 14, 14)

static func style_button(btn: Button, bg: Color, border: Color, _radius: int = 20, font_size: int = 20) -> void:
	var normal := make_glossy_box(bg, border, 3, true, 10, 14)
	var hover := make_glossy_box(bg.lightened(0.14), border.lightened(0.18), 3, true, 10, 14)
	var pressed := make_glossy_box(bg.darkened(0.12), border, 3, false, 12, 12)
	var disabled := make_glossy_box(Color(0.20, 0.24, 0.38, 0.72), Color(0.42, 0.48, 0.65, 0.68), 2, false, 10, 12)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color(1, 0.96, 0.85))
	btn.add_theme_color_override("font_disabled_color", Color(0.86, 0.90, 1.0, 0.90))
	btn.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.18, 1.0))
	btn.add_theme_constant_override("outline_size", 5)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

static func style_option_button(btn: Button, option_idx: int) -> void:
	match option_idx:
		0: style_button(btn, COL_GOLD, COL_GOLD_BORDER, 22, 22)
		1: style_button(btn, COL_BLUE, COL_BLUE_BORDER, 22, 22)
		2: style_button(btn, COL_PURPLE, COL_PURPLE_BORDER, 22, 22)
		_: style_button(btn, COL_GREEN, COL_GREEN_BORDER, 22, 22)

static func style_card_panel(panel: PanelContainer, bg: Color = COL_NAVY_PANEL, border: Color = COL_BORDER_CYAN, radius: int = 24) -> void:
	panel.add_theme_stylebox_override("panel", make_panel_style(bg, border, radius, 3))

static func style_label_title(lbl: Label, size: int = 30, color: Color = Color.WHITE) -> void:
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.06, 0.22, 1.0))
	lbl.add_theme_constant_override("outline_size", 6)

static func attach_click_sfx(root: Node) -> void:
	for child in root.get_children():
		if child is BaseButton:
			var b := child as BaseButton
			if not b.pressed.is_connected(_play_ui_click):
				b.pressed.connect(_play_ui_click)
		attach_click_sfx(child)

static func enable_touch_scroll_children(node: Node) -> void:
	for child in node.get_children():
		if child is Control and not (child is LineEdit) and not (child is HSlider):
			(child as Control).mouse_filter = Control.MOUSE_FILTER_PASS
		enable_touch_scroll_children(child)

static func _play_ui_click() -> void:
	AudioManager.play_sfx("ui_click")

static func style_badge_pill(panel: PanelContainer, bg: Color = Color(0.03, 0.09, 0.36, 0.90), border: Color = COL_BORDER_CYAN) -> void:
	panel.add_theme_stylebox_override("panel", make_glossy_box(bg, border, 2, false, 6, 8))

static func style_progress_bar(bar: ProgressBar, fill_col: Color = COL_GOLD, bg_col: Color = Color(0.03, 0.07, 0.24, 0.95)) -> void:
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = bg_col
	bg_sb.border_color = Color(0.24, 0.54, 0.96, 0.72)
	bg_sb.set_border_width_all(2)
	bg_sb.set_corner_radius_all(8)
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = fill_col
	fill_sb.border_color = fill_col.lightened(0.42)
	fill_sb.set_border_width_all(1)
	fill_sb.set_corner_radius_all(7)
	bar.add_theme_stylebox_override("background", bg_sb)
	bar.add_theme_stylebox_override("fill", fill_sb)

static func attach_button_juice(root: Node) -> void:
	for child in root.get_children():
		if child is BaseButton:
			var b := child as BaseButton
			if not b.has_meta("_sq_juice"):
				b.set_meta("_sq_juice", true)
				b.item_rect_changed.connect(func() -> void:
					b.pivot_offset = b.size * 0.5
				)
				b.set_deferred("pivot_offset", b.size * 0.5)
				b.mouse_entered.connect(func() -> void:
					if b.disabled or not b.is_inside_tree():
						return
					b.pivot_offset = b.size * 0.5
					var tw := b.create_tween()
					tw.tween_property(b, "scale", Vector2(1.03, 1.03), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				)
				b.mouse_exited.connect(func() -> void:
					if not b.is_inside_tree():
						return
					b.pivot_offset = b.size * 0.5
					var tw := b.create_tween()
					tw.tween_property(b, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_SINE)
				)
				b.button_down.connect(func() -> void:
					if b.disabled or not b.is_inside_tree():
						return
					b.pivot_offset = b.size * 0.5
					var tw := b.create_tween()
					tw.tween_property(b, "scale", Vector2(0.95, 0.95), 0.06).set_trans(Tween.TRANS_SINE)
				)
				b.button_up.connect(func() -> void:
					if not b.is_inside_tree():
						return
					b.pivot_offset = b.size * 0.5
					var target := Vector2(1.03, 1.03) if b.is_hovered() and not b.disabled else Vector2.ONE
					var tw := b.create_tween()
					tw.tween_property(b, "scale", target, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				)
		attach_button_juice(child)

static func animate_pop_in(ctrl: Control, delay: float = 0.0, duration: float = 0.24) -> void:
	if ctrl == null or not ctrl.is_inside_tree():
		return
	ctrl.modulate.a = 0.0
	ctrl.set_deferred("pivot_offset", ctrl.size * 0.5)
	ctrl.scale = Vector2(0.92, 0.92)
	var tw := ctrl.create_tween().set_parallel(true)
	if delay > 0.0:
		tw.tween_interval(delay)
		tw.chain()
	tw.tween_property(ctrl, "modulate:a", 1.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", Vector2.ONE, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

static func animate_stagger_children(container: Control, base_delay: float = 0.03, step: float = 0.04) -> void:
	if container == null or not container.is_inside_tree():
		return
	var idx := 0
	for child in container.get_children():
		if child is Control and (child as Control).visible:
			animate_pop_in(child as Control, base_delay + float(idx) * step, 0.20)
			idx += 1

static func ensure_modal_dimmer(modal: Control) -> void:
	if modal == null:
		return
	var existing := modal.get_node_or_null("_ModalDimmer")
	if existing != null:
		return
	var dim := ColorRect.new()
	dim.name = "_ModalDimmer"
	dim.color = Color(0.01, 0.03, 0.12, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	modal.add_child(dim)
	modal.move_child(dim, 0)
