# 릴리스 가디언 로컬 Codex 인계

2026년 11월 23일. 작업 폴더는 `/Users/curogom/dev/release_guardian`이다. 현재 작업 트리에 구현, 테스트, 비교 이미지가 있다. 원래 초기 스테이징을 보존했으며 이번 변경은 작업 트리와 새 파일에 있다. Flutter 3.50.1, Dart 3.14.0, `material_ui`를 유지했다.

- 3레인 전장을 네온 회로로 다시 그리고 위협 유형별 문양, 방어 장비, 최종 릴리스 서버를 구분했다. 배치, 타격, 누출, 웨이브 준비, 승패를 화면에 표시한다.
- 360px에서 장비와 게임 제어를 하단에 고정했다. 다중 위협 이름 겹침을 수정하고, 일시정지 및 웨이브 준비 안내를 상단에 배치했다. 모션 감소 설정과 결과 화면의 재도전 버튼을 추가했다.
- 테스트·코드 리뷰·샌드박스, 크레딧과 상성, 세 웨이브 및 웨이브 사이 재배치, 시작·일시정지·재시작, 승패 규칙을 보존했다.
- `fvm flutter test` 11개 통과. macOS에서 선택 실행하는 실제 프레임 캡처 1개 통과. `fvm flutter analyze` 이상 없음. `fvm flutter build web --release --no-web-resources-cdn` 성공.
- 데스크톱 1280×900, 모바일 360×800에서 실제 위젯 플레이를 캡처했다. 승리(3웨이브, 무결성 8)와 패배(2웨이브, 무결성 0)를 확인했다.

사용성과 정보 전달은 검토 기준을 충족했다. 상용 게임 수준의 아트·연출은 부분 충족이며, 캐릭터 아트·피격과 파괴 연출·사운드가 남아 있다. 브라우저와 네이티브 앱에서의 수동 플레이 및 실제 기기 성능은 아직 확인하지 않았다.

- [루프별 검토와 판정](VISUAL_REVIEW.md)
- [전후 이미지 비교](visual-review.html)
- [최종 360px 다중 위협 화면](visual-evidence/final-mobile-crowded.png)

플레이는 `fvm flutter run -d chrome`으로 시작한다. macOS에서 캡처를 재현하려면 `fvm flutter test test/visual_capture_test.dart --dart-define=CAPTURE=true --dart-define=ROUND=review`를 실행한다.

이 인계는 사용자가 로컬 Codex에서 다음 작업을 지정할 수 있도록 현재 상태를 남기는 것이다. 새 구현을 시작하기 전에 사용자의 다음 지시를 기다린다.
