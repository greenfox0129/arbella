class_name BacklogPanel
extends Control
## 지나간 대화 기록 창. 게임 중 메뉴(GameMenu)가 띄움: 위쪽 [대화 기록] 버튼, L 키, 또는 메뉴의 [대화 기록].
## 휠을 올려서 여는 방식은 넣지 않음 (사용자: 불편함).
## 기록은 GameData.dialogue_log에 쌓임 (DialogueBox가 한 줄 보여 줄 때마다 추가, 저장에도 들어감).
## 날이 바뀌는 곳에 "n일째" 구분줄. 이름은 금색, 지문은 흐리게, 속마음은 기울임꼴.
## 닫기: [닫기] 버튼, Esc, L 키, 창 바깥 클릭.

signal closed

var _text: RichTextLabel
var _empty_label: Label


func _init() -> void:
	var box := UiKit.make_window(self, "대화 기록", 920.0)

	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.scroll_active = true
	_text.selection_enabled = false
	_text.custom_minimum_size = Vector2(860, 470)
	_text.add_theme_font_size_override("normal_font_size", 19)
	_text.add_theme_font_size_override("bold_font_size", 19)
	_text.add_theme_font_size_override("italics_font_size", 19)
	_text.add_theme_constant_override("line_separation", 4)
	box.add_child(_text)

	_empty_label = UiKit.label("아직 나눈 이야기가 없습니다.", 19, UiKit.SOFT)
	_empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_empty_label)

	var hint := UiKit.label("마우스 휠로 위아래를 넘겨 봅니다.  닫기: Esc 또는 L", 15, UiKit.SOFT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)

	var close_button := UiKit.button("닫기", 200.0, 20)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_button.pressed.connect(close_panel)
	box.add_child(close_button)
	hide()


func open() -> void:
	_fill()
	show()
	# 줄 수가 정해진 다음 프레임에 맨 아래(가장 최근 대화)로
	await get_tree().process_frame
	_text.scroll_to_line(maxi(_text.get_line_count() - 1, 0))


func close_panel() -> void:
	hide()
	closed.emit()


## 창 바깥(어두운 바탕)을 클릭해도 닫힘
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		close_panel()


func _fill() -> void:
	var entries: Array = GameData.dialogue_log
	_empty_label.visible = entries.is_empty()
	_text.visible = not entries.is_empty()
	var parts: PackedStringArray = []
	var last_day := -1
	for entry in entries:
		var day := int(entry.get("day", 0))
		if day != last_day:
			last_day = day
			if not parts.is_empty():
				parts.append("")
			parts.append("[center][color=#8a6a3a]─────  %d일째  ─────[/color][/center]" % day)
		var speaker := str(entry.get("speaker", ""))
		var text := str(entry.get("text", ""))
		if speaker != "":
			parts.append("[color=#f2c46d][b]%s[/b][/color]   %s" % [speaker, text])
		elif bool(entry.get("thought", false)):
			parts.append("[color=#f2e1b8]%s[/color]" % text)
		else:
			parts.append("[color=#c9c9bd]%s[/color]" % text)
	_text.text = "\n".join(parts)
