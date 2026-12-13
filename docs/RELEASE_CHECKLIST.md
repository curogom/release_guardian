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
| iOS·Android 네이티브 앱 | 실제 기기에서 튜토리얼·승리·패배·재도전, 세로·가로·안전 영역, 배치·본부 누출 햅틱, 잠금·앱 전환·오디오 인터럽션 뒤 복귀, 비행기 모드·앱 재실행 후 플레이와 기록 복원 |

모든 환경에서 스테이지 선택 → 포탑 배치 → 전투 → 결과 → 재도전 흐름을 확인한다. 세 레인에서 적 이동, 투사체 명중·피해 수치, 본부 누출 시 코어 감소를 관찰한다. 모션 줄이기를 켜고 핵심 정보를 계속 읽을 수 있는지 확인한다.

## 성능 기록

1. Chrome DevTools Performance에서 캐시가 비어 있는 첫 로딩과 재방문을 따로 녹화한다. 타이틀 조작 가능 시점과 Network 패널의 전송 바이트를 내역에 남긴다. 3웨이브 전투에서 프레임 간격의 중앙값·95백분위와 16.7ms를 넘긴 구간을 기록한다. [Chrome 성능 측정](https://developer.chrome.com/docs/devtools/performance/)
2. macOS에서 `fvm flutter run -d macos --profile`로 실행한다. Flutter DevTools Performance에서 UI·Raster 시간을 보고, 플레이와 재도전을 반복한 뒤 메모리가 계속 증가하는지 확인한다. 실제 배포 후보의 실행과 소리는 서명한 릴리스 빌드에서도 확인한다. [Flutter 성능 측정](https://docs.flutter.dev/tools/devtools/performance)
3. 같은 전투 장면의 영상과 오디오를 함께 기록한다. 발사·명중·파괴 프레임과 해당 효과음 시작 시점 간 차이를 기록하고, 소리가 중복되거나 누락되는 경우의 조작을 적는다.

## 모바일 스토어 제출

- [ ] iOS 번들 ID, Android application ID와 배포 계정을 확정하고 서명 정보를 저장소 외부에 관리한다. 기존 Flutter 고정 버전에서 네이티브 빌드가 가능한지 먼저 확인한다.
- [ ] App Store Connect에 올릴 서명된 IPA를 `fvm flutter build ipa --release`로 만들고, TestFlight 설치본으로 실제 iPhone에서 검수한다. 2026-11-28 기준 제출 빌드에 Xcode 26 이상과 iOS 26 SDK 이상을 사용한다. 지원 최소 OS는 프로젝트와 의존성에 맞춰 별도로 결정한다. [Apple SDK 제출 요건](https://developer.apple.com/news/upcoming-requirements/?id=04282026a) · [Flutter iOS 배포](https://docs.flutter.dev/deployment/ios)
- [ ] Google Play용 AAB를 `fvm flutter build appbundle --release`로 만들고 Play App Signing을 구성한다. 2026-11-28 기준 Android 휴대전화 신규 앱의 target API는 36 이상이다. 64비트 네이티브 라이브러리와 16 KB 메모리 페이지 호환성을 검증하고 Play 내부 테스트 트랙 설치본을 실제 Android 기기에서 확인한다. [대상 API](https://support.google.com/googleplay/android-developer/answer/11926878) · [Play App Signing](https://support.google.com/googleplay/android-developer/answer/9842756) · [16 KB 호환성](https://developer.android.com/guide/practices/page-sizes)
- Android는 프로덕션 액세스의 신규 개인 계정 비공개 테스트 요건이 적용되지 않는 기존 Play Console 계정으로 출시한다. 12명·14일 비공개 테스트는 이번 일정에서 제외한다. 제출 직전에 사용할 계정의 프로덕션 트랙 접근 상태를 확인한다. [Google Play 개인 계정 테스트 조건](https://support.google.com/googleplay/android-developer/answer/14151465)
- [ ] 한·영 상품 설명, 앱 아이콘, 기기별 실제 플레이 스크린샷, 콘텐츠 등급, 지원 URL, 개인정보처리방침을 마련한다. 제출 빌드와 포함 SDK를 기준으로 App Privacy 및 Data safety를 작성한다. 관련 iOS 개인정보 매니페스트와 API 사용 사유도 검토한다. [Apple App Privacy](https://developer.apple.com/app-store/app-privacy-details/) · [Apple 심사 기준](https://developer.apple.com/app-store/review/guidelines/) · [Google Play Data safety](https://support.google.com/googleplay/android-developer/answer/10787469)
- [ ] 양쪽 스토어 심사와 공개를 완료한다. 공개 스토어 링크로 깨끗한 기기에 설치해 네트워크 없이 첫 전투를 완료하고, 링크를 웹 쇼케이스와 README에 반영한다. 스토어 요건은 제출일에 다시 확인한다.

## 출시 확인

- [ ] 원격 CI 성공과 프리뷰 아티팩트 재생 확인
- [ ] 운영 주소와 하위 경로에서 진입, 정적 리소스, 아이콘·메타데이터 확인
- [ ] 모바일 실기기와 macOS 성능·장시간 검수 통과
- [ ] macOS 공개 배포 시 Developer ID 서명 및 공증 결과 확인

현재 통과한 검수 결과는 [상용 출시 로드맵](PRODUCTION_ROADMAP.md)에 기록한다.
