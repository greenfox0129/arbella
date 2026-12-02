class_name AlchemyScreen
extends Control
## 연금공방 작업대. 버튼을 누르는 대신 물건을 끌어다 놓으며 만듭니다.
##
##   선반의 재료 병 → 막자사발 / 가마솥 / 증류기에 끌어다 놓으면 재료를 넣음
##   공이 → 막자사발에 대면 안에 든 재료를 빻음
##   막자사발 → 가마솥이나 증류기에 끌어다 놓으면 빻은 재료를 부음
##   선반의 재료 병 → 작은 화로(팬)에 놓으면 볶아짐. 팬째 그릇으로 끌어 부음 ("add:재료:roasted")
##   주걱 → 가마솥·우림 단지에 대면 젓기,  거름천 → 가마솥·우림 단지에 대면 거르기
##   찬물 대야 → 그릇에 대면 그릇째 식히기 ("cool")
##   빈 병 → 그릇에 대면 지금까지 만든 것을 병에 담음
##   우림 단지 → [뚜껑 덮기]로 불 없이 우려냄 (끓이기·증류하기처럼 카운터에서 이야기하는 동안 끝남)
##   선반과 도구 걸이에는 갖고 있는 것만 나옴 (일부 재료와 주걱·거름천은 광장 장터에서 삼)
##   [불 지피기]/[버너 켜기] → 불에 올려 두고, 카운터에서 손님과 이야기하고 오면 끝나 있음
##     (main.gd가 대화가 끝날 때 finish_waiting()을 부름)
##
## 그릇마다 한 일을 순서대로 기록하고, 병에 담을 때 GameData.brew()로 레시피와 맞춰 봅니다.
## 레시피는 [레시피 책]을 펼쳐야 보이고, 밤에 스승님께 배운 것만 적혀 있습니다.

signal potion_brewed(potion_id: String)  ## 병에 담았을 때 (손에 든 물약이 바뀜)
signal back_requested                    ## [카운터로] 버튼을 눌렀을 때
## 작업대에서 한 일 (스승님의 첫날 검사가 다음 안내를 고르는 데 씀)
##   book / mortar_add(재료id) / grind / pour(그릇id) / add(그릇id:재료id) / stir·filter(그릇id)
##   fire(그릇id) / bottle(물약id) / clear
signal acted(kind: String, detail: String)

const MORTAR_MAX := 3
const PAN_MAX := 3
const VESSEL_MAX := 8
const VESSELS := {
	"cauldron": { "name": "가마솥", "process": "boil", "fire": "불 지피기" },
	"still": { "name": "증류기", "process": "distill", "fire": "버너 켜기" },
	"jar": { "name": "우림 단지", "process": "steep", "fire": "뚜껑 덮기" },
}
const TOOLS := {
	"pestle": "공이",
	"spatula": "주걱",
	"cloth": "거름천",
	"flask": "빈 병",
	"basin": "찬물 대야",
}
## 주걱·거름천을 쓸 수 있는 그릇 (증류기는 안 됨)
const OPEN_VESSELS := ["cauldron", "jar"]

var _mortar: Array = []                         # 막자사발 안: [{ id, ground }]
var _pan: Array = []                            # 작은 화로 팬 위: [재료 id] (올리면 바로 볶아짐)
var _logs := { "cauldron": [], "still": [], "jar": [] }    # 그릇별로 한 일 (GameData의 작업 표기법)
var _busy_vessel := ""                          # 불에 올려 둔 그릇 (없으면 "")
var _busy_process := ""                         # boil / distill

