class_name UiKit
extends RefCounted
## 타이틀·메뉴·저장·설정 창이 같이 쓰는 모양 (임시 연출). 공방 화면과 같은 갈색/금색 계열.

const GOLD := Color("#f2c46d")
const SOFT := Color(1, 1, 1, 0.6)


## 화면 전체를 어둡게 덮는 바탕 + 가운데 패널. 패널 안의 VBoxContainer를 돌려줌.
## overlay는 이 바탕을 붙일 Control (클릭이 뒤로 새지 않게 막음)
static func make_window(overlay: Control, title: String, width := 560.0) -> VBoxContainer:
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # 이미 트리에 붙은 overlay도 화면 전체로
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, 0)
	panel.add_theme_stylebox_override("panel", panel_style())
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	if title != "":
		var title_label := Label.new()
		title_label.text = title
		title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_label.add_theme_font_size_override("font_size", 30)
		title_label.add_theme_color_override("font_color", GOLD)
		box.add_child(title_label)
	return box


static func panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.075, 0.06, 0.97)
	style.border_color = Color("#8a6a3a")
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(28)
	return style


static func button(text: String, width := 280.0, font_size := 22) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 52)
	b.add_theme_font_size_override("font_size", font_size)
	return b


static func label(text: String, font_size := 20, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l
