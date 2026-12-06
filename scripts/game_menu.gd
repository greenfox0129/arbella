class_name GameMenu
extends CanvasLayer
## 게임 중 메뉴. 화면 위쪽 가운데 [메뉴] 버튼이나 Esc로 엽니다. 여는 동안 게임은 멈춤.
## [계속하기] [대화 기록] [저장하기] [불러오기] [설정] [타이틀로]
## 메뉴 버튼 왼쪽의 [대화 기록] 버튼이나 L 키로는 대화 기록 창(BacklogPanel)만 바로 열림. 여는 동안 게임은 멈춤.
## 저장 내용과 안내 문구는 main.gd가 알려 줌 (하루 단위 저장).
## 엔딩 대사부터는 main.gd가 hide_buttons로 위쪽 두 버튼을 숨기고, 엔딩 카드 화면에선 lock_keys로 L·Esc도 막음.

var get_save_data: Callable   # → GameData.to_save() 형식
var get_save_note: Callable   # → 저장 창 안내 문구

var _menu_button: Button
var _log_button: Button
var _backlog: BacklogPanel
var _log_from_menu := false  # 메뉴에서 열었으면 닫을 때 메뉴로 돌아감
var _menu: Control
var _save_panel: SavePanel
var _settings_panel: SettingsPanel
var _confirm: ConfirmationDialog
var lock_keys := false  # 엔딩 카드 화면: L·Esc 안 받음

## 엔딩 동안 위쪽 [대화 기록] [메뉴] 버튼을 숨김 (메뉴를 닫아도 다시 안 보임)
var hide_buttons := false:
	set(value):
		hide_buttons = value
		_menu_button.visible = not value and not _menu.visible
		_log_button.visible = _menu_button.visible


func _init() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS

	# 어느 화면(카운터, 공방, 장터, 대화 중)에서도 보이는 작은 버튼. 위쪽 가운데는 비어 있는 자리.
	_menu_button = Button.new()
	_menu_button.text = "메뉴 (Esc)"
	_menu_button.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_menu_button.offset_left = -60
	_menu_button.offset_right = 60
	_menu_button.offset_top = 6
	_menu_button.offset_bottom = 38
	_menu_button.add_theme_font_size_override("font_size", 15)
	_menu_button.modulate = Color(1, 1, 1, 0.75)
	_menu_button.focus_mode = Control.FOCUS_NONE
	_menu_button.pressed.connect(open_menu)
	add_child(_menu_button)

	_log_button = Button.new()
	_log_button.text = "대화 기록 (L)"
	_log_button.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_log_button.offset_left = -200
	_log_button.offset_right = -70
	_log_button.offset_top = 6
	_log_button.offset_bottom = 38
	_log_button.add_theme_font_size_override("font_size", 15)
	_log_button.modulate = Color(1, 1, 1, 0.75)
	_log_button.focus_mode = Control.FOCUS_NONE
	_log_button.pressed.connect(open_log)
	add_child(_log_button)

	_menu = Control.new()
	var box := UiKit.make_window(_menu, "메뉴", 380.0)
	for entry in [["계속하기", close_menu], ["대화 기록", _open_log_from_menu], ["저장하기", _open_save], ["불러오기", _open_load],
			["설정", _open_settings], ["타이틀로", _ask_title]]:
		var b := UiKit.button(entry[0])
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(entry[1])
		box.add_child(b)
	_menu.hide()
	add_child(_menu)

	_save_panel = SavePanel.new()
	_save_panel.closed.connect(_menu.show)
	add_child(_save_panel)
	_settings_panel = SettingsPanel.new()
	_settings_panel.closed.connect(_menu.show)
	add_child(_settings_panel)
	_backlog = BacklogPanel.new()
	_backlog.closed.connect(_on_log_closed)
	add_child(_backlog)

	_confirm = ConfirmationDialog.new()
	_confirm.title = "확인"
	_confirm.ok_button_text = "예"
	_confirm.cancel_button_text = "아니요"
	_confirm.dialog_text = "타이틀 화면으로 돌아갈까요?\n저장하지 않은 진행은 사라집니다."
	_confirm.confirmed.connect(SaveSystem.go_to_title)
	add_child(_confirm)


func _unhandled_input(event: InputEvent) -> void:
	if lock_keys:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_L:
		get_viewport().set_input_as_handled()
		if _backlog.visible:
			_backlog.close_panel()
		elif not get_tree().paused:
			open_log()
		return
	if not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if _confirm.visible or _save_panel.is_confirming():
		return  # 확인 창은 자기 Esc 처리를 따름
	if _backlog.visible:
		_backlog.close_panel()
	elif _save_panel.visible:
		_save_panel.close_panel()
	elif _settings_panel.visible:
		_settings_panel.close_panel()
	elif _menu.visible:
		close_menu()
	else:
		open_menu()


func open_menu() -> void:
	get_tree().paused = true
	_menu_button.hide()
	_log_button.hide()
	_menu.show()


func close_menu() -> void:
	_menu.hide()
	_save_panel.hide()
	_settings_panel.hide()
	_backlog.hide()
	_menu_button.visible = not hide_buttons
	_log_button.visible = not hide_buttons
	get_tree().paused = false


## 대화 기록 창을 바로 엶 (위쪽 버튼, L 키)
func open_log() -> void:
	if get_tree().paused:
		return  # 메뉴나 다른 창이 열려 있음
	get_tree().paused = true
	_log_from_menu = false
	_menu_button.hide()
	_log_button.hide()
	_backlog.open()


func _open_log_from_menu() -> void:
	_menu.hide()
	_log_from_menu = true
	_backlog.open()


func _on_log_closed() -> void:
	if _log_from_menu:
		_menu.show()
	else:
		close_menu()


func _open_save() -> void:
	_menu.hide()
	_save_panel.open_save(get_save_data, get_save_note.call())


func _open_load() -> void:
	_menu.hide()
	_save_panel.set_data_source(get_save_data)
	_save_panel.open_load()


func _open_settings() -> void:
	_menu.hide()
	_settings_panel.open()


func _ask_title() -> void:
	_confirm.popup_centered()
