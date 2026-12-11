extends Control
## 하루 흐름을 묶는 메인 씬. 여러 에피소드가 하루에 두세 개씩 함께 흘러갑니다.
##
## 하루: 아침 (빈자리에 새 에피소드가 랜덤으로 시작됨, GameData.fill_slots)
##   → [광장 장터로]에서 재료·도구를 사거나(한 번 사면 계속 씀) [문 열기]
##   → 낮: 진행 중인 에피소드마다 손님이 한 명씩 찾아옴 (GameData.today_visits)
##   → 저녁에 문 닫기 → [광장 장터로]에서 스승님 선물도 살 수 있음 → [위층으로] → 밤: 위층 스승님께 오늘 이야기를 하고 레시피 하나를 배움 → 다음 날
## 방문 하나: 손님 이야기 → 카운터 대기
##   → (플레이어가 직접) 연금공방으로 이동해 공정을 거쳐 물약 제작
##   → 끓이기·증류하기를 걸어 두고 카운터로 나오면, 끓는 동안 손님과 이야기 (끝나면 완성)
##   → 물약 건네기 → 반응 대화 → (결말이 정해지면 에피소드가 끝남)
## 그림은 전부 색 사각형 같은 임시 연출입니다.
##
## 저장 (SaveSystem): 하루 단위. 매일 아침과 문을 열 때 자동 저장.
## 메뉴(Esc)에서 저장하면, 문 열기 전이면 지금 상태를, 그 뒤면 오늘 아침(문 열기 전) 상태를 기록합니다.
## 타이틀 화면에서 불러오기를 고르면 SaveSystem.pending_load에 담겨 이 씬이 열림.
##
## 새 게임이면 첫날 문 열기 전에 스승님의 "마지막 검사"(튜토리얼)가 먼저 나옴.
## 스승님이 손님 자리에 앉고, 플레이어가 실제 작업대에서 치유 물약을 만들어 건넴.
## 작업대에서 한 일(AlchemyScreen.acted)에 맞춰 스승님 안내가 바뀜. 대사는 episodes.json "tutorial".
## 불러오기로 시작하면 나오지 않음. [강의 건너뛰기]로 넘길 수 있음.
##
## 엔딩: "ends_game"이 적힌 에피소드가 끝난 날(GameData.game_ending), 밤 장면이 끝나면
## 그 엔딩의 마지막 장면(episodes.json "endings".<id>.lines)이 나오고, 엔딩 카드 뒤 타이틀로 돌아감.
## 엔딩 없이 이야기가 다 떨어지면 scenes의 "game_end" 지문으로 끝남. (지금은 엔딩이 하나도 없음)
## 엔딩 그림: 굿엔딩만 res://asset/endings/<엔딩id>.png를 엔딩 카드 안에 잘리지 않게 넣음 (대사 중엔 안 띄움, 아쉬운·배드엔딩은 그림 없음).
## 본 엔딩은 타이틀의 [갤러리]에서 다시 볼 수 있음 (카드 모양은 ending_card.gd를 같이 씀).

enum State { OPENING, CHOOSE, MARKET, QUIET, INTRO, WAITING, TALK, REACTION, GIFT, LEAVING, CLOSING, NIGHT,
	TUT_INTRO, TUT_WORK, TUT_TALK, TUT_RETRY, TUT_END, ENDING }

var _state := State.OPENING
var _today: Array = []      # 오늘 오는 방문 (GameData.today_visits)
var _visit_index := 0
var _pending_ending := ""   # 방금 반응으로 정해진 결말 (없으면 "")
var _game_over := false
var _evening := false    # 지금 고르는 게 저녁(문 닫은 뒤)인지, 아침(문 열기 전)인지
var _held_potion := ""  # 손에 들고 있는 물약 id (없으면 빈 문자열)
var _talk_index := 0    # 이번 방문에서 나눈 잡담 수

var _portrait: ColorRect
var _portrait_name: Label
var _portrait_image: TextureRect  # 그림이 있는 인물은 색 상자 대신 그림 (characters의 "portrait")
var _portrait_who := ""  # 지금 초상화 자리에 있는 인물 id (대사의 "face"가 이 인물의 표정을 바꿈)
var _day_label: Label
var _gold_label: Label
var _workshop_status: Label
var _decor_left: HBoxContainer   # 산 장식품을 놓는 자리 (초상화 양옆, 카운터 위)
var _decor_right: HBoxContainer
var _remark_day := 0             # 오늘 이미 장식품 한마디가 나왔으면 그날 번호

