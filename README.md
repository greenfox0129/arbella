# 아르벨라

중세 판타지 연금공방을 맡아, 찾아오는 손님들의 이야기를 듣고 물약을 만들어 건네는 2D 비주얼 노벨풍 게임입니다.

- 낮에는 공방을 열고 손님의 이야기를 듣습니다. 대화에 선택지는 없고, 어떤 물약을 건넬지가 플레이어의 대답입니다.
- 선반에서 재료를 꺼내고 도구를 골라 쓰고, 끓이거나 증류해서 물약을 만듭니다.
- 밤에는 스승님에게 새 레시피를 배웁니다.

## 실행하기 (Windows)

[Releases](../../releases)에서 zip을 받아 압축을 풀고 `Arbella.exe`를 실행하세요. 설치는 필요 없습니다.
서명하지 않은 실행파일이라 Windows SmartScreen 경고가 나올 수 있습니다.

## 개발 환경

Godot 4.7 (Compatibility 렌더러). `project.godot`을 Godot에서 열면 됩니다.

실행파일 내보내기 (`build/windows` 폴더를 먼저 만들고, 같은 버전의 내보내기 템플릿이 있어야 합니다):

```
godot --headless --export-release "Windows Desktop" build/windows/Arbella.exe
```

## 크레딧

### 그림
초록여우 (캐릭터 그림·엔딩 그림, NovelAI로 생성)

Claude (연금 작업대 그림. 카운터·공방 배경, 작업대의 재료·도구·레시피 책 그림은 NovelAI로 생성)

### 배경음악

"Teller of the Tales" Kevin MacLeod (incompetech.com)
Licensed under Creative Commons: By Attribution 4.0 License
http://creativecommons.org/licenses/by/4.0/

"Midnight Tale" Kevin MacLeod (incompetech.com)
Licensed under Creative Commons: By Attribution 4.0 License
http://creativecommons.org/licenses/by/4.0/

"The Parting" Kevin MacLeod (incompetech.com)
Licensed under Creative Commons: By Attribution 4.0 License
http://creativecommons.org/licenses/by/4.0/

아래 곡은 CC0입니다 (opengameart.org).

- "Medieval: Exploration", "Medieval: Market Day" (RandomMind)
- "Calm fireplace guitar song" (ShggothSlave)
- "End of the trip" (Komiku)
- "Long Winter" (Indieteur)

### 효과음 (모두 CC0)

- Kenney (kenney.nl): RPG Audio, Impact Sounds, UI Audio, Interface Sounds
- PWL: Bell Dings/Chimes
- TinyWorlds: Boiling Water Loops
- BMacZero: Bubble Sound Effects
- AntumDeluge: Scrapes
- Vehicle (Jan Schupke): Fantasy Sound Effects (Tinysized SFX)

파일별 출처는 [배경음악 출처](asset/bgm/CREDITS.md)와 [효과음 출처](asset/sfx/CREDITS.md)에 있습니다.

### 엔진
[Godot Engine](https://godotengine.org) (MIT License, https://godotengine.org/license)
