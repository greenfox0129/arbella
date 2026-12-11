class_name AlchemyScreen
extends Control
## 연금공방 작업대. 그림으로 된 작업대에서 물건을 손으로 집어 옮기며 만듭니다.
##
##   마우스를 누르면 집고, 누른 채로 옮기고, 떼면 내려놓음.
##   선반의 재료 → 막자사발 / 화로 팬 / 가마솥 / 증류기 / 우림 단지에 놓으면 넣음
##   공이를 든 채 막자사발 안에서 원을 그리면 빻아짐 (GRIND_TURNS 바퀴)
##   주걱을 든 채 가마솥·우림 단지 안에서 원을 그리면 저어짐 (STIR_TURNS 바퀴)
##   화로 팬을 든 채 화로 위에서 좌우로 흔들면 볶아짐 (SHAKES 번 방향 바꾸기)
##   막자사발·팬을 그릇 위로 옮겨 놓으면 부음, 양동이에 놓으면 비움
##   거름천·찬물 대야·빈 병을 그릇에 놓으면 거르기·식히기·병에 담기
##   그릇(가마솥·증류기·우림 단지)을 양동이로 옮기면 비움
##   솥 밑 장작 / 증류기 버너 / 단지 뚜껑을 누르면 불에 올림 → 카운터에서 손님과 이야기하고 오면 끝나 있음
##     (main.gd가 대화가 끝날 때 finish_waiting()을 부름)
##   선반과 도구 걸이에는 갖고 있는 것만 나옴 (일부 재료와 도구는 광장 장터에서 삼)
##
## 그릇마다 한 일을 순서대로 기록하고, 병에 담을 때 GameData.brew()로 레시피와 맞춰 봅니다.
## 레시피는 레시피 책을 눌러 펼쳐야 보이고, 밤에 스승님께 배운 것만 적혀 있습니다.
## 그림은 asset/workshop/ 의 SVG. 같은 이름의 파일로 바꾸면 그대로 바뀝니다.

signal potion_brewed(potion_id: String)  ## 병에 담았을 때 (손에 든 물약이 바뀜)
signal back_requested                    ## [카운터로] 버튼을 눌렀을 때
## 작업대에서 한 일 (스승님의 첫날 검사가 다음 안내를 고르는 데 씀)
##   book / mortar_add(재료id) / grind / roast(재료id) / pour(그릇id) / add(그릇id:재료id)
##   stir(그릇id) / fire(그릇id) / bottle(물약id) / clear(그릇id)
signal acted(kind: String, detail: String)

const ART := "res://asset/workshop/"
const WALL_ART := "res://asset/backgrounds/workshop_wall.png"  # NAI 벽 그림 (없으면 bench_bg 그대로)
const WALL_TINT := Color(0.72, 0.68, 0.64)  # 벽을 조금 어둡게 해서 도구·재료가 잘 보이게
## NAI로 그린 물건 그림 (같은 이름 PNG가 있으면 SVG 대신 씀, 없으면 예전 SVG)
const NAI_ART := "res://asset/workshop/nai/"
const NAI_TOOLS := ["mortar", "pestle", "spatula", "cloth", "flask", "book", "bucket", "basin", "brazier", "pan"]
## 비율을 지키며 자리 안에 맞출 때 아래쪽에 붙이는 것 (작업대 위에 놓인 것)
const SIT_ON_BENCH := ["mortar", "bucket", "basin", "brazier"]
const MORTAR_MAX := 3
const PAN_MAX := 3
const VESSEL_MAX := 8
const GRIND_TURNS := 3.0
const STIR_TURNS := 2.0
const SHAKES := 6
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

# ---- 놓인 자리 (1280×720 기준) ----
const SHELF_TOPS := [200, 345]   # 선반 널 윗면
const SHELF_X := 34
const SLOT_W := 78
const SLOTS_PER_ROW := 10
const PLACES := {
	"mortar": Rect2(50, 470, 170, 116),
	"brazier": Rect2(236, 490, 180, 110),
	"pan": Rect2(261, 480, 200, 56),
	"cauldron": Rect2(455, 380, 250, 200),
	"still": Rect2(735, 300, 230, 300),
	"jar": Rect2(990, 450, 140, 150),
	"basin": Rect2(1110, 560, 160, 70),
	"book": Rect2(40, 600, 140, 92),
	"bucket": Rect2(250, 606, 120, 120),
	"pestle": Rect2(880, 112, 44, 160),
	"spatula": Rect2(960, 112, 44, 160),
	"cloth": Rect2(1040, 120, 100, 76),
	"flask": Rect2(1170, 110, 60, 96),
}
const LID_ON := Rect2(1005, 444, 110, 46)
const LID_OFF := Rect2(1140, 480, 110, 46)
const HEARTH := Rect2(515, 630, 130, 70)    # 솥 밑 장작 (누르면 불)
const BURNER := Rect2(745, 548, 176, 72)    # 증류기 버너 그림 자리 (누르면 불)
## 장터에서 사야 놓이는 것 (작업대 id → 도구 id)
const BOUGHT := { "brazier": "pan", "pan": "pan", "jar": "jar", "basin": "basin", "spatula": "spatula", "cloth": "cloth" }
const LOCK_TEXT := "(%s 자리. 광장 장터 철물점에서 살 수 있다)"

const INK := Color("#3b2a20")
const NOTE_BG := Color("#efe2c0")
const LIGHT := Color("#f2c46d")

var _mortar: Array = []      # 막자사발 안: [{ id, turns }]  turns >= GRIND_TURNS면 다 빻아짐
var _pan: Array = []         # 화로 팬 위: [{ id, roast }]  roast >= 1이면 다 볶아짐
var _logs := { "cauldron": [], "still": [], "jar": [] }    # 그릇별로 한 일 (GameData의 작업 표기법)
var _busy_vessel := ""       # 불에 올려 둔 그릇 (없으면 "")
var _busy_process := ""      # boil / distill / steep