var _request_label: Label
var _hint_label: Label     # 스승님 안내 (첫날 검사 때만)
var _message_label: Label
var _shelf_grid: GridContainer
var _tool_grid: GridContainer
var _mortar_label: Label
var _pan_label: Label
var _vessel_labels := {}   # 그릇 id -> 내용 Label
var _vessel_status := {}   # 그릇 id -> 상태 Label
var _fire_buttons := {}    # 그릇 id -> Button
var _station_locks := {}   # 사야 쓰는 작업대 id -> "장터에서 사야 함" Label (pan, jar)
var _recipe_book: PanelContainer
var _recipe_label: Label


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP

	var bg := ColorRect.new()
	bg.color = Color("#2b211a")
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(PRESET_FULL_RECT)
	margin.mouse_filter = MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	add_child(margin)

	var root := VBoxContainer.new()
	root.mouse_filter = MOUSE_FILTER_IGNORE
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	# 위쪽 줄: 제목 + 레시피 책 + 카운터로
	var top := HBoxContainer.new()
	top.mouse_filter = MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 12)
	root.add_child(top)
	var title := Label.new()
	title.text = "연금공방"
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("#f2c46d"))
	top.add_child(title)
	var book_button := _make_button("레시피 책")
	book_button.pressed.connect(_toggle_recipe_book)
	top.add_child(book_button)
	var back_button := _make_button("카운터로 →")
	back_button.pressed.connect(_on_back_pressed)
	top.add_child(back_button)

	_request_label = Label.new()
	_request_label.add_theme_font_size_override("font_size", 18)
	_request_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_request_label)

	_hint_label = Label.new()
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_label.add_theme_font_size_override("font_size", 20)
	_hint_label.add_theme_color_override("font_color", Color("#e8d9b5"))
	_hint_label.hide()
	root.add_child(_hint_label)

	var columns := HBoxContainer.new()
	columns.mouse_filter = MOUSE_FILTER_IGNORE
	columns.size_flags_vertical = SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 14)
	root.add_child(columns)

	# 1) 선반: 재료 병 + 도구 걸이
	var shelf := _make_station("선반", Color("#3a2c20"))
	columns.add_child(shelf)
	var shelf_box: VBoxContainer = shelf.get_child(0)
	# 재료가 많아지면 선반이 넘치므로 스크롤 (휠로 내림)
	var shelf_scroll := ScrollContainer.new()
	shelf_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	shelf_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shelf_box.add_child(shelf_scroll)
	_shelf_grid = GridContainer.new()
	_shelf_grid.columns = 3
	_shelf_grid.mouse_filter = MOUSE_FILTER_IGNORE
	_shelf_grid.add_theme_constant_override("h_separation", 6)
	_shelf_grid.add_theme_constant_override("v_separation", 6)
	shelf_scroll.add_child(_shelf_grid)
	shelf_box.add_child(_make_small("도구 걸이"))
	_tool_grid = GridContainer.new()
	_tool_grid.columns = 3
	_tool_grid.mouse_filter = MOUSE_FILTER_IGNORE
	_tool_grid.add_theme_constant_override("h_separation", 6)
	_tool_grid.add_theme_constant_override("v_separation", 6)
	shelf_box.add_child(_tool_grid)

	# 2) 막자사발과 작은 화로 (한 칸에 위아래로)
	var prep := VBoxContainer.new()
	prep.size_flags_horizontal = SIZE_EXPAND_FILL
	prep.mouse_filter = MOUSE_FILTER_IGNORE
	prep.add_theme_constant_override("separation", 10)
	columns.add_child(prep)
	# 막자사발: 재료를 받고, 공이로 빻고, 그릇에 부을 수 있음
	var mortar := _make_station("막자사발", Color("#4a3a2c"))
	mortar.size_flags_vertical = SIZE_EXPAND_FILL
	prep.add_child(mortar)
	var mortar_box: VBoxContainer = mortar.get_child(0)
	mortar_box.add_child(_make_small("넣고 공이로 빻아\n사발째 그릇에 붓기"))
	_mortar_label = _make_content_label(70)
	mortar_box.add_child(_mortar_label)
	var mortar_clear := _make_button("비우기")
	mortar_clear.pressed.connect(_on_clear_mortar)
	mortar_box.add_child(mortar_clear)
	mortar.set_drag_forwarding(
		func(_pos): return _drag_mortar(mortar),
		func(_pos, data): return _can_drop("mortar", data),
		func(_pos, data): _drop("mortar", data))
	# 작은 화로: 팬에 재료를 올리면 볶아짐. 팬째 그릇에 부음
	var pan := _make_station("작은 화로", Color("#4a3226"))
	pan.size_flags_vertical = SIZE_EXPAND_FILL
	prep.add_child(pan)
	var pan_box: VBoxContainer = pan.get_child(0)
	pan_box.add_child(_make_small("팬에 올려 볶아\n팬째 그릇에 붓기"))
	_pan_label = _make_content_label(70)
	pan_box.add_child(_pan_label)
	_station_locks["pan"] = _make_lock_label()
	pan_box.add_child(_station_locks["pan"])
	var pan_clear := _make_button("비우기")
	pan_clear.pressed.connect(_on_clear_pan)
	pan_box.add_child(pan_clear)
	pan.set_drag_forwarding(
		func(_pos): return _drag_pan(pan),
		func(_pos, data): return _can_drop("pan", data),
		func(_pos, data): _drop("pan", data))

	# 3) 가마솥, 4) 증류기, 5) 우림 단지
	for vessel in VESSELS:
		var info: Dictionary = VESSELS[vessel]
		var station_color: Color = { "cauldron": Color("#40302a"), "still": Color("#2f3a3a"), "jar": Color("#3a3a2a") }[vessel]
		var station := _make_station(info["name"], station_color)
		columns.add_child(station)
		var box: VBoxContainer = station.get_child(0)
		var content := _make_content_label()
		box.add_child(content)
		if vessel == "jar":
			_station_locks["jar"] = _make_lock_label()
			box.add_child(_station_locks["jar"])
		_vessel_labels[vessel] = content
		var status := Label.new()
		status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		status.add_theme_font_size_override("font_size", 16)
		status.add_theme_color_override("font_color", Color("#cfe3c0"))
		box.add_child(status)
		_vessel_status[vessel] = status
		var fire := _make_button(info["fire"])
		fire.pressed.connect(_on_fire.bind(vessel))
		box.add_child(fire)
		_fire_buttons[vessel] = fire
		var clear := _make_button("비우기")
		clear.pressed.connect(_on_clear_vessel.bind(vessel))
		box.add_child(clear)
		station.set_drag_forwarding(
			func(_pos): return null,
			func(_pos, data): return _can_drop(vessel, data),
			func(_pos, data): _drop(vessel, data))

	_message_label = Label.new()
	_message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message_label.add_theme_font_size_override("font_size", 19)
	_message_label.add_theme_color_override("font_color", Color("#f2c46d"))
	root.add_child(_message_label)

	_build_recipe_book()
	hide()