const COUNTER_ART := "res://asset/backgrounds/counter.png"
const COUNTER_FRONT_ART := "res://asset/backgrounds/counter_front.png"  # counter.png의 y 529 아래, 카운터 윗선 위는 투명
const COUNTER_FRONT_Y := 529
const DECO_REMARK_CHANCE := 0.35  # 손님이 장식품을 알아볼 확률 (하루 한 번까지)
var _counter_buttons: HBoxContainer
var _workshop_button: Button
var _give_button: Button
var _day_buttons: HBoxContainer   # 아침/저녁: [광장 장터로] [문 열기 / 위층으로]
var _go_button: Button
var _shop: ShopScreen
var _alchemy: AlchemyScreen
var _dialogue: DialogueBox
var _menu: GameMenu
var _morning_snapshot: Dictionary = {}  # 오늘 아침(문 열기 전) 상태. 낮 이후 저장은 이걸 씀
var _skip_button: Button
var _tut_step := ""        # 지금 스승님 안내 (episodes.json tutorial.hints의 키)
var _tut_talked := false   # 끓는 동안 스승님 이야기를 이미 들었는지


func _ready() -> void:
	_build_scene()
	_dialogue.finished.connect(_on_dialogue_finished)
	_dialogue.face_changed.connect(_on_face_changed)
	_alchemy.potion_brewed.connect(_on_potion_brewed)
	_alchemy.back_requested.connect(_go_to_counter)
	_alchemy.acted.connect(_on_alchemy_acted)
	if SaveSystem.pending_load.is_empty():
		_start_game()
	else:
		GameData.from_save(SaveSystem.pending_load)
		SaveSystem.pending_load = {}
		_game_over = false
		_start_day(false)  # 저장한 날 아침부터. 손님(에피소드)은 이미 정해져 있음


func _process(_delta: float) -> void:
	# 카운터에 있을 때 공방에서 끓고 있는 공정 상태를 보여 줌
	_workshop_status.text = _alchemy.status_text() if not _alchemy.visible else ""


