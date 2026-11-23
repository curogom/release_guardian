# 릴리스 가디언

**배포 직전, 그럴듯한 오류가 몰려온다.** 테스트, 코드 리뷰, 샌드박스를 세 레인에 배치해 세 웨이브 동안 릴리스 안정성을 지키는 싱글 플레이 디펜스 게임.

## 시작

Flutter **3.50.1**을 FVM으로 고정했다. Flutter 공식 Material UI 패키지를 사용하며 별도 계정, API 키, 백엔드는 필요 없다.

```sh
cd ~/dev/release_guardian
fvm flutter pub get
fvm flutter run -d chrome
```

macOS 네이티브에서 실행하려면 Xcode 설정이 된 Mac에서 `fvm flutter run -d macos`를 사용한다.

## 플레이

- 오류에는 상대하기 좋은 도구가 있다. 회귀 오류에는 **테스트**, 로직 누락에는 **코드 리뷰**, 환경·설정 오류에는 **샌드박스**.
- 포탑을 고르고 세 길 중 하나의 배치 칸을 눌러 설치한다. 기존 포탑을 다른 종류로 교체할 때도 크레딧이 든다.
- 몬스터는 왼쪽 진입문에서 오른쪽 릴리스 본부로 걸어온다. 포탑은 같은 길의 몬스터를 향해 투사체를 쏜다.
- 시작하기 전에 레인 1에 테스트, 레인 2에 코드 리뷰를 놓고 2웨이브가 시작할 때 레인 3에 샌드박스를 놓아 보자.
- 오류가 끝까지 지나가면 안정성이 깎인다. 안정성을 남겨 세 웨이브를 버티면 승리하고, 0이 되면 릴리스를 보류한다. 웨이브가 바뀌면 자동으로 대기한다. 일시정지 중에도 도구를 배치할 수 있다.
- 웨이브: **초록불의 함정 → 막판 수정 러시 → 릴리스 직전 과부하**.

게임 속 오류와 릴리스는 모두 가상이다. 외부 서비스나 실제 배포에 연결되지 않는다.

## 검증

```sh
fvm flutter analyze
fvm flutter test
fvm flutter build web --no-web-resources-cdn
```

- [시나리오와 20초 소개](docs/SCENARIO.md)
- `lib/engine/guard_game.dart`: 결정론적 게임 규칙과 틱별 전투 이벤트
- `lib/state/guard_controller.dart`: 게임 세션, 타이머, 일시정지, 도구 선택
- `lib/ui/`: 화면, 위젯, 테마. 앱 진입점은 `lib/main.dart`.

## 비주얼 검토

- [반복 개선과 최종 기준 판정](docs/VISUAL_REVIEW.md)
- [이전/이후 이미지 검토 페이지](docs/visual-review.html)
- [새 전장의 투사체](docs/visual-evidence/battlefield-desktop-combat.png) · [360px 명중 장면](docs/visual-evidence/battlefield-mobile-impact.png)
- 360px 고정 하단 조작과 모션 감소를 지원한다. 실제 Flutter 프레임 캡처는 `fvm flutter test test/visual_capture_test.dart --dart-define=CAPTURE=true --dart-define=ROUND=review`로 재현한다(macOS).
- `docs/visual-evidence/`에는 인계 당시 이미지와 스프린트 검수에 쓴 캡처를 보존한다. 로컬 재검토용 `review-*.png`는 Git에서 제외한다. 새 검수 기록에는 별도의 `ROUND` 이름을 사용한다.

## Git 작업 방식

`main`에는 검증된 기준점을 남긴다. 다음 스프린트는 `main`에서 작업 브랜치를 만들고, 구조 변경과 동작 변경, 검수 기록을 필요한 단위로 나눠 커밋한다.
