class_name CreditsPanel
extends Control
## 크레딧 창. 타이틀 화면(로비)의 [크레딧] 버튼으로 엶.
## 음악·효과음 출처는 asset/bgm/CREDITS.md, asset/sfx/CREDITS.md 와 같은 내용.
## CC BY 곡(Kevin MacLeod)은 라이선스 조건이라 아래 표기 문장을 빼면 안 됩니다.
## 곡이나 소리를 바꾸면 이 목록(SECTIONS)도 같이 고치세요.

signal closed

const CC_BY := "Licensed under Creative Commons: By Attribution 4.0 License\nhttp://creativecommons.org/licenses/by/4.0/"

## [제목, [[이름, 설명], ...]]
const SECTIONS := [
	["그림", [
		["초록여우", "캐릭터 그림"],
	]],
	["배경음악", [
		["\"Teller of the Tales\" Kevin MacLeod (incompetech.com)", CC_BY],
		["\"Midnight Tale\" Kevin MacLeod (incompetech.com)", CC_BY],
		["\"The Parting\" Kevin MacLeod (incompetech.com)", CC_BY],
		["\"Medieval: Exploration\", \"Medieval: Market Day\" — RandomMind", "CC0 · opengameart.org"],
		["\"Calm fireplace guitar song\" — ShggothSlave", "CC0 · opengameart.org"],
		["\"End of the trip\" — Komiku", "CC0 · opengameart.org"],
		["\"Long Winter\" — Indieteur", "CC0 · opengameart.org"],
	]],
	["효과음", [
		["Kenney (kenney.nl)", "RPG Audio · Impact Sounds · UI Audio · Interface Sounds — CC0"],
		["PWL", "Bell Dings/Chimes — CC0 · opengameart.org"],
		["TinyWorlds", "Boiling Water Loops — CC0 · opengameart.org"],
		["BMacZero", "Bubble Sound Effects — CC0 · opengameart.org"],
		["AntumDeluge", "Scrapes — CC0 · opengameart.org"],
		["Vehicle (Jan Schupke)", "Fantasy Sound Effects (Tinysized SFX) — CC0 · opengameart.org"],
	]],
	["엔진", [
		["Godot Engine (godotengine.org)", "MIT License"],
	]],
]


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var box := UiKit.make_window(self, "크레딧", 760.0)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(700, 470)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)

	var game_name := UiKit.label("아르벨라", 36, UiKit.GOLD)
	game_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(game_name)
	list.add_child(_gap())

	for section in SECTIONS:
		var head := UiKit.label(section[0], 24, UiKit.GOLD)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(head)
		for entry in section[1]:
			var who := _wrapped(entry[0], 19, Color.WHITE)
			list.add_child(who)
			var note := _wrapped(entry[1], 15, UiKit.SOFT)
			list.add_child(note)
		list.add_child(_gap())

	var close := UiKit.button("닫기", 200)
	close.size_flags_horizontal = SIZE_SHRINK_CENTER
	close.pressed.connect(close_panel)
	box.add_child(close)
	hide()


func open() -> void:
	show()


func close_panel() -> void:
	hide()
	closed.emit()


func _wrapped(text: String, font_size: int, color: Color) -> Label:
	var l := UiKit.label(text, font_size, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(660, 0)
	return l


func _gap() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, 12)
	return c
