extends Node
## 전역 데이터 (autoload 이름: GameData)
## 재료/공정/물약/레시피(data/recipes.json)와 에피소드(data/episodes.json)를 읽어 오고,
## 에피소드 진행 상태(진행 중, 끝낸 것, 배운 레시피, 기억)를 들고 있습니다.
## 새 에피소드나 레시피는 코드 수정 없이 JSON만 고치면 추가됩니다.
##
## 작업(action) 표기법
##   "add:재료id"         → 그 재료를 그대로 넣기
##   "add:재료id:ground"  → 막자사발에서 빻은 재료를 넣기
##   "add:재료id:roasted" → 작은 화로 팬에서 볶은 재료를 넣기
##   "공정id"      → 젓기(stir), 거르기(filter), 식히기(cool), 끓이기(boil), 증류하기(distill), 우려내기(steep)
## 그릇(vessel): cauldron(가마솥) / still(증류기) / jar(우림 단지)
## 레시피는 어느 그릇(vessel)에서 이 작업들을 어떤 순서로 하는지 적은 것이고, 둘 다 맞아야 성공합니다.
##
## 마무리 (recipes.json "modifiers"): 다 된 약에 한 단계를 더 하면 같은 물약의 다른 형태가 됨.
##   예: thin = 다 된 약에 맑은 샘물을 한 번 더 넣기 → "calm:thin" (묽은 진정 물약)
##   방문의 request를 "calm:thin"처럼 적으면 그 형태를 줘야 성공. 그냥 "calm"을 주면
##   special의 "calm" 반응이 나옴 (없으면 실패). request가 "calm"이면 "calm:thin"을 줘도 성공.
##
## 에피소드 규칙
##   - 조건(requires)이 있는 에피소드 여러 개가 있음
##   - 사이드(조연) 에피소드는 하루 손님이 둘이 되게 채움 (side_per_day). 모두 4회, 이틀 간격이라
##     네 이야기가 홀수 날 둘, 짝수 날 둘로 번갈아 옴. 하나가 끝나면 그 자리에 조건이 맞는 이야기를 랜덤으로 시작
##   - 메인 에피소드(main_characters의 인물이 나오는 것)는 랜덤으로 시작하지 않고 날짜표대로 옴 (캐릭터_설정.md '엔딩 루트').
##     "main_part": "daily"  일상. "start_day"에 시작하고 방문마다 "after_days"(나흘) 뒤에 옴. 당겨지지 않음
##     "main_part": "crisis" 위기. crisis_day(25일) 아침에 선물을 가장 많이 받은 사람("owner") 것 하나만 시작
##                            (동점이면 랜덤. 메인 손님 본인이 이상한 약을 두 번 받은 사람은 뺌.
##                             스승님은 선물을 하나라도 받았고 세 사람 일상이 다 끝났을 때만)
##     "owner": 인물 id     그 이야기의 주인 (선물·위기 고르기에 씀)
##   - 위기의 마지막 방문 날(finale_day)엔 그 사람 이야기만 나옴. 사이드·대비용은 그 전날까지 끝날 수 있을 때만 시작
##   - 위기에서 맞지 않는 약(실패 반응, 또는 "miss": true인 특별 반응)을 crisis_miss_limit(2)번 주면
##     <위기id>_bitter 플래그가 서고, ends_game 엔딩에 "bitter": "엔딩id"가 있으면 그 아쉬운 엔딩으로 바뀜.
##     엔딩 그림은 굿엔딩만 (asset/endings/<엔딩id>.png, 엔딩 카드 안과 타이틀 갤러리에서만). "bad": true이거나 다른 엔딩의 "bitter"인 엔딩은 그림 없음
##     "miss": true 특별 반응을 받은 방문엔 <방문id>_miss 플래그가 섬
##   - 사이드는 주문하는 약을 시작할 때 다 몰라도, 그 방문 날까지 배울 수 있으면 시작함
##
## 조건(requires) 하나의 형식
##   { "recipe": "물약id" }            그 레시피를 배웠다
##   { "done": "에피소드id" }          그 에피소드를 끝냈다
##   { "ending": "에피소드id=결말id" }  그 에피소드를 그 결말로 끝냈다
##   { "not_done": "에피소드id" }      그 에피소드를 아직 안 끝냈다
##   { "day_min": 3 }                 3일째 이후
##   { "flag": "플래그" }              그 플래그가 있다
##   { "not_flag": "플래그" }          그 플래그가 없다
##   { "any": [조건, 조건, ...] }      안에 적은 조건 중 하나라도 맞는다
##   { "days_since": "에피소드id=9" }  그 에피소드를 끝낸 지 9일 이상 지났다
##                                    (예: 일주일짜리 의뢰를 떠난 인물이 돌아오는 후속 에피소드)
##
## 밤 장면 에피소드 ("night_only": true)
##   방문 하나만 밤 장면으로 하려면 그 방문에 "night_scene": true (낮 손님 방문과 섞을 때. 예: 스승님 위기)
##   카운터 손님 없이 밤 스승님 장면에서만 진행되는 에피소드. 손님 자리를 차지하지 않음.
##   방문마다 "night" 대사만 있으면 됨.
##
## 에피소드 선택 항목
##   "urgent": true        조건이 맞으면 다음 날 아침 랜덤 추첨보다 먼저 시작
##                         (앞 에피소드 바로 다음 날 이어져야 하는 이야기용. 예: 「빵집의 마지막 행렬」)
##   "reserve": true       대비용 (방문 1~2번). 평소엔 안 나오고, 손님이 아무도 없을 날이나
##                         위기가 시작된 뒤 4회짜리가 마지막 날 전에 못 끝나서 조연 자리가 빌 때만 옴
##   "ends_game": "엔딩id"  이 에피소드가 끝나면 그날 밤 장면 뒤에 그 엔딩으로 게임이 끝남.
##                         결말마다 다르게 하려면 { "결말id": "엔딩id", "*": "엔딩id" } 꼴
##   "start_flags": [...]  에피소드가 시작될 때 세우는 플래그 (예: last_procession = 마지막 행렬이 지나감)
##
## 자동으로 세워지는 플래그 (방문 id는 "에피소드id_방문번호", 1부터)
##   <방문id>_visited, <방문id>_got_<물약id>, <방문id>_success / _special / _failed
##   <에피소드id>_done, <에피소드id>_end_<결말id>, <에피소드id>_done_day_<끝낸 날>
##   <에피소드id>_had_failure_<인물id>  끝낸 에피소드에서 그 인물이 손님으로 온 방문 중 하나라도
##                            아예 맞지 않는 약(실패 반응)을 받았음. 특별 반응은 해당 안 됨.
##                            후속 에피소드 requires에 { "not_flag": "앞에피소드id_had_failure_인물id" }를 적으면
##                            그 손님 본인이 이상한 약을 받은 판에선 그 후속이 열리지 않음 (다른 사람이 받았으면 대사로만).
##
## 손님 없는 날은 만들지 않음 (fill_slots 끝의 _avoid_empty_day). 오늘 올 손님이 없으면 차례로:
##   1) 며칠 뒤에 오기로 한 손님 중 가장 먼저 올 손님을 오늘로 당김
##      (방문에 "fixed_wait": true가 있으면 당기지 않음: 대사가 그 날짜에 기대는 방문. 예: "이틀 만에 열이 내렸어")
##   2) 앞 에피소드 뒤 닷새 이하로 기다리는 후속 에피소드를 오늘 시작
##   3) 대비용 에피소드
##   4) 그래도 없으면 "fixed_wait" 방문까지 당김
##
## 엔딩 (episodes.json 맨 위 "endings", 지금은 비어 있음)
##   "endings": { "엔딩id": { title, character, portrait, lines(마지막 장면 대사), bitter(아쉬운 엔딩 id), bad } }
##   본 엔딩은 판을 넘어 Settings.endings_seen에 남음 (타이틀 화면의 갤러리에서 열림).
##   엔딩 없이 이야기가 다 떨어지면 scenes의 "game_end" 지문 뒤 타이틀로 돌아감.
##
## 방문 선택 항목
##   "fixed_wait": true             위 1)에서 당기지 않음
##   "give_decoration": "장식품id"  물약을 건넬 때 그 장식품을 공방에 놓아 줌 (손님이 만들어 준 물건).
##                                  recipes.json에서 "gift": true인 장식품은 장터에서 팔지 않음