var _held := {}              # 손에 든 것: { kind: ingredient/tool/mortar/pan/vessel, id }
var _mouse := Vector2.ZERO
var _last_angle := 0.0       # 원 그리기: 지난번 마우스 각도
var _has_angle := false
var _stir_turns := 0.0       # 이번에 든 주걱으로 저은 바퀴
var _stirred := false        # 이번에 든 주걱으로 이미 한 번 저었는지
var _stir_angle := 0.0       # 솥 속 소용돌이 그림용
var _grind_sound_at := 0.0
var _shake_dir := 0
var _shake_from := 0.0
var _time := 0.0

var _tex := {}               # 그림 이름 → Texture2D
var _fit := {}               # NAI 그림 이름 → true (비율을 지켜 자리 안에 맞춰 그림)
var _font: Font
var _request_label: Label
var _hint_panel: PanelContainer
var _hint_label: Label
var _message_label: Label
var _recipe_book: PanelContainer
var _recipe_label: Label


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP

	_request_label = Label.new()
	_request_label.position = Vector2(22, 60)  # 위 들보에는 메뉴·기록 버튼이 있어서 그 아래로
	# 부탁이 길면 잘리지 않고 두 줄로 (오른쪽 도구 걸이 앞까지만)
	_request_label.custom_minimum_size = Vector2(820, 0)
	_request_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_request_label.add_theme_font_size_override("font_size", 19)
	_request_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_request_label.add_theme_constant_override("outline_size", 5)
	_request_label.add_theme_color_override("font_color", LIGHT)
	_request_label.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_request_label)

	var back_button := _make_button("카운터로 →")
	back_button.position = Vector2(1130, 8)
	back_button.pressed.connect(_on_back_pressed)
	add_child(back_button)

	_hint_panel = _make_note_panel(Color(0.1, 0.075, 0.06, 0.88), LIGHT)
	_hint_panel.position = Vector2(20, 90)
	add_child(_hint_panel)
	_hint_label = Label.new()
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_label.custom_minimum_size = Vector2(776, 0)
	_hint_label.add_theme_font_size_override("font_size", 18)
	_hint_label.add_theme_color_override("font_color", Color("#e8d9b5"))
	_hint_label.mouse_filter = MOUSE_FILTER_IGNORE
	_hint_panel.add_child(_hint_label)
	_hint_panel.hide()

	var message_panel := _make_note_panel(Color(0.1, 0.075, 0.06, 0.82), Color("#8a6a3a"))
	message_panel.position = Vector2(390, 662)
	message_panel.custom_minimum_size = Vector2(880, 46)
	message_panel.size = Vector2(880, 46)
	add_child(message_panel)
	_message_label = Label.new()
	_message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.add_theme_font_size_override("font_size", 19)
	_message_label.add_theme_color_override("font_color", LIGHT)
	_message_label.mouse_filter = MOUSE_FILTER_IGNORE
	message_panel.add_child(_message_label)

	_build_recipe_book()
	hide()


func _ready() -> void:
	_font = get_theme_default_font()
	for file in ["bench_bg", "bench_fg", "mortar", "pestle", "cauldron", "still", "jar", "jar_lid", "brazier", "pan",
			"spatula", "cloth", "flask", "flask_liquid", "burner", "basin", "book", "bucket", "fire", "crushed", "powder"]:
		_tex[file] = load(ART + file + ".svg")
	if ResourceLoader.exists(WALL_ART):
		_tex["wall"] = load(WALL_ART)
	for id in GameData.ingredients:
		var path: String = ART + "ing_" + id + ".svg"
		if ResourceLoader.exists(path):
			_tex["ing_" + id] = load(path)
	var nai_names: Array = NAI_TOOLS.duplicate()
	for id in GameData.ingredients:
		nai_names.append("ing_" + id)
	for tex_name in nai_names:
		var png: String = NAI_ART + tex_name + ".png"
		if ResourceLoader.exists(png):
			_tex[tex_name] = load(png)
			_fit[tex_name] = true


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	queue_redraw()  # 불꽃·김·소용돌이


## 새 손님이 올 때마다 한 번 호출. request_hint는 손님이 말한 요구 요약.
func setup(customer_name: String, request_hint: String) -> void:
	_recipe_label.text = _recipe_text()
	_request_label.text = ("%s의 부탁: %s" % [customer_name, request_hint]) if customer_name != "" else ""
	_place_hint_panel.call_deferred()
	_mortar.clear()
	_pan.clear()
	for vessel in _logs:
		_logs[vessel].clear()
	_busy_vessel = ""
	_busy_process = ""
	_held = {}
	_recipe_book.hide()
	_say("")
	queue_redraw()


## 스승님 안내 한 줄 (빈 문자열이면 숨김)
func set_hint(text: String) -> void:
	_hint_label.text = ("스승님: " + text) if text != "" else ""
	_hint_panel.visible = text != ""
	_hint_panel.reset_size.call_deferred()  # 글 길이에 맞게 다시 줄임
	_place_hint_panel.call_deferred()


## 스승님 안내는 부탁 글 바로 아래에 (부탁이 두 줄이면 그만큼 내려감)
func _place_hint_panel() -> void:
	_request_label.reset_size()
	var bottom := _request_label.position.y + (_request_label.size.y if _request_label.text != "" else 0.0)
	_hint_panel.position.y = maxf(90.0, bottom + 4.0)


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


## 지금 불에 올린 그릇 id (cauldron / still / jar, 없으면 "")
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
	_say("%s 다 됐다." % GameData.process_name(_busy_process))
	_busy_vessel = ""
	_busy_process = ""
	queue_redraw()


