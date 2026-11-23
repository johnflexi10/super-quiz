extends Control

const TIPS := [
	"Dica: Leia todas as alternativas com calma... a resposta óbvia às vezes está disfarçada!",
	"Dica: Use o 50:50 quando todas as respostas parecerem igualmente absurdas!",
	"Dica: Quanto mais rápido você responder certo, maior o bônus de velocidade (até +50 pts)!",
	"Dica: No modo Sobrevivência, você começa com 3 vidas. Pense antes de clicar!",
]

@onready var show_badge: Label = $Center/Panel/VBox/ShowBadge
@onready var title_lbl: Label = $Center/Panel/VBox/Title
@onready var tip_lbl: Label = $Center/Panel/VBox/TipLabel
@onready var bar: ProgressBar = $Center/Panel/VBox/ProgressBar

func _ready() -> void:
	UIThemeHelper.style_card_panel($Center/Panel, UIThemeHelper.COL_NAVY_PANEL, UIThemeHelper.COL_GOLD_BORDER, 26)
	UIThemeHelper.style_label_title(show_badge, 14, Color(0.55, 0.90, 1.0))
	UIThemeHelper.style_label_title(title_lbl, 26, Color(1.0, 0.90, 0.28))
	UIThemeHelper.style_progress_bar(bar, UIThemeHelper.COL_GOLD)
	UIThemeHelper.animate_pop_in($Center/Panel, 0.0, 0.22)
	tip_lbl.text = TIPS[randi() % TIPS.size()]
	var tw := create_tween().set_loops()
	tw.tween_property(bar, "value", 95.0, 0.7)
	tw.tween_property(bar, "value", 15.0, 0.2)