const RECIPES_PATH := "res://data/recipes.json"
const EPISODES_PATH := "res://data/episodes.json"

# 재료/레시피
var ingredients: Dictionary = {}  # 재료 id -> { name, color }
var processes: Dictionary = {}    # 공정 id -> { name, wait, working, done }
var potions: Dictionary = {}      # 물약 id -> { name, color }
var recipes: Array = []           # [{ result: 물약 id, vessel, steps: [작업...] }]
var starting_recipes: Array = []
var failed_potion_id := "murky"   # 레시피와 맞지 않을 때 나오는 결과
var modifiers: Dictionary = {}    # 마무리 id -> { name("묽은"), step("add:spring"), taught_with(물약 id), note }
var recipe_notes: Dictionary = {} # 이야기 속 쪽지에서 옮겨 적는 레시피 id -> { flag, title, base(물약 id), modifier(마무리 id), note }
                                  # 대사 줄의 "set"으로 flag가 서면 레시피 책 맨 뒤에 적힘 (플래그라 저장도 따로 필요 없음)
var tool_prices: Dictionary = {}  # 사야 하는 도구 id -> 값 (없는 도구는 처음부터 있음)
var starting_gold := 0
var endings: Dictionary = {}     # 엔딩 id -> { title, character, lines } (episodes.json "endings")
var decorations: Dictionary = {}  # 장식품 id -> { name, price, color, side(left/right), remarks: { 인물 id: [대사...] } }

var gifts: Dictionary = {}         # 인물 id -> { 선물 id -> { name, price, lines } } (episodes.json "gifts")
                                   # 저녁 장터에서 하루에 하나. 스승님 것은 그날 밤, 다른 사람 것은 그 사람이 다음에 왔을 때 건넴
var master_gifts: Dictionary = {}  # gifts["master"] (예전 이름)
var crisis_day := 25

# 에피소드 데이터
var characters: Dictionary = {}   # 인물 id -> { name, color }
var episodes: Dictionary = {}     # 에피소드 id -> 에피소드
var episode_ids: Array = []       # 파일에 적힌 순서
var recipe_order: Array = []      # 스승님이 밤마다 가르치는 순서
var lessons: Dictionary = {}      # 물약 id -> 가르칠 때 대사
var scenes: Dictionary = {}       # 아침/저녁/밤/끝 공통 대사
var tutorial: Dictionary = {}     # 새 게임 첫날 문 열기 전, 스승님의 마지막 검사 (episodes.json "tutorial")
var side_per_day := 2             # 하루에 오는 사이드(조연) 손님 수
var main_characters: Array = []   # 이 인물이 나오는 에피소드는 메인. 사이드 자리를 차지하지 않음
var max_heavy := 2

# 진행 상태
var day := 1
var known_recipes: Array = []     # 배운 레시피 (물약 id). 레시피 책에는 이것만 보임
var flags: Dictionary = {}        # 지금까지의 선택/결과 기억 (플래그 이름 -> true)
var active: Array = []            # 진행 중 [{ id, visit (다음 방문 번호, 0부터), next_day }]
var finished: Dictionary = {}     # 끝낸 에피소드 id -> 결말 id
var started: Dictionary = {}      # 한 번이라도 시작한 에피소드 id -> true
var teach_queue: Array = []       # 에피소드가 끼워 넣은, 다음에 가르칠 레시피
var gold := 0
var owned: Dictionary = {}        # 장터에서 산 재료/도구 id -> true (한 번 사면 계속 씀)
var gifts_given: Dictionary = {}  # 이미 드린 선물 id -> true
var tonight_gift := ""            # 오늘 저녁에 산, 오늘 밤 스승님께 드릴 선물 (없으면 "")
var pending_gifts: Dictionary = {} # 인물 id -> [산 뒤 아직 못 건넨 선물 id]
var gift_day := 0                  # 마지막으로 선물을 산 날 (하루에 하나)
var met: Dictionary = {}           # 손님으로 한 번이라도 만난 인물 id -> true (선물은 만난 사람 것만 팖. 스승님은 처음부터 만난 사이)
var crisis_miss_limit := 2
var crisis_owner := ""             # 위기를 맞은 사람 (아직 안 정했으면 "", 아무도 없으면 "none")
var dialogue_log: Array = []      # 지나간 대화 기록 [{ day, speaker, text, thought }] (BacklogPanel이 보여 줌)
const DIALOGUE_LOG_MAX := 400      # 이보다 많아지면 오래된 줄부터 버림 (저장 파일이 너무 커지지 않게)
var game_ending := ""             # "ends_game" 에피소드가 끝나 정해진 엔딩 id (그날 밤 뒤에 게임이 끝남)
var last_lesson_queued := false   # 방금 next_lesson()이 에피소드가 끼워 넣은 레시피였는지
var _lesson_index := 0
var _ignore_short_wait := false  # 빈 날 대책: 닷새 이하의 days_since 간격은 맞은 것으로 봄
var _ignore_wait := false         # 게임 끝 판단 때는 "며칠 지나야" 조건을 맞은 것으로 봄