# ---------- 손으로 집고 놓기 ----------

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var prev := _mouse
		_mouse = event.position
		if not _held.is_empty():
			_held_moved(prev)
		_update_cursor()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_mouse = event.position
		if event.pressed:
			_press()
		elif not _held.is_empty():
			_release()
		accept_event()


func _press() -> void:
	if _recipe_book.visible:
		return
	# 누르기만 하는 것: 책, 장작, 버너, 뚜껑
	if PLACES["book"].has_point(_mouse):
		_toggle_recipe_book()
		return
	if HEARTH.has_point(_mouse):
		_on_fire("cauldron")
		return
	if BURNER.has_point(_mouse):
		_on_fire("still")
		return
	if _owns("jar") and _lid_rect().has_point(_mouse) and _busy_vessel != "jar":
		_on_fire("jar")
		return
	var spot := _spot_at(_mouse)
	if spot.is_empty():
		return
	match spot["kind"]:
		"ingredient", "tool":
			_hold(spot)
			Sfx.play("ingredient_take")
		"mortar":
			if not _mortar.is_empty():
				_hold(spot)
		"pan":
			if not _pan.is_empty() and _busy_vessel == "":
				_hold(spot)
		"vessel":
			if not _logs[spot["id"]].is_empty() or spot["id"] == _busy_vessel:
				_hold(spot)


func _hold(spot: Dictionary) -> void:
	_held = spot
	_has_angle = false
	_stir_turns = 0.0
	_stirred = false
	_shake_dir = 0
	_shake_from = _mouse.x
	queue_redraw()


## 든 채로 움직일 때: 빻기 / 젓기 / 흔들기
func _held_moved(prev: Vector2) -> void:
	var kind: String = _held.get("kind", "")
	var id: String = _held.get("id", "")
	if kind == "tool" and id == "pestle":
		var turns := _circle_turns(_bowl_center("mortar"), 70.0)
		if turns > 0.0 and not _mortar.is_empty():
			_grind(turns)
	elif kind == "tool" and id == "spatula":
		var vessel := ""
		for v in OPEN_VESSELS:
			if _owns(v) and v != _busy_vessel and not _logs[v].is_empty():
				if _bowl_center(v).distance_to(_mouse) < (95.0 if v == "cauldron" else 55.0):
					vessel = v
		if vessel == "":
			_has_angle = false
			return
		var turns := _circle_turns(_bowl_center(vessel), 110.0)
		if turns <= 0.0 or _stirred:
			return
		_stir_turns += turns
		_stir_angle += turns * TAU
		if fmod(_stir_turns, 0.5) < turns:
			Sfx.play("stir")
		if _stir_turns >= STIR_TURNS and _logs[vessel].size() < VESSEL_MAX:
			_stirred = true
			_logs[vessel].append("stir")
			_say("%s을(를) 주걱으로 천천히 저었다." % VESSELS[vessel]["name"])
			acted.emit("stir", vessel)
	elif kind == "pan":
		if not PLACES["brazier"].grow(40).has_point(_mouse):
			_shake_dir = 0
			return
		var dx := _mouse.x - prev.x
		if dx == 0.0:
			return
		var dir := 1 if dx > 0.0 else -1
		if _shake_dir == 0:
			_shake_dir = dir
			_shake_from = prev.x
		elif dir != _shake_dir:
			if absf(prev.x - _shake_from) >= 25.0:
				_shake()
			_shake_dir = dir
			_shake_from = prev.x


## 중심 둘레로 원을 그린 만큼 (바퀴 수). 중심에서 너무 가깝거나 멀면 0.
func _circle_turns(center: Vector2, radius: float) -> float:
	var offset := _mouse - center
	if offset.length() < 8.0 or offset.length() > radius:
		_has_angle = false
		return 0.0
	var angle := offset.angle()
	if not _has_angle:
		_has_angle = true
		_last_angle = angle
		return 0.0
	var step := absf(wrapf(angle - _last_angle, -PI, PI))
	_last_angle = angle
	return step / TAU


func _grind(turns: float) -> void:
	var was_done := _mortar_ground()
	for item in _mortar:
		item["turns"] = minf(float(item["turns"]) + turns, GRIND_TURNS)
	_grind_sound_at += turns
	if _grind_sound_at >= 0.5:
		_grind_sound_at = 0.0
		Sfx.play("grind")
	if not was_done and _mortar_ground():
		_say("곱게 빻았다.")
		acted.emit("grind", "")


func _shake() -> void:
	var done_before := _pan_roasted()
	for item in _pan:
		item["roast"] = minf(float(item["roast"]) + 1.0 / SHAKES, 1.0)
	Sfx.play("fire")
	if not done_before and _pan_roasted():
		_say("노릇하게 볶았다.")
		for item in _pan:
			acted.emit("roast", item["id"])


func _release() -> void:
	var held: Dictionary = _held
	_held = {}
	var kind: String = held.get("kind", "")
	var id: String = held.get("id", "")
	var target := _target_at(_mouse)
	if kind == "tool" and id == "pestle":
		if PLACES["mortar"].has_point(_mouse) and not _mortar.is_empty() and not _mortar_ground():
			_say("공이를 사발 안에서 빙빙 돌려 빻자. 아직 덜 빻였다.")
		queue_redraw()
		return
	if kind == "tool" and id == "spatula":
		if target in OPEN_VESSELS and not _stirred:
			_say("주걱을 든 채 %s 안을 크게 빙빙 저어야 한다." % VESSELS[target]["name"])
		queue_redraw()
		return
	if target == "bucket":
		_empty_into_bucket(kind, id)
	elif target != "" and _can_drop(target, held):
		_drop(target, held)
	queue_redraw()


