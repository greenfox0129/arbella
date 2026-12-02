extends Node
## 효과음 (autoload 이름: Sfx). 모든 소리는 "SFX" 버스로 나가서 설정 창의 효과음 음량을 따릅니다.
## 쓰는 법: Sfx.play("door_open")
## 소리 파일은 res://asset/sfx/ 에 있고, 이름별 파일 목록은 아래 SOUNDS에 적습니다.
## 파일이 여러 개면 재생할 때마다 그중 하나를 골라 같은 소리가 반복되는 느낌을 줄입니다.
## 출처와 라이선스는 asset/sfx/CREDITS.md 에 적혀 있습니다 (모두 CC0).
##
## 각 항목: "files": 파일 이름들, "db": 음량 보정(dB, FILE_GAIN으로 크기를 맞춘 뒤 더 줄이거나 키울 양), "max": 최대 길이(초, 0이면 끝까지. 넘으면 살짝 줄이며 끔),
##          "pitch": 재생할 때마다 높낮이를 이만큼 흔듦 (0.05 = ±5%)

const DIR := "res://asset/sfx/"
const POOL_SIZE := 8

## 파일마다 원래 크기가 많이 달라서(문 소리는 아주 크고 재료 집는 소리는 아주 작음) 평균 크기를 비슷하게 맞추는 보정값(dB).
## 평균 음량을 -30 dBFS 근처로 맞추고, 최고점이 찢어지지 않게 제한해서 계산한 값. 새 파일을 넣으면 여기도 한 줄 추가.
const FILE_GAIN := {
	"bell_1.wav": -0.7, "bell_2.wav": -6.3, "boil_1.ogg": 7.4, "book_close_1.ogg": -11.2,
	"book_open_1.ogg": 3.6, "bottle_fill_1.wav": -7.0, "click_1.ogg": -6.0, "coins_1.ogg": -1.2,
	"coins_2.ogg": 4.0, "distill_1.wav": 5.1, "door_close_1.ogg": -12.7, "door_close_2.ogg": -11.2,
	"door_close_3.ogg": -16.9, "door_open_1.ogg": -9.8, "door_open_2.ogg": -7.3, "drop_1.wav": -10.7,
	"drop_2.wav": -1.4, "filter_1.ogg": -5.4, "filter_2.ogg": -1.3, "filter_3.ogg": -0.7,
	"fire_1.wav": -1.0, "give_1.ogg": -8.2, "give_2.ogg": -8.7, "grind_1.ogg": -10.6,
	"grind_2.ogg": -10.6, "mortar_add_1.ogg": -7.7, "next_line_1.ogg": -13.4, "pour_1.wav": -3.9,
	"stir_1.wav": -2.9, "stir_2.wav": -9.5, "stir_3.wav": -1.0, "take_1.ogg": 5.7, "take_2.ogg": 9.9,
}

const SOUNDS := {
	# 손님
	"door_open": { "files": ["door_open_1.ogg", "door_open_2.ogg"], "db": 0.0 },
	"door_close": { "files": ["door_close_1.ogg", "door_close_2.ogg", "door_close_3.ogg"], "db": -2.0 },
	"bell": { "files": ["bell_1.wav", "bell_2.wav"], "db": -3.0, "max": 2.5 },
	# 연금공방
	"ingredient_take": { "files": ["take_1.ogg", "take_2.ogg"], "db": -2.0, "pitch": 0.08 },
	"mortar_add": { "files": ["mortar_add_1.ogg"], "db": 0.0, "pitch": 0.08 },
	"grind": { "files": ["grind_1.ogg", "grind_2.ogg"], "db": -2.0, "max": 1.6 },
	"stir": { "files": ["stir_1.wav", "stir_2.wav", "stir_3.wav"], "db": 0.0, "max": 1.8 },
	"filter": { "files": ["filter_1.ogg", "filter_2.ogg", "filter_3.ogg"], "db": 0.0 },
	"drop_in": { "files": ["drop_1.wav", "drop_2.wav"], "db": 0.0, "pitch": 0.08 },
	"pour": { "files": ["pour_1.wav"], "db": 0.0, "max": 2.0 },
	"fire": { "files": ["fire_1.wav"], "db": 0.0 },
	"boil": { "files": ["boil_1.ogg"], "db": -3.0, "max": 3.5 },
	"distill": { "files": ["distill_1.wav"], "db": 0.0, "max": 3.0 },
	"bottle": { "files": ["bottle_fill_1.wav"], "db": 0.0, "max": 2.0 },
	"empty": { "files": ["pour_1.wav"], "db": -3.0, "max": 1.2 },
	"book_open": { "files": ["book_open_1.ogg"], "db": 0.0 },
	"book_close": { "files": ["book_close_1.ogg"], "db": 0.0 },
	# 카운터·장터
	"give": { "files": ["give_1.ogg", "give_2.ogg"], "db": 0.0, "pitch": 0.05 },
	"coins": { "files": ["coins_1.ogg", "coins_2.ogg"], "db": 0.0 },
	# 화면
	"click": { "files": ["click_1.ogg"], "db": -4.0, "pitch": 0.04 },
	"next_line": { "files": ["next_line_1.ogg"], "db": -8.0, "pitch": 0.04 },
}

var _streams := {}   # 이름 -> [[AudioStream, 파일 보정 dB]...]
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # 메뉴로 멈춘 동안에도 버튼 소리는 남
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)
	for sound_name in SOUNDS:
		var list: Array = []
		for file in SOUNDS[sound_name]["files"]:
			var path: String = DIR + file
			if ResourceLoader.exists(path):
				var stream := load(path)
				if stream is AudioStream:
					list.append([stream, float(FILE_GAIN.get(file, 0.0))])
		_streams[sound_name] = list
	# 모든 버튼에 클릭 소리를 자동으로 붙임 (화면마다 따로 연결하지 않아도 됨)
	get_tree().node_added.connect(_on_node_added)


func play(sound_name: String) -> void:
	var list: Array = _streams.get(sound_name, [])
	if list.is_empty():
		return  # 파일이 없으면 조용히 넘어감
	var info: Dictionary = SOUNDS[sound_name]
	var player := _players[_next]
	_next = (_next + 1) % _players.size()
	if player.has_meta("fade"):
		var old: Tween = player.get_meta("fade")
		if old and old.is_valid():
			old.kill()
	player.stop()
	var pick: Array = list[randi() % list.size()]
	player.stream = pick[0]
	player.volume_db = pick[1] + float(info.get("db", 0.0))
	var wobble := float(info.get("pitch", 0.0))
	player.pitch_scale = 1.0 + randf_range(-wobble, wobble)
	player.play()
	var max_len := float(info.get("max", 0.0))
	if max_len > 0.0:
		var tween := create_tween()
		tween.tween_interval(max_len)
		tween.tween_property(player, "volume_db", -60.0, 0.4)
		tween.tween_callback(player.stop)
		player.set_meta("fade", tween)


func _on_node_added(node: Node) -> void:
	if node is BaseButton and not node.has_meta("no_click_sfx"):
		(node as BaseButton).pressed.connect(play.bind("click"))