func _ready() -> void:
	randomize()
	var recipe_data := _load_json(RECIPES_PATH)
	ingredients = recipe_data.get("ingredients", {})
	processes = recipe_data.get("processes", {})
	potions = recipe_data.get("potions", {})
	recipes = recipe_data.get("recipes", [])
	failed_potion_id = recipe_data.get("failed_potion", "murky")
	modifiers = recipe_data.get("modifiers", {})
	recipe_notes = recipe_data.get("notes", {})
	starting_recipes = recipe_data.get("starting_recipes", [])
	tool_prices = recipe_data.get("tool_prices", {})
	starting_gold = int(recipe_data.get("starting_gold", 0))
	decorations = recipe_data.get("decorations", {})

	var data := _load_json(EPISODES_PATH)
	characters = data.get("characters", {})
	recipe_order = data.get("recipe_order", [])
	lessons = data.get("lessons", {})
	scenes = data.get("scenes", {})
	tutorial = data.get("tutorial", {})
	endings = data.get("endings", {})
	side_per_day = int(data.get("side_per_day", 2))
	main_characters = data.get("main_characters", [])
	max_heavy = int(data.get("max_heavy", 2))
	gifts = data.get("gifts", {})
	if data.has("master_gifts") and not gifts.has("master"):
		gifts["master"] = data["master_gifts"]
	master_gifts = gifts.get("master", {})
	crisis_day = int(data.get("crisis_day", 25))
	for episode in data.get("episodes", []):
		var id: String = episode.get("id", "")
		episodes[id] = episode
		episode_ids.append(id)
	_validate()