## 새 손님이 올 때마다 한 번 호출. request_hint는 손님이 말한 요구 요약.
func setup(customer_name: String, request_hint: String) -> void:
	_build_shelf()
	_recipe_label.text = _recipe_text()
	_request_label.text = "%s의 부탁: %s" % [customer_name, request_hint]
	_mortar.clear()
	_pan.clear()
	for vessel in _logs:
		_logs[vessel].clear()
	_busy_vessel = ""
	_busy_process = ""
	_recipe_book.hide()
	_say("선반에서 재료를 꺼내 작업대로 끌어다 놓자.")
	_refresh()


## 스승님 안내 한 줄 (빈 문자열이면 숨김)
func set_hint(text: String) -> void:
	_hint_label.text = ("스승님: " + text) if text != "" else ""
	_hint_label.visible = text != ""


## 카운터에서 보여 줄 짧은 공방 상태 (할 일이 없으면 "")
func status_text() -> String:
	if _busy_vessel != "":
		return "공방: %s" % _working_text(_busy_process)
	var any_work := not _mortar.is_empty() or not _pan.is_empty()
	for vessel in _logs:
		any_work = any_work or not _logs[vessel].is_empty()
	return "공방: 작업대에 하던 작업이 있다." if any_work else ""


## 불에 올려 두고 기다리는 중인지
func is_waiting() -> bool:
	return _busy_vessel != ""


