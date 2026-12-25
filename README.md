# Dreamscape SPAT Tools

REAPER 7과 FLUX SPAT Revolution Send용 스크립트 세 가지를 독립 패키지로 설치합니다. 패키지 v1.0.0에는 기존 SPAT 도구 v1.1.0이 들어 있습니다.

![Spat Overview, Spat Lanes, Spat Set Send Names](icons/preview.png)

| 툴바 버튼 | 기능 |
|---|---|
| Spat Overview | 프로젝트의 Send 상태를 점검하고 리포트를 내보냅니다. |
| Spat Lanes | 선택한 트랙의 오토메이션 레인을 일괄 표시하거나 숨깁니다. |
| Spat Set Send Names | 선택한 ToSpat 트랙의 이름에서 Send 플러그인 Name을 채웁니다. |

## 설치

1. [ZIP 다운로드](https://github.com/dreamscapeaudio2023-star/spat-tools/archive/refs/heads/main.zip) 후 압축을 풉니다.
2. REAPER에서 **Actions → Show action list → New action → Load ReaScript**로 `Dreamscape_SPAT_Tools_Install.lua`를 불러옵니다.
3. SPAT 도구 창을 닫고 설치기를 실행해 OK를 누릅니다. 작업을 저장한 뒤 REAPER를 재시작합니다. 재시작 전에는 툴바를 편집하지 마세요.
4. ReaVolution의 M / S 툴바 또는 Main toolbar에 버튼 3개가 표시됩니다. 기본 툴바만 있으면 Floating toolbar 1을 확인하세요.

새 설치 경로는 REAPER 리소스의 `Scripts/Dreamscape SPAT Tools/`입니다. 예전 통합 설치기에 포함됐던 스크립트가 있으면 단축키 유지를 위해 해당 경로에서 업데이트합니다. 툴바 설정은 변경 전 `reaper-menu.ini.dreamscape-spat-backup`에 최초 한 번 백업합니다.

[REAPER Tools](https://github.com/dreamscapeaudio2023-star/reaper-tools)는 별도로 설치할 수 있습니다. ReaVolution 라우팅 시 Name과 색을 자동으로 넣는 패치는 REAPER Tools에서 관리합니다. 이 설치기는 라우팅 스크립트를 수정하지 않습니다.

[상세 사용법](spat/README.md) · [HTML 매뉴얼](MANUAL.html)

공연 중에는 Overview를 닫고 Fix names 및 Set Send Names를 실행하지 마세요.

## 새 도구 추가 규칙

모든 사용자 액션에 전용 툴바 버튼과 고유한 아이콘을 함께 추가합니다. 설치기 FILES 목록에 src, toolbar, icon을 지정하고, `icons/make_icons.py`에 도안을 추가한 뒤 Pillow로 실행합니다. 생성된 기본·150%·200% PNG와 미리보기를 함께 커밋합니다. `python3 check_toolbar.py`로 누락과 중복을 검사합니다.
