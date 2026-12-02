extends Node
## 저장/불러오기 (autoload 이름: SaveSystem). 저장 파일은 JSON (user://saves/).
##   - 자동 저장: 매일 아침, 그리고 아침에 문을 열 때 "auto" 칸에 덮어씀
##   - 저장 칸: 1 ~ SLOT_COUNT. 플레이어가 메뉴에서 직접 저장
## 저장은 "하루 단위"입니다. 낮에 저장해도 그날 아침(문 열기 전) 상태가 기록되고,
## 불러오면 그날 아침부터 다시 시작합니다. (손님 이야기 도중 상태까지 담지 않음)
##
## 파일 내용: { version, saved_at(유닉스 초), meta: {day, gold, recipes}, game: GameData.to_save() }
## Windows에서 실제 위치: %APPDATA%\Godot\app_userdata\<프로젝트 이름>\saves\

const DIR := "user://saves"
const VERSION := 1
const AUTO := "auto"
const SLOT_COUNT := 5

## 타이틀/메뉴에서 불러오기를 고른 뒤 main 씬이 열릴 때 꺼내 쓸 데이터 (없으면 빈 Dictionary)
var pending_load: Dictionary = {}


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)


func slot_ids() -> Array:
	var ids := [AUTO]
	for i in range(1, SLOT_COUNT + 1):
		ids.append(str(i))
	return ids


func slot_title(slot: String) -> String:
	return "자동 저장" if slot == AUTO else "저장 %s" % slot


func _path(slot: String) -> String:
	return "%s/slot_%s.json" % [DIR, slot]


func has_save(slot: String) -> bool:
	return FileAccess.file_exists(_path(slot))


func any_save() -> bool:
	for slot in slot_ids():
		if has_save(slot):
			return true
	return false


## game: GameData.to_save()의 결과. 성공하면 true.
func write(slot: String, game: Dictionary) -> bool:
	var data := {
		"version": VERSION,
		"saved_at": int(Time.get_unix_time_from_system()),
		"meta": {
			"day": int(game.get("day", 1)),
			"gold": int(game.get("gold", 0)),
			"recipes": Array(game.get("known_recipes", [])).size(),
		},
		"game": game,
	}
	# 쓰다가 꺼져도 예전 파일이 깨지지 않게 임시 파일에 먼저 씀
	var tmp_path := _path(slot) + ".tmp"
	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		push_error("저장 파일을 쓸 수 없습니다: %s" % tmp_path)
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	var dir := DirAccess.open(DIR)
	if dir == null:
		return false
	if dir.file_exists(_path(slot).get_file()):
		dir.remove(_path(slot).get_file())
	return dir.rename(tmp_path.get_file(), _path(slot).get_file()) == OK


## 저장 파일 전체 (없거나 깨졌으면 빈 Dictionary)
func read(slot: String) -> Dictionary:
	if not has_save(slot):
		return {}
	var file := FileAccess.open(_path(slot), FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get("game")) != TYPE_DICTIONARY:
		push_warning("저장 파일이 깨졌습니다: %s" % _path(slot))
		return {}
	return parsed


func delete(slot: String) -> void:
	if has_save(slot):
		DirAccess.remove_absolute(_path(slot))


## 칸 목록에 보여 줄 한 줄 요약. 비었으면 "비어 있음"
func describe(slot: String) -> String:
	var data := read(slot)
	if data.is_empty():
		return "비어 있음"
	var meta: Dictionary = data.get("meta", {})
	var when := Time.get_datetime_string_from_unix_time(int(data.get("saved_at", 0)) + _tz_offset(), true)
	return "%d일째 아침  ·  골드 %d  ·  레시피 %d개\n%s" % [
		int(meta.get("day", 1)), int(meta.get("gold", 0)), int(meta.get("recipes", 0)), when]


func _tz_offset() -> int:
	return int(Time.get_time_zone_from_system().get("bias", 0)) * 60


## 가장 최근에 저장한 칸 (없으면 "")
func latest_slot() -> String:
	var best := ""
	var best_time := -1
	for slot in slot_ids():
		var data := read(slot)
		if data.is_empty():
			continue
		var saved_at := int(data.get("saved_at", 0))
		if saved_at > best_time:
			best_time = saved_at
			best = slot
	return best


## 불러오기를 예약하고 게임 화면을 (다시) 엶. 실패하면 false.
func load_and_start(slot: String) -> bool:
	var data := read(slot)
	if data.is_empty():
		return false
	pending_load = data["game"]
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	return true


func start_new_game() -> void:
	pending_load = {}
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func go_to_title() -> void:
	pending_load = {}
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/title.tscn")