func _empty_into_bucket(kind: String, id: String) -> void:
	match kind:
		"mortar":
			_mortar.clear()
			_say("막자사발을 비웠다.")
			acted.emit("clear", "mortar")
		"pan":
			_pan.clear()
			_say("화로 팬을 비웠다.")
			acted.emit("clear", "pan")
		"vessel":
			if id == _busy_vessel:
				_busy_vessel = ""
				_busy_process = ""
			_logs[id].clear()
			_say("%s을(를) 비웠다." % VESSELS[id]["name"])
			acted.emit("clear", id)
		_:
			return
	Sfx.play("empty")


func _can_drop(target: String, data: Dictionary) -> bool:
	if target == _busy_vessel:
		return false
	var kind: String = data.get("kind", "")
	var id: String = data.get("id", "")
	if target == "mortar":
		return kind == "ingredient" and _mortar.size() < MORTAR_MAX
	if target == "pan":
		return kind == "ingredient" and _pan.size() < PAN_MAX
	if not _logs.has(target):
		return false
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
				"cloth":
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
		_mortar.append({ "id": id, "turns": 0.0 })
		_say("%s을(를) 막자사발에 넣었다." % GameData.ingredient_name(id))
		Sfx.play("mortar_add")
		acted.emit("mortar_add", id)
		return
	if target == "pan":
		_pan.append({ "id": id, "roast": 0.0 })
		_say("%s을(를) 화로 팬에 올렸다." % GameData.ingredient_name(id))
		Sfx.play("drop_in")
		return

	var vessel_name: String = VESSELS[target]["name"]
	match kind:
		"ingredient":
			_logs[target].append("add:" + id)
			_say("%s을(를) %s에 넣었다." % [GameData.ingredient_name(id), vessel_name])
			Sfx.play("drop_in")
			acted.emit("add", "%s:%s" % [target, id])
		"mortar":
			for item in _mortar:
				var ground := float(item["turns"]) >= GRIND_TURNS
				_logs[target].append("add:%s%s" % [item["id"], ":ground" if ground else ""])
			_mortar.clear()
			_say("막자사발의 내용물을 %s에 부었다." % vessel_name)
			Sfx.play("pour")
			acted.emit("pour", target)
		"pan":
			for item in _pan:
				var roasted := float(item["roast"]) >= 1.0
				_logs[target].append("add:%s%s" % [item["id"], ":roasted" if roasted else ""])
			_pan.clear()
			_say("팬에 있던 것을 %s에 쏟았다." % vessel_name)
			Sfx.play("pour")
			acted.emit("pour", target)
		"tool":
			match id:
				"cloth":
					_logs[target].append("filter")
					Sfx.play("filter")
					_say("거름천으로 찌꺼기를 걸러 냈다.")
					acted.emit("filter", target)
				"basin":
					_logs[target].append("cool")
					Sfx.play("pour")
					_say("%s을(를) 그릇째 찬물 대야에 담가 식혔다." % vessel_name)
				"flask":
					_bottle(target)


func _bottle(vessel: String) -> void:
	var potion_id := GameData.brew(vessel, _logs[vessel])
	_logs[vessel].clear()
	_say("%s을(를) 병에 담았다." % GameData.potion_name(potion_id))
	Sfx.play("bottle")
	potion_brewed.emit(potion_id)
	acted.emit("bottle", potion_id)


func _on_back_pressed() -> void:
	_held = {}
	back_requested.emit()


func _on_fire(vessel: String) -> void:
	if not _owns(vessel):
		return
	if _busy_vessel != "":
		_say("아직 %s." % _working_text(_busy_process))
		return
	if _logs[vessel].is_empty():
		_say("%s이(가) 비어 있다." % VESSELS[vessel]["name"])
		return
	_busy_vessel = vessel
	_busy_process = VESSELS[vessel]["process"]
	_say("%s." % _working_text(_busy_process))
	if vessel != "jar":
		Sfx.play("fire")
	Sfx.play({ "cauldron": "boil", "still": "distill", "jar": "drop_in" }[vessel])
	acted.emit("fire", vessel)
	queue_redraw()


# ---------- 어디를 가리키는지 ----------

func _owns(place: String) -> bool:
	return not BOUGHT.has(place) or GameData.has_tool(BOUGHT[place])


## 누를 수 있는 물건: { kind, id }
func _spot_at(pos: Vector2) -> Dictionary:
	for tool_id in ["pestle", "spatula", "cloth", "flask"]:
		if _owns(tool_id) and GameData.has_tool(tool_id) and PLACES[tool_id].has_point(pos):
			return { "kind": "tool", "id": tool_id }
	if _owns("basin") and PLACES["basin"].has_point(pos):
		return { "kind": "tool", "id": "basin" }
	var shelf := _shelf_items()
	for i in shelf.size():
		if _slot_rect(i).has_point(pos):
			return { "kind": "ingredient", "id": shelf[i] }
	if _owns("pan") and PLACES["pan"].has_point(pos):
		return { "kind": "pan", "id": "pan" }
	if PLACES["mortar"].has_point(pos):
		return { "kind": "mortar", "id": "mortar" }
	for vessel in VESSELS:
		if _owns(vessel) and _vessel_hit(vessel).has_point(pos):
			return { "kind": "vessel", "id": vessel }
	return {}


## 내려놓을 곳 id (mortar / pan / 그릇 / bucket, 없으면 "")
func _target_at(pos: Vector2) -> String:
	if PLACES["bucket"].grow(10).has_point(pos):
		return "bucket"
	if PLACES["mortar"].grow(10).has_point(pos):
		return "mortar"
	if _owns("pan") and PLACES["pan"].merge(PLACES["brazier"]).has_point(pos):
		return "pan"
	for vessel in VESSELS:
		if _owns(vessel) and _vessel_hit(vessel).grow(10).has_point(pos):
			return vessel
	return ""


