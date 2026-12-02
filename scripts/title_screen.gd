extends Control
## 타이틀 화면 (로비). 게임을 켜면 여기서 시작합니다.
## [이어하기] 가장 최근 저장 / [새 게임] / [불러오기] / [설정] / [크레딧] / [종료]
## 그림은 임시 연출 (색 사각형).

var _continue_button: Button
var _load_button: Button
var _save_panel: SavePanel
var _settings_panel: SettingsPanel
var _credits_panel: CreditsPanel
var _confirm: ConfirmationDialog
var _buttons: VBoxContainer


func _ready() -> void:
	get_tree().paused = false
	Bgm.play("title")
	set_anchors_preset(PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = Color("#2b211a")
	bg.set_anchors_preset(PRESET_FULL_RECT)
	add_child(bg)
	var floor_rect := ColorRect.new()
	floor_rect.color = Color("#3d2e22")
	floor_rect.set_anchors_preset(PRESET_BOTTOM_WIDE)
	floor_rect.offset_top = -200
	add_child(floor_rect)

	var title := UiKit.label("아르벨라", 64, UiKit.GOLD)
	title.set_anchors_preset(PRESET_CENTER_TOP)
	title.offset_left = -300
	title.offset_right = 300
	title.offset_top = 90
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	var subtitle := UiKit.label("손님의 이야기를 듣고, 물약을 건네는 곳", 20, UiKit.SOFT)
	subtitle.set_anchors_preset(PRESET_CENTER_TOP)
	subtitle.offset_left = -300
	subtitle.offset_right = 300
	subtitle.offset_top = 175
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(subtitle)

	_buttons = VBoxContainer.new()
	_buttons.set_anchors_preset(PRESET_CENTER)
	_buttons.offset_left = -150
	_buttons.offset_right = 150
	_buttons.offset_top = -110
	_buttons.offset_bottom = 260
	_buttons.add_theme_constant_override("separation", 10)
	add_child(_buttons)
	_continue_button = _add_button("이어하기", _on_continue)
	_add_button("새 게임", _on_new_game)
	_load_button = _add_button("불러오기", _on_load)
	_add_button("설정", _on_settings)
	_add_button("크레딧", _on_credits)
	_add_button("종료", func(): get_tree().quit())

	# 지금까지 본 엔딩 (판을 넘어 남음)
	if not GameData.endings.is_empty():
		var names := []
		for id in GameData.endings:
			if Settings.endings_seen.has(id):
				names.append(str(GameData.endings[id].get("title", id)))
		var seen_text := "본 엔딩 %d / %d" % [names.size(), GameData.endings.size()]
		if not names.is_empty():
			seen_text += "\n" + "  ·  ".join(names)
		var seen := UiKit.label(seen_text, 16, UiKit.SOFT)
		seen.set_anchors_preset(PRESET_CENTER_BOTTOM)
		seen.offset_left = -500
		seen.offset_right = 500
		seen.offset_top = -90
		seen.offset_bottom = -30
		seen.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(seen)

	_save_panel = SavePanel.new()
	_save_panel.closed.connect(_refresh)
	add_child(_save_panel)
	_settings_panel = SettingsPanel.new()
	add_child(_settings_panel)
	_credits_panel = CreditsPanel.new()
	add_child(_credits_panel)

	_confirm = ConfirmationDialog.new()
	_confirm.title = "새 게임"
	_confirm.ok_button_text = "예"
	_confirm.cancel_button_text = "아니요"
	_confirm.dialog_text = "새 게임을 시작할까요?\n첫날 아침에 자동 저장 칸이 새 게임으로 바뀝니다.\n(저장 1~%d 칸은 그대로 남습니다.)" % SaveSystem.SLOT_COUNT
	_confirm.confirmed.connect(SaveSystem.start_new_game)
	add_child(_confirm)

	_refresh()


func _add_button(text: String, on_press: Callable) -> Button:
	var b := UiKit.button(text, 300, 24)
	b.pressed.connect(on_press)
	_buttons.add_child(b)
	return b


func _refresh() -> void:
	var has_any := SaveSystem.any_save()
	_continue_button.disabled = not has_any
	_load_button.disabled = not has_any
	if has_any:
		_continue_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if _save_panel.visible and not _save_panel.is_confirming():
		get_viewport().set_input_as_handled()
		_save_panel.close_panel()
	elif _settings_panel.visible:
		get_viewport().set_input_as_handled()
		_settings_panel.close_panel()
	elif _credits_panel.visible:
		get_viewport().set_input_as_handled()
		_credits_panel.close_panel()


func _on_continue() -> void:
	var slot := SaveSystem.latest_slot()
	if slot != "":
		SaveSystem.load_and_start(slot)


func _on_new_game() -> void:
	if SaveSystem.has_save(SaveSystem.AUTO):
		_confirm.popup_centered()
	else:
		SaveSystem.start_new_game()


func _on_load() -> void:
	_save_panel.open_load()


func _on_settings() -> void:
	_settings_panel.open()


func _on_credits() -> void:
	_credits_panel.open()
