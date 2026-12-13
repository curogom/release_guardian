# 릴리스 가디언

**여섯 진입구에서 오류가 몰려온다.** 세 길목에 테스트, 코드 리뷰, 샌드박스 포탑을 배치해 세 웨이브 동안 중앙의 릴리스 캡슐을 지키는 Flutter 디펜스 게임이다. 전투에서 빌런을 만나고 차단하면, 버그 도감에서 모티브가 된 Flutter 이슈를 열어 볼 수 있다.

**[브라우저에서 바로 플레이](https://curogom.github.io/release_guardian/)**

![빠른 훈련에서 테스트 포탑이 회귀 오류의 약점을 맞히는 장면](docs/visual-evidence/polish-desktop-combat.png)

[모바일 세로 전투](docs/visual-evidence/polish-mobile-combat.png) · [모바일 가로 전투](docs/visual-evidence/polish-landscape-combat.png)

## 로컬 실행

Flutter **3.50.1**을 FVM으로 고정했다. Flutter 공식 Material UI 패키지를 사용하며 별도 계정, API 키, 백엔드는 필요 없다.

```sh
cd ~/dev/release_guardian
fvm flutter pub get
fvm flutter run -d chrome
```

macOS 네이티브에서 실행하려면 Xcode 설정이 된 Mac에서 `fvm flutter run -d macos`를 사용한다.

## 플레이

- 오류에는 상대하기 좋은 도구가 있다. 회귀 오류에는 **테스트**, 로직 누락에는 **코드 리뷰**, 환경·설정 오류에는 **샌드박스**.
- 포탑을 고르고 세 길 중 하나의 배치 칸을 눌러 설치한다. 작전에서는 포탑을 교체하거나 철거하면 설치·강화에 쓴 크레딧의 절반을 돌려받는다.
- 적은 여섯 진입구에서 나와 세 길목을 따라 중앙의 릴리스 캡슐로 접근한다. 포탑은 같은 길의 몬스터를 향해 투사체를 쏜다.
- 명중하면 약점·저항과 피해량이 잠깐 표시되고, 몬스터가 파괴된 자리에 파편이 남는다. 적이 본부에 도착하면 전장 가장자리가 붉게 밝아진다.
- 오류가 끝까지 지나가면 안정성이 깎인다. 안정성을 남겨 세 웨이브를 버티면 승리하고, 0이 되면 릴리스를 보류한다. 웨이브가 바뀌면 자동으로 대기한다. 일시정지 중에도 도구를 배치할 수 있다.
- 첫 출격은 **빠른 훈련**을 거쳐 **첫 배포**로 이어진다. 작전 맵에서 **입문**(본부 10, 느리고 약한 적), **표준**(본부 8), **하드코어**(본부 6, 빠르고 강한 적)를 고른다. 어느 난이도에서든 작전을 클리어하면 다음 작전이 열리고, 최고 기록은 난이도별로 저장된다.
- **전술 관리**에서 포탑을 최대 Lv.3까지 강화하거나 철거할 수 있다. 적이 있는 길에 **핫픽스**를 쓰면 6크레딧을 소비해 1배속 기준 2초 동안 이동을 늦춘다.
- **전투 결과**에서 등급, 점수, 차단 수, 남은 무결성, 소비 크레딧을 확인한다. 패배하면 마지막으로 통과한 오류와 경로를 알려준다. 같은 작전에 재도전하거나 스테이지 목록과 메인으로 돌아갈 수 있다.
- 첫 조작 뒤 배경음과 효과음이 재생된다. 스피커 버튼에서 음소거와 두 음량을 조절할 수 있다. **모션 줄이기**는 전투 애니메이션을 줄이며 사운드 설정은 별도로 적용된다.
- **설정**에서 1배속·2배속을 고르거나 튜토리얼을 초기화할 수 있다. 게임 기록, 해금, 설정은 이 기기에 저장한다.

키보드로는 `1/2/3`으로 포탑 선택, `Q/W/E` 또는 `A/S/D`로 각 길에 배치, `Space`로 시작·일시정지·계속, `R`로 재시작, `M`으로 음소거, `F`로 배속을 전환한다. 타이틀의 **상성 도감**에서도 확인할 수 있다.

게임 속 오류와 릴리스는 모두 가상이다. 외부 서비스나 실제 배포에 연결되지 않는다.

## 검증

```sh
fvm flutter analyze
fvm flutter test
fvm flutter build web --release --no-web-resources-cdn
```

- [시나리오와 20초 소개](docs/SCENARIO.md)
- [출시 빌드, GitHub Pages, macOS 서명·공증](docs/RELEASE.md)
- `lib/engine/guard_game.dart`: 결정론적 게임 규칙과 틱별 전투 이벤트
- `lib/engine/stage_catalog.dart`: 스테이지별 웨이브 문구, 적 조합과 진입 규칙
- `lib/state/guard_controller.dart`: 게임 세션, 타이머, 일시정지, 도구 선택
- `lib/ui/`: 화면, 위젯, 테마. 앱 진입점은 `lib/main.dart`.

## 비주얼 검토

- [대표 캡처·이전 기록 복구 방법](docs/visual-evidence/README.md) · [이전 라운드 검수 기록](docs/VISUAL_REVIEW.md)
- 실제 Flutter 프레임은 `fvm flutter test test/visual_capture_test.dart --dart-define=CAPTURE=true --dart-define=ROUND=polish`로 재현한다.

## Git 작업 방식

`main`에는 Sprint 1 기준점을 두었다. 후속 작업은 현재 검증된 작업 위에 별도 브랜치를 만들고, 구조 변경과 동작 변경, 검수 기록을 필요한 단위로 나눠 커밋한다.
