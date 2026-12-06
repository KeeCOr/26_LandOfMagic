extends RefCounted

# LivingMansion roles: gold commitment, outlined alternative, quiet navigation.
static func button(control: Button, role: String = "secondary") -> void:
	control.custom_minimum_size.y = maxf(control.custom_minimum_size.y, 44.0)
	control.add_theme_font_size_override("font_size", 18)
	var base := StyleBoxFlat.new()
	base.bg_color = Color("302b1e") if role == "primary" else Color("171b25")
	base.border_color = Color("e7c977") if role == "primary" else Color("596374")
	base.set_border_width_all(2 if role == "primary" else 1)
	base.set_corner_radius_all(6)
	base.content_margin_left = 16
	base.content_margin_right = 16
	base.content_margin_top = 10
	base.content_margin_bottom = 10
	if role == "navigation":
		base.bg_color = Color(0, 0, 0, 0)
		base.set_border_width_all(0)
	control.add_theme_stylebox_override("normal", base)
	var hover := base.duplicate() as StyleBoxFlat
	hover.bg_color = Color("343b4b")
	control.add_theme_stylebox_override("hover", hover)
	var pressed := base.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("45402c")
	control.add_theme_stylebox_override("pressed", pressed)
	var disabled := base.duplicate() as StyleBoxFlat
	disabled.bg_color = Color("151821")
	disabled.border_color = Color("363b46")
	control.add_theme_stylebox_override("disabled", disabled)
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color(0, 0, 0, 0)
	focus.border_color = Color("e7c977")
	focus.set_border_width_all(2)
	focus.set_corner_radius_all(6)
	control.add_theme_stylebox_override("focus", focus)
	control.add_theme_color_override("font_color", Color("f6e5b2") if role == "primary" else Color("e6eaf1"))
	control.add_theme_color_override("font_disabled_color", Color("929aaa"))