func _build_scene() -> void:
	# 공방 카운터 배경 (NAI 그림. 없으면 단색 벽과 카운터)
	var has_art := ResourceLoader.exists(COUNTER_ART)
	if has_art:
		var bg := TextureRect.new()
		bg.texture = load(COUNTER_ART)
		bg.set_anchors_preset(PRESET_FULL_RECT)
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg)
	else:
		var wall := ColorRect.new()
		wall.color = Color("#3d2e22")
		wall.set_anchors_preset(PRESET_FULL_RECT)
		add_child(wall)
		var counter := ColorRect.new()
		counter.color = Color("#5a3f2a")
		counter.set_anchors_preset(PRESET_BOTTOM_WIDE)
		counter.offset_top = -260
		add_child(counter)

	# 장식품 자리 (임시: 물건 색의 작은 사각형 + 이름)
	_decor_left = HBoxContainer.new()
	_decor_left.set_anchors_preset(PRESET_BOTTOM_LEFT)
	# 그림이 있으면 장식품은 뒤쪽 찬장 위에 (왼쪽 찬장과 오른쪽 창턱. 윗면 y 410쯤)
	var deco_x := 80 if has_art else 40
	var deco_bottom := -310 if has_art else -262
	_decor_left.offset_left = deco_x
	_decor_left.offset_right = deco_x
	_decor_left.offset_top = deco_bottom - 88
	_decor_left.offset_bottom = deco_bottom
	_decor_left.grow_vertical = GROW_DIRECTION_BEGIN
	_decor_left.add_theme_constant_override("separation", 12)
	add_child(_decor_left)
	_decor_right = HBoxContainer.new()
	_decor_right.set_anchors_preset(PRESET_BOTTOM_RIGHT)
	var deco_rx := -40
	_decor_right.offset_left = deco_rx
	_decor_right.offset_right = deco_rx
	_decor_right.offset_top = deco_bottom - 88
	_decor_right.offset_bottom = deco_bottom
	_decor_right.grow_horizontal = GROW_DIRECTION_BEGIN
	_decor_right.grow_vertical = GROW_DIRECTION_BEGIN
	_decor_right.alignment = BoxContainer.ALIGNMENT_END
	_decor_right.add_theme_constant_override("separation", 12)
	add_child(_decor_right)

	# 손님 초상화 자리 (임시: 인물 색의 사각형)
	_portrait = ColorRect.new()
	_portrait.set_anchors_preset(PRESET_CENTER_TOP)
	if has_art:  # 카운터 뒤에 선 것처럼: 그림 아래 끝은 카운터 앞판(counter_front) 밑으로 숨김
		_portrait.offset_left = -150
		_portrait.offset_right = 150
		_portrait.offset_top = 145
		_portrait.offset_bottom = 575
	else:
		_portrait.offset_left = -140
		_portrait.offset_right = 140
		_portrait.offset_top = 60
		_portrait.offset_bottom = 460
	add_child(_portrait)
	_portrait_name = Label.new()
	_portrait_name.set_anchors_preset(PRESET_FULL_RECT)
	_portrait_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portrait_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_portrait_name.add_theme_font_size_override("font_size", 22)
	_portrait.add_child(_portrait_name)
	_portrait_image = TextureRect.new()
	_portrait_image.set_anchors_preset(PRESET_FULL_RECT)
	_portrait_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait.add_child(_portrait_image)
	_portrait.hide()
	# 카운터 앞판: 배경에서 카운터 윗선 아래만 오려 낸 그림을 인물 위에 덮어서, 인물 아래 끝이 카운터에 가려지게
	if has_art and ResourceLoader.exists(COUNTER_FRONT_ART):
		var front := TextureRect.new()
		front.texture = load(COUNTER_FRONT_ART)
		front.position = Vector2(0, COUNTER_FRONT_Y)
		front.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(front)

	_day_label = Label.new()
	_day_label.position = Vector2(24, 16)
	_day_label.add_theme_font_size_override("font_size", 22)
	_day_label.add_theme_color_override("font_color", Color("#f2c46d"))
	add_child(_day_label)
	_gold_label = Label.new()
	_gold_label.position = Vector2(24, 46)
	_gold_label.add_theme_font_size_override("font_size", 18)
	_gold_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	add_child(_gold_label)

	_workshop_status = Label.new()
	_workshop_status.set_anchors_preset(PRESET_TOP_RIGHT)
	_workshop_status.offset_left = -520
	_workshop_status.offset_right = -24
	_workshop_status.offset_top = 16
	_workshop_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_workshop_status.add_theme_font_size_override("font_size", 20)
	_workshop_status.add_theme_color_override("font_color", Color("#cfe3c0"))
	add_child(_workshop_status)

	# 카운터 위 행동 버튼 (손님 이야기를 다 들은 뒤에만 보임)
	_counter_buttons = HBoxContainer.new()
	_counter_buttons.set_anchors_preset(PRESET_CENTER_BOTTOM)
	_counter_buttons.offset_top = -150
	_counter_buttons.offset_bottom = -90
	_counter_buttons.grow_horizontal = GROW_DIRECTION_BOTH
	_counter_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_counter_buttons.add_theme_constant_override("separation", 24)
	add_child(_counter_buttons)
	_workshop_button = _make_button("← 연금공방으로")
	_workshop_button.pressed.connect(_go_to_workshop)
	_counter_buttons.add_child(_workshop_button)
	_give_button = _make_button("물약 건네기")
	_give_button.pressed.connect(_give_potion)
	_counter_buttons.add_child(_give_button)
	_counter_buttons.hide()

	# 아침(문 열기 전)과 저녁(문 닫은 뒤)에 고르는 버튼. 장터는 플레이어가 직접 들름.
	_day_buttons = HBoxContainer.new()
	_day_buttons.set_anchors_preset(PRESET_CENTER_BOTTOM)
	_day_buttons.offset_top = -150
	_day_buttons.offset_bottom = -90
	_day_buttons.grow_horizontal = GROW_DIRECTION_BOTH
	_day_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_day_buttons.add_theme_constant_override("separation", 24)
	add_child(_day_buttons)
	var market_button := _make_button("광장 장터로")
	market_button.pressed.connect(_go_to_market)
	_day_buttons.add_child(market_button)
	_go_button = _make_button("문 열기")
	_go_button.pressed.connect(_on_go_pressed)
	_day_buttons.add_child(_go_button)
	_day_buttons.hide()

	_alchemy = AlchemyScreen.new()
	add_child(_alchemy)

	_shop = ShopScreen.new()
	_shop.closed.connect(_on_shop_closed)
	_shop.gold_changed.connect(_update_labels)
	_shop.gold_changed.connect(_refresh_decor)
	add_child(_shop)


	# 대화창은 맨 위에 둬서 다른 화면보다 앞에 보이게 함
	_dialogue = DialogueBox.new()
	add_child(_dialogue)

	# 첫날 검사(튜토리얼) 동안만 보이는 버튼. 작업대·대화창 위에도 보이게 맨 뒤에 둠
	_skip_button = Button.new()
	_skip_button.text = "강의 건너뛰기"
	_skip_button.add_theme_font_size_override("font_size", 16)
	_skip_button.set_anchors_preset(PRESET_TOP_RIGHT)
	_skip_button.offset_left = -190
	_skip_button.offset_right = -24
	_skip_button.offset_top = 100
	_skip_button.offset_bottom = 136
	_skip_button.pressed.connect(_skip_tutorial)
	_skip_button.hide()
	add_child(_skip_button)

	# 게임 중 메뉴 (저장·불러오기·설정·타이틀로). 다른 모든 화면보다 위
	_menu = GameMenu.new()
	_menu.get_save_data = _save_data
	_menu.get_save_note = _save_note
	add_child(_menu)


