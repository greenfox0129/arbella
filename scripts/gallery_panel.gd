class_name GalleryPanel
extends Control
## 갤러리 창. 타이틀 화면(로비)의 [갤러리] 버튼으로 엶.
## episodes.json "endings"의 굿엔딩만(EndingCard.kind == "happy") 그 순서대로 칸에 보여 줌. 아쉬운 엔딩·배드엔딩 칸은 없음.
## 본 엔딩(Settings.endings_seen)만 열림:
## 작은 그림(굿엔딩 그림, 없으면 인물 초상화, 그것도 없으면 이름)과 제목. 누르면 엔딩 카드(EndingCard)를 게임 끝과 같은 화면 가득 모양으로 보여 줌 (날수 줄 없이 [닫기], Esc로도 닫힘).
## 안 본 엔딩은 "???" 잠긴 칸 (제목·인물 숨김).

signal closed

const COLUMNS := 4
const CELL := Vector2(190, 128)

var _grid: GridContainer
var _detail: Control  # 크게 본 엔딩 카드 (열려 있을 때만)


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var box := UiKit.make_window(self, "갤러리", 880.0)
	var center := CenterContainer.new()
	center.custom_minimum_size = Vector2(824, 0)
	box.add_child(center)
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	center.add_child(_grid)
	var close := UiKit.button("닫기", 200)
	close.size_flags_horizontal = SIZE_SHRINK_CENTER
	close.pressed.connect(close_panel)
	box.add_child(close)
	hide()


func open() -> void:
	_build()
	show()


## Esc: 크게 본 카드가 열려 있으면 그것부터 닫음
func close_panel() -> void:
	if _detail != null:
		_close_detail()
		return
	hide()
	closed.emit()


func _build() -> void:
	for c in _grid.get_children():
		c.queue_free()
	for id in GameData.endings:
		if EndingCard.kind(str(id)) == "happy":
			_grid.add_child(_cell(str(id)))


func _cell(id: String) -> Control:
	var seen := Settings.endings_seen.has(id)
	var info: Dictionary = GameData.endings.get(id, {})
	var b := Button.new()
	b.custom_minimum_size = CELL + Vector2(0, 34)
	b.disabled = not seen
	var v := VBoxContainer.new()
	v.set_anchors_preset(PRESET_FULL_RECT)
	v.offset_left = 6
	v.offset_right = -6
	v.offset_top = 6
	v.offset_bottom = -6
	v.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(v)
	var pic := Control.new()
	pic.size_flags_vertical = SIZE_EXPAND_FILL
	pic.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_child(pic)
	var caption := UiKit.label(str(info.get("title", id)) if seen else "???", 16, UiKit.GOLD if seen else UiKit.SOFT)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.clip_text = true
	caption.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_child(caption)
	if not seen:
		_fill_text(pic, "?", UiKit.SOFT)
		return b
	var path := EndingCard.art_path(id)
	if path == "":
		var who := str(info.get("character", ""))
		var portrait := str(GameData.characters.get(who, {}).get("portrait", ""))
		if portrait != "" and ResourceLoader.exists(portrait):
			path = portrait
		else:
			_fill_text(pic, GameData.character_name(who), Color.WHITE)
	if path != "":
		var tex := TextureRect.new()
		tex.texture = load(path)
		tex.set_anchors_preset(PRESET_FULL_RECT)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.mouse_filter = MOUSE_FILTER_IGNORE
		pic.add_child(tex)
	b.pressed.connect(_open_detail.bind(id))
	return b


func _fill_text(pic: Control, text: String, color: Color) -> void:
	var l := UiKit.label(text, 28, color)
	l.set_anchors_preset(PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = MOUSE_FILTER_IGNORE
	pic.add_child(l)


func _open_detail(id: String) -> void:
	_detail = Control.new()
	add_child(_detail)
	var close := EndingCard.build(_detail, id, -1, "닫기")
	close.pressed.connect(_close_detail)
	close.grab_focus()


func _close_detail() -> void:
	if _detail != null:
		_detail.queue_free()
		_detail = null
