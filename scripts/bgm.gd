extends Node
## 배경음악 (autoload 이름: Bgm). 모든 음악은 "Music" 버스로 나가서 설정 창의 음악 음량을 따릅니다.
## 쓰는 법: Bgm.play("counter") — 다른 곡이 나오고 있으면 부드럽게 겹치며(크로스페이드) 바뀝니다.
##          같은 곡을 다시 부르면 아무 일도 없음 (처음부터 다시 나오지 않음).
## 곡 파일은 res://asset/bgm/ 에 있고, 장면별 파일은 아래 TRACKS에 적습니다.
## 출처와 라이선스는 asset/bgm/CREDITS.md 에 적혀 있습니다.
## 낮 영업 중 카운터와 연금공방은 같은 곡(counter)을 끊지 않고 이어서 틉니다 (작업대 전용 곡 없음).
##
## 각 항목: "files": 파일 이름들 (여러 개면 하루마다 번갈아 나옴, new_day()로 다음 곡),
##          "db": 음량 보정(dB, 곡마다 원래 크기가 달라서 맞춤),
##          "resume": true면 다른 장면에 갔다가 돌아왔을 때 멈춘 곳부터 이어서 나옴
##                    (장터에 다녀와도 카운터 곡이 처음부터 시작하지 않게),
##          "loop": false면 한 번만 나오고 끝남 (기본은 반복)

const DIR := "res://asset/bgm/"
const FADE := 1.6      # 장면이 바뀔 때 겹치는 시간(초)
const SILENT := -60.0

## 파일별 원래 크기 차이 보정 (dB). 가장 작은 곡(counter_1, 평균 약 -25 dBFS)에 맞춤.
## 새 곡을 넣으면 평균 음량(RMS dBFS)을 재서 (-24.8 - 그 값)을 여기에 적기.
const FILE_GAIN := {
	"title.mp3": -0.1,
	"counter_1.mp3": 0.0,
	"counter_2.mp3": -4.8,
	"market.mp3": -14.0,
	"night.mp3": -0.8,
	"ending_happy.mp3": -10.0,
	"ending_bitter.mp3": -3.4,
	"ending_bad.mp3": -8.1,
}

const TRACKS := {
	"title": { "files": ["title.mp3"], "db": 0.0 },
	"counter": { "files": ["counter_1.mp3", "counter_2.mp3"], "db": 0.0, "resume": true },
	"market": { "files": ["market.mp3"], "db": 0.0 },
	"night": { "files": ["night.mp3"], "db": 0.0 },
	"ending_happy": { "files": ["ending_happy.mp3"], "db": 0.0 },
	"ending_bitter": { "files": ["ending_bitter.mp3"], "db": 0.0 },
	"ending_bad": { "files": ["ending_bad.mp3"], "db": 0.0 },
}

var _streams := {}     # 장면 이름 -> [AudioStream...] (파일이 없는 것은 빠짐)
var _pick := {}        # 장면 이름 -> 오늘 고른 파일 번호
var _positions := {}   # 장면 이름 -> 멈춘 곳(초), resume 곡만
var _players: Array[AudioStreamPlayer] = []
var _tweens := {}      # 플레이어 -> 음량 Tween
var _current := ""     # 지금 나오는 장면 이름 ("" = 조용)
var _active: AudioStreamPlayer = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # 메뉴(Esc)로 멈춘 동안에도 음악은 계속
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		p.volume_db = SILENT
		add_child(p)
		_players.append(p)
	for track in TRACKS:
		var list: Array = []
		for file in TRACKS[track]["files"]:
			var path: String = DIR + file
			if ResourceLoader.exists(path):
				var stream := load(path)
				if stream is AudioStream:
					_set_loop(stream, bool(TRACKS[track].get("loop", true)))
					list.append(stream)
		_streams[track] = list
		_pick[track] = 0


func play(track: String) -> void:
	if track == _current:
		return
	var list: Array = _streams.get(track, [])
	if list.is_empty():
		stop()  # 파일이 없으면 조용히 (앞 곡이 엉뚱한 장면에 남지 않게)
		return
	_fade_out_active()
	var info: Dictionary = TRACKS[track]
	var player := _free_player()
	player.stream = list[int(_pick[track]) % list.size()]
	var from := 0.0
	if info.get("resume", false):
		from = float(_positions.get(track, 0.0))
		var length := player.stream.get_length()
		if length > 0.0 and from >= length - 1.0:
			from = 0.0
	player.volume_db = SILENT
	player.play(from)
	var gain := float(FILE_GAIN.get(player.stream.resource_path.get_file(), 0.0))
	_fade(player, float(info.get("db", 0.0)) + gain, FADE, false)
	_active = player
	_current = track


## 음악을 천천히 끔
func stop(fade := FADE) -> void:
	_fade_out_active(fade)
	_current = ""


## 새 하루: 여러 곡이 있는 장면은 다음 곡으로, 이어 듣던 자리는 처음으로
## (지금 나오는 곡은 그대로 두고, 다음에 그 장면을 부를 때부터 적용)
func new_day() -> void:
	for track in _pick:
		if track != _current:
			_pick[track] = int(_pick[track]) + 1
			_positions.erase(track)


func current() -> String:
	return _current


# ---------------------------------------------------------------- 내부

func _fade_out_active(fade := FADE) -> void:
	if _active == null:
		return
	if TRACKS.get(_current, {}).get("resume", false):
		_positions[_current] = _active.get_playback_position()
	_fade(_active, SILENT, fade, true)
	_active = null


## 쉬고 있는 플레이어. 둘 다 바쁘면(빠르게 여러 번 바꾼 경우) 꺼져 가던 쪽을 바로 끔
func _free_player() -> AudioStreamPlayer:
	for p in _players:
		if p != _active and not p.playing:
			return p
	for p in _players:
		if p != _active:
			_kill_tween(p)
			p.stop()
			return p
	return _players[0]


func _fade(player: AudioStreamPlayer, to_db: float, time: float, stop_after: bool) -> void:
	_kill_tween(player)
	var tween := create_tween()
	# 귀에 고르게 들리도록 dB가 아니라 소리 크기(선형)로 바꿈
	var from_lin := db_to_linear(player.volume_db)
	var to_lin := db_to_linear(to_db)
	tween.tween_method(func(v: float): player.volume_db = linear_to_db(maxf(v, 0.00001)),
		from_lin, to_lin, maxf(time, 0.01))
	if stop_after:
		tween.tween_callback(player.stop)
	_tweens[player] = tween


func _kill_tween(player: AudioStreamPlayer) -> void:
	var old: Tween = _tweens.get(player)
	if old and old.is_valid():
		old.kill()
	_tweens.erase(player)


func _set_loop(stream: AudioStream, on: bool) -> void:
	if stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD if on \
			else AudioStreamWAV.LOOP_DISABLED
	elif "loop" in stream:
		stream.set("loop", on)
