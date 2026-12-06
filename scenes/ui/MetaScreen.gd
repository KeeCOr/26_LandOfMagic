# scenes/ui/MetaScreen.gd
extends Control

const Ui = preload("res://scripts/UiStyle.gd")

const UPGRADE_PATHS = [
	"res://resources/meta_upgrades/slot_expand.tres",
	"res://resources/meta_upgrades/hp_up.tres",
	"res://resources/meta_upgrades/hero_level.tres",
	"res://resources/meta_upgrades/xp_bonus.tres",
]

@onready var gold_label: Label = $VBoxContainer/GoldLabel
@onready var upgrade_list: VBoxContainer = $VBoxContainer/ScrollContainer/UpgradeList
@onready var back_button: Button = $VBoxContainer/BackButton

func _ready() -> void:
	var backdrop := TextureRect.new()
	backdrop.name = "MansionBackdrop"
	backdrop.texture = preload("res://scripts/ArtLibrary.gd").texture(preload("res://scripts/ArtLibrary.gd").ENVIRONMENT_ART.get("backdrop", preload("res://scripts/ArtLibrary.gd").ENVIRONMENT_ART.battlefield))
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	move_child(backdrop, 0)
	var shade := ColorRect.new()
	shade.color = Color(0.06, 0.07, 0.09, 0.92)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	move_child(shade, 1)
	back_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main_menu/MainMenu.tscn"))
	var icon := TextureRect.new()
	icon.texture = preload("res://assets/ui/resource_icons/gold.png")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(24, 24)
	icon.position = Vector2(-28, 0)
	icon.size = Vector2(24, 24)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gold_label.add_child(icon)
	var layout := $VBoxContainer
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.offset_left = 40
	layout.offset_right = -40
	layout.offset_top = 24
	layout.offset_bottom = -24
	$VBoxContainer/ScrollContainer.custom_minimum_size.y = 0
	$VBoxContainer/ScrollContainer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	upgrade_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Ui.button(back_button, "navigation")
	_build_list()

func _build_list() -> void:
	gold_label.text = "%d" % SaveData.total_gold
	for child in upgrade_list.get_children():
		child.queue_free()
	for path in UPGRADE_PATHS:
		var data = load(path) as MetaUpgradeData
		if not data:
			continue
		var current_level = SaveData.get_upgrade_level(data.id)
		var hbox = HBoxContainer.new()
		var lbl = Label.new()
		lbl.text = "%s  Lv.%d/%d\n%s" % [data.display_name, current_level, data.max_level, data.description]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var btn = Button.new()
		btn.text = str(data.cost)
		btn.icon = preload("res://assets/ui/resource_icons/gold.png")
		btn.expand_icon = true
		btn.custom_minimum_size.x = 100
		btn.add_theme_constant_override("icon_max_width", 24)
		btn.tooltip_text = "%s 강화 · %d 골드" % [data.display_name, data.cost]
		Ui.button(btn, "primary")
		btn.disabled = current_level >= data.max_level or SaveData.total_gold < data.cost
		btn.pressed.connect(_on_upgrade.bind(data))
		hbox.add_child(lbl)
		hbox.add_child(btn)
		upgrade_list.add_child(hbox)

func _on_upgrade(data: MetaUpgradeData) -> void:
	if SaveData.try_upgrade(data.id, data.cost, data.max_level):
		_build_list()