func _start_game() -> void:
	GameData.reset_progress()
	_game_over = false
	if GameData.tutorial.is_empty():
		_start_day()
	else:
		_start_tutorial()


## 초상화 자리에 인물을 띄움. characters에 "portrait"(그림 경로)가 있으면 그림, 없으면 색 상자와 이름.
func _set_portrait(who: String) -> void:
	_portrait_who = who
	var info: Dictionary = GameData.characters.get(who, {})
	var path: String = info.get("portrait", "")
	var tex: Texture2D = load(path) if path != "" and ResourceLoader.exists(path) else null
	_portrait_image.texture = tex
	_portrait_image.visible = tex != null
	_portrait_name.visible = tex == null
	_portrait.color = Color.TRANSPARENT if tex != null else Color.from_string(info.get("color", ""), Color.GRAY)
	_portrait_name.text = "(%s)" % GameData.character_name(who)


## 대사의 "face"로 표정 그림을 바꿈. 그림은 asset/characters/<인물id>_<face>.png.
## ""이나 "base", 또는 아직 없는 그림이면 기본 그림.
func _on_face_changed(face: String) -> void:
	if _portrait_who == "" or not _portrait_image.visible:
		return
	var path := ""
	if face != "" and face != "base":
		path = "res://asset/characters/%s_%s.png" % [_portrait_who, face]
	if path == "" or not ResourceLoader.exists(path):
		path = str(GameData.characters.get(_portrait_who, {}).get("portrait", ""))
	if path != "" and ResourceLoader.exists(path):
		_portrait_image.texture = load(path)


# ---------------------------------------------------------------- 첫날 검사 (튜토리얼)

func _start_tutorial() -> void:
	Bgm.play("counter")
	_morning_snapshot = GameData.to_save()  # 검사 도중 저장하면 첫날 아침으로 기록됨
	_set_portrait("master")
	_portrait.show()
	_held_potion = ""
	_tut_talked = false
	_update_labels()
	_alchemy.setup(GameData.short_name("master"), GameData.tutorial.get("request", ""))
	_set_tut_step("book")
	_skip_button.show()
	_state = State.TUT_INTRO
	_dialogue.start(GameData.tutorial.get("intro", []).duplicate())


func _set_tut_step(step: String) -> void:
	_tut_step = step
	_alchemy.set_hint(GameData.tutorial.get("hints", {}).get(step, ""))


func _tut_hint(key: String) -> void:
	_alchemy.set_hint(GameData.tutorial.get("hints", {}).get(key, ""))


## 작업대에서 한 일에 맞춰 스승님 안내를 다음 단계로 (순서를 벗어나도 막지는 않음)
func _on_alchemy_acted(kind: String, detail: String) -> void:
	if _state != State.TUT_WORK and _state != State.TUT_INTRO:
		return
	match kind:
		"book":
			if _tut_step == "book":
				_set_tut_step("mortar")
		"mortar_add":
			if _tut_step in ["book", "mortar", "retry"]:
				if detail == "moonherb":
					_set_tut_step("grind")
				else:
					_tut_hint("wrong_herb")
		"grind":
			if _tut_step == "grind":
				_set_tut_step("pour")
		"pour":
			if detail == "cauldron":
				_set_tut_step("spring")
			else:
				_tut_hint("wrong_vessel")
		"add":
			if detail == "cauldron:spring" and _tut_step in ["spring", "pour"]:
				_set_tut_step("fire")
		"fire":
			_set_tut_step("go_counter")
		"bottle":
			_set_tut_step("give")
		"clear":
			if _tut_step == "retry":
				_set_tut_step("mortar")


func _skip_tutorial() -> void:
	_alchemy.hide()
	_alchemy.setup("", "")  # 작업대를 비움
	_alchemy.set_hint("")
	_skip_button.hide()
	_counter_buttons.hide()
	_held_potion = ""
	_state = State.TUT_END
	_dialogue.start(GameData.tutorial.get("skip", []).duplicate())


func _tut_give() -> void:
	var potion_id := _held_potion
	_held_potion = ""
	_counter_buttons.hide()
	Sfx.play("give")
	var lines: Array = [{ "speaker": "", "text": "%s을(를) 건넸다." % GameData.potion_name(potion_id) }]
	if GameData.base_of(potion_id) == "healing":
		lines.append_array(GameData.tutorial.get("pass", []))
		_skip_button.hide()
		_alchemy.set_hint("")
		_state = State.TUT_END
	else:
		var key := "fail_murky" if potion_id == GameData.failed_potion_id else "fail_other"
		lines.append_array(GameData.tutorial.get(key, []))
		_set_tut_step("retry")
		_state = State.TUT_RETRY
	_dialogue.start(lines)