## 지금 불에 올린 그릇 id (cauldron / still, 없으면 "")
func busy_vessel() -> String:
	return _busy_vessel


## 기다리던 공정이 끝났다고 알려 주는 지문 (손님과 이야기가 끝날 때 덧붙임)
func waiting_done_line() -> Dictionary:
	var info: Dictionary = GameData.processes.get(_busy_process, {})
	return { "speaker": "", "text": info.get("done", "%s이(가) 끝난 것 같다." % info.get("name", _busy_process)) }


## 손님과 이야기를 나누는 사이 공정이 끝남. 시간이 아니라 대화가 끝나면 완성됩니다.
func finish_waiting() -> void:
	if _busy_vessel == "":
		return
	_logs[_busy_vessel].append(_busy_process)
	_say("%s 다 됐다. 다음 작업을 이어 가자." % GameData.process_name(_busy_process))
	_busy_vessel = ""
	_busy_process = ""
	_refresh()


# ---------- 끌어다 놓기 ----------

func _drag_item(source: Control, text: String, color: Color, data: Dictionary) -> Variant:
	source.set_drag_preview(_make_preview(text, color))
	Sfx.play("ingredient_take")
	return data


func _drag_mortar(source: Control) -> Variant:
	if _mortar.is_empty() or _busy_vessel != "":
		return null
	source.set_drag_preview(_make_preview("막자사발", Color("#8c7a62")))
	return { "kind": "mortar" }


func _drag_pan(source: Control) -> Variant:
	if _pan.is_empty() or _busy_vessel != "":
		return null
	source.set_drag_preview(_make_preview("화로 팬", Color("#a8724a")))
	return { "kind": "pan" }


func _can_drop(target: String, data: Variant) -> bool:
	if typeof(data) != TYPE_DICTIONARY or target == _busy_vessel:
		return false
	if _station_locks.has(target) and not GameData.has_tool(target):
		return false  # 아직 장터에서 안 산 작업대
	var kind: String = data.get("kind", "")
	var id: String = data.get("id", "")
	if target == "mortar":
		if kind == "ingredient":
			return _mortar.size() < MORTAR_MAX
		return kind == "tool" and id == "pestle" and not _mortar.is_empty()
	if target == "pan":
		return kind == "ingredient" and _pan.size() < PAN_MAX
	var done: Array = _logs[target]
	match kind:
		"ingredient":
			return done.size() < VESSEL_MAX
		"mortar":
			return done.size() + _mortar.size() <= VESSEL_MAX
		"pan":
			return done.size() + _pan.size() <= VESSEL_MAX
		"tool":
			match id:
				"spatula", "cloth":
					return target in OPEN_VESSELS and not done.is_empty() and done.size() < VESSEL_MAX
				"basin":
					return not done.is_empty() and done.size() < VESSEL_MAX
				"flask":
					return not done.is_empty()
	return false


