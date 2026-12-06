class_name ChoiceButton
extends Button

const Art = preload("res://scripts/ArtLibrary.gd")
const Ui = preload("res://scripts/UiStyle.gd")
@onready var name_label: Label = $VBoxContainer/NameLabel
@onready var desc_label: Label = $VBoxContainer/DescLabel
var choice_data

func setup(data) -> void:
	choice_data = data
	if is_node_ready():
		_apply_data()

func _ready() -> void:
	Ui.button(self)
	custom_minimum_size = Vector2(180, 312)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	$VBoxContainer.offset_left = 12
	$VBoxContainer.offset_right = -12
	$VBoxContainer.offset_top = 18
	$VBoxContainer.offset_bottom = -18
	$VBoxContainer.add_theme_constant_override("separation", 12)
	for child in $VBoxContainer.get_children():
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.add_theme_font_size_override("font_size", 20)
	desc_label.add_theme_font_size_override("font_size", 16)
	_apply_data()

func _apply_data() -> void:
	if choice_data == null:
		return
	name_label.text = choice_data.display_name
	var existing = null
	var maxed := false
	for slot in GameState.slots:
		if slot.unit_data != choice_data or not is_instance_valid(slot.unit_node):
			continue
		if slot.unit_node is Hero or slot.unit_node.facility_level < choice_data.max_level:
			existing = slot.unit_node
			break
		maxed = true
	var action := "최대 레벨" if maxed and not is_instance_valid(existing) else "새로 배치"
	if is_instance_valid(existing):
		var current_level: int = existing.hero_level if existing is Hero else existing.facility_level
		action = "강화 · Lv.%d → %d" % [current_level, current_level + 1]
	desc_label.text = action + "\n" + _preview_text() + "\n\n" + choice_data.description
	var picture := $VBoxContainer.get_node_or_null("UnitIcon") as TextureRect
	if picture == null:
		picture = TextureRect.new()
		picture.name = "UnitIcon"
		picture.custom_minimum_size = Vector2(0, 64)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		$VBoxContainer.add_child(picture)
		$VBoxContainer.move_child(picture, 0)
	var path: String = Art.HERO_ART.get(choice_data.id, Art.FACILITY_ART.get(choice_data.id, ""))
	picture.texture = Art.texture(path)

func _fmt(value: float) -> String:
	return String.num(snappedf(value, 0.1))

# 읽기 전용 미리보기: _on_choice_made와 같은 첫 일치 인스턴스를 고르며 upgrade()는 호출하지 않는다.
func _preview_text() -> String:
	var unit = null
	var maxed := false
	for slot in GameState.slots:
		var node = slot.unit_node
		if slot.unit_data != choice_data or not is_instance_valid(node):
			continue
		if node is Hero or node.facility_level < choice_data.max_level:
			unit = node
			break
		maxed = true
	if unit == null:
		return "최대 레벨 · 수치 변화 없음" if maxed else "신규 · 수치는 배치 후 편성에 적용"
	var cur_level: int = unit.hero_level if unit is Hero else unit.facility_level
	var next_level: int = cur_level + 1 if unit is Hero else mini(cur_level + 1, choice_data.max_level)
	if unit is ManaOrb:
		return "인접 영웅 위력·속도 +%d%% → +%d%%" % [10 * cur_level, 10 * next_level]
	var step := 0.15 if unit is Hero else 0.2
	var current: float = unit.get_damage()
	var upcoming := current * (1.0 + (next_level - 1) * step) / (1.0 + (cur_level - 1) * step)
	if unit is Priest or unit is HealingFountain:
		return "회복 요청 %s → %s (HP 상한 적용)" % [_fmt(current), _fmt(upcoming)]
	if unit is Alchemist:
		return "골드/발동 %d → %d" % [int(current), int(upcoming)]
	return "위력/공격 %s → %s (명중 전)" % [_fmt(current), _fmt(upcoming)]