func _tut_small_talk() -> void:
	var lines: Array
	if _tut_talked:
		lines = GameData.tutorial.get("wait_again", []).duplicate()
	else:
		lines = GameData.tutorial.get("wait_talk", []).duplicate()
		_tut_talked = true
	lines = _for_vessel(lines)
	lines.append(_alchemy.waiting_done_line())
	_counter_buttons.hide()
	_state = State.TUT_TALK
	_dialogue.start(lines)


## new_day=false면 불러온 날. 빈자리 채우기는 다시 해도 결과가 같음 (이미 찼으면 그대로).
## 첫날 검사 도중 저장한 경우처럼 아직 안 채운 저장이면 여기서 채움.
## 불러온 날은 자동 저장을 덮어쓰지 않음 (예전 칸을 불러와도 더 앞선 자동 저장이 남도록)
func _start_day(new_day := true) -> void:
	GameData.fill_slots()
	Bgm.new_day()
	Bgm.play("counter")
	if new_day:
		_autosave()
	else:
		_morning_snapshot = GameData.to_save()
	_today = GameData.today_visits()
	_visit_index = 0
	_portrait.hide()
	_counter_buttons.hide()
	_update_labels()
	_refresh_decor()
	_state = State.OPENING
	var lines: Array = []
	if GameData.day == 1:
		lines = _scene_lines("first_morning")
	else:
		lines = _pick_variant("mornings")
	_dialogue.start(lines)


## 아침에는 [광장 장터로] / [문 열기], 저녁에는 [광장 장터로] / [위층으로]
func _show_day_choice(evening: bool) -> void:
	_evening = evening
	_portrait.hide()
	_counter_buttons.hide()
	_go_button.text = "위층으로" if evening else "문 열기"
	_state = State.CHOOSE
	_day_buttons.show()


func _on_go_pressed() -> void:
	_day_buttons.hide()
	if _evening:
		_start_night()
		return
	_autosave()  # 아침 장터에서 산 것까지 담아 둠
	if _today.is_empty():
		_state = State.QUIET
		_dialogue.start(_scene_lines("quiet_day"))
	else:
		_start_visit()


func _go_to_market() -> void:
	_day_buttons.hide()
	_state = State.MARKET
	Bgm.play("market")
	_dialogue.start(_scene_lines("shop_evening" if _evening else "shop_morning"))


func _on_shop_closed() -> void:
	_shop.hide()
	Bgm.play("counter")
	_show_day_choice(_evening)


func _start_visit() -> void:
	if _visit_index >= _today.size():
		_close_day()
		return
	var visit := _current_visit()
	var who: String = visit.get("character", "")
	GameData.meet(who)
	_set_portrait(who)
	_portrait.show()
	Sfx.play("door_open")
	Sfx.play("bell")
	_held_potion = ""
	_talk_index = 0
	_pending_ending = ""
	_alchemy.setup(GameData.short_name(who), visit.get("request_hint", ""))
	_state = State.INTRO
	_counter_buttons.hide()
	var lines: Array = visit.get("intro", []).duplicate()
	lines.append_array(_decoration_remark(_today[_visit_index], who))
	_dialogue.start(lines)


## 카운터에 놓인 장식품을 손님이 가끔 알아보는 한마디 (주문 뒤에 붙음).
## 하루 한 번까지. 무거운 에피소드("heavy")나 조용히 둘 방문("quiet": true)에선 안 나옴
func _decoration_remark(item: Dictionary, who: String) -> Array:
	if _remark_day == GameData.day:
		return []
	if item["episode"].get("heavy", false) or item["visit"].get("quiet", false):
		return []
	if randf() >= DECO_REMARK_CHANCE:
		return []
	var lines := GameData.take_decoration_remark(who)
	if not lines.is_empty():
		_remark_day = GameData.day
	return lines


## 산 장식품을 카운터 위에 다시 늘어놓음 (하루 시작, 장터에서 산 뒤)
func _refresh_decor() -> void:
	for box in [_decor_left, _decor_right]:
		for child in box.get_children():
			child.queue_free()
	for id in GameData.owned_decorations():
		var deco: Dictionary = GameData.decorations[id]
		var item := ColorRect.new()
		item.custom_minimum_size = Vector2(80, 80)
		item.color = Color.from_string(deco.get("color", ""), Color.GRAY)
		item.mouse_filter = MOUSE_FILTER_IGNORE
		var label := Label.new()
		label.text = deco.get("name", id)
		label.set_anchors_preset(PRESET_FULL_RECT)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size", 14)
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 4)
		item.add_child(label)
		(_decor_right if deco.get("side", "left") == "right" else _decor_left).add_child(item)