## 그릇을 집거나 그릇에 놓는 자리. 증류기는 아래 버너 자리를 빼서 버너와 겹치지 않게.
func _vessel_hit(vessel: String) -> Rect2:
	var r: Rect2 = PLACES[vessel]
	if vessel == "still":
		r.size.y = BURNER.position.y - r.position.y
	return r


func _bowl_center(place: String) -> Vector2:
	var r: Rect2 = PLACES[place]
	match place:
		"mortar": return r.position + Vector2(85, 36)
		"cauldron": return r.position + Vector2(125, 52)
		"jar": return r.position + Vector2(70, 31)
		"still": return r.position + Vector2(86, 190)
	return r.get_center()


func _lid_rect() -> Rect2:
	return LID_ON if _busy_vessel == "jar" else LID_OFF


func _shelf_items() -> Array:
	var list := []
	for id in GameData.ingredients:
		if GameData.has_ingredient(id):
			list.append(id)
	return list


func _slot_rect(i: int) -> Rect2:
	var row := i / SLOTS_PER_ROW
	var col := i % SLOTS_PER_ROW
	var top: int = SHELF_TOPS[mini(row, SHELF_TOPS.size() - 1)]
	return Rect2(SHELF_X + col * SLOT_W, top - 66, 64, 66)


func _mortar_ground() -> bool:
	if _mortar.is_empty():
		return false
	for item in _mortar:
		if float(item["turns"]) < GRIND_TURNS:
			return false
	return true


func _pan_roasted() -> bool:
	if _pan.is_empty():
		return false
	for item in _pan:
		if float(item["roast"]) < 1.0:
			return false
	return true


func _update_cursor() -> void:
	var shape := CURSOR_ARROW
	if not _held.is_empty():
		shape = CURSOR_DRAG
	elif not _spot_at(_mouse).is_empty() or PLACES["book"].has_point(_mouse) or HEARTH.has_point(_mouse) \
			or BURNER.has_point(_mouse) or (_owns("jar") and _lid_rect().has_point(_mouse)):
		shape = CURSOR_POINTING_HAND
	mouse_default_cursor_shape = shape


## 마우스를 올렸을 때 보이는 이름
func _hover_text() -> String:
	if not _held.is_empty():
		return ""
	if PLACES["book"].has_point(_mouse):
		return "레시피 책"
	if HEARTH.has_point(_mouse):
		return "솥 밑 장작: 불 지피기"
	if BURNER.has_point(_mouse):
		return "증류기 버너: 버너 켜기"
	if _owns("jar") and _lid_rect().has_point(_mouse) and _busy_vessel != "jar":
		return "단지 뚜껑: 뚜껑 덮고 우려내기"
	if PLACES["bucket"].has_point(_mouse):
		return "버림 양동이 (그릇째 옮겨 와서 비우기)"
	var spot := _spot_at(_mouse)
	match spot.get("kind", ""):
		"ingredient": return GameData.ingredient_name(spot["id"])
		"tool": return TOOLS[spot["id"]]
		"pan": return "작은 화로"
		"mortar": return "막자사발"
		"vessel": return VESSELS[spot["id"]]["name"]
	for place in ["brazier", "jar", "basin", "spatula", "cloth"]:
		if not _owns(place) and PLACES[place].has_point(_mouse):
			var place_name: String = { "brazier": "작은 화로", "jar": "우림 단지", "basin": "찬물 대야",
				"spatula": "주걱", "cloth": "거름천" }[place]
			return LOCK_TEXT % place_name
	if PLACES["mortar"].has_point(_mouse):
		return "막자사발"
	return ""


# ---------- 그리기 ----------

func _draw() -> void:
	if _tex.has("wall"):
		_draw_tex("wall", Rect2(0, 0, 1280, 720), WALL_TINT)
		_draw_tex("bench_fg", Rect2(0, 0, 1280, 720))
	else:
		_draw_tex("bench_bg", Rect2(0, 0, 1280, 720))
	_draw_shelf()
	_draw_rack()
	_draw_mortar()
	_draw_brazier()
	_draw_cauldron()
	_draw_still()
	_draw_jar()
	if _owns("basin") and _held.get("id", "") != "basin":
		_draw_tex("basin", PLACES["basin"])
	_draw_tex("book", PLACES["book"])
	_draw_tex("bucket", PLACES["bucket"])
	_draw_target_glow()
	_draw_held()
	_draw_hover()


func _draw_tex(tex_name: String, rect: Rect2, tint := Color.WHITE) -> void:
	var tex: Texture2D = _tex.get(tex_name)
	if tex and _fit.has(tex_name):
		# NAI 그림은 비율이 달라서 자리(rect) 안에 비율을 지켜 맞춤. 클릭 판정은 rect 그대로
		var s := minf(rect.size.x / tex.get_width(), rect.size.y / tex.get_height())
		var size := Vector2(tex.get_width(), tex.get_height()) * s
		var pos := rect.position + (rect.size - size) / 2.0
		if tex_name in SIT_ON_BENCH:
			pos.y = rect.end.y - size.y
		draw_texture_rect(tex, Rect2(pos, size), false, tint)
	elif tex:
		draw_texture_rect(tex, rect, false, tint)
	else:
		draw_rect(rect, tint * Color(0.6, 0.5, 0.4), true)  # 그림이 없으면 네모


func _draw_label(text: String, pos: Vector2, size_px: int, color: Color, align := HORIZONTAL_ALIGNMENT_CENTER, width := -1.0) -> void:
	draw_string_outline(_font, pos, text, align, width, size_px, 4, Color(0, 0, 0, 0.75))
	draw_string(_font, pos, text, align, width, size_px, color)


func _ingredient_color(id: String) -> Color:
	return GameData.color_of(GameData.ingredients.get(id, {}))


