extends Node
## 설정 (autoload 이름: Settings). user://settings.cfg 에 저장되고, 게임을 켤 때 바로 적용됩니다.
##   - 음량: 전체 / 음악 / 효과음 (0~100). 음악·효과음 버스가 없으면 여기서 만들어 둠
##     → 나중에 소리를 넣을 때 AudioStreamPlayer의 bus를 "Music" 또는 "SFX"로 지정하면 됩니다.
##   - 화면: 창 모드 / 전체 화면
##   - 글자 속도: 대화창 글자가 나오는 빠르기 (DialogueBox가 chars_per_second()를 씀)

signal changed

const PATH := "user://settings.cfg"
const BUSES := { "master": "Master", "music": "Music", "sfx": "SFX" }
## 글자 속도 이름과 초당 글자 수 (0이면 줄 전체를 바로 보여 줌)
const TEXT_SPEEDS := [
	{ "name": "느리게", "cps": 22.0 },
	{ "name": "보통", "cps": 40.0 },
	{ "name": "빠르게", "cps": 75.0 },
	{ "name": "바로", "cps": 0.0 },
]

var volume := { "master": 80, "music": 80, "sfx": 80 }
var fullscreen := false
var text_speed := 1  # TEXT_SPEEDS 번호
var endings_seen: Array = []  # 지금까지 본 엔딩 id (판을 넘어 남음, 타이틀 화면의 갤러리에서 열림)


func _ready() -> void:
	_ensure_buses()
	_load()
	apply()


func _ensure_buses() -> void:
	for key in BUSES:
		var bus_name: String = BUSES[key]
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var index := AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus_name)
			AudioServer.set_bus_send(index, "Master")


func _load() -> void:
	var config := ConfigFile.new()
	if config.load(PATH) != OK:
		return
	for key in volume:
		volume[key] = clampi(int(config.get_value("audio", key, volume[key])), 0, 100)
	fullscreen = bool(config.get_value("display", "fullscreen", fullscreen))
	text_speed = clampi(int(config.get_value("text", "speed", text_speed)), 0, TEXT_SPEEDS.size() - 1)
	endings_seen = Array(config.get_value("endings", "seen", []))


func save() -> void:
	var config := ConfigFile.new()
	for key in volume:
		config.set_value("audio", key, volume[key])
	config.set_value("display", "fullscreen", fullscreen)
	config.set_value("text", "speed", text_speed)
	config.set_value("endings", "seen", endings_seen)
	config.save(PATH)


## 지금 값을 엔진에 적용
func apply() -> void:
	for key in BUSES:
		var index := AudioServer.get_bus_index(BUSES[key])
		if index == -1:
			continue
		var value: int = volume[key]
		AudioServer.set_bus_mute(index, value <= 0)
		# 귀는 소리 크기를 로그로 느껴서, 값을 그대로 쓰면 절반으로 내려도 거의 안 줄어든 것처럼 들림.
		# 제곱해서 쓰면 50일 때 약 -12dB(확실히 작게), 20일 때 약 -28dB로 고르게 줄어듦
		var ratio := value / 100.0
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(ratio * ratio, 0.0001)))
	var current := DisplayServer.window_get_mode()
	var is_full := current == DisplayServer.WINDOW_MODE_FULLSCREEN \
		or current == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if is_full != fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen \
			else DisplayServer.WINDOW_MODE_WINDOWED)
	changed.emit()


func set_volume(key: String, value: int) -> void:
	volume[key] = clampi(value, 0, 100)
	apply()
	save()


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	apply()
	save()


func set_text_speed(index: int) -> void:
	text_speed = clampi(index, 0, TEXT_SPEEDS.size() - 1)
	apply()
	save()


func chars_per_second() -> float:
	return float(TEXT_SPEEDS[text_speed]["cps"])


## 엔딩을 봤다고 기록 (처음 본 엔딩이면 true)
func mark_ending_seen(id: String) -> bool:
	if endings_seen.has(id):
		return false
	endings_seen.append(id)
	save()
	return true