func _close_day() -> void:
	_portrait.hide()
	_counter_buttons.hide()
	_state = State.CLOSING
	_dialogue.start(_pick_variant("evenings"))


## 밤: 스승님 장면. 오늘 방문마다 적힌 night 대사(스승님은 주인공이 전한 만큼만 앎),
## 밤 장면 에피소드가 있으면 그 대사, 그 뒤에 레시피를 하나 가르침 (에피소드가 끼워 넣은 것이 먼저, 없으면 정해진 순서).
## 밤 대사는 여러 이야기를 이어 붙이므로, 이야기 사이마다 넣어 스승님 표정을 기본 그림으로 돌림 (글자 없는 줄)
const FACE_RESET := { "face": "base" }

func _start_night() -> void:
	var lines: Array = _scene_lines("night_intro")
	var told := false
	for item in _today:
		var night: Array = item["visit"].get("night", [])
		if not night.is_empty():
			lines.append(FACE_RESET)  # 이야기마다 스승님 표정은 기본 그림에서 시작
			lines.append_array(night)
			told = true
	if not told:
		lines.append_array(_scene_lines("night_quiet"))
	# 손님 없이 밤에만 진행되는 에피소드 (예: 스승님 자신의 이야기). 낮 이야기 다음에 나옴.
	for item in GameData.today_visits(true):
		lines.append(FACE_RESET)
		lines.append_array(item["visit"].get("night", []))
		GameData.set_flag("%s_visited" % item["id"])
		GameData.complete_visit(item, "")
	# 저녁 장터에서 산 선물
	lines.append(FACE_RESET)
	lines.append_array(GameData.give_tonight_gift())
	var teach := GameData.next_lesson()
	if teach != "":
		# 이야기에서 수업으로 넘어가는 짧은 장면 (매일 하는 일이라 이유는 붙이지 않음).
		# 에피소드가 끼워 넣은 수업이면 그 에피소드의 밤 대사가 이미 이어 주므로 생략.
		lines.append(FACE_RESET)
		if not GameData.last_lesson_queued:
			lines.append_array(_pick_variant("night_to_lesson"))
		GameData.learn_recipe(teach)
		lines.append_array(GameData.lessons.get(teach, []))
		if teach.begins_with("mod:"):
			lines.append({ "speaker": "", "text": "레시피 책 끝에 %s을 적었다." % GameData.lesson_name(teach) })
		else:
			lines.append({ "speaker": "", "text": "레시피 책에 %s 만드는 법을 적었다." % GameData.potion_name(teach) })
	# 배울 게 다 떨어진 밤엔 따로 말하지 않고 낮 이야기로 끝냄
	var master: Dictionary = GameData.characters.get("master", {})
	_set_portrait("master")
	_portrait.visible = not master.is_empty()
	_state = State.NIGHT
	Bgm.play("night")
	_dialogue.start(lines)


func _on_dialogue_finished() -> void:
	match _state:
		State.OPENING:
			_show_day_choice(false)
		State.TUT_INTRO, State.TUT_RETRY:
			_state = State.TUT_WORK
			_go_to_counter()
		State.TUT_TALK:
			_alchemy.finish_waiting()
			_set_tut_step("bottle")
			_state = State.TUT_WORK
			_go_to_counter()
		State.TUT_END:
			_skip_button.hide()
			_alchemy.set_hint("")
			_portrait.hide()
			_start_day()
		State.MARKET:
			_shop.open(_evening)
		State.QUIET:
			_close_day()
		State.INTRO:
			# 이야기를 다 들으면 카운터에서 대기. 다음 행동은 플레이어가 고름.
			_state = State.WAITING
			_go_to_counter()
		State.TALK:
			# 이야기하는 사이 솥/증류기 작업이 끝남
			_alchemy.finish_waiting()
			_state = State.WAITING
			_go_to_counter()
		State.REACTION:
			# 장터에서 사 둔 선물이 있으면 나가기 전에 건넴 (조용히 둘 방문 "no_gift"면 다음 방문으로 미룸)
			var visit := _current_visit()
			var who: String = visit.get("character", "")
			if not visit.get("no_gift", false) and GameData.has_pending_gift(who):
				_state = State.GIFT
				_dialogue.start(GameData.give_pending_gift(who))
			else:
				_start_leaving()
		State.GIFT:
			_start_leaving()
		State.LEAVING:
			GameData.complete_visit(_today[_visit_index], _pending_ending)
			_visit_index += 1
			_start_visit()
		State.CLOSING:
			_show_day_choice(true)
		State.ENDING:
			_show_ending_card()
		State.NIGHT:
			if _game_over:
				SaveSystem.go_to_title()  # 끝 지문 다음엔 타이틀 화면으로
				return
			if GameData.game_ending != "":
				_start_ending()
				return
			GameData.day += 1
			if GameData.is_game_over():
				_game_over = true
				_portrait.hide()
				Bgm.play("ending_bad")
				_dialogue.start(_scene_lines("game_end"))
			else:
				_start_day()