func _drop(target: String, data: Dictionary) -> void:
	var kind: String = data.get("kind", "")
	var id: String = data.get("id", "")
	if target == "mortar":
		if kind == "ingredient":
			_mortar.append({ "id": id, "ground": false })
			_say("%s을(를) 막자사발에 넣었다." % GameData.ingredient_name(id))
			_refresh()
			Sfx.play("mortar_add")
			acted.emit("mortar_add", id)
		else:
			for item in _mortar:
				item["ground"] = true
			_say("공이로 곱게 빻았다.")
			_refresh()
			Sfx.play("grind")
			acted.emit("grind", "")
		return
	if target == "pan":
		_pan.append(id)
		_say("%s을(를) 화로 팬에 올려 노릇하게 볶았다." % GameData.ingredient_name(id))
		_refresh()
		Sfx.play("fire")
		acted.emit("roast", id)
		return

	var vessel_name: String = VESSELS[target]["name"]
	match kind:
		"ingredient":
			_logs[target].append("add:" + id)
			_say("%s을(를) %s에 넣었다." % [GameData.ingredient_name(id), vessel_name])
			_refresh()
			Sfx.play("drop_in")
			acted.emit("add", "%s:%s" % [target, id])
			return
		"mortar":
			for item in _mortar:
				_logs[target].append("add:%s%s" % [item["id"], ":ground" if item["ground"] else ""])
			_mortar.clear()
			_say("막자사발의 내용물을 %s에 부었다." % vessel_name)
			_refresh()
			Sfx.play("pour")
			acted.emit("pour", target)
			return
		"pan":
			for item in _pan:
				_logs[target].append("add:%s:roasted" % item)
			_pan.clear()
			_say("팬에서 볶은 것을 %s에 쏟았다." % vessel_name)
			_refresh()
			Sfx.play("pour")
			acted.emit("pour", target)
			return
		"tool":
			match id:
				"spatula":
					_logs[target].append("stir")
					Sfx.play("stir")
					_say("주걱으로 천천히 저었다.")
				"cloth":
					_logs[target].append("filter")
					Sfx.play("filter")
					_say("거름천으로 찌꺼기를 걸러 냈다.")
				"basin":
					_logs[target].append("cool")
					Sfx.play("pour")
					_say("%s을(를) 그릇째 찬물 대야에 담가 식혔다." % vessel_name)
				"flask":
					_bottle(target)
					return
	_refresh()


func _bottle(vessel: String) -> void:
	var potion_id := GameData.brew(vessel, _logs[vessel])
	_logs[vessel].clear()
	_say("%s을(를) 병에 담았다. 카운터로 가져가서 건네 주자." % GameData.potion_name(potion_id))
	_refresh()
	Sfx.play("bottle")
	potion_brewed.emit(potion_id)
	acted.emit("bottle", potion_id)


func _on_back_pressed() -> void:
	back_requested.emit()


func _on_fire(vessel: String) -> void:
	if _busy_vessel != "" or _logs[vessel].is_empty():
		return
	_busy_vessel = vessel
	_busy_process = VESSELS[vessel]["process"]
	_say("%s. 기다리는 동안 카운터에서 손님과 이야기하자." % _working_text(_busy_process))
	_refresh()
	Sfx.play("fire")
	Sfx.play("boil" if vessel == "cauldron" else "distill")
	acted.emit("fire", vessel)


func _on_clear_mortar() -> void:
	_mortar.clear()
	_say("막자사발을 비웠다.")
	_refresh()
	Sfx.play("empty")
	acted.emit("clear", "mortar")


func _on_clear_pan() -> void:
	_pan.clear()
	_say("화로 팬을 비웠다.")
	_refresh()
	Sfx.play("empty")
	acted.emit("clear", "pan")


func _on_clear_vessel(vessel: String) -> void:
	if vessel == _busy_vessel:
		_busy_vessel = ""
		_busy_process = ""
	_logs[vessel].clear()
	_say("%s을(를) 비웠다." % VESSELS[vessel]["name"])
	_refresh()
	Sfx.play("empty")
	acted.emit("clear", vessel)


# ---------- 화면 갱신 ----------

func _refresh() -> void:
	var mortar_lines: PackedStringArray = []
	for item in _mortar:
		var item_name := GameData.ingredient_name(item["id"])
		mortar_lines.append(("빻은 " + item_name) if item["ground"] else item_name)
	_mortar_label.text = "(비어 있음)" if mortar_lines.is_empty() else "\n".join(mortar_lines)
	var pan_lines: PackedStringArray = []
	for id in _pan:
		pan_lines.append("볶은 " + GameData.ingredient_name(id))
	_pan_label.text = "(비어 있음)" if pan_lines.is_empty() else "\n".join(pan_lines)
	for id in _station_locks:
		_station_locks[id].visible = not GameData.has_tool(id)

	for vessel in VESSELS:
		var lines: PackedStringArray = []
		var done: Array = _logs[vessel]
		for i in done.size():
			lines.append("%d. %s" % [i + 1, GameData.action_label(done[i])])
		var label: Label = _vessel_labels[vessel]
		label.text = "(비어 있음)" if lines.is_empty() else "\n".join(lines)
		var status: Label = _vessel_status[vessel]
		status.text = (_working_text(_busy_process) + "...") if vessel == _busy_vessel else ""
		var fire: Button = _fire_buttons[vessel]
		fire.disabled = _busy_vessel != "" or done.is_empty() or (_station_locks.has(vessel) and not GameData.has_tool(vessel))


