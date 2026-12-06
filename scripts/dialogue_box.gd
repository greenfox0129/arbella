class_name DialogueBox
extends Control
## 화면 아래 대화창. 화면 전체를 덮어서 어디를 클릭해도(또는 Space/Enter) 다음 줄로 넘어갑니다.
## 글자가 한 자씩 나오는 중에 클릭하면 그 줄을 바로 전부 보여 줍니다.
##
## 대사 한 줄의 형식 (모두 선택 항목)
##   "speaker": "이름"     빈 문자열이면 지문(나레이션)
##   "text": "대사"
##   "if": "플래그"         그 플래그가 있을 때만 나오는 줄
##   "if_not": "플래그"     그 플래그가 없을 때만 나오는 줄
##   "set": "플래그"        이 줄이 나오면 플래그를 기억 (text 없이 써도 됨)
##   "thought": true       주인공의 속마음. 이름 없이 따뜻한 색으로 (손님이 나간 뒤 "leave" 등)
##   "face": "shy"         이 줄부터 초상화 인물의 표정 그림을 바꿈 (asset/characters/<인물id>_shy.png).
##                          "base"면 기본 그림으로. 그림이 아직 없으면 기본 그림이 나옴.
##                          대화(start 한 번)가 새로 시작되면 기본 그림으로 돌아감 (main.gd _on_face_changed)
##   "vessel": "cauldron"   끓는 동안 대화(small_talk)에서만 씀. 지금 불에 올린 그릇이 이것일 때만 나옴
##                          (main.gd _for_vessel이 거름. 주문과 다른 그릇으로 끓여도 지문이 맞게)
## 플래그는 GameData.flags에 저장되어 다음 날에도 기억됩니다.
## 글자가 나오는 빠르기는 설정 창의 '글자 속도'를 따릅니다 (Settings.chars_per_second).
## 플레이어에게 대사 선택지는 없습니다. 주인공의 대답은 손님의 말로 드러나게 씁니다.
## 보여 준 줄은 GameData.log_line으로 대화 기록에 남음 (창은 GameMenu의 [대화 기록] 버튼이나 L 키로).

signal finished  ## 마지막 줄까지 넘기면 발생
signal face_changed(face: String)  ## 줄의 "face". 대화를 새로 시작할 때는 ""(기본 그림)

var _lines: Array = []
var _index := 0
var _shown_chars := 0.0

var _name_label: Label
var _text_label: RichTextLabel
var _next_hint: Label


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP

	var panel := PanelContainer.new()
	panel.set_anchors_preset(PRESET_BOTTOM_WIDE)
	panel.offset_left = 40
	panel.offset_right = -40
	panel.offset_top = -210
	panel.offset_bottom = -30
	panel.mouse_filter = MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.06, 0.05, 0.92)
	style.border_color = Color("#8a6a3a")
	style.set_border_width_all(3)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = MOUSE_FILTER_IGNORE
	panel.add_child(vbox)

	_name_label = Label.new()
	_name_label.add_theme_font_size_override("font_size", 24)
	_name_label.add_theme_color_override("font_color", Color("#f2c46d"))
	vbox.add_child(_name_label)

	_text_label = RichTextLabel.new()
	_text_label.bbcode_enabled = true
	_text_label.scroll_active = false
	_text_label.size_flags_vertical = SIZE_EXPAND_FILL
	_text_label.mouse_filter = MOUSE_FILTER_IGNORE
	_text_label.add_theme_font_size_override("normal_font_size", 22)
	_text_label.add_theme_font_size_override("bold_font_size", 22)
	vbox.add_child(_text_label)

	_next_hint = Label.new()
	_next_hint.text = "▼ 클릭"
	_next_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_next_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	vbox.add_child(_next_hint)

	hide()


func start(lines: Array) -> void:
	_lines = lines.duplicate()
	_index = 0
	face_changed.emit("")
	show()
	_show_line()


## 조건에 맞는 다음 줄을 찾아 보여 줌. 더 없으면 대화 종료.
func _show_line() -> void:
	while _index < _lines.size():
		var line: Dictionary = _lines[_index]
		if not GameData.check_line(line):
			_index += 1
			continue
		if line.has("set"):
			GameData.set_flag(line["set"])
		if line.has("face"):
			face_changed.emit(str(line["face"]))
		if line.get("text", "") == "":
			_index += 1  # 플래그만 세우는 줄
			continue
		var speaker: String = line.get("speaker", "")
		_name_label.text = speaker
		var text: String = line.get("text", "")
		var thought: bool = line.get("thought", false)
		GameData.log_line(speaker, text, thought)
		_text_label.text = text
		# 지문은 흐린 색, 속마음은 따뜻한 색으로 구분 (임시 연출)
		if speaker != "":
			_text_label.modulate = Color(1, 1, 1)
		elif thought:
			_text_label.modulate = Color(0.95, 0.88, 0.72)
		else:
			_text_label.modulate = Color(0.8, 0.8, 0.75)
		_text_label.visible_characters = 0
		_shown_chars = 0.0
		_next_hint.visible = false
		return
	hide()
	finished.emit()


func _process(delta: float) -> void:
	if not visible or _line_done():
		return
	var speed := Settings.chars_per_second()  # 설정의 글자 속도. 0이면 바로 전부
	if speed <= 0.0:
		_finish_line()
		return
	_shown_chars += speed * delta
	_text_label.visible_characters = int(_shown_chars)
	if _line_done():
		_finish_line()


func _line_done() -> bool:
	return _text_label.visible_characters < 0 \
		or _text_label.visible_characters >= _text_label.get_total_character_count()


func _finish_line() -> void:
	_text_label.visible_characters = -1
	_next_hint.visible = true


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_advance()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_advance()


func _advance() -> void:
	if not _line_done():
		_finish_line()
		return
	Sfx.play("next_line")
	_index += 1
	_show_line()