## 손님이 나가고, 혼자 남아 방금 들은 이야기를 잠깐 생각함 (방문의 "leave")
func _start_leaving() -> void:
	_portrait.hide()
	Sfx.play("door_close")
	_state = State.LEAVING
	var leave: Array = _current_visit().get("leave", [])
	if leave.is_empty():
		leave = _pick_variant("leave_default")
	_dialogue.start(leave)


# ---------------------------------------------------------------- 엔딩

## 엔딩이 정해진 밤 뒤: 그 엔딩의 마지막 장면
func _start_ending() -> void:
	_game_over = true
	_hide_hud()
	var info: Dictionary = GameData.endings.get(GameData.game_ending, {})
	var who := str(info.get("portrait", ""))
	if who != "":
		_set_portrait(who)
		_portrait.show()
	else:
		_portrait.hide()
	_state = State.ENDING
	Bgm.play(_ending_music(GameData.game_ending))
	var lines: Array = info.get("lines", []).duplicate()
	if lines.is_empty():
		_show_ending_card()
	else:
		_dialogue.start(lines)


## 엔딩 음악: 배드 엔딩("bad": true), 아쉬운 엔딩(다른 엔딩의 "bitter"로 이어지는 것), 그 밖엔 해피엔딩
func _ending_music(id: String) -> String:
	return "ending_" + EndingCard.kind(id)


## 엔딩 카드(EndingCard: 화면 가득, 굿엔딩 그림, 제목, 인물)와 공방을 지킨 날수를 보여 주고, 타이틀로.
## 카드 화면에선 Esc·L도 막음 (나가는 길은 [타이틀로])
func _show_ending_card() -> void:
	_portrait.hide()
	_hide_hud()
	_menu.lock_keys = true
	var id := GameData.game_ending
	Settings.mark_ending_seen(id)
	var overlay := Control.new()
	add_child(overlay)
	move_child(overlay, _menu.get_index())  # 대화창 등 다른 화면보다 위
	var to_title := EndingCard.build(overlay, id, GameData.day, "타이틀로")
	to_title.pressed.connect(SaveSystem.go_to_title)
	to_title.grab_focus()


## 엔딩 대사부터 화면 위쪽의 날수·골드·공방 상태와 [대화 기록] [메뉴] 버튼을 숨김 (키 L·Esc는 대사 동안엔 그대로)
func _hide_hud() -> void:
	_day_label.hide()
	_gold_label.hide()
	_workshop_status.hide()
	_menu.hide_buttons = true


func _go_to_workshop() -> void:
	_counter_buttons.hide()
	_alchemy.show()


func _go_to_counter() -> void:
	_alchemy.hide()
	Bgm.play("counter")
	if _state == State.TUT_WORK and _alchemy.is_waiting():
		_tut_small_talk()
		return
	if _state == State.WAITING and _alchemy.is_waiting():
		# 불에 올려 두고 나왔으면, 끓는 동안 손님과 이야기를 나눔
		_small_talk()
		return
	_refresh_counter_buttons()
	_counter_buttons.show()


func _refresh_counter_buttons() -> void:
	_give_button.disabled = _held_potion == ""
	_give_button.text = "물약 건네기" if _held_potion == "" \
		else "%s 건네기" % GameData.potion_name(_held_potion)


## 기다리는 동안의 대화. small_talk는 이 방문의 이야기를 이어 가는 조각들이고,
## 기다릴 때마다 다음 조각을 들려줌. 다 쓰면 small_talk_done을 보여 줌.
## 대화 끝에 "다 끓었다" 같은 지문을 붙임.
func _small_talk() -> void:
	var visit := _current_visit()
	var talks: Array = visit.get("small_talk", [])
	var lines: Array
	if _talk_index < talks.size():
		lines = talks[_talk_index]
		_talk_index += 1
	else:
		lines = visit.get("small_talk_done", [])
	lines = _for_vessel(lines)
	lines.append(_alchemy.waiting_done_line())
	_counter_buttons.hide()
	_state = State.TALK
	_dialogue.start(lines)


## "vessel"이 적힌 줄은 지금 불에 올린 그릇(cauldron/still)과 같을 때만 남김.
## 주문과 다른 그릇으로 끓여도 "증류기에서 방울이..." 같은 지문이 맞게 나오도록.
func _for_vessel(lines: Array) -> Array:
	var vessel := _alchemy.busy_vessel()
	var result := []
	for line in lines:
		if line.has("vessel") and line["vessel"] != vessel:
			continue
		result.append(line)
	return result


