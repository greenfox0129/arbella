class_name ShopScreen
extends Control
## 광장 장터. 아침(문 열기 전)과 저녁(문 닫은 뒤)에 플레이어가 직접 들릅니다.
##   - 재료와 도구: 한 번 사면 계속 씀 (소모되지 않음). 산 것만 작업대 선반/도구 걸이에 나옴
##   - 잡화점 장식품: 쓸모는 없음. 산 것은 카운터에 놓이고, 손님이 가끔 알아봄
##   - 선물 (저녁에만): 하루에 하나. 스승님 것은 그날 밤, 다른 사람 것은 그 사람이 다음에 왔을 때 건넴.
##     위기가 정해지면(25일) 더는 팔지 않음
## 값은 data/recipes.json(재료 price, tool_prices, decorations)과 data/episodes.json(gifts)에 있습니다.

signal closed
signal gold_changed

const GIFT_HEADERS := { "master": "스승님께 드릴 것", "humbaba": "훔바바에게 줄 것", "linya": "리냐에게 줄 것", "meri": "메리에게 줄 것" }
const TOOL_NAMES := { "spatula": "주걱", "cloth": "거름천", "pan": "작은 화로", "jar": "우림 단지", "basin": "찬물 대야" }

var _evening := false
var _gold_label: Label
var _list: VBoxContainer
var _message: Label


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP

	var bg := ColorRect.new()
	bg.color = Color("#2a2520")
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	root.add_child(top)
	var title := Label.new()
	title.text = "광장 장터"
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("#f2c46d"))
	top.add_child(title)
	_gold_label = Label.new()
	_gold_label.add_theme_font_size_override("font_size", 22)
	top.add_child(_gold_label)
	var back := Button.new()
	back.text = "돌아가기"
	back.custom_minimum_size = Vector2(140, 44)
	back.add_theme_font_size_override("font_size", 18)
	back.pressed.connect(func(): closed.emit())
	top.add_child(back)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	root.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)

	_message = Label.new()
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.add_theme_font_size_override("font_size", 18)
	_message.add_theme_color_override("font_color", Color("#cfe3c0"))
	root.add_child(_message)
	hide()


## evening=true면 저녁 장터 (스승님 선물 칸이 열림)
func open(evening: bool) -> void:
	_evening = evening
	_message.text = "한 번 산 재료와 도구는 계속 쓸 수 있다."
	_rebuild()
	show()


func _rebuild() -> void:
	_gold_label.text = "골드: %d" % GameData.gold
	for child in _list.get_children():
		child.queue_free()

	_list.add_child(_header("약재상 (재료)"))
	for id in GameData.ingredients:
		var price := GameData.ingredient_price(id)
		if price > 0:
			_list.add_child(_row(GameData.ingredient_name(id), price, GameData.owned.has(id), "있음",
				func(): _buy(id, price, GameData.ingredient_name(id))))

	_list.add_child(_header("철물점 (도구)"))
	for id in GameData.tool_prices:
		var price := int(GameData.tool_prices[id])
		var tool_name: String = TOOL_NAMES.get(id, id)
		_list.add_child(_row(tool_name, price, GameData.owned.has(id), "있음",
			func(): _buy(id, price, tool_name)))

	if not GameData.decorations.is_empty():
		_list.add_child(_header("잡화점 (장식품)"))
		for id in GameData.decorations:
			var deco: Dictionary = GameData.decorations[id]
			if deco.get("gift", false):
				continue  # 손님이 만들어 준 것. 장터에서 팔지 않음
			var price := int(deco.get("price", 0))
			var deco_name: String = deco.get("name", id)
			_list.add_child(_row(deco_name, price, GameData.owned.has(id), "놓아 둠",
				func(): _buy_decoration(id, price, deco_name)))

	if not _evening or GameData.crisis_owner != "" or GameData.gift_people().is_empty():
		return
	if GameData.bought_gift_today():
		_list.add_child(_header("선물"))
		_list.add_child(_note("오늘은 이미 선물을 하나 샀다."))
		return
	for who in GameData.gift_people():
		_list.add_child(_header(GIFT_HEADERS.get(who, "%s에게 줄 것" % GameData.character_name(who))))
		if not GameData.can_buy_gift(who):
			_list.add_child(_note("오늘 밤은 스승님께 드릴 만한 게 눈에 띄지 않는다."))
			continue
		var any_left := false
		for id in GameData.gifts[who]:
			if GameData.gift_bought(id):
				continue
			any_left = true
			var gift: Dictionary = GameData.gifts[who][id]
			var price := int(gift.get("price", 0))
			_list.add_child(_row(gift.get("name", id), price, false, "",
				func(): _buy_gift(id, who, gift.get("name", id))))
		if not any_left:
			_list.add_child(_note("줄 만한 건 이미 다 샀다."))


func _buy(id: String, price: int, item_name: String) -> void:
	if GameData.buy(id, price):
		_message.text = "%s을(를) 샀다. 이제 공방에서 계속 쓸 수 있다." % item_name
		gold_changed.emit()
		Sfx.play("coins")
	else:
		_message.text = "골드가 모자란다."
	_rebuild()


func _buy_decoration(id: String, price: int, item_name: String) -> void:
	if GameData.buy(id, price):
		_message.text = "%s을(를) 샀다. 카운터에 놓아 두자." % item_name
		gold_changed.emit()
		Sfx.play("coins")
	else:
		_message.text = "골드가 모자란다."
	_rebuild()


func _buy_gift(id: String, who: String, item_name: String) -> void:
	if GameData.buy_gift(id, who):
		if who == "master":
			_message.text = "%s을(를) 샀다. 오늘 밤 스승님께 드리자." % item_name
		else:
			_message.text = "%s을(를) 샀다. 다음에 오면 건네자." % item_name
		gold_changed.emit()
		Sfx.play("coins")
	else:
		_message.text = "골드가 모자란다."
	_rebuild()


func _header(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", Color("#d9b77e"))
	return label


func _note(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	return label


func _row(item_name: String, price: int, owned: bool, owned_text: String, on_buy: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var label := Label.new()
	label.text = item_name
	label.custom_minimum_size = Vector2(260, 0)
	label.add_theme_font_size_override("font_size", 19)
	row.add_child(label)
	var price_label := Label.new()
	price_label.text = "%d 골드" % price
	price_label.custom_minimum_size = Vector2(110, 0)
	price_label.add_theme_font_size_override("font_size", 19)
	row.add_child(price_label)
	var button := Button.new()
	button.custom_minimum_size = Vector2(100, 38)
	button.add_theme_font_size_override("font_size", 17)
	if owned:
		button.text = owned_text
		button.disabled = true
	else:
		button.text = "사기"
		button.disabled = GameData.gold < price
		button.pressed.connect(on_buy)
	row.add_child(button)
	return row
