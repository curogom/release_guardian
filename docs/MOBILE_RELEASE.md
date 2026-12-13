# 릴리스 가디언 모바일 출시 준비

## 빌드

| 항목 | iOS·iPadOS | Android |
| --- | --- | --- |
| 앱 식별자 후보 | `dev.curogom.releaseguardian` | `dev.curogom.releaseguardian` |
| 현재 빌드 버전 | 0.2.0 (2) | 0.2.0 (2) |
| 최소 OS | iOS·iPadOS 15 | Android 7.0 (API 24) |
| 제출 빌드 환경 | Xcode 26 이상과 iOS 26 SDK 이상 | Android 16 (API 36) 이상 대상, 64비트와 16 KB 페이지 크기 지원 |

기존 macOS 식별자와 맞췄다. 스토어에 앱을 등록하기 전에 사용할 계정에서 식별자 사용 여부와 기존 업로드의 빌드 번호를 확인한다. [Apple SDK 요건](https://developer.apple.com/support/upcoming-requirements/requirement-20260428a/) · [Google Play 대상 API](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en) · [Android 16 KB 요건](https://developer.android.com/guide/practices/page-sizes)

```sh
fvm flutter pub get --enforce-lockfile
fvm flutter build ios --simulator --debug --no-pub
fvm flutter build ipa --release --no-codesign --no-pub
fvm flutter build appbundle --release --no-pub
```

- iOS unsigned archive는 `build/ios/archive/`에 생성된다. Apple Developer 팀에 앱 식별자와 유효한 배포 프로파일을 준비하고, Xcode Runner의 Signing & Capabilities에 적용한다. 서명된 IPA는 `fvm flutter build ipa --release`로 내보낸다.
- Android 업로드 키는 저장소 밖에 보관한다. Git에서 제외되는 `android/key.properties`에 `storeFile`(키 저장소 절대 경로), `storePassword`, `keyAlias`, `keyPassword`를 지정하면 릴리스 빌드가 해당 키를 사용한다. 파일이 없으면 AAB는 미서명 상태로 생성된다. 스토어에는 업로드 키로 서명한 AAB를 사용한다.
- 버전은 `pubspec.yaml`을 기준으로 한다. 스토어 제출 시 이미 사용된 빌드 번호보다 큰 값을 사용한다. TestFlight 및 Google Play 내부 테스트에서 설치 후 [실기기 검수](RELEASE_CHECKLIST.md#수동-플레이)를 진행한다.

## 로컬 검수 기록

| 항목 | 2026-12-04 결과 |
| --- | --- |
| 공통 | FVM Flutter 3.50.1 분석 이슈 0건, 테스트 91개 통과. 별도 실행 옵션이 필요한 이미지 캡처 테스트 2개는 기본 실행에서 건너뛴다. GitHub Pages 경로용 웹 빌드에도 개인정보 처리방침이 포함됐다. |
| iOS | Xcode 26.0.1에서 미서명 아카이브 생성. iPhone·iPad 대상과 iOS 15 최소 버전, 앱·포함 SDK의 개인정보 매니페스트를 확인했다. iPad Pro 13인치에서 앱 시작을 확인했다. |
| Android | 미서명 AAB를 생성했다. 대상 API 36, 앱 번들의 `PAGE_ALIGNMENT_16K`, 64비트 라이브러리의 ELF 정렬, 번들에서 생성한 테스트용 APK의 ZIP 정렬을 확인했다. API 36 에뮬레이터에서 비행기 모드로 앱을 실행했다. 16 KB는 패키지 정렬 검증 결과이며 기기 실행 검증은 추후 진행한다. |

- 빠른 훈련에서 A에 테스트, B에 리뷰를 배치하고 2웨이브 전에 C에 샌드박스를 배치하면, 수정 전 iOS와 Android에서 3웨이브 전환 직전에 경로별 효과를 고르는 중 `null`의 `lane`을 읽어 전장이 오류 화면으로 바뀌었다. 렌더링 시 투사체와 타격 효과를 직접 순회하고 타깃을 ID로 찾도록 수정했다. 같은 경로에서 연달아 명중할 때 최신 피해 표시가 남는 회귀 테스트를 추가했다.
- 수정 후 iPhone 17 Pro 시뮬레이터와 Android API 36 에뮬레이터에서 각각 스테이지를 선택했다. iPhone 9회, Android 6회에 걸쳐 3웨이브 2,500점 승리와 재도전 후 1웨이브 복귀를 확인했다. 반복 검수에 1배속과 2배속을 포함했고 Flutter 프레임 오류는 발생하지 않았다.
- Google Play용 전투·스테이지 선택·승리 결과 화면을 Android 네이티브 앱에서 캡처했다. 3장 모두 1080×1920, 알파 채널 없는 24비트 PNG이며 출시 자료의 `GooglePlay/screenshots/`에 포함했다. [Google Play 그래픽 규격](https://support.google.com/googleplay/android-developer/answer/9866151)
- 2026-12-04 제출 준비에서 수정본 0.2.0 (2)을 iOS App Store 배포 프로파일로 내보내고, Android는 이 앱 전용 업로드 키로 서명했다. IPA 코드 서명과 AAB 서명·번들 구조를 검증했다.
- App Store Connect에 릴리스 가디언을 생성하고 Xcode로 빌드 2를 업로드했다. iOS 0.2.0에 빌드, iPhone·iPad 스크린샷 각 3장, 한국어 소개와 심사 정보를 연결했다. 가격은 무료, 배포 지역은 대한민국, 출시 방식은 승인 후 수동 출시다.
- Google Play Console에서 서명된 번들 0.2.0 (2)를 프로덕션 초안에 추가했다. 대한민국을 선택하고 한국어 소개, 앱 아이콘, 대표 그래픽, 폰 스크린샷 3장을 저장했다. 양쪽 콘솔에 [공개 개인정보 처리방침](https://curogom.github.io/release_guardian/privacy.html)을 연결했다.

## 스토어 심사 접수

| 스토어 | 2026-12-04 접수 상태 | 승인 후 공개 |
| --- | --- | --- |
| App Store | `0.2.0 (2)`. 개인정보 미수집 표시를 게시하고 심사에 제출했다. App Store Connect에서 **심사 대기 중** 및 **1개의 항목 제출됨**을 확인했다. | 대한민국, 수동 출시 |
| Google Play | `0.2.0 (2)`. IARC 콘텐츠 등급과 광고 ID 미사용 선언을 완료했다. 프로덕션 제출 ID **1**, 22:59 KST에 접수됐으며 제출 활동에서 **검토 중**을 확인했다. | 대한민국, 승인 후 자동 공개 |

- Google Play 제출 ID **1**의 상태가 2026-12-04 23:09 KST에 **출시됨**으로 변경됐다. 한국어·대한민국 공개 상품 페이지에서 릴리스 가디언의 설치 버튼이 활성화된 것을 확인했다. [한국 Google Play](https://play.google.com/store/apps/details?id=dev.curogom.releaseguardian&hl=ko&gl=KR)
- Apple은 2026-12-05에 iOS 빌드 `0.2.0 (2)`를 **Guideline 2.1 — Information Needed — New App Submission**으로 거절했다. 최신 OS를 실행하는 실기기에서 앱 실행부터 대표 흐름까지 촬영한 영상과 목적·대상, 기능 접근법, 외부 서비스, 지역 차이, 해당하는 권리 증빙을 심사 메모에 요청했다. 메시지에 재현된 크래시나 새 빌드 요구는 적혀 있지 않았다.
- 2026-12-05에 같은 빌드를 다시 제출했다. 앱 실행부터 재도전까지 촬영한 `ReleaseGuardian-iPhoneSimulator-demo.mp4`를 첨부했고, iPhone 17 Pro 시뮬레이터(iOS 26.0)에서 촬영한 보조 영상이며 실기기 녹화는 확보 전이라고 심사 메모에 명시했다. 콘솔에서 **심사 대기 중**으로 바뀐 것을 확인했다.

## 스토어 등록 문안

| 입력 필드 | 한국어 | English |
| --- | --- | --- |
| 앱 이름 | 릴리스 가디언 | Release Guardian |
| App Store 부제 | 여섯 진입구를 막는 디펜스 | Defend the Release Core |
| Google Play 짧은 설명 | 세 경로에 포탑을 배치하고 몰려오는 버그로부터 릴리스 본부를 지키세요 | Deploy turrets across three paths and defend your release from waves of bugs |

### 한국어 설명

여섯 진입구에서 버그가 밀려옵니다. 테스트, 코드 리뷰, 샌드박스 포탑을 세 길에 배치해 릴리스 본부를 지키세요. 다음 적을 예고하는 진입구를 보고 상성에 맞는 포탑을 고른 뒤, 웨이브 사이에 배치를 바꿔 보세요.

- 네 가지 캠페인 작전과 빠른 훈련
- 표준·하드코어 난이도와 스테이지별 최고 기록
- Flutter 이슈에서 모티브를 얻은 열두 빌런과 버그 도감
- 로그인 없이 오프라인 플레이, 기기에 저장되는 진행 기록

### English description

Bugs pour in from six portals. Deploy Test, Review, and Sandbox turrets along three paths to defend the release core. Check the upcoming bugs, match each turret to its weakness, and adjust your defenses between waves.

- Four campaign operations and Quick Drill
- Standard and Hardcore difficulty with stage-by-stage records
- Twelve villains inspired by Flutter issues, with an in-game Bug Codex
- Offline play with no account and progress saved on your device

### 심사 노트 초안

The game requires no account. From the title screen, open Stages, select Quick Drill, then tap Start Mission. Deploy Test on A and Review on B, then add Sandbox on C before the later waves. Press Resume between waves. The results screen offers Retry. The privacy policy is available under Settings. The optional Bug Codex links open public Flutter issue pages in the system browser.

### iOS 재심사 메모 초안

영상 자리표시자는 최신 iOS 실기기에서 제출 빌드를 촬영한 다음 교체한다.

**Physical-device recording**
[Link to the launch-to-retry recording for build 0.2.0 (2)]

**Purpose and audience**
Release Guardian is an offline tower-defense game for players who enjoy short strategy sessions and for people curious about software release workflows. It turns ideas such as testing, code review, and sandboxing into turret roles with different strengths. The Bug Codex offers brief context on the Flutter issues that inspired the enemy designs.

**How to review**
Launch the app and open Stages (작전 맵), then select Quick Drill (빠른 훈련) and Start Mission (작전 개시). Place Test (테스트) on route A and Review (리뷰) on route B, then tap Start (시작). Place Sandbox (샌드박스) on route C when wave 2 is ready. Tap Resume (계속) between waves. After wave 3, tap Retry (재도전) on the results screen. No account, sample files, or purchases are required. The game has no user-generated content.

**External services and regional behavior**
Core gameplay and device-local progress work offline. The game does not use a backend, sign-in provider, payment processor, ad service, or runtime AI service. The optional Bug Codex links open public Flutter issue pages in the system browser. The initial App Store release is configured for South Korea. The same gameplay and content are available in both supported interface languages, Korean and English, with no location-based feature changes.

**Assets and licenses**
The campus art and sound effects were produced for this game. Licensed fonts and icons are documented in the project’s [asset credits](https://github.com/curogom/release_guardian/blob/main/docs/ASSET_LICENSES.md).

## 등록 자료와 확인 항목

- **개인정보 처리방침**은 앱 설정에서 읽을 수 있다. [웹 원본](../web/privacy.html)을 Pages에 공개한 뒤 `https://curogom.github.io/release_guardian/privacy.html`의 응답과 내용을 확인하고 스토어에 등록한다.
- **지원 URL**은 [프로젝트 이슈 페이지](https://github.com/curogom/release_guardian/issues)를 후보로 사용한다. 등록 계정의 공개 지원 이메일과 심사 담당자 연락처는 소유자가 지정한다.
- **개인정보 표시 초안**은 앱 자체 기준 데이터 수집·공유 없음이다. 오프라인 점수·설정 저장, 외부 GitHub 링크 열기, 최종 빌드의 SDK와 매니페스트를 기준으로 양쪽 설문을 검토한다. [Apple App Privacy](https://developer.apple.com/app-store/app-privacy-details/) · [Google Play Data safety](https://support.google.com/googleplay/android-developer/answer/10787469)
- **콘텐츠 등급** 설문에는 만화풍 버그와 포탑 전투를 실제 게임 화면 그대로 설명한다. 스토어 설문 결과를 등급으로 사용한다.
- **스크린샷**은 실제 네이티브 빌드를 사용한다. App Store의 iPhone 필수 규격과 iPad 13인치 규격, Google Play의 스크린샷 규격을 제출 화면에서 확인한다. [Apple 캡처 규격](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/) · [Google Play 그래픽 규격](https://support.google.com/googleplay/android-developer/answer/9866151)