func _on_potion_brewed(potion_id: String) -> void:
	_held_potion = potion_id  # 새로 만들면 들고 있던 물약은 버리고 바꿈


func _give_potion() -> void:
	if _held_potion == "":
		return
	if _state == State.TUT_WORK:
		_tut_give()
		return
	var visit := _current_visit()
	var visit_id: String = _today[_visit_index]["id"]
	var potion_id := _held_potion
	_held_potion = ""
	_counter_buttons.hide()
	Sfx.play("give")
	GameData.set_flag("%s_visited" % visit_id)
	GameData.set_flag("%s_got_%s" % [visit_id, potion_id])
	if visit.has("give_decoration"):
		GameData.give_decoration(visit["give_decoration"])
		_refresh_decor()

	var lines: Array = [{ "speaker": "", "text": "%s을(를) 건넸다." % GameData.potion_name(potion_id) }]
	var specials: Dictionary = visit.get("special", {})
	var reward := 0
	var request: String = visit.get("request", "")
	var base := GameData.base_of(potion_id)
	# 주문이 마무리 없는 물약이면, 같은 물약을 마무리해서 줘도 성공 (예: 진정 물약 주문에 묽은 진정 물약)
	var loose := request == GameData.base_of(request) and base == request
	# 특별 반응: 정확히 그 형태에 적힌 반응이 먼저, 없으면 마무리를 뺀 물약의 반응
	var special_key := ""
	if specials.has(potion_id):
		special_key = potion_id
	elif not loose and specials.has(base):
		special_key = base
	if potion_id == request or (loose and special_key == ""):
		# 원하던 대로 만든 경우
		GameData.set_flag("%s_success" % visit_id)
		reward = int(visit.get("reward", 0))
		lines.append_array(visit.get("success", []))
		_pending_ending = visit.get("success_ending", "")
	elif special_key != "":
		# 원하던 것과 다르지만 이 손님만의 특별한 반응이 있는 물약
		# (마무리를 해야 하는 주문에 그냥 물약을 준 경우도 여기: 예) "calm:thin" 주문에 "calm")
		GameData.set_flag("%s_special" % visit_id)
		var special: Dictionary = specials[special_key]
		if special.get("miss", false):
			GameData.set_flag("%s_miss" % visit_id)
		reward = int(special.get("reward", 0))
		lines.append_array(special.get("lines", []))
		_pending_ending = special.get("ending", "")
	else:
		GameData.set_flag("%s_failed" % visit_id)
		lines.append_array(visit.get("failure", []))
		_pending_ending = visit.get("failure_ending", "")
	if _pending_ending != "":
		# 결말이 정해지면 그날 밤 스승님 대사에서 쓸 수 있게 바로 기억해 둠
		GameData.set_flag("%s_end_%s" % [_today[_visit_index]["entry"]["id"], _pending_ending])
	if reward > 0:
		GameData.gold += reward
		Sfx.play("coins")
		_update_labels()
		lines.append({ "speaker": "", "text": "%d 골드를 받았다." % reward })
	_state = State.REACTION
	_dialogue.start(lines)


# ---------------------------------------------------------------- 저장

## 아직 문을 열기 전(아침 지문, 아침 장터)인지. 이때는 지금 상태를 그대로 저장할 수 있음
func _is_morning_clean() -> bool:
	return not _evening and not _game_over \
		and (_state == State.OPENING or _state == State.CHOOSE or _state == State.MARKET)


func _autosave() -> void:
	_morning_snapshot = GameData.to_save()
	SaveSystem.write(SaveSystem.AUTO, _morning_snapshot)


func _save_data() -> Dictionary:
	return GameData.to_save() if _is_morning_clean() else _morning_snapshot.duplicate(true)


func _save_note() -> String:
	if _is_morning_clean():
		return "%d일째 아침, 지금 상태로 저장합니다." % GameData.day
	return "오늘(%d일째) 아침, 문 열기 전 상태로 저장됩니다." \
		% int(_morning_snapshot.get("day", GameData.day))


func _current_visit() -> Dictionary:
	return _today[_visit_index]["visit"]


## episodes.json "scenes"의 공통 대사 (복사본)
func _scene_lines(key: String) -> Array:
	return GameData.scenes.get(key, []).duplicate()


## 여러 가지 중 하나를 랜덤으로 (아침, 저녁 지문)
func _pick_variant(key: String) -> Array:
	var variants: Array = GameData.scenes.get(key, [])
	if variants.is_empty():
		return []
	return variants[randi() % variants.size()].duplicate()


func _update_labels() -> void:
	_day_label.text = "%d일째" % GameData.day
	_gold_label.text = "골드: %d" % GameData.gold


func _make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(220, 56)
	button.add_theme_font_size_override("font_size", 22)
	return button