func _say(text: String) -> void:
	_message_label.text = text


func _working_text(process_id: String) -> String:
	var info: Dictionary = GameData.processes.get(process_id, {})
	return info.get("working", "%s 중" % info.get("name", process_id))


## 선반과 도구 걸이에는 갖고 있는 것만 (장터에서 산 것 + 처음부터 있던 것)
func _build_shelf() -> void:
	for child in _shelf_grid.get_children():
		child.queue_free()
	for child in _tool_grid.get_children():
		child.queue_free()
	for tool_id in TOOLS:
		if GameData.has_tool(tool_id):
			_tool_grid.add_child(_make_item(TOOLS[tool_id], Color("#b9a27c"), { "kind": "tool", "id": tool_id }))
	for id in GameData.ingredients:
		if not GameData.has_ingredient(id):
			continue
		var color := GameData.color_of(GameData.ingredients[id])
		_shelf_grid.add_child(_make_item(GameData.ingredient_name(id), color, { "kind": "ingredient", "id": id }))


# ---------- 레시피 책 ----------

func _build_recipe_book() -> void:
	_recipe_book = PanelContainer.new()
	_recipe_book.set_anchors_preset(PRESET_CENTER)
	_recipe_book.offset_left = -320
	_recipe_book.offset_right = 320
	_recipe_book.offset_top = -270
	_recipe_book.offset_bottom = 270
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#e8d9b5")  # 양피지 느낌 (임시)
	style.border_color = Color("#6b4a2a")
	style.set_border_width_all(4)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(24)
	_recipe_book.add_theme_stylebox_override("panel", style)
	add_child(_recipe_book)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	_recipe_book.add_child(vbox)
	var title := Label.new()
	title.text = "레시피 책"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color("#3a2612"))
	vbox.add_child(title)
	# 레시피가 늘어나면 책 크기를 넘으므로 스크롤 (휠로 넘김)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)
	_recipe_label = Label.new()
	_recipe_label.size_flags_horizontal = SIZE_EXPAND_FILL
	_recipe_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_recipe_label.add_theme_font_size_override("font_size", 18)
	_recipe_label.add_theme_color_override("font_color", Color("#3a2612"))
	scroll.add_child(_recipe_label)
	var close_button := _make_button("덮기")
	close_button.size_flags_horizontal = SIZE_SHRINK_CENTER
	close_button.pressed.connect(_close_recipe_book)
	vbox.add_child(close_button)
	_recipe_book.hide()


func _recipe_text() -> String:
	var blocks: PackedStringArray = []
	for recipe in GameData.recipes:
		if not GameData.known_recipes.has(recipe.get("result", "")):
			continue  # 아직 스승님께 배우지 않은 레시피
		var steps: PackedStringArray = []
		for action in recipe.get("steps", []):
			steps.append(GameData.action_label(action))
		var vessel_info: Dictionary = VESSELS.get(recipe.get("vessel", ""), {})
		var block := "[%s]  %s에서\n  %s" % [GameData.potion_name(recipe.get("result", "")), vessel_info.get("name", ""), " → ".join(steps)]
		var missing := _missing_for(recipe)
		if not missing.is_empty():
			block += "\n  (장터에서 사야 함: %s)" % ", ".join(missing)
		blocks.append(block)
	if blocks.is_empty():
		return "(아직 적힌 레시피가 없다)"
	var text := "\n\n".join(blocks) + "\n\n'빻은' 재료는 막자사발에서 공이로 빻아서 부을 것." \
		+ "\n'볶은' 재료는 작은 화로 팬에 올려 볶아서 부을 것. '식히기'는 그릇째 찬물 대야에."
	# 스승님께 배운 마무리 (다 된 약에 한 단계 더)
	for mod_id in GameData.modifiers:
		if GameData.knows_modifier(mod_id):
			var mod: Dictionary = GameData.modifiers[mod_id]
			text += "\n\n[마무리: %s 물약]  다 된 약에 한 번 더: %s → 병에 담기\n  %s" % [
				mod.get("name", mod_id), GameData.action_label(mod.get("step", "")), mod.get("note", "")]
	return text