func _draw_shelf() -> void:
	var shelf := _shelf_items()
	for i in shelf.size():
		var id: String = shelf[i]
		var slot := _slot_rect(i)
		var tint := Color(1, 1, 1, 0.35) if _held.get("id", "") == id else Color.WHITE
		_draw_tex("ing_" + id, Rect2(slot.position, Vector2(64, 64)), tint)
		var label := GameData.ingredient_name(id)
		var w := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		_draw_label(label, Vector2(slot.get_center().x - w / 2.0, slot.end.y + 32), 12, Color("#efe2c0"), HORIZONTAL_ALIGNMENT_LEFT)


func _draw_rack() -> void:
	for tool_id in ["pestle", "spatula", "cloth", "flask"]:
		if not _owns(tool_id) or not GameData.has_tool(tool_id):
			continue
		var held_here: bool = _held.get("id", "") == tool_id and tool_id != "flask"
		if not held_here:
			_draw_tex(tool_id, PLACES[tool_id])


func _draw_mortar() -> void:
	var r: Rect2 = PLACES["mortar"]
	var held: bool = _held.get("kind", "") == "mortar"
	var tint := Color(1, 1, 1, 0.35) if held else Color.WHITE
	_draw_tex("mortar", r, tint)
	if not held:
		_draw_mortar_items(r.position + Vector2(85, 30), 1.0)


func _draw_mortar_items(center: Vector2, scale_by: float) -> void:
	var n := _mortar.size()
	for i in n:
		var item: Dictionary = _mortar[i]
		var x := (i - (n - 1) / 2.0) * 34.0 * scale_by
		var pos := center + Vector2(x, 0)
		var t := float(item["turns"])
		var color := _ingredient_color(item["id"])
		if t >= GRIND_TURNS:
			_draw_tex("powder", Rect2(pos - Vector2(26, 14) * scale_by, Vector2(52, 32) * scale_by), color)
		elif t >= 1.0:
			_draw_tex("crushed", Rect2(pos - Vector2(26, 16) * scale_by, Vector2(52, 32) * scale_by), color)
		else:
			_draw_tex("ing_" + item["id"], Rect2(pos - Vector2(22, 30) * scale_by, Vector2(44, 44) * scale_by))


func _draw_brazier() -> void:
	if not _owns("brazier"):
		var r: Rect2 = PLACES["brazier"]
		draw_rect(Rect2(r.position + Vector2(10, 40), Vector2(160, 60)), Color(0, 0, 0, 0.12), true)
		return
	_draw_tex("brazier", PLACES["brazier"])
	if _held.get("kind", "") != "pan":
		_draw_tex("pan", PLACES["pan"])
		_draw_pan_items(PLACES["pan"].position + Vector2(65, 14), 1.0)


func _draw_pan_items(center: Vector2, scale_by: float) -> void:
	var n := _pan.size()
	for i in n:
		var item: Dictionary = _pan[i]
		var x := (i - (n - 1) / 2.0) * 32.0 * scale_by
		var roast := float(item["roast"])
		var tint := Color.WHITE.lerp(Color(0.75, 0.5, 0.3), roast)
		_draw_tex("ing_" + item["id"], Rect2(center + Vector2(x - 18, -30) * scale_by, Vector2(36, 36) * scale_by), tint)


## 그릇 속 액체 색: 넣은 재료 색을 섞은 것 (볶은 건 어둡게)
func _liquid_color(vessel: String) -> Color:
	var total := Vector3.ZERO
	var count := 0
	for action in _logs[vessel]:
		var parts: PackedStringArray = str(action).split(":")
		if parts[0] != "add" or parts.size() < 2:
			continue
		var c := _ingredient_color(parts[1])
		if parts.size() > 2 and parts[2] == "roasted":
			c = c.darkened(0.35)
		total += Vector3(c.r, c.g, c.b)
		count += 1
	if count == 0:
		return Color(0, 0, 0, 0)
	total /= count
	return Color(total.x, total.y, total.z).darkened(0.1)


func _draw_liquid(center: Vector2, radius: Vector2, color: Color, swirl: bool) -> void:
	if color.a <= 0.0:
		return
	draw_set_transform(center, 0.0, Vector2(1.0, radius.y / radius.x))
	draw_circle(Vector2.ZERO, radius.x, color)
	draw_circle(Vector2(-radius.x * 0.25, -radius.x * 0.2), radius.x * 0.35, color.lightened(0.15))
	if swirl:
		var a := _stir_angle
		draw_arc(Vector2.ZERO, radius.x * 0.6, a, a + 2.2, 16, color.lightened(0.35), 4.0)
		draw_arc(Vector2.ZERO, radius.x * 0.3, a + PI, a + PI + 2.0, 12, color.lightened(0.35), 3.0)
	draw_set_transform(Vector2.ZERO)


func _draw_fire(rect: Rect2) -> void:
	var wobble := 1.0 + sin(_time * 9.0) * 0.06 + sin(_time * 13.0) * 0.04
	var size := rect.size * Vector2(1.0 / wobble, wobble)
	var pos := Vector2(rect.get_center().x - size.x / 2.0, rect.end.y - size.y)
	_draw_tex("fire", Rect2(pos, size))


func _draw_steam(base: Vector2, width: float, strength: float) -> void:
	for i in 5:
		var phase := fmod(_time * 0.35 + i * 0.2, 1.0)
		var x := base.x + sin(i * 2.3 + _time) * width * 0.4
		var y := base.y - phase * 90.0
		draw_circle(Vector2(x, y), 8.0 + phase * 14.0, Color(1, 1, 1, (1.0 - phase) * 0.25 * strength))


