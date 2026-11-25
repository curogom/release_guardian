# 비주얼 검수 캡처

현재 체크아웃에는 출시 마감 전후를 비교할 대표 프레임을 둔다. 기준 화면은 [데스크톱](launch-ground-desktop-combat.png), [모바일 세로](launch-ground-mobile-combat.png), [모바일 가로](launch-ground-landscape-combat.png)에서 볼 수 있다.

| 출시 마감 검수 | 전투 · 약점 명중 | 전투 · 저항 | 스테이지 선택 | 승리 결과 |
| --- | --- | --- | --- | --- |
| 데스크톱 1280×900 | [화면](polish-desktop-combat.png) | [화면](polish-desktop-resist.png) | [화면](polish-desktop-stages.png) | [화면](polish-desktop-win.png) |
| 모바일 세로 360×800 | [화면](polish-mobile-combat.png) | [화면](polish-mobile-resist.png) | [화면](polish-mobile-stages.png) | [화면](polish-mobile-win.png) |
| 모바일 가로 844×390 | [화면](polish-landscape-combat.png) | [화면](polish-landscape-resist.png) | [화면](polish-landscape-stages.png) | [화면](polish-landscape-win.png) |

가로 전투 화면은 글자 배율 1.5배에서 캡처했다.

전체 자동 캡처는 `fvm flutter test test/visual_capture_test.dart --dart-define=CAPTURE=true --dart-define=ROUND=polish`로 재생성한다. 각 라운드의 중간 프레임은 로컬에 저장된다.

마감 이전에 추적된 이미지는 Git 이력에 보관되어 있다. 이전 검수 문서에 적힌 파일 이름으로 찾을 수 있다. 예를 들어 `git show 644c4ee:docs/visual-evidence/final-mobile-ready.png > /tmp/final-mobile-ready.png`로 복구한다. 당시 로컬의 추적되지 않은 화면을 포함한 전체 210장은 마감 작업 전에 별도 ZIP으로 보관했다.
