class_name EndingCard
extends RefCounted
## 엔딩 카드 화면. 게임 끝의 엔딩 카드(main.gd)와 타이틀의 갤러리(gallery_panel.gd)가 같이 씀.
## 창(박스)이 아니라 화면 전체: 거의 검은 바탕을 화면 가득 깔고,
## 굿엔딩 그림(res://asset/endings/<엔딩id>.png)은 비율을 지킨 채 화면 높이에 꽉 맞게(잘리지 않게, 양옆은 검은 여백).
## 머리글·제목·인물 이름·(날수)·버튼은 그림 아래쪽에 얹고, 그 밑에 아래에서 위로 어두워지는 그라데이션을 깔아 글씨가 읽히게 함.
## 배드 엔딩("bad": true)과 아쉬운 엔딩(다른 엔딩의 "bitter"로 이어지는 것)은 그림 없이 어두운 화면 가운데에 글씨만 크게.


## "bad", "bitter"(아쉬운 엔딩), "happy"
static func kind(id: String) -> String:
	var info: Dictionary = GameData.endings.get(id, {})
	if info.get("bad", false):
		return "bad"
	for other in GameData.endings.values():
		if str(other.get("bitter", "")) == id:
			return "bitter"
	return "happy"


## 굿엔딩이고 그림 파일이 있으면 그 경로, 아니면 ""
static func art_path(id: String) -> String:
	if kind(id) != "happy":
		return ""
	var path := "res://asset/endings/%s.png" % id
	return path if ResourceLoader.exists(path) else ""


## 화면 가득 엔딩 카드를 parent(화면 전체 크기의 Control)에 만듦.
## days >= 0이면 "N일 동안 공방을 지켰다" 줄을 넣음 (갤러리에선 -1).
## 맨 아래 버튼(button_text)을 돌려줌. 누르면 할 일은 부르는 쪽에서 연결.
static func build(parent: Control, id: String, days: int, button_text: String) -> Button:
	var info: Dictionary = GameData.endings.get(id, {})
	parent.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # 이미 트리에 붙은 parent도 화면 전체로
	parent.mouse_filter = Control.MOUSE_FILTER_STOP  # 뒤 화면을 못 누르게

	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.03)  # 불투명: 뒤의 대화창이 비치지 않게
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bg)

	var path := art_path(id)
	var has_art := path != ""
	if has_art:
		var art := TextureRect.new()
		art.texture = load(path)
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(art)
		# 아래에서 위로 어두워지는 그라데이션 (글씨 자리)
		var grad := Gradient.new()
		grad.set_color(0, Color(0, 0, 0, 0))
		grad.set_color(1, Color(0, 0, 0, 0.92))
		grad.add_point(0.4, Color(0, 0, 0, 0.75))
		var gtex := GradientTexture2D.new()
		gtex.gradient = grad
		gtex.fill_from = Vector2(0, 0)
		gtex.fill_to = Vector2(0, 1)
		gtex.width = 4
		gtex.height = 256
		var shade := TextureRect.new()
		shade.texture = gtex
		shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shade.stretch_mode = TextureRect.STRETCH_SCALE
		shade.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		shade.offset_top = -360
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(shade)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_END if has_art else BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 6 if has_art else 14)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if has_art:
		box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		box.offset_top = -250
		box.offset_bottom = -26
		box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	else:
		box.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(box)

	var big := 0 if has_art else 1  # 그림 없는 엔딩은 글씨를 더 크게
	var head := UiKit.label("배드 엔딩" if info.get("bad", false) else "엔딩", [20, 26][big], UiKit.SOFT)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	var title := UiKit.label(str(info.get("title", "끝")), [42, 60][big], UiKit.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var who := str(info.get("character", ""))
	if who != "":
		var sub := UiKit.label(GameData.character_name(who), [22, 28][big], Color.WHITE)
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(sub)
	if days >= 0:
		var d := UiKit.label("%d일 동안 공방을 지켰다" % days, [18, 22][big], UiKit.SOFT)
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(d)
	for l in box.get_children():  # 그림 위에서도 읽히게 그림자
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
		l.add_theme_constant_override("shadow_offset_x", 2)
		l.add_theme_constant_override("shadow_offset_y", 2)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8 if has_art else 24)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(gap)
	var btn := UiKit.button(button_text, 240, 22)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(btn)
	return btn
