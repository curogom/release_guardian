# 릴리스 가디언 출시 검수

같은 릴리스 후보를 여러 환경에서 확인한다. 결과에는 Git 커밋, OS·브라우저 버전, 실기기 또는 에뮬레이터 여부, 화면 방향과 재현 절차를 남긴다.

## 빌드와 로컬 실행

```sh
fvm flutter --version
fvm flutter analyze
fvm flutter test
fvm flutter build web --release --no-web-resources-cdn
python3 scripts/verify_web_release.py build/web /
python3 -m http.server 8080 --bind 127.0.0.1 --directory build/web
```

데스크톱에서 `http://127.0.0.1:8080/`을 연다. 모바일 실기기는 같은 릴리스 후보의 HTTPS 프리뷰를 이용한다. [웹 프리뷰·배포와 macOS 서명·공증 절차](RELEASE.md)

## 수동 플레이

| 대상 | 조작과 확인 항목 |
| --- | --- |
| 데스크톱 Chrome·Safari·Firefox | 작전 맵과 난이도, 포탑 배치·강화, 핫픽스, 1x·2x, 승리·패배와 재도전, 키보드 조작, 새로고침 후 기록 복원 |
| iOS Safari·Android Chrome 실기기 | 터치 포탑 조작, 세로·가로 회전 후 HUD와 조작 패널, 본부 도착 시 이름표, 첫 제스처 후 오디오, 음소거 |
| macOS 릴리스 앱 | 타이틀에서 시작해 전투 완주, 소리·배속·모션 설정, 재도전 반복 후 오디오와 리소스 상태 |
| iOS·Android 네이티브 앱 | 모바일 네이티브 타깃을 출시할 때 배치와 본부 누출 시 실제 진동 확인 |

모든 환경에서 스테이지 선택 → 포탑 배치 → 전투 → 결과 → 재도전 흐름을 확인한다. 세 레인에서 적 이동, 투사체 명중·피해 수치, 본부 누출 시 코어 감소를 관찰한다. 모션 줄이기를 켜고 핵심 정보를 계속 읽을 수 있는지 확인한다.

## 성능 기록

1. Chrome DevTools Performance에서 캐시가 비어 있는 첫 로딩과 재방문을 따로 녹화한다. 타이틀 조작 가능 시점과 Network 패널의 전송 바이트를 내역에 남긴다. 3웨이브 전투에서 프레임 간격의 중앙값·95백분위와 16.7ms를 넘긴 구간을 기록한다. [Chrome 성능 측정](https://developer.chrome.com/docs/devtools/performance/)
2. macOS에서 `fvm flutter run -d macos --profile`로 실행한다. Flutter DevTools Performance에서 UI·Raster 시간을 보고, 플레이와 재도전을 반복한 뒤 메모리가 계속 증가하는지 확인한다. 실제 배포 후보의 실행과 소리는 서명한 릴리스 빌드에서도 확인한다. [Flutter 성능 측정](https://docs.flutter.dev/tools/devtools/performance)
3. 같은 전투 장면의 영상과 오디오를 함께 기록한다. 발사·명중·파괴 프레임과 해당 효과음 시작 시점 간 차이를 기록하고, 소리가 중복되거나 누락되는 경우의 조작을 적는다.

## 출시 확인

- [ ] 원격 CI 성공과 프리뷰 아티팩트 재생 확인
- [ ] 운영 주소와 하위 경로에서 진입, 정적 리소스, 아이콘·메타데이터 확인
- [ ] 모바일 실기기와 macOS 성능·장시간 검수 통과
- [ ] macOS 공개 배포 시 Developer ID 서명 및 공증 결과 확인

현재 통과한 검수 결과는 [상용 출시 로드맵](PRODUCTION_ROADMAP.md)에 기록한다.
