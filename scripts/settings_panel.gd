class_name SettingsPanel
extends Control
## 설정 창. 타이틀 화면과 게임 중 메뉴에서 같이 씀. 바꾸는 즉시 적용·저장됩니다 (Settings autoload).

signal closed

const VOLUME_ROWS := [["master", "전체 음량"], ["music", "음악"], ["sfx", "효과음"]]

var _volume_values := {}  # key -> 숫자 Label
var _screen_option: OptionButton
var _speed_option: OptionButton


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var box := UiKit.make_window(self, "설정", 620.0)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 16)
	box.add_child(grid)

	for row in VOLUME_ROWS:
		var key: String = row[0]
		grid.add_child(_row_label(row[1]))
		var slider := HSlider.new()
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 5
		slider.custom_minimum_size = Vector2(300, 32)
		slider.size_flags_vertical = SIZE_SHRINK_CENTER
		slider.value = Settings.volume[key]
		slider.value_changed.connect(_on_volume_changed.bind(key))
		grid.add_child(slider)
		var value_label := UiKit.label(str(Settings.volume[key]), 20, UiKit.SOFT)
		value_label.custom_minimum_size = Vector2(48, 0)
		grid.add_child(value_label)
		_volume_values[key] = value_label

	grid.add_child(_row_label("화면"))
	_screen_option = _make_option(["창 모드", "전체 화면"])
	_screen_option.selected = 1 if Settings.fullscreen else 0
	_screen_option.item_selected.connect(func(i): Settings.set_fullscreen(i == 1))
	grid.add_child(_screen_option)
	grid.add_child(Control.new())

	grid.add_child(_row_label("글자 속도"))
	var speed_names := []
	for speed in Settings.TEXT_SPEEDS:
		speed_names.append(speed["name"])
	_speed_option = _make_option(speed_names)
	_speed_option.selected = Settings.text_speed
	_speed_option.item_selected.connect(func(i): Settings.set_text_speed(i))
	grid.add_child(_speed_option)
	grid.add_child(Control.new())

	var hint := UiKit.label("음량은 바로 적용됩니다.", 15, UiKit.SOFT)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(hint)
	# Godot 에디터의 '게임' 탭 안에 끼워져 실행되면 창 모드를 바꿀 수 없어 전체 화면이 먹지 않음
	if Engine.is_embedded_in_editor():
		var embed_hint := UiKit.label("지금은 Godot 에디터 안에 끼워진 창이라 전체 화면이 적용되지 않습니다. "
			+ "'게임' 탭에서 끼워 넣기를 끄고 따로 창으로 실행하거나, 내보낸 게임에서는 됩니다.", 15, Color("#e6a86a"))
		embed_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(embed_hint)

	var close := UiKit.button("닫기", 200)
	close.size_flags_horizontal = SIZE_SHRINK_CENTER
	close.pressed.connect(close_panel)
	box.add_child(close)
	hide()


func open() -> void:
	# 다른 곳(예: 창 테두리로 전체 화면 해제)에서 바뀌었을 수 있으니 다시 맞춤
	_screen_option.selected = 1 if Settings.fullscreen else 0
	_speed_option.selected = Settings.text_speed
	show()


func close_panel() -> void:
	hide()
	closed.emit()


func _on_volume_changed(value: float, key: String) -> void:
	Settings.set_volume(key, int(value))
	_volume_values[key].text = str(int(value))


func _row_label(text: String) -> Label:
	var l := UiKit.label(text, 21)
	l.custom_minimum_size = Vector2(130, 0)
	return l


func _make_option(items: Array) -> OptionButton:
	var option := OptionButton.new()
	option.custom_minimum_size = Vector2(300, 44)
	option.add_theme_font_size_override("font_size", 19)
	for item in items:
		option.add_item(item)
	return option