## 이 레시피에 필요한데 아직 없는 재료·도구 이름
func _missing_for(recipe: Dictionary) -> PackedStringArray:
	var missing: PackedStringArray = []
	if recipe.get("vessel", "") == "jar" and not GameData.has_tool("jar"):
		missing.append("우림 단지")
	for action in recipe.get("steps", []):
		var parts: PackedStringArray = str(action).split(":")
		if parts[0] == "add" and parts.size() > 1 and not GameData.has_ingredient(parts[1]):
			missing.append(GameData.ingredient_name(parts[1]))
		elif parts[0] == "stir" and not GameData.has_tool("spatula"):
			missing.append(TOOLS["spatula"])
		elif parts[0] == "filter" and not GameData.has_tool("cloth"):
			missing.append(TOOLS["cloth"])
		elif parts[0] == "cool" and not GameData.has_tool("basin"):
			missing.append(TOOLS["basin"])
		if parts.size() > 2 and parts[2] == "roasted" and not GameData.has_tool("pan") and not missing.has("작은 화로"):
			missing.append("작은 화로")
	return missing


func _toggle_recipe_book() -> void:
	_recipe_book.visible = not _recipe_book.visible
	move_child(_recipe_book, -1)  # 항상 맨 앞에 보이게
	if _recipe_book.visible:
		Sfx.play("book_open")
		acted.emit("book", "")
	else:
		Sfx.play("book_close")


func _close_recipe_book() -> void:
	_recipe_book.hide()
	Sfx.play("book_close")


# ---------- 모양 만들기 (임시 그래픽) ----------

func _make_station(title: String, color: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	panel.mouse_filter = MOUSE_FILTER_STOP  # 끌어다 놓기를 받으려면 필요
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color("#6b4a2a")
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var header := Label.new()
	header.text = title
	header.add_theme_font_size_override("font_size", 22)
	header.add_theme_color_override("font_color", Color("#d9b77e"))
	box.add_child(header)
	return panel


## 끌어서 옮길 수 있는 물건 (재료 병, 도구)
func _make_item(text: String, color: Color, data: Dictionary) -> PanelContainer:
	var item := PanelContainer.new()
	item.custom_minimum_size = Vector2(96, 38)
	item.mouse_filter = MOUSE_FILTER_STOP
	item.mouse_default_cursor_shape = CURSOR_DRAG
	var style := StyleBoxFlat.new()
	style.bg_color = color.darkened(0.35)
	style.border_color = color
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(6)
	item.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 15)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.add_child(label)
	item.set_drag_forwarding(
		func(_pos): return _drag_item(item, text, color, data),
		func(_pos, _data): return false,
		func(_pos, _data): pass)
	return item


func _make_preview(text: String, color: Color) -> Control:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", color.lightened(0.4))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	return label


func _make_content_label(min_height := 150) -> Label:
	var label := Label.new()
	label.custom_minimum_size = Vector2(0, min_height)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 16)
	return label


func _make_lock_label() -> Label:
	var label := Label.new()
	label.text = "(아직 없다. 광장 장터 철물점에서 살 수 있다)"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(1, 0.8, 0.6, 0.8))
	return label


func _make_small(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	return label


func _make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(110, 40)
	button.add_theme_font_size_override("font_size", 17)
	return button