func _draw_cauldron() -> void:
	var r: Rect2 = PLACES["cauldron"]
	var held: bool = _held.get("id", "") == "cauldron"
	if _busy_vessel == "cauldron":
		_draw_fire(Rect2(540, 605, 80, 90))
	_draw_tex("cauldron", r, Color(1, 1, 1, 0.35) if held else Color.WHITE)
	if held:
		return
	var stirring: bool = _held.get("id", "") == "spatula" and _bowl_center("cauldron").distance_to(_mouse) < 95.0
	_draw_liquid(r.position + Vector2(125, 54), Vector2(94, 21), _liquid_color("cauldron"), stirring)
	if _busy_vessel == "cauldron":
		for i in 4:
			var p := fmod(_time * 0.8 + i * 0.25, 1.0)
			draw_circle(r.position + Vector2(80 + i * 30, 56 - p * 6), 4.0 + p * 4.0, Color(1, 1, 1, 0.35 * (1.0 - p)))
		_draw_steam(r.position + Vector2(125, 40), 160.0, 1.0)


func _draw_still() -> void:
	var r: Rect2 = PLACES["still"]
	var held: bool = _held.get("id", "") == "still"
	var color := _liquid_color("still")
	if not held and color.a > 0.0:
		draw_set_transform(r.position + Vector2(86, 196), 0.0, Vector2(1.0, 0.7))
		draw_circle(Vector2.ZERO, 50.0, color)
		draw_set_transform(Vector2.ZERO)
	if _busy_vessel == "still":
		_draw_fire(Rect2(BURNER.position.x + 52, BURNER.position.y - 50, 48, 54))
	_draw_tex("still", r, Color(1, 1, 1, 0.35) if held else Color.WHITE)
	_draw_tex("burner", BURNER)
	# 재료가 들어 있고 아직 불을 안 켰으면 버너가 깜빡이며 눌러 달라고 알려 줌
	if _held.is_empty() and _busy_vessel == "" and not _logs["still"].is_empty():
		draw_rect(BURNER.grow(4), Color(1.0, 0.85, 0.45, 0.3 + 0.25 * sin(_time * 5.0)), false, 4.0)
	if _busy_vessel == "still":
		var p := fmod(_time * 0.9, 1.0)
		draw_circle(r.position + Vector2(206, 214 + p * 50), 4.0, Color(0.8, 0.9, 1.0, 0.8 * (1.0 - p)))


func _draw_jar() -> void:
	var r: Rect2 = PLACES["jar"]
	if not _owns("jar"):
		draw_rect(Rect2(r.position + Vector2(10, 80), Vector2(120, 70)), Color(0, 0, 0, 0.12), true)
		return
	var held: bool = _held.get("id", "") == "jar"
	_draw_tex("jar", r, Color(1, 1, 1, 0.35) if held else Color.WHITE)
	if _busy_vessel == "jar":
		_draw_tex("jar_lid", LID_ON)
		_draw_steam(LID_ON.get_center(), 60.0, 0.5)
		return
	if not held:
		var stirring: bool = _held.get("id", "") == "spatula" and _bowl_center("jar").distance_to(_mouse) < 55.0
		_draw_liquid(r.position + Vector2(70, 32), Vector2(34, 8), _liquid_color("jar"), stirring)
	_draw_tex("jar_lid", LID_OFF)


## 들고 있는 것을 놓을 수 있는 곳에 금빛 테두리
func _draw_target_glow() -> void:
	if _held.is_empty():
		return
	var target := _target_at(_mouse)
	var ok := false
	if target == "bucket":
		ok = _held["kind"] in ["mortar", "pan", "vessel"]
	elif target != "":
		ok = _can_drop(target, _held) or (_held.get("id", "") in ["pestle", "spatula"] and target in ["mortar", "cauldron", "jar"])
	if not ok:
		return
	var rect: Rect2 = PLACES["brazier"] if target == "pan" else PLACES[target]
	draw_rect(rect.grow(6), Color(1.0, 0.85, 0.45, 0.25 + 0.15 * sin(_time * 6.0)), false, 4.0)


func _draw_held() -> void:
	if _held.is_empty():
		return
	var kind: String = _held["kind"]
	var id: String = _held["id"]
	match kind:
		"ingredient":
			_draw_tex("ing_" + id, Rect2(_mouse - Vector2(32, 40), Vector2(64, 64)))
		"tool":
			var r: Rect2 = PLACES[id]
			var size := r.size
			var offset := Vector2(size.x / 2.0, size.y * 0.85) if id in ["pestle", "spatula"] else size / 2.0
			_draw_tex(id, Rect2(_mouse - offset, size))
		"mortar":
			var r: Rect2 = PLACES["mortar"]
			var tilt := 0.35 if _target_at(_mouse) in VESSELS or _target_at(_mouse) == "bucket" else 0.0
			draw_set_transform(_mouse, tilt, Vector2(0.8, 0.8))
			_draw_tex("mortar", Rect2(-r.size / 2.0, r.size))
			_draw_mortar_items(Vector2(0, -r.size.y / 2.0 + 30), 1.0)
			draw_set_transform(Vector2.ZERO)
		"pan":
			var r: Rect2 = PLACES["pan"]
			var pos := _mouse - Vector2(150, 28)  # 손잡이를 잡은 것처럼
			_draw_tex("pan", Rect2(pos, r.size))
			_draw_pan_items(pos + Vector2(65, 14), 1.0)
			if PLACES["brazier"].grow(40).has_point(_mouse) and not _pan_roasted():
				_draw_steam(pos + Vector2(65, 0), 60.0, 0.6)
		"vessel":
			var r: Rect2 = PLACES[id]
			draw_set_transform(_mouse, 0.25 if _target_at(_mouse) == "bucket" else 0.0, Vector2(0.5, 0.5))
			_draw_tex(id, Rect2(-r.size / 2.0, r.size))
			draw_set_transform(Vector2.ZERO)