func _load_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("데이터 파일을 열 수 없습니다: %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("JSON 형식이 올바르지 않습니다: %s" % path)
		return {}
	return parsed


## 데이터 실수 찾기: 조건에 쓴 레시피를 영영 배울 수 없으면 그 에피소드는 안 나옵니다.
func _validate() -> void:
	var teachable := starting_recipes.duplicate()
	teachable.append_array(recipe_order)
	for id in episode_ids:
		for visit in episodes[id].get("visits", []):
			if visit.has("teach_next"):
				teachable.append(visit["teach_next"])
	for id in episode_ids:
		var episode: Dictionary = episodes[id]
		var conds: Array = episode.get("requires", []).duplicate()
		for visit in episode.get("visits", []):
			conds.append_array(visit.get("requires", []))
			if not is_night_only(id) and not visit.get("night_scene", false) and not potions.has(base_of(visit.get("request", ""))):
				push_warning("%s: 없는 물약을 주문함 (%s)" % [id, visit.get("request", "")])
		for cond in conds:
			if cond.has("recipe") and not teachable.has(cond["recipe"]):
				push_warning("%s: 배울 수 없는 레시피를 조건으로 씀 (%s)" % [id, cond["recipe"]])
			for key in ["done", "not_done"]:
				if cond.has(key) and not episodes.has(cond[key]):
					push_warning("%s: 없는 에피소드를 조건으로 씀 (%s)" % [id, cond[key]])
			if cond.has("days_since") and not episodes.has(str(cond["days_since"]).split("=")[0]):
				push_warning("%s: 없는 에피소드를 조건으로 씀 (%s)" % [id, cond["days_since"]])


# ---------------------------------------------------------------- 제작

## 그릇(가마솥/증류기)과 그 그릇에서 한 작업 목록으로 만들어지는 물약 id를 돌려줍니다.
## 그릇과 작업 순서가 모두 맞아야 합니다.
## 레시피대로 다 한 뒤 마무리 한 단계를 더 했으면 "물약id:마무리id"를 돌려줌.
func brew(vessel: String, actions: Array) -> String:
	for recipe in recipes:
		if recipe.get("vessel", "") != vessel:
			continue
		var steps: Array = recipe.get("steps", [])
		var result: String = recipe.get("result", failed_potion_id)
		if steps == actions:
			return result
		if actions.size() == steps.size() + 1 and actions.slice(0, steps.size()) == steps:
			for mod_id in modifiers:
				if modifiers[mod_id].get("step", "") == actions[-1]:
					return "%s:%s" % [result, mod_id]
	return failed_potion_id


## "calm:thin" → "calm"
func base_of(potion_id: String) -> String:
	return potion_id.get_slice(":", 0)


## 레시피 책에 적힌 마무리인지 (그 마무리를 가르쳐 준 물약을 배웠거나,
## recipe_order에 "mod:마무리id"로 따로 적어 그 밤에 배웠으면)
func knows_modifier(mod_id: String) -> bool:
	if known_recipes.has("mod:" + mod_id):
		return true
	var taught_with: String = modifiers.get(mod_id, {}).get("taught_with", "")
	return taught_with != "" and known_recipes.has(taught_with)


## 밤 수업 하나의 이름. "mod:sweet" → "달콤한 마무리", 그 밖엔 물약 이름
func lesson_name(id: String) -> String:
	if id.begins_with("mod:"):
		var mod_id := id.substr(4)
		return "%s 마무리" % modifiers.get(mod_id, {}).get("name", mod_id)
	return potion_name(id)


## "add:moonherb" → "달빛풀 넣기", "add:moonherb:ground" → "빻은 달빛풀 넣기", "boil" → "끓이기"
func action_label(action: String) -> String:
	if action.begins_with("add:"):
		var parts := action.split(":")
		var name_text := ingredient_name(parts[1])
		if parts.size() > 2 and parts[2] == "ground":
			name_text = "빻은 " + name_text
		elif parts.size() > 2 and parts[2] == "roasted":
			name_text = "볶은 " + name_text
		return "%s 넣기" % name_text
	return process_name(action)


func ingredient_name(id: String) -> String:
	return ingredients.get(id, {}).get("name", id)


func process_name(id: String) -> String:
	return processes.get(id, {}).get("name", id)


## "calm" → "진정 물약", "calm:thin" → "묽은 진정 물약"
func potion_name(id: String) -> String:
	var base := base_of(id)
	var base_name: String = potions.get(base, {}).get("name", base)
	if id == base:
		return base_name
	var mod_id := id.get_slice(":", 1)
	return "%s %s" % [modifiers.get(mod_id, {}).get("name", mod_id), base_name]


func color_of(entry: Dictionary, fallback := Color.GRAY) -> Color:
	return Color.from_string(entry.get("color", ""), fallback)


func character_name(id: String) -> String:
	return characters.get(id, {}).get("name", id)


## 직함을 뗀 이름 ("고양이 수인 모험가 리냐" → "리냐"). "훔바바의 아버지"처럼 이름이 따로 없으면 그대로
func short_name(id: String) -> String:
	var full := character_name(id)
	if full.contains("의 "):
		return full
	return full.get_slice(" ", full.get_slice_count(" ") - 1)


# ---------------------------------------------------------------- 기억

func set_flag(flag: String) -> void:
	flags[flag] = true


func has_flag(flag: String) -> bool:
	return flags.has(flag)


## 대사 줄의 "if", "if_not" 조건을 확인. 문자열 하나 또는 목록 (목록이면 전부)
func check_line(line: Dictionary) -> bool:
	if line.has("if"):
		for flag in _as_list(line["if"]):
			if not has_flag(flag):
				return false
	if line.has("if_not"):
		for flag in _as_list(line["if_not"]):
			if has_flag(flag):
				return false
	return true


func _as_list(value: Variant) -> Array:
	return value if typeof(value) == TYPE_ARRAY else [value]


## 에피소드/방문의 requires 목록을 모두 만족하는지
func check_conditions(conds: Array, recipes_known: Array = []) -> bool:
	if recipes_known.is_empty():
		recipes_known = known_recipes
	for cond in conds:
		if cond.has("recipe") and not recipes_known.has(cond["recipe"]):
			return false
		if cond.has("done") and not finished.has(cond["done"]):
			return false
		if cond.has("not_done") and finished.has(cond["not_done"]):
			return false
		if cond.has("ending"):
			var parts: PackedStringArray = str(cond["ending"]).split("=")
			if parts.size() != 2 or finished.get(parts[0], "") != parts[1]:
				return false
		if cond.has("day_min") and day < int(cond["day_min"]) and not _ignore_wait:
			return false
		if cond.has("days_since") and not _days_since_ok(str(cond["days_since"])):
			return false
		if cond.has("flag") and not has_flag(cond["flag"]):
			return false
		if cond.has("not_flag") and has_flag(cond["not_flag"]):
			return false
		if cond.has("any"):
			var any_ok := false
			for sub in cond["any"]:
				if check_conditions([sub], recipes_known):
					any_ok = true
					break
			if not any_ok:
				return false
	return true


## "에피소드id=날수": 그 에피소드를 끝냈고, 끝낸 날로부터 그만큼 지났는지.
## 끝낸 날 기록이 없는 옛 저장 파일이면 지난 것으로 봄
func _days_since_ok(value: String) -> bool:
	var parts := value.split("=")
	if parts.size() != 2 or not finished.has(parts[0]):
		return false
	if _ignore_wait or (_ignore_short_wait and int(parts[1]) <= 5):
		return true
	var prefix := "%s_done_day_" % parts[0]
	for flag in flags:
		if str(flag).begins_with(prefix):
			return day - int(str(flag).substr(prefix.length())) >= int(parts[1])
	return true


# ---------------------------------------------------------------- 에피소드 진행

## 새 게임을 시작할 때 모든 진행 상태를 처음으로 되돌림
func reset_progress() -> void:
	flags.clear()
	known_recipes = starting_recipes.duplicate()
	day = 1
	active.clear()
	finished.clear()
	started.clear()
	teach_queue.clear()
	_lesson_index = 0
	gold = starting_gold
	owned.clear()
	gifts_given.clear()
	tonight_gift = ""
	pending_gifts.clear()
	gift_day = 0
	met.clear()
	crisis_owner = ""
	dialogue_log.clear()
	game_ending = ""


## 저장용: 진행 상태 전부를 Dictionary로 (SaveSystem이 JSON으로 씀).
## 날짜, 골드, 배운 레시피, 산 재료·도구, 진행 중·끝낸 에피소드와 결말, 기억(플래그),
## 스승님 수업 순서, 드린 선물, 지나간 대화 기록까지.
func to_save() -> Dictionary:
	return {
		"day": day,
		"gold": gold,
		"known_recipes": known_recipes.duplicate(),
		"flags": flags.keys(),
		"active": active.duplicate(true),
		"finished": finished.duplicate(),
		"started": started.keys(),
		"teach_queue": teach_queue.duplicate(),
		"owned": owned.keys(),
		"gifts_given": gifts_given.keys(),
		"tonight_gift": tonight_gift,
		"pending_gifts": pending_gifts.duplicate(true),
		"gift_day": gift_day,
		"met": met.keys(),
		"crisis_owner": crisis_owner,
		"dialogue_log": dialogue_log.duplicate(true),
		"game_ending": game_ending,
	}


## 불러오기: to_save()로 만든 Dictionary를 되돌림.
## JSON을 거치면 숫자가 float가 되므로 int로 바꿔 둠. 데이터에서 사라진 에피소드는 건너뜀.
func from_save(data: Dictionary) -> void:
	reset_progress()
	day = int(data.get("day", 1))
	gold = int(data.get("gold", starting_gold))
	known_recipes = Array(data.get("known_recipes", starting_recipes)).duplicate()
	for flag in data.get("flags", []):
		flags[str(flag)] = true
	for entry in data.get("active", []):
		var id := str(entry.get("id", ""))
		if not episodes.has(id):
			continue
		var visit := int(entry.get("visit", 0))
		if visit >= episodes[id].get("visits", []).size():
			continue
		active.append({ "id": id, "visit": visit, "next_day": int(entry.get("next_day", day)) })
	var done: Dictionary = data.get("finished", {})
	for id in done:
		finished[str(id)] = str(done[id])
	for id in data.get("started", []):
		started[str(id)] = true
	teach_queue = Array(data.get("teach_queue", [])).duplicate()
	_lesson_index = 0  # 저장하지 않음. 배운 것은 next_lesson이 건너뜀. 저장한 뒤 가르치는 순서가 바뀌어도 빠지는 수업이 없게 처음부터 훑음
	for id in data.get("owned", []):
		owned[str(id)] = true
	for id in data.get("gifts_given", []):
		gifts_given[str(id)] = true
	tonight_gift = str(data.get("tonight_gift", ""))
	var pending: Dictionary = data.get("pending_gifts", {})
	for who in pending:
		pending_gifts[str(who)] = Array(pending[who]).map(func(g): return str(g))
	gift_day = int(data.get("gift_day", 0))
	if data.has("met"):
		for who in data["met"]:
			met[str(who)] = true
	else:
		_guess_met()  # 예전 저장 파일: 다녀간 방문과 이미 산 선물로 짐작
	crisis_owner = str(data.get("crisis_owner", ""))
	game_ending = str(data.get("game_ending", ""))
	for entry in data.get("dialogue_log", []):  # 예전 저장 파일엔 없음 → 빈 기록
		if entry is Dictionary:
			dialogue_log.append({ "day": int(entry.get("day", 0)), "speaker": str(entry.get("speaker", "")),
				"text": str(entry.get("text", "")), "thought": bool(entry.get("thought", false)) })



## 대화창이 한 줄을 보여 줄 때마다 부름 (대화 기록 창용)
func log_line(speaker: String, text: String, thought: bool) -> void:
	dialogue_log.append({ "day": day, "speaker": speaker, "text": text, "thought": thought })
	if dialogue_log.size() > DIALOGUE_LOG_MAX:
		dialogue_log = dialogue_log.slice(dialogue_log.size() - DIALOGUE_LOG_MAX)


## 아침마다 부름. 모자란 사이드 자리를 채우고, 손님 없는 날을 막음. 같은 날 다시 불러도 결과가 같음.
func fill_slots() -> void:
	_fill_main()
	_fill_side()
	_avoid_empty_day()


## 사이드: 오늘 올 사이드 손님이 side_per_day보다 적으면, 모자란 만큼 새 이야기를 오늘 시작.
## 방문 사이가 모두 이틀이라, 오늘 시작한 이야기는 이틀마다 같은 자리에 옴 (홀수 날 둘, 짝수 날 둘)
func _fill_side() -> void:
	while _side_today() < side_per_day:
		var pool := _eligible_episodes(known_recipes)
		if pool.is_empty() and finale_day() > 0 and day + 6 >= finale_day():
			# 끝 무렵: 4회짜리(이틀 간격, 이레)가 마지막 날 전에 못 끝나서 자리가 비면 대비용으로 채움
			pool = _eligible_episodes(known_recipes, true)
		if pool.is_empty():
			return
		var urgent := pool.filter(func(id): return bool(episodes[id].get("urgent", false)))
		_start_episode(_pick(urgent if not urgent.is_empty() else pool))


## 메인: 날짜표대로. 일상은 start_day에 시작, 위기는 crisis_day에 한 사람 것만
func _fill_main() -> void:
	for id in episode_ids:
		var episode: Dictionary = episodes[id]
		if episode.get("main_part", "") == "daily" and not started.has(id) and int(episode.get("start_day", 0)) <= day:
			_start_episode(id)
	if crisis_owner == "" and day >= crisis_day and has_crisis_episodes():
		_choose_crisis()


func has_crisis_episodes() -> bool:
	for id in episode_ids:
		if episodes[id].get("main_part", "") == "crisis":
			return true
	return false


func _choose_crisis() -> void:
	var best := []
	var best_count := -1
	for id in episode_ids:
		var episode: Dictionary = episodes[id]
		if episode.get("main_part", "") != "crisis":
			continue
		var who: String = episode.get("owner", "")
		if not crisis_open(who):
			continue
		var count := gift_count(who)
		if count > best_count:
			best = [id]
			best_count = count
		elif count == best_count:
			best.append(id)
	if best.is_empty():
		crisis_owner = "none"
		set_flag("crisis_none")
		if endings.has("bad"):
			game_ending = "bad"
		return
	var pick: String = best[randi() % best.size()]
	crisis_owner = episodes[pick].get("owner", "")
	set_flag("crisis_%s" % crisis_owner)
	_start_episode(pick)


## 그 사람의 위기로 갈 수 있는지
func crisis_open(who: String) -> bool:
	if main_failures(who) >= 2:
		return false
	if who == "master":
		if gift_count("master") < 1:
			return false
		for id in episode_ids:
			var episode: Dictionary = episodes[id]
			if episode.get("main_part", "") == "daily" and episode.get("owner", "") != "master" and not finished.has(id):
				return false
	return true


## 메인 이야기에서 그 사람 본인이 손님으로 와서 아예 맞지 않는 약(실패 반응)을 받은 횟수
func main_failures(who: String) -> int:
	var count := 0
	for id in episode_ids:
		if not is_main(id):
			continue
		var visits: Array = episodes[id].get("visits", [])
		for n in visits.size():
			if visits[n].get("character", "") == who and has_flag("%s_%d_failed" % [id, n + 1]):
				count += 1
	return count


## 위기의 마지막 방문이 오는 날 (위기가 진행 중이 아니면 0). 메인은 당겨지지 않아 날짜가 정해져 있음
func finale_day() -> int:
	for entry in active:
		if episodes[entry["id"]].get("main_part", "") == "crisis":
			var days := _visit_days(entry["id"], int(entry["visit"]), int(entry["next_day"]))
			return int(days[-1])
	return 0


## 오늘 시작하면 위기의 마지막 날 전에 끝나는지 (위기가 없으면 언제나 true).
## 대비용은 방문 하나하나가 따로 끝나는 이야기라 첫 방문만 그 전이면 됨 (뒷 방문이 마지막 날에 걸리면 안 옴)
func _ends_before_finale(id: String) -> bool:
	var last := finale_day()
	if last == 0:
		return true
	var days := _visit_days(id, 0, day)
	if is_reserve(id):
		return int(days[0]) < last
	return int(days[-1]) < last


## 위기 이야기에서 맞지 않는 약을 준 횟수 (실패 반응 + "miss" 특별 반응)
func crisis_misses(id: String) -> int:
	var count := 0
	for n in episodes[id].get("visits", []).size():
		if has_flag("%s_%d_failed" % [id, n + 1]) or has_flag("%s_%d_miss" % [id, n + 1]):
			count += 1
	return count


func _side_today() -> int:
	return today_visits().filter(func(item): return not is_main(item["entry"]["id"])).size()


func is_main(episode_id: String) -> bool:
	for who in episodes.get(episode_id, {}).get("characters", []):
		if main_characters.has(who):
			return true
	return false


## 에피소드의 from_visit 방문이 first_day에 온다면, 남은 방문들이 오는 날짜 목록
func _visit_days(episode_id: String, from_visit: int, first_day: int) -> Array:
	var visits: Array = episodes[episode_id].get("visits", [])
	var days := [first_day]
	for n in range(from_visit + 1, visits.size()):
		days.append(int(days[-1]) + int(visits[n].get("after_days", 1)))
	return days


## 사이드 에피소드는 레시피를 시작할 때 다 알 필요 없이, 그 약을 주문하는 방문 날까지 배우면 됨.
## 지금 아는 것에 그때까지 배울 것을 더해 돌려줌. 제때 못 배우는 약이 있으면 빈 배열 (아직 시작하지 않음)
func _recipes_in_time(id: String, recipes_known: Array) -> Array:
	var learn_day := _learn_days()
	var days := _visit_days(id, 0, day)
	var visits: Array = episodes[id].get("visits", [])
	var known := recipes_known.duplicate()
	for n in visits.size():
		for recipe in _visit_recipes(visits[n]):
			if known.has(recipe) or not learn_day.has(recipe):
				continue  # 아는 것, 또는 이야기 안에서 배우는 것(망각)
			if int(learn_day[recipe]) > int(days[n]):
				return []
			known.append(recipe)
	return known


## 그 방문을 맞으려면 알아야 하는 레시피 (주문한 약 + 방문 조건)
func _visit_recipes(visit: Dictionary) -> Array:
	var result := [base_of(visit.get("request", ""))]
	for cond in visit.get("requires", []):
		if cond.has("recipe"):
			result.append(cond["recipe"])
	return result


## 앞으로 밤마다 배울 레시피 -> 쓸 수 있게 되는 날.
## 이야기에서 끼어드는 수업(망각)이 아직 남았으면 하루 늦게 잡음
func _learn_days() -> Dictionary:
	var result := {}
	var next := day + 1
	for id in teach_queue:
		if not known_recipes.has(id):
			result[id] = next
			next += 1
	for entry in active:
		for n in range(int(entry["visit"]), episodes[entry["id"]].get("visits", []).size()):
			if episodes[entry["id"]]["visits"][n].has("teach_next"):
				next += 1
	for n in range(_lesson_index, recipe_order.size()):
		if not known_recipes.has(recipe_order[n]):
			result[recipe_order[n]] = next
			next += 1
	return result


## 오늘 카운터에 올 손님이 없으면 순서대로 하나를 오게 함 (맨 위 '손님 없는 날' 설명)
func _avoid_empty_day() -> void:
	if day == 1 or day == finale_day() or not today_visits().is_empty():
		return
	# 1) 기다리는 손님 당기기
	if _pull_waiting(false):
		return
	# 2) 앞 에피소드 뒤 며칠 기다리는 후속 에피소드를 그 기다림 없이 오늘 시작 (닷새 이하 간격만)
	_ignore_short_wait = true
	var early := _eligible_episodes(known_recipes)
	_ignore_short_wait = false
	if not early.is_empty():
		_start_episode(_pick(early))
		if not today_visits().is_empty():
			return
	# 3) 대비용 에피소드 하나
	var spare := _eligible_episodes(known_recipes, true)
	if not spare.is_empty():
		_start_episode(spare[0])
		if not today_visits().is_empty():
			return
	# 4) 날짜에 기대는 방문까지
	_pull_waiting(true)


## 며칠 뒤 오기로 한 손님 중 가장 먼저 올 손님을 오늘로. 당겼으면 true
func _pull_waiting(include_fixed: bool) -> bool:
	var best: Dictionary = {}
	for entry in active:
		if is_night_only(entry["id"]) or is_main(entry["id"]) or int(entry["next_day"]) <= day:
			continue  # 메인은 날짜표대로라 당기지 않음
		var visit: Dictionary = episodes[entry["id"]]["visits"][entry["visit"]]
		if visit.get("fixed_wait", false) and not include_fixed:
			continue
		if not check_conditions(visit.get("requires", [])):
			continue
		if best.is_empty() or int(entry["next_day"]) < int(best["next_day"]):
			best = entry
	if best.is_empty():
		return false
	best["next_day"] = day
	return true


func _start_episode(id: String) -> void:
	active.append({ "id": id, "visit": 0, "next_day": day })
	started[id] = true
	for flag in episodes[id].get("start_flags", []):
		set_flag(flag)


## 이 방문이 밤 장면인지 (에피소드 전체가 night_only이거나, 방문에 "night_scene": true)
func _is_night_visit(entry: Dictionary) -> bool:
	if is_night_only(entry["id"]):
		return true
	var visits: Array = episodes[entry["id"]].get("visits", [])
	return int(entry["visit"]) < visits.size() and bool(visits[int(entry["visit"])].get("night_scene", false))


func is_night_only(episode_id: String) -> bool:
	return bool(episodes.get(episode_id, {}).get("night_only", false))


func is_reserve(episode_id: String) -> bool:
	return bool(episodes.get(episode_id, {}).get("reserve", false))


## 지금 시작할 수 있는 사이드 에피소드 id 목록 (reserves=true면 대비용만, 아니면 대비용 빼고)
func _eligible_episodes(recipes_known: Array, reserves := false) -> Array:
	var busy_characters := []
	var heavy_count := 0
	for entry in active:
		var running: Dictionary = episodes[entry["id"]]
		busy_characters.append_array(running.get("characters", []))
		if running.get("heavy", false):
			heavy_count += 1
	var pool := []
	for id in episode_ids:
		if started.has(id) or is_main(id) or is_reserve(id) != reserves:
			continue
		var episode: Dictionary = episodes[id]
		if not _ends_before_finale(id):
			continue
		var recipes_then := _recipes_in_time(id, recipes_known)
		if recipes_then.is_empty() or not check_conditions(episode.get("requires", []), recipes_then):
			continue
		if episode.get("heavy", false) and heavy_count >= max_heavy:
			continue
		var overlap := false
		for who in episode.get("characters", []):
			if busy_characters.has(who):
				overlap = true
		if not overlap:
			pool.append(id)
	return pool


## 후속 에피소드(앞 에피소드를 끝내야 열리는 것: done / ending / days_since 조건)는
## 조건이 맞으면 추첨보다 먼저 뽑힘. 너무 바로 이어지지 않게 후속엔 days_since로 간격을 둠.
func is_followup(episode_id: String) -> bool:
	return _has_prior_cond(episodes.get(episode_id, {}).get("requires", []))


func _has_prior_cond(conds: Array) -> bool:
	for cond in conds:
		if cond.has("done") or cond.has("ending") or cond.has("days_since"):
			return true
		if cond.has("any") and _has_prior_cond(cond["any"]):
			return true
	return false


## 후속이 있으면 후속 중에서, 없으면 전체에서 랜덤
func _pick(pool: Array) -> String:
	var followups := pool.filter(func(id): return is_followup(id))
	if not followups.is_empty():
		pool = followups
	return pool[randi() % pool.size()]


## 오늘 찾아오는 방문 목록 (순서는 랜덤). 방문 조건이 안 맞는 손님은 오늘 오지 않음.
## night=true면 카운터 손님 대신, 오늘 밤 장면에서 진행할 밤 장면 에피소드의 방문 목록.
## 각 항목: { entry, episode, visit, id }
func today_visits(night := false) -> Array:
	var result := []
	for entry in active:
		if int(entry["next_day"]) > day:
			continue
		if _is_night_visit(entry) != night:
			continue
		if day == finale_day() and episodes[entry["id"]].get("main_part", "") != "crisis":
			continue  # 마지막 날엔 그 사람 이야기만
		var episode: Dictionary = episodes[entry["id"]]
		var visit: Dictionary = episode["visits"][entry["visit"]]
		if not check_conditions(visit.get("requires", [])):
			continue
		if not is_main(entry["id"]) and not known_recipes.has(base_of(visit.get("request", ""))):
			continue  # 아직 못 배운 약이면 배운 날에 옴
		result.append({
			"entry": entry,
			"episode": episode,
			"visit": visit,
			"id": "%s_%d" % [entry["id"], int(entry["visit"]) + 1],
		})
	result.shuffle()
	return result


## 물약을 건네고 반응이 끝난 뒤 부름.
## ending이 정해졌으면 그 결말을 기억함(<에피소드id>_end_<결말> 플래그는 main.gd가 건넬 때 세움).
## 결말이 중간 방문에서 정해져도 에피소드는 남은 방문까지 이어지고, 마지막 방문 뒤 그 결말로 끝남.
func complete_visit(item: Dictionary, ending: String) -> void:
	var entry: Dictionary = item["entry"]
	var episode: Dictionary = item["episode"]
	var visit: Dictionary = item["visit"]
	if visit.has("teach_next"):
		teach_queue.append(visit["teach_next"])
	entry["visit"] = int(entry["visit"]) + 1
	var visits: Array = episode.get("visits", [])
	if int(entry["visit"]) >= visits.size():
		_finish_episode(entry, ending if ending != "" else _resolve_ending(episode))
		return
	entry["next_day"] = day + int(visits[entry["visit"]].get("after_days", 1))


## 마지막 방문까지 마쳤을 때, endings 목록에서 조건(if/if_not)이 맞는 첫 결말
func _resolve_ending(episode: Dictionary) -> String:
	# 중간 방문에서 이미 정해진 결말이 있으면 그것
	for ending in episode.get("endings", []):
		if has_flag("%s_end_%s" % [episode.get("id", ""), ending.get("id", "")]):
			return ending.get("id", "done")
	for ending in episode.get("endings", []):
		if check_line(ending):
			return ending.get("id", "done")
	return "done"


func _finish_episode(entry: Dictionary, ending: String) -> void:
	var id: String = entry["id"]
	finished[id] = ending
	set_flag("%s_done" % id)
	var visits: Array = episodes[id].get("visits", [])
	for n in range(visits.size()):
		if has_flag("%s_%d_failed" % [id, n + 1]):
			set_flag("%s_had_failure_%s" % [id, visits[n].get("character", "")])
	set_flag("%s_end_%s" % [id, ending])
	set_flag("%s_done_day_%d" % [id, day])
	active.erase(entry)
	var ends: Variant = episodes[id].get("ends_game", "")
	if typeof(ends) == TYPE_DICTIONARY:
		ends = ends.get(ending, ends.get("*", ""))
	if episodes[id].get("main_part", "") == "crisis" and crisis_misses(id) >= crisis_miss_limit:
		set_flag("%s_bitter" % id)
		var bitter := str(endings.get(str(ends), {}).get("bitter", ""))
		if bitter != "":
			ends = bitter
	if str(ends) != "" and game_ending == "":
		game_ending = str(ends)


## 오늘 밤 가르칠 레시피 (없으면 ""). 에피소드가 끼워 넣은 것이 먼저.
func next_lesson() -> String:
	last_lesson_queued = false
	while not teach_queue.is_empty():
		var queued: String = teach_queue.pop_front()
		if not known_recipes.has(queued):
			last_lesson_queued = true
			return queued
	while _lesson_index < recipe_order.size():
		var next: String = recipe_order[_lesson_index]
		_lesson_index += 1
		if not known_recipes.has(next):
			return next
	return ""


func learn_recipe(potion_id: String) -> void:
	if not known_recipes.has(potion_id):
		known_recipes.append(potion_id)


## 엔딩이 정해졌거나, 진행 중인 것도 없고 앞으로 레시피를 다 배워도 시작할 에피소드가 없으면 끝
func is_game_over() -> bool:
	if game_ending != "":
		return true
	if not active.is_empty():
		return false
	if crisis_owner == "" and has_crisis_episodes():
		return false  # 메인 일상이 남았거나 아직 위기 전
	var all_recipes := known_recipes.duplicate()
	all_recipes.append_array(recipe_order)
	all_recipes.append_array(teach_queue)
	_ignore_wait = true
	var none_left := _eligible_episodes(all_recipes).is_empty()
	_ignore_wait = false
	return none_left


# ---------------------------------------------------------------- 장터 (재료/도구는 소모되지 않음)

## 재료 값. 0이면 처음부터 선반에 있는 재료.
func ingredient_price(id: String) -> int:
	return int(ingredients.get(id, {}).get("price", 0))


func has_ingredient(id: String) -> bool:
	return ingredient_price(id) == 0 or owned.has(id)


func has_tool(id: String) -> bool:
	return not tool_prices.has(id) or owned.has(id)


## 재료나 도구를 삼. 한 번 사면 계속 쓸 수 있음. 성공하면 true.
func buy(id: String, price: int) -> bool:
	if owned.has(id) or gold < price:
		return false
	gold -= price
	owned[id] = true
	return true


# ---------------------------------------------------------------- 장식품
# 장터 잡화점에서 사는, 쓸모는 없는 물건. 산 것은 카운터에 놓임 (owned에 저장되므로 저장 파일도 그대로).

func owned_decorations() -> Array:
	var result := []
	for id in decorations:
		if owned.has(id):
			result.append(id)
	return result


## 손님이 만들어 준 장식품을 공방에 놓음 (방문의 "give_decoration")
func give_decoration(id: String) -> void:
	if decorations.has(id):
		owned[id] = true


## 손님이 산 장식품을 알아보는 한마디. 인물마다 장식품 하나에 한 번만 (플래그 deco_<장식품>_seen_<인물>).
## 할 말이 없으면 빈 배열
func take_decoration_remark(character: String) -> Array:
	var pool := []
	for id in owned_decorations():
		var remarks: Dictionary = decorations[id].get("remarks", {})
		if remarks.has(character) and not has_flag("deco_%s_seen_%s" % [id, character]):
			pool.append(id)
	if pool.is_empty():
		return []
	var pick: String = pool[randi() % pool.size()]
	set_flag("deco_%s_seen_%s" % [pick, character])
	return decorations[pick]["remarks"][character].duplicate()


# ---------------------------------------------------------------- 선물
# 저녁 장터에서 하루에 하나. 스승님 것은 그날 밤, 다른 사람 것은 그 사람이 다음에 손님으로 왔을 때 건넴.
# 위기가 정해지면(crisis_day) 더는 팔지 않음. 누구의 위기로 갈지는 산 선물 수로 정함.

## 선물을 살 수 있는 사람 순서 (스승님 먼저, 그다음 main_characters 순).
## 아직 한 번도 만나지 않은 사람 것은 장터에 나오지 않음
func gift_people() -> Array:
	var result := []
	if gifts.has("master"):
		result.append("master")
	for who in main_characters:
		if gifts.has(who) and not result.has(who) and has_met(who):
			result.append(who)
	return result


## 그 사람을 손님으로 한 번이라도 만났는지. 스승님은 처음부터 함께 있으니 늘 true
func has_met(who: String) -> bool:
	return who == "master" or met.has(who)


## 손님이 문을 열고 들어올 때 부름
func meet(who: String) -> void:
	if who != "":
		met[who] = true


## 예전 저장 파일엔 met이 없음: 다녀간 방문(<에피소드>_<n>_visited, 끝낸 에피소드)과 이미 산 선물로 채움
func _guess_met() -> void:
	for id in episodes:
		var visits: Array = episodes[id].get("visits", [])
		for n in visits.size():
			if finished.has(id) or has_flag("%s_%d_visited" % [id, n + 1]):
				meet(str(visits[n].get("character", "")))
	for who in gifts:
		for id in gifts[who]:
			if gift_bought(id):
				meet(str(who))


## 오늘 저녁 선물을 살 수 있는지. 하루에 하나. 스승님 것은 밤 장면 에피소드가 있는 밤엔 안 됨 (그 이야기만)
func can_buy_gift(who := "master") -> bool:
	if game_ending != "" or crisis_owner != "" or gift_day == day or not has_met(who):
		return false
	if who == "master":
		return tonight_gift == "" and today_visits(true).is_empty()
	return true


func bought_gift_today() -> bool:
	return gift_day == day


func gift_bought(id: String) -> bool:
	if gifts_given.has(id) or tonight_gift == id:
		return true
	for who in pending_gifts:
		if pending_gifts[who].has(id):
			return true
	return false


## 그 사람에게 산 선물 수 (아직 못 건넨 것 포함)
func gift_count(who: String) -> int:
	var count := 0
	for id in gifts.get(who, {}):
		if gift_bought(id):
			count += 1
	return count


func buy_gift(id: String, who := "master") -> bool:
	if not can_buy_gift(who) or gift_bought(id) or not gifts.get(who, {}).has(id):
		return false
	var price := int(gifts[who][id].get("price", 0))
	if gold < price:
		return false
	gold -= price
	gift_day = day
	if who == "master":
		tonight_gift = id
	else:
		if not pending_gifts.has(who):
			pending_gifts[who] = []
		pending_gifts[who].append(id)
	return true


## 선물을 건네는 지문. "{name_eul}"을 선물 이름과 을/를로 바꿈
## (받는 사람이 물건 이름을 말하지 않아도 무엇을 줬는지 알 수 있게)
func _gift_intro(scene_id: String, gift: Dictionary) -> Array:
	var gift_name := str(gift.get("name", ""))
	var result := []
	for line in scenes.get(scene_id, []):
		var copy: Dictionary = line.duplicate()
		copy["text"] = str(copy.get("text", "")).replace("{name_eul}", gift_name + _eul(gift_name))
		result.append(copy)
	return result


## 받침이 있으면 "을", 없으면 "를"
func _eul(word: String) -> String:
	if word.is_empty():
		return "를"
	var code := word.unicode_at(word.length() - 1)
	if code >= 0xAC00 and code <= 0xD7A3 and (code - 0xAC00) % 28 != 0:
		return "을"
	return "를"


## 밤에 스승님께 선물을 드릴 때의 대사
func give_tonight_gift() -> Array:
	if tonight_gift == "":
		return []
	var lines: Array = _gift_intro("gift_give", master_gifts.get(tonight_gift, {}))
	lines.append_array(master_gifts.get(tonight_gift, {}).get("lines", []))
	gifts_given[tonight_gift] = true
	set_flag("gift_%s" % tonight_gift)
	tonight_gift = ""
	return lines


func has_pending_gift(who: String) -> bool:
	return not pending_gifts.get(who, []).is_empty()


## 손님으로 온 그 사람에게 선물 하나를 건넬 때의 대사 (한 번 방문에 하나)
func give_pending_gift(who: String) -> Array:
	if not has_pending_gift(who):
		return []
	var id: String = pending_gifts[who].pop_front()
	var lines: Array = _gift_intro("gift_give_counter", gifts.get(who, {}).get(id, {}))
	lines.append_array(gifts.get(who, {}).get(id, {}).get("lines", []))
	gifts_given[id] = true
	set_flag("gift_%s" % id)
	return lines
