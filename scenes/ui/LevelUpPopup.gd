# scenes/ui/LevelUpPopup.gd
class_name LevelUpPopup
extends CanvasLayer

@onready var choices_container: HBoxContainer = $PanelContainer/VBoxContainer/ChoicesContainer

const CHOICE_BUTTON_SCENE = preload("res://scenes/ui/ChoiceButton.tscn")

signal choice_made(data)

func _ready() -> void:
	$PanelContainer/VBoxContainer/TitleLabel.text = "레벨 업 · 하나를 선택하세요"
	$PanelContainer/VBoxContainer/TitleLabel.add_theme_font_size_override("font_size", 24)
	$PanelContainer/VBoxContainer.add_theme_constant_override("separation", 20)

func show_choices(choices: Array) -> void:
	$PanelContainer/VBoxContainer/TitleLabel.text = "Lv.%d · 하나를 선택하세요" % GameState.level
	get_tree().paused = true
	visible = true
	for child in choices_container.get_children():
		choices_container.remove_child(child)
		child.queue_free()
	for data in choices:
		var btn = CHOICE_BUTTON_SCENE.instantiate() as ChoiceButton
		btn.setup(data)
		btn.pressed.connect(_on_choice_selected.bind(data))
		choices_container.add_child(btn)
	if choices_container.get_child_count() > 0:
		choices_container.get_child(0).grab_focus()

func _on_choice_selected(data) -> void:
	get_tree().paused = false
	visible = false
	emit_signal("choice_made", data)
