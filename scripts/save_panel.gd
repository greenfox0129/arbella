class_name SavePanel
extends Control
## 저장/불러오기 창. 타이틀 화면(불러오기만)과 게임 중 메뉴(저장, 불러오기)에서 같이 씀.
## 자동 저장 칸은 불러오기만 할 수 있습니다.

signal closed

enum Mode { SAVE, LOAD }

var _mode := Mode.LOAD
var _get_data: Callable    # 저장할 때 부름 → GameData.to_save() 형식의 Dictionary
var _title_label: Label
var _note_label: Label
var _list: VBoxContainer
var _message: Label
var _confirm: ConfirmationDialog
var _confirm_action: Callable


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var box := UiKit.make_window(self, "", 720.0)
	_title_label = UiKit.label("", 30, UiKit.GOLD)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title_label)
	_note_label = UiKit.label("", 16, UiKit.SOFT)
	_note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_note_label)

	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	box.add_child(_list)

	_message = UiKit.label("", 17, Color("#cfe3c0"))
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_message)

	var close := UiKit.button("닫기", 200)
	close.size_flags_horizontal = SIZE_SHRINK_CENTER
	close.pressed.connect(close_panel)
	box.add_child(close)

	_confirm = ConfirmationDialog.new()
	_confirm.title = "확인"
	_confirm.ok_button_text = "예"
	_confirm.cancel_button_text = "아니요"
	_confirm.process_mode = Node.PROCESS_MODE_ALWAYS
	_confirm.confirmed.connect(func(): _confirm_action.call())
	add_child(_confirm)
	hide()


## 불러오기 창으로 열기
func open_load() -> void:
	_mode = Mode.LOAD
	_title_label.text = "불러오기"
	_note_label.text = "불러오면 저장한 날 아침부터 다시 시작합니다."
	_open()


## 저장 창으로 열기. get_data는 저장할 내용을 돌려주는 Callable, note는 안내 문구.
func open_save(get_data: Callable, note: String) -> void:
	_mode = Mode.SAVE
	_get_data = get_data
	_title_label.text = "저장하기"
	_note_label.text = note
	_open()


func _open() -> void:
	_message.text = ""
	_rebuild()
	show()


func close_panel() -> void:
	_confirm.hide()
	hide()
	closed.emit()


func _rebuild() -> void:
	for child in _list.get_children():
		child.queue_free()
	for slot in SaveSystem.slot_ids():
		_list.add_child(_make_row(slot))


func _make_row(slot: String) -> Control:
	var exists := SaveSystem.has_save(slot)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 0)
	row.add_child(info)
	info.add_child(UiKit.label(SaveSystem.slot_title(slot), 20, UiKit.GOLD))
	info.add_child(UiKit.label(SaveSystem.describe(slot), 15, Color.WHITE if exists else UiKit.SOFT))

	var action: Button
	if _mode == Mode.SAVE:
		action = UiKit.button("저장", 120, 19)
		action.disabled = slot == SaveSystem.AUTO
		if slot == SaveSystem.AUTO:
			action.tooltip_text = "자동 저장 칸에는 직접 저장할 수 없습니다."
		action.pressed.connect(_on_save_pressed.bind(slot))
	else:
		action = UiKit.button("불러오기", 120, 19)
		action.disabled = not exists
		action.pressed.connect(_on_load_pressed.bind(slot))
	row.add_child(action)

	var remove := UiKit.button("지우기", 90, 17)
	remove.disabled = not exists
	remove.pressed.connect(_on_delete_pressed.bind(slot))
	row.add_child(remove)
	return row


func _on_save_pressed(slot: String) -> void:
	if SaveSystem.has_save(slot):
		_ask("%s에 덮어쓸까요?" % SaveSystem.slot_title(slot), func(): _save(slot))
	else:
		_save(slot)


func _save(slot: String) -> void:
	if SaveSystem.write(slot, _get_data.call()):
		_message.text = "%s에 저장했습니다." % SaveSystem.slot_title(slot)
	else:
		_message.text = "저장하지 못했습니다."
	_rebuild()


func _on_load_pressed(slot: String) -> void:
	# 게임 중이면 저장하지 않은 진행은 사라짐
	if _get_data.is_valid():
		_ask("%s을(를) 불러올까요?\n저장하지 않은 진행은 사라집니다." % SaveSystem.slot_title(slot),
			func(): _load(slot))
	else:
		_load(slot)


func _load(slot: String) -> void:
	if not SaveSystem.load_and_start(slot):
		_message.text = "저장 파일을 읽지 못했습니다."
		_rebuild()


func _on_delete_pressed(slot: String) -> void:
	_ask("%s을(를) 지울까요? 되돌릴 수 없습니다." % SaveSystem.slot_title(slot), _delete.bind(slot))


func _delete(slot: String) -> void:
	SaveSystem.delete(slot)
	_message.text = "%s을(를) 지웠습니다." % SaveSystem.slot_title(slot)
	_rebuild()


func _ask(text: String, on_yes: Callable) -> void:
	_confirm.dialog_text = text
	_confirm_action = on_yes
	_confirm.popup_centered()


## 게임 중 메뉴에서 쓸 때 저장 내용 제공자를 미리 알려 둠 (불러오기 확인 문구에도 씀)
func set_data_source(get_data: Callable) -> void:
	_get_data = get_data


func is_confirming() -> bool:
	return _confirm.visible