func _draw_hover() -> void:
	# 불 켜는 곳(장작·버너·뚜껑)은 그릇 쪽지보다 먼저 이름을 보여 줌
	if _held.is_empty() and (HEARTH.has_point(_mouse) or BURNER.has_point(_mouse) or (_owns("jar") and _lid_rect().has_point(_mouse))):
		_draw_tip(_hover_text())
		return
	# 그릇·사발·팬 위: 지금까지 한 일 쪽지
	var lines: PackedStringArray = []
	var anchor := Vector2.ZERO
	if _held.is_empty():
		var spot := _spot_at(_mouse)
		match spot.get("kind", ""):
			"vessel":
				var vessel: String = spot["id"]
				for i in _logs[vessel].size():
					lines.append("%d. %s" % [i + 1, GameData.action_label(_logs[vessel][i])])
				if vessel == _busy_vessel:
					lines.append(_working_text(_busy_process) + "...")
				if lines.is_empty():
					lines.append("(비어 있음)")
				anchor = PLACES[vessel].position + Vector2(PLACES[vessel].size.x, 10)
			"mortar":
				for item in _mortar:
					var nm := GameData.ingredient_name(item["id"])
					lines.append(("빻은 " + nm) if float(item["turns"]) >= GRIND_TURNS else nm)
				anchor = PLACES["mortar"].position + Vector2(170, 0)
			"pan":
				for item in _pan:
					var nm := GameData.ingredient_name(item["id"])
					lines.append(("볶은 " + nm) if float(item["roast"]) >= 1.0 else nm)
				anchor = PLACES["pan"].position + Vector2(200, -20)
	if not lines.is_empty():
		_draw_note(lines, anchor)
		return
	_draw_tip(_hover_text())


func _draw_tip(text: String) -> void:
	if text != "":
		var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var pos := _mouse + Vector2(16, 26)
		pos.x = minf(pos.x, 1270 - w - 16)
		draw_rect(Rect2(pos - Vector2(8, 20), Vector2(w + 16, 28)), Color(0.1, 0.075, 0.06, 0.9), true)
		draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, LIGHT)


func _draw_note(lines: PackedStringArray, anchor: Vector2) -> void:
	var w := 0.0
	for line in lines:
		w = maxf(w, _font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x)
	var size := Vector2(w + 24, lines.size() * 24 + 16)
	var pos := anchor
	if pos.x + size.x > 1270:
		pos.x = anchor.x - size.x - 260
	pos.y = clampf(pos.y, 70, 700 - size.y)
	draw_rect(Rect2(pos, size), NOTE_BG, true)
	draw_rect(Rect2(pos, size), INK, false, 2.0)
	for i in lines.size():
		draw_string(_font, pos + Vector2(12, 28 + i * 24), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)


func _say(text: String) -> void:
	_message_label.text = text


func _working_text(process_id: String) -> String:
	var info: Dictionary = GameData.processes.get(process_id, {})
	return info.get("working", "%s 중" % info.get("name", process_id))


# ---------- 레시피 책 ----------

func _build_recipe_book() -> void:
	_recipe_book = PanelContainer.new()
	_recipe_book.set_anchors_preset(PRESET_CENTER)
	_recipe_book.offset_left = -320
	_recipe_book.offset_right = 320
	_recipe_book.offset_top = -270
	_recipe_book.offset_bottom = 270
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#e8d9b5")  # 양피지 느낌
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
	var text := "\n\n".join(blocks) + "\n\n'빻은' 재료는 막자사발에 넣고 공이로 빙빙 돌려 빻아서 부을 것." \
		+ "\n'볶은' 재료는 작은 화로 팬에 올려 불 위에서 흔들어 볶아서 부을 것. '식히기'는 그릇째 찬물 대야에." \
		+ "\n'젓기'는 주걱으로 그릇 안을 크게 두어 바퀴."
	# 스승님께 배운 마무리 (다 된 약에 한 단계 더)
	for mod_id in GameData.modifiers:
		if GameData.knows_modifier(mod_id):
			var mod: Dictionary = GameData.modifiers[mod_id]
			text += "\n\n[마무리: %s 물약]  다 된 약에 한 번 더: %s → 병에 담기\n  %s" % [
				mod.get("name", mod_id), GameData.action_label(mod.get("step", "")), mod.get("note", "")]
	# 이야기 속 쪽지에서 옮겨 적은 레시피 (그 쪽지를 본 뒤부터)
	for note_id in GameData.recipe_notes:
		var note: Dictionary = GameData.recipe_notes[note_id]
		if not GameData.has_flag(note.get("flag", "")):
			continue
		for recipe in GameData.recipes:
			if recipe.get("result", "") != note.get("base", ""):
				continue
			var steps: PackedStringArray = []
			for action in recipe.get("steps", []):
				steps.append(GameData.action_label(action))
			var mod_step: String = GameData.modifiers.get(note.get("modifier", ""), {}).get("step", "")
			if mod_step != "":
				steps.append(GameData.action_label(mod_step))
			var vessel_info: Dictionary = VESSELS.get(recipe.get("vessel", ""), {})
			text += "\n\n[%s]  %s에서\n  %s → 병에 담기\n  %s" % [note.get("title", note_id), vessel_info.get("name", ""),
				" → ".join(steps), note.get("note", "")]
			var missing := _missing_for({ "vessel": recipe.get("vessel", ""), "steps": recipe.get("steps", []) + ([mod_step] if mod_step != "" else []) })
			if not missing.is_empty():
				text += "\n  (장터에서 사야 함: %s)" % ", ".join(missing)
			break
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
	_recipe_label.text = _recipe_text()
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


# ---------- UI 모양 ----------

func _make_note_panel(bg: Color, border: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(130, 40)
	button.add_theme_font_size_override("font_size", 17)
	return button
